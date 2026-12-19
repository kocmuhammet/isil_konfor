#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Isıl Konfor - Firestore geri bildirim dışa aktarma (tez analizi için, v2)

Hem yeni yoldaki (users/{uid}/feedback) hem de eski koleksiyondaki
(comfort_feedbacks) geri bildirimleri TEK bir ANONİM CSV'ye yazar.
- Kullanıcı kimliği tuzlu SHA-256 ile kısaltılır (e-posta, telefon, ad YAZILMAZ).
- Serbest metin notları (kişisel veri içerebilir) dışarı AKTARILMAZ.

Hazırlık:
    pip install firebase-admin
    Firebase Console > Proje Ayarları > Hizmet Hesapları > "Yeni özel anahtar oluştur"
    İndirilen JSON anahtarını GİZLİ tutun: kimseyle paylaşmayın, GitHub'a yüklemeyin.

Kullanım:
    python export_firestore_v2.py --key hizmet_hesabi.json --salt BIR_KELIME
Çıktı:
    geri_bildirim_tum.csv  (yalnızca bu dosyayı gönderin)
"""
import argparse
import csv
import hashlib

import firebase_admin
from firebase_admin import credentials, firestore

COLUMNS = ["user", "source", "time", "createdAt", "vote", "activity", "temp", "feelsLike",
           "effTemp", "humidity", "windKmh", "uv", "heartRate", "bodyTemp", "hrv", "steps",
           "predictedScore", "bioSimulated", "indoor", "biometricSource"]


def anon(salt, uid):
    return hashlib.sha256((salt + str(uid)).encode()).hexdigest()[:10]


def row_from(d, user, source):
    row = {c: d.get(c) for c in COLUMNS if c not in ("user", "source", "createdAt")}
    ca = d.get("createdAt")
    row["createdAt"] = ca.isoformat() if hasattr(ca, "isoformat") else ca
    row["user"] = user
    row["source"] = source
    return row


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--key", required=True, help="hizmet hesabı JSON dosyası")
    ap.add_argument("--out", default="geri_bildirim_tum.csv")
    ap.add_argument("--salt", required=True, help="anonimleştirme tuzu (gizli tutun)")
    args = ap.parse_args()

    firebase_admin.initialize_app(credentials.Certificate(args.key))
    db = firestore.client()

    n_new = n_old = 0
    with open(args.out, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNS)
        w.writeheader()
        # 1) Yeni yol: users/{uid}/feedback
        for doc in db.collection_group("feedback").stream():
            uid = doc.reference.parent.parent.id
            w.writerow(row_from(doc.to_dict(), anon(args.salt, uid), "users/feedback"))
            n_new += 1
        # 2) Eski koleksiyon: comfort_feedbacks
        for doc in db.collection("comfort_feedbacks").stream():
            d = doc.to_dict()
            uid = d.get("uid") or d.get("userId") or "bilinmiyor"
            w.writerow(row_from(d, anon(args.salt, uid), "comfort_feedbacks"))
            n_old += 1
    print(f"users/feedback: {n_new} satır, comfort_feedbacks: {n_old} satır -> {args.out}")


if __name__ == "__main__":
    main()

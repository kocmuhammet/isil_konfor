#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Firestore'daki tüm kullanıcıların geri bildirimlerini (users/{uid}/feedback) tek bir
ANONİM CSV'ye aktarır. Kullanıcı kimlikleri tuzlu SHA-256 ile kısaltılır; serbest metin
notları (kişisel veri içerebilir) dışarı AKTARILMAZ.

Hazırlık:
    pip install firebase-admin
    Firebase Console > Proje Ayarları > Hizmet Hesapları > "Yeni özel anahtar oluştur"
    (indirilen JSON'u GİZLİ tutun, GitHub'a yüklemeyin!)

Kullanım:
    python export_firestore.py --key hizmet_hesabi.json --out geri_bildirim_tum.csv --salt BENIM_TUZUM
"""
import argparse
import csv
import hashlib

import firebase_admin
from firebase_admin import credentials, firestore

COLUMNS = ["user", "time", "vote", "activity", "temp", "feelsLike", "effTemp", "humidity", "windKmh",
           "uv", "heartRate", "bodyTemp", "hrv", "steps", "predictedScore", "bioSimulated"]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--key", required=True, help="hizmet hesabı JSON dosyası")
    ap.add_argument("--out", default="geri_bildirim_tum.csv")
    ap.add_argument("--salt", required=True, help="anonimleştirme tuzu (gizli tutun)")
    args = ap.parse_args()

    firebase_admin.initialize_app(credentials.Certificate(args.key))
    db = firestore.client()

    n = 0
    with open(args.out, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=COLUMNS)
        w.writeheader()
        for doc in db.collection_group("feedback").stream():
            d = doc.to_dict()
            uid = doc.reference.parent.parent.id
            row = {c: d.get(c) for c in COLUMNS if c != "user"}
            row["user"] = hashlib.sha256((args.salt + uid).encode()).hexdigest()[:10]
            w.writerow(row)
            n += 1
    print(f"{n} satır yazıldı -> {args.out}")


if __name__ == "__main__":
    main()

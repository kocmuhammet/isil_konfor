#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Isıl Konfor - kişisel konfor tahmin modeli analizi (TÜBİTAK 2209-A araştırma sorusu)

Araştırma sorusu:
    "Biyometrik verilerin makine öğrenmesi modeline dahil edilmesi, termal konfor
     tahmin doğruluğunu ne ölçüde artırır?"

Bu betik, uygulamadan alınan geri bildirim kayıtlarında (CSV) dört yöntemi
çapraz doğrulamayla karşılaştırır:
    1) Ortalama           : her zaman eğitim ortalamasını tahmin eder (alt sınır)
    2) Statik eşik kuralı : "hissedilen sıcaklık - 22 °C" / 3 (geleneksel yaklaşım)
    3) RF - çevresel      : Random Forest, yalnızca hava verileri
    4) RF - çevresel + biyometrik + etkinlik  (önerilen model)

Kullanım:
    python train_model.py --csv geri_bildirim.csv
    python train_model.py --csv "veriler/*.csv" --out sonuc
    python train_model.py --demo 600          # SENTETİK veriyle yalnızca hattı test eder

ÖNEMLİ: --demo ve bioSimulated=true satırları gerçek bilimsel sonuç DEĞİLDİR.
"""
import argparse
import glob
import json
import os
import sys

import numpy as np
import pandas as pd
from sklearn.dummy import DummyRegressor
from sklearn.ensemble import RandomForestRegressor
from sklearn.metrics import mean_absolute_error, mean_squared_error
from sklearn.model_selection import GroupKFold, KFold

ENV = ["temp", "feelsLike", "humidity", "windKmh", "uv"]
BIO = ["heartRate", "bodyTemp", "hrv", "steps"]
ACTIVITIES = ["Oturma / Dinlenme", "Yürüyüş", "Hafif Egzersiz", "Koşu / Spor", "Diğer", "Belirtilmedi"]
TARGET_ACC = 0.85  # önerideki hedef doğruluk


# ----------------------------------------------------------------------------
# Veri
# ----------------------------------------------------------------------------
def load_csv(pattern: str) -> pd.DataFrame:
    paths = sorted(glob.glob(pattern)) or [pattern]
    frames = []
    for p in paths:
        if not os.path.exists(p):
            sys.exit(f"Dosya bulunamadı: {p}")
        df = pd.read_csv(p)
        if "user" not in df.columns:
            df["user"] = os.path.basename(p)  # dosya başına bir kullanıcı say
        frames.append(df)
    return pd.concat(frames, ignore_index=True)


def make_demo(n: int, seed: int = 7) -> pd.DataFrame:
    """SENTETİK veri: yalnızca betiğin çalıştığını denemek içindir."""
    rng = np.random.default_rng(seed)
    n_users = 8
    bias = rng.normal(0, 2.0, n_users)  # kişisel ısıl eşik farkı
    rows = []
    for i in range(n):
        u = int(rng.integers(0, n_users))
        temp = rng.uniform(-2, 38)
        hum = rng.uniform(25, 95)
        wind = rng.uniform(0, 35)
        uv = rng.uniform(0, 9)
        feels = temp - 0.08 * wind + 0.02 * max(hum - 60, 0)
        act = rng.choice(["Oturma / Dinlenme", "Yürüyüş", "Hafif Egzersiz", "Koşu / Spor"], p=[0.4, 0.3, 0.2, 0.1])
        heat = {"Oturma / Dinlenme": 0.0, "Yürüyüş": 2.0, "Hafif Egzersiz": 4.0, "Koşu / Spor": 7.0}[act]
        hr = 66 + heat * 6 + rng.normal(0, 4)
        body = 36.5 + heat * 0.06 + rng.normal(0, 0.1)
        hrv = max(20, 60 - heat * 4 + rng.normal(0, 5))
        steps = int(rng.integers(0, 12000))
        latent = (feels + heat - (22 + bias[u])) / 3.0 + rng.normal(0, 0.5)
        vote = int(np.clip(np.round(latent), -2, 2))
        rows.append(
            dict(
                time=f"2026-10-{1 + i % 28:02d}T{8 + i % 12:02d}:00:00",
                vote=vote, activity=act, temp=temp, feelsLike=feels,
                effTemp=feels, humidity=hum, windKmh=wind, uv=uv, heartRate=hr,
                bodyTemp=body, hrv=hrv, steps=steps, predictedScore=0,
                bioSimulated=True, user=f"demo{u}",
            )
        )
    return pd.DataFrame(rows)


def prepare(df: pd.DataFrame):
    df = df.copy()
    need = ["vote"] + ENV + BIO
    missing = [c for c in need if c not in df.columns]
    if missing:
        sys.exit(f"CSV'de eksik sütunlar: {missing}")

    if "bioSimulated" in df.columns:
        df["bioSimulated"] = df["bioSimulated"].astype(str).str.lower().isin(["true", "1", "yes"])
    else:
        df["bioSimulated"] = False
    if "activity" not in df.columns:
        df["activity"] = "Belirtilmedi"
    df["activity"] = df["activity"].fillna("Belirtilmedi")

    t = pd.to_datetime(df.get("time"), errors="coerce")
    hour = t.dt.hour.fillna(12)
    df["hour_sin"] = np.sin(2 * np.pi * hour / 24)
    df["hour_cos"] = np.cos(2 * np.pi * hour / 24)

    act_cols = []
    for a in ACTIVITIES:
        col = f"act_{a}"
        df[col] = (df["activity"] == a).astype(int)
        act_cols.append(col)

    df = df.dropna(subset=need).reset_index(drop=True)
    df["vote"] = df["vote"].astype(float)
    return df, act_cols


# ----------------------------------------------------------------------------
# Değerlendirme
# ----------------------------------------------------------------------------
def to_vote(x):
    return np.clip(np.round(x), -2, 2)


def score(y, pred):
    pr = to_vote(pred)
    return dict(
        mae=float(mean_absolute_error(y, pred)),
        rmse=float(np.sqrt(mean_squared_error(y, pred))),
        exact=float(np.mean(pr == y)),
        within1=float(np.mean(np.abs(pr - y) <= 1)),
    )


def make_splits(df, repeats, seed):
    users = df["user"].nunique()
    splits = []
    if users >= 5:
        # Kişiye göre ayır: model hiç görmediği kullanıcıda test edilir (daha zor, daha dürüst)
        gkf = GroupKFold(n_splits=min(5, users))
        splits.append(list(gkf.split(df, df["vote"], df["user"])))
        mode = f"GroupKFold (kişiye göre, {users} kullanıcı)"
    else:
        for r in range(repeats):
            kf = KFold(n_splits=5, shuffle=True, random_state=seed + r)
            splits.append(list(kf.split(df)))
        mode = f"KFold (5 katlı x {repeats} tekrar; {users} kullanıcı)"
    return splits, mode


def evaluate(df, act_cols, repeats=3, seed=42):
    splits_sets, mode = make_splits(df, repeats, seed)
    y = df["vote"].to_numpy()

    feature_sets = {
        "RF - çevresel": ENV + ["hour_sin", "hour_cos"],
        "RF - çevresel + biyometrik + etkinlik": ENV + BIO + act_cols + ["hour_sin", "hour_cos"],
    }

    models = ["Ortalama (en basit)", "Statik eşik kuralı"] + list(feature_sets)
    folds = {m: [] for m in models}

    for splits in splits_sets:
        for tr, te in splits:
            ytr, yte = y[tr], y[te]
            # 1) ortalama
            d = DummyRegressor(strategy="mean").fit(np.zeros((len(tr), 1)), ytr)
            folds["Ortalama (en basit)"].append(score(yte, d.predict(np.zeros((len(te), 1)))))
            # 2) statik kural
            # oy ölçeği -2..+2 olduğundan kuralın çıktısı da bu aralığa kırpılır (adil karşılaştırma)
            rule = np.clip((df.loc[te, "feelsLike"].to_numpy() - 22.0) / 3.0, -2, 2)
            folds["Statik eşik kuralı"].append(score(yte, rule))
            # 3-4) rastgele orman
            for name, cols in feature_sets.items():
                rf = RandomForestRegressor(n_estimators=300, min_samples_leaf=2, random_state=seed, n_jobs=-1)
                rf.fit(df.loc[tr, cols], ytr)
                folds[name].append(score(yte, rf.predict(df.loc[te, cols])))

    summary = {}
    for m, lst in folds.items():
        summary[m] = {
            k: dict(mean=float(np.mean([f[k] for f in lst])), std=float(np.std([f[k] for f in lst])))
            for k in ["mae", "rmse", "exact", "within1"]
        }
    return summary, folds, mode, feature_sets


def importance(df, cols, seed=42):
    rf = RandomForestRegressor(n_estimators=400, min_samples_leaf=2, random_state=seed, n_jobs=-1)
    rf.fit(df[cols], df["vote"])
    imp = pd.DataFrame({"ozellik": cols, "onem": rf.feature_importances_}).sort_values("onem", ascending=False)
    return imp


# ----------------------------------------------------------------------------
def main():
    ap = argparse.ArgumentParser(description="Isıl Konfor model analizi")
    ap.add_argument("--csv", help="Geri bildirim CSV dosyası (veya desen: 'veri/*.csv')")
    ap.add_argument("--demo", type=int, metavar="N", help="N satırlık SENTETİK veriyle hattı test et")
    ap.add_argument("--only-real-bio", action="store_true", help="bioSimulated=true satırları çıkar")
    ap.add_argument("--out", default="sonuc", help="çıktı klasörü")
    args = ap.parse_args()

    if not args.csv and not args.demo:
        ap.error("--csv veya --demo verin")

    df = make_demo(args.demo) if args.demo else load_csv(args.csv)
    df, act_cols = prepare(df)

    print("=" * 72)
    print(f"Satır sayısı: {len(df)}   Kullanıcı: {df['user'].nunique()}")
    warnings = []
    if args.demo:
        warnings.append("SENTETİK VERİ: Bu sonuçlar gerçek değildir, yalnızca betiğin çalıştığını gösterir.")
    if args.only_real_bio:
        df = df[~df["bioSimulated"]].reset_index(drop=True)
        print(f"--only-real-bio: {len(df)} satır kaldı")
    elif df["bioSimulated"].any():
        n = int(df["bioSimulated"].sum())
        warnings.append(
            f"{n} satırın biyometrik verisi SİMÜLASYON (bioSimulated=true). Biyometrik modelin başarısı "
            "bilimsel olarak GEÇERSİZDİR; gerçek akıllı saat verisi gelince yeniden çalıştırın."
        )
    if len(df) < 100:
        warnings.append(f"Yalnızca {len(df)} satır var. Güvenilir sonuç için en az birkaç yüz satır önerilir.")
    if len(df) < 20:
        sys.exit("Değerlendirme için çok az veri (<20).")
    for w in warnings:
        print("UYARI:", w)
    print("=" * 72)

    summary, folds, mode, feature_sets = evaluate(df, act_cols)
    print(f"Doğrulama: {mode}\n")
    print(f"{'Yöntem':<42}{'MAE':>8}{'RMSE':>8}{'Tam doğru':>11}{'±1 doğru':>10}")
    for m, s in summary.items():
        print(
            f"{m:<42}{s['mae']['mean']:>8.3f}{s['rmse']['mean']:>8.3f}"
            f"{s['exact']['mean'] * 100:>10.1f}%{s['within1']['mean'] * 100:>9.1f}%"
        )

    base = summary["RF - çevresel"]
    full = summary["RF - çevresel + biyometrik + etkinlik"]
    d_mae = base["mae"]["mean"] - full["mae"]["mean"]
    rel = d_mae / base["mae"]["mean"] * 100 if base["mae"]["mean"] else 0
    print(f"\nBiyometrik + etkinlik eklenince MAE değişimi: {d_mae:+.3f} (%{rel:+.1f} iyileşme)")

    try:
        from scipy.stats import ttest_rel

        a = [f["mae"] for f in folds["RF - çevresel"]]
        b = [f["mae"] for f in folds["RF - çevresel + biyometrik + etkinlik"]]
        if len(a) >= 3:
            t, p = ttest_rel(a, b)
            print(f"Eşleştirilmiş t-testi (katlar): t={t:.2f}, p={p:.3f}  (katlar bağımsız değil, yorumlarken dikkatli olun)")
    except Exception:
        pass

    print(f"\nHedef doğruluk (±1 oy): %{TARGET_ACC * 100:.0f}  ->  önerilen model: %{full['within1']['mean'] * 100:.1f}")

    imp = importance(df, feature_sets["RF - çevresel + biyometrik + etkinlik"])
    print("\nÖzellik önemleri (önerilen model):")
    print(imp.head(10).to_string(index=False, formatters={"onem": "{:.3f}".format}))

    os.makedirs(args.out, exist_ok=True)
    with open(os.path.join(args.out, "sonuclar.json"), "w", encoding="utf-8") as f:
        json.dump(dict(satir=len(df), kullanici=int(df["user"].nunique()), dogrulama=mode, uyarilar=warnings,
                       ozet=summary), f, ensure_ascii=False, indent=2)
    imp.to_csv(os.path.join(args.out, "ozellik_onemleri.csv"), index=False)

    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt

        names = list(summary)
        vals = [summary[m]["within1"]["mean"] * 100 for m in names]
        fig, ax = plt.subplots(figsize=(8, 4))
        ax.barh(names, vals, color=["#9e9e9e", "#9e9e9e", "#42a5f5", "#2e7d32"])
        ax.axvline(TARGET_ACC * 100, color="red", linestyle="--", label="Hedef %85")
        ax.set_xlabel("±1 oy doğruluğu (%)")
        ax.set_xlim(0, 100)
        ax.legend()
        if warnings:
            ax.set_title("DİKKAT: simülasyon/sentetik veri içerir", color="red", fontsize=10)
        fig.tight_layout()
        fig.savefig(os.path.join(args.out, "karsilastirma.png"), dpi=150)
        print(f"\nÇıktılar: {args.out}/ (sonuclar.json, ozellik_onemleri.csv, karsilastirma.png)")
    except Exception as e:  # matplotlib yoksa sessizce geç
        print(f"\nÇıktılar: {args.out}/ (grafik çizilemedi: {e})")


if __name__ == "__main__":
    main()

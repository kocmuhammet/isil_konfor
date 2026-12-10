# Isıl Konfor – Model Analizi (TÜBİTAK 2209-A araştırma sorusu)

**Soru:** Biyometrik verilerin makine öğrenmesi modeline dahil edilmesi, termal konfor
tahmin doğruluğunu ne ölçüde artırır?

Bu klasör, uygulamadan toplanan **Kişisel Konfor Geri Bildirimi** kayıtlarını (Ek-2 formu)
analiz eder. Dört yöntemi karşılaştırır:

| # | Yöntem | Ne temsil ediyor |
|---|--------|------------------|
| 1 | Ortalama | En basit alt sınır |
| 2 | Statik eşik kuralı | Geleneksel hava durumu uygulamaları ("hissedilen sıcaklık < X ise ...") |
| 3 | Random Forest – çevresel | Yalnızca hava verisi (sıcaklık, nem, rüzgar, UV, saat) |
| 4 | Random Forest – çevresel + biyometrik + etkinlik | **Önerilen model** (nabız, vücut ısısı, HRV, adım, etkinlik) |

Ölçütler: MAE, RMSE, tam doğruluk ve **±1 oy doğruluğu** (öneride hedeflenen %85 için
"tahmin gerçek oyun en fazla 1 basamak yakınında" tanımı kullanılır; raporunuzda tanımı yazın).
Oy ölçeği: −2 Çok üşüdüm, −1 Serin, 0 Normal, +1 Sıcak, +2 Terledim.

## Kurulum
```bash
pip install -r requirements.txt
```

## 1) Veriyi alma
**Tek telefon:** Uygulamada Profil > Veri ve Gizlilik > *Geri bildirimleri CSV olarak kopyala*.
Panoya kopyalanan metni `geri_bildirim.csv` adlı bir dosyaya yapıştırıp kaydedin (UTF-8).

**Pilot grup (tüm kullanıcılar):** Kullanıcılar KVKK açık rızası verdiyse geri bildirimler
Firestore'a `users/{uid}/feedback` altına yazılır. Hepsini anonim tek CSV'ye aktarmak için:
```bash
pip install firebase-admin
python export_firestore.py --key hizmet_hesabi.json --salt GIZLI_BIR_TUZ --out geri_bildirim_tum.csv
```
`hizmet_hesabi.json` dosyasını gizli tutun; kullanıcı kimlikleri tuzlu özetle kısaltılır, serbest
metin notları aktarılmaz.

## 2) Analizi çalıştırma
```bash
python train_model.py --csv geri_bildirim.csv
python train_model.py --csv "veriler/*.csv" --out sonuc
```
Çıktı: terminalde karşılaştırma tablosu, `sonuc/sonuclar.json`, `sonuc/ozellik_onemleri.csv`,
`sonuc/karsilastirma.png`.

Betiği denemek için (SENTETİK veri, gerçek sonuç değildir): `python train_model.py --demo 600`

## Raporda dürüst olmak için
- **Şu an akıllı saat verisi simülasyondur.** Uygulama bunu `bioSimulated=true` olarak işaretler ve
  betik büyük bir uyarı basar. Simülasyon verisiyle elde edilen "biyometrik iyileşme" bilimsel bir
  bulgu **değildir**; gerçek saat verisi (Health Connect) bağlandıktan sonra yeniden çalıştırın.
- **Veri sayısı:** Anlamlı sonuç için birkaç yüz geri bildirim ve mümkünse 5+ farklı kullanıcı gerekir.
  5+ kullanıcı varsa betik "kişiye göre" doğrulama yapar (model hiç görmediği kişide test edilir).
- Bulgu negatif çıkarsa (biyometri katkı sağlamazsa) bu da geçerli bir sonuçtur; öneri formunun
  risk tablosundaki "negatif sonuçların analizi" maddesine uygundur.
- Pilot çalışma için **aydınlatılmış onam** (öneri Ek-4) ve gerekiyorsa üniversite etik kurul
  onayı gerekir.

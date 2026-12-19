# Isıl Konfor — Yapay Zekâ Destekli Kişisel Isıl Konfor ve Giyim Rehberi

Muğla Sıtkı Koçman Üniversitesi, Teknoloji Fakültesi, Bilişim Sistemleri Mühendisliği Bölümü
Lisans Mühendislik Projesi — Muhammet KOÇ · Danışman: Doç. Dr. Sedat ATMACA

Isıl Konfor; hava durumu verisini, akıllı saatten (Health Connect) gelen biyometrik verileri ve
kullanıcının kendi konfor geri bildirimlerini birleştirerek kişiye özel ısıl konfor skoru ve giyim
önerisi üreten bir Android uygulamasıdır. Model her geri bildirimle telefonda güncellenir ve
kararlarının gerekçesini kullanıcıya açıklar.

## Özellikler

- **Hibrit konfor modeli:** Hissedilen sıcaklık + nabız düzeltmesi + uyku/HRV termoregülasyon
  kayması + kişisel ısıl eşik → PMV, PPD (ISO 7730) ve 0–100 konfor skoru
- **Çevrimiçi öğrenme:** 5 girdili Ridge (L2) regresyonu, her dış mekân geri bildiriminde
  stokastik gradyan inişiyle cihaz üzerinde güncellenir (PMV düzeltmesi ±0,8 ile sınırlı)
- **İç/dış mekân ayrımı:** Kişisel eşik ve model yalnızca dış mekân oylarıyla öğrenir
- **Giyim önerisi ve clo simülatörü:** Parça bazlı clo toplamı, kombin değişikliğinin PMV/PPD etkisi
- **12 saatlik ΔT analizi:** Gün içi soğuma/ısınma ve yağış için proaktif katmanlama uyarısı
- **Açıklanabilir yapay zekâ (XAI):** Özellik önem düzeyleri ve “Neden bu öneri?” açıklaması
- **Model değerlendirme:** Statik ASHRAE 55 ile hibrit modelin sıralı tahmin (prequential)
  karşılaştırması — MAE, RMSE, ±0,5 PMV isabet oranı, öğrenme eğrisi
- **Bildirimler:** 08:00 günlük özet, 14:00/20:00 geri bildirim hatırlatması; aşırı sıcak/soğuk,
  UV, hava kalitesi, yağış ve yüksek nabız uyarıları
- **KVKK:** Aydınlatma metni, açık rıza, sıralı izin akışı, veri görüntüleme, CSV dışa aktarma,
  rızayı geri çekme ve hesabı (geri bildirimlerle birlikte) silme

## Teknolojiler

Flutter / Dart · Riverpod · Firebase Authentication (e-posta, telefon, Google) · Cloud Firestore ·
Open-Meteo (hava, 12 saatlik tahmin, hava kalitesi) · Android Health Connect (`health`) ·
`pedometer` · `flutter_local_notifications` · `fl_chart` · `shared_preferences`

## Klasör yapısı

| Klasör | İçerik |
|---|---|
| `lib/models` | Veri modelleri (hava, biyometri, geri bildirim, kullanıcı, geçmiş) |
| `lib/providers` | Riverpod sağlayıcıları |
| `lib/services` | Konfor servisi, Ridge-SGD modeli, model analizi, hava servisi, bildirim/uyarı motoru, Firestore, rıza |
| `lib/screens` | Uygulama ekranları |
| `lib/widgets`, `lib/utils` | Ortak bileşenler, tema, yardımcılar |
| `tools/comfort_model` | Firestore'dan anonim dışa aktarma ve çevrimdışı model analizi (Python) |
| `firestore.rules` | Cloud Firestore güvenlik kuralları |

## Kurulum

```bash
git clone https://github.com/kocmuhammet/isil_konfor.git
cd isil_konfor
flutter pub get
flutter run
```

Gereksinimler: Flutter (Dart SDK ^3.11), Android 8.0+ (minSdk 26), Health Connect yüklü cihaz.
Akıllı saat verileri için saatin uygulaması (ör. Mi Fitness) Health Connect'e veri yazacak şekilde ayarlanmalıdır.

## Pilot verisinin dışa aktarılması

```bash
pip install firebase-admin
python tools/comfort_model/export_firestore_v2.py --key hizmet_hesabi.json --salt BIR_KELIME
```

Kullanıcı kimlikleri tuzlu SHA-256 ile anonimleştirilir; e-posta, telefon ve serbest metin notları
dışa aktarılmaz. Hizmet hesabı anahtarını (`*.json`) depoya **eklemeyin**.

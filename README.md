# Irrigation Monitoring: Sensor Data Checks with SQL and an On-Device Model in C

Monitoring a sensor-based irrigation system with SQL and Python: daily checks for device faults, frozen sensors, leaks and clogged lines, plus a small decision tree that predicts drying soil and runs as plain C code.

*Türkçe açıklama aşağıda.*

## Contents

| File | What it does |
|---|---|
| [`01_baglanti.ipynb`](01_baglanti.ipynb) | Connects to PostgreSQL, runs six SQL checks for a given day and turns the findings into a plain-language report |
| [`02_edge_model.ipynb`](02_edge_model.ipynb) | Trains a small decision tree to predict "will soil moisture fall below the irrigation threshold in the next 6 hours?", converts it to C with m2cgen and checks that C and Python give the same answers |
| [`sql/`](sql) | Database setup script and the commented check queries |
| [`data/`](data) | The same season data as an Excel file |
| `model.c`, `test_model.c` | The generated C model and the test program |

## Data

Synthetic data I generated for this project: one irrigation season (1 June – 31 August 2026), 4 fields (grape, olive, tomato, maize), 8 soil moisture sensors, hourly moisture, soil temperature and battery voltage, hourly flow, valve events, irrigation recommendations and daily weather with ET₀. Moisture follows a daily FAO-56 root-zone water balance. Faults were placed on purpose: a frozen sensor, impossible readings, a draining battery, a silent device, a night-time leak and a clogged line.

## Part 1: Daily system check

Six SQL checks (missing data, low battery, frozen sensor, invalid reading, flow while the valve is closed, low flow while the valve is open) run for a chosen day. A Python function collects the results and writes a short report with an action for each finding. All planted faults are found on the expected days. The draining battery first drops below 3.5 V about 25 days before the device goes silent.

## Part 2: A model that fits on the device

- **Label:** whether the lowest moisture in the next 6 hours falls below the field's threshold (from FAO-56 readily available water).
- **Split by time:** trained on June–July, tested on August.
- **Result (August, 5,551 hours):** recall 0.98 for drying events (607 cases), precision 0.54. Missing a drying field costs more than an extra alert, so high recall was the goal.
- **Model:** decision tree with depth 3 (8 leaves). It mostly learned "less than about 1 point above the threshold means drying within 6 hours".
- **C version:** m2cgen turns the tree into a plain C function with no libraries. On the test rows the compiled C program gave the same answers as Python.
- **Note:** one branch uses the hour of day because the synthetic water balance is daily and moisture drops at midnight. Real soil dries gradually; the model learns whatever pattern is in the data.

## How to run

1. Create a PostgreSQL database called `tarla` and run `sql/tarla_kurulum.sql` in it (for example in pgAdmin).
2. `pip install -r requirements.txt`
3. Open the notebooks. The password is asked with `getpass` and is not stored in the code.

---

# Sulama İzleme: SQL ile Sensör Verisi Kontrolleri ve C'de Çalışan Bir Model

Sensör tabanlı bir sulama sistemini SQL ve Python ile izleme: arızalı cihaz, donmuş sensör, kaçak ve tıkanma için günlük kontroller; ayrıca toprağın kuruyacağını tahmin eden ve düz C kodu olarak çalışan küçük bir karar ağacı.

## İçerik

| Dosya | Ne yapıyor |
|---|---|
| [`01_baglanti.ipynb`](01_baglanti.ipynb) | PostgreSQL'e bağlanıyor, seçilen gün için altı SQL kontrolünü çalıştırıyor ve bulguları sade bir rapora çeviriyor |
| [`02_edge_model.ipynb`](02_edge_model.ipynb) | "Önümüzdeki 6 saatte nem sulama eşiğinin altına düşecek mi?" sorusu için küçük bir karar ağacı eğitiyor, m2cgen ile C'ye çeviriyor ve C ile Python'ın aynı cevabı verdiğini kontrol ediyor |
| [`sql/`](sql) | Veritabanı kurulum dosyası ve açıklamalı kontrol sorguları |
| [`data/`](data) | Aynı sezon verisi, Excel olarak |
| `model.c`, `test_model.c` | Üretilen C modeli ve test programı |

## Veri

Bu proje için kendi ürettiğim sentetik veri: bir sulama sezonu (1 Haziran – 31 Ağustos 2026), 4 tarla (üzüm, zeytin, domates, mısır), 8 toprak nemi sensörü, saatlik nem, toprak sıcaklığı ve pil voltajı, saatlik debi, vana olayları, sulama önerileri ve ET₀ içeren günlük hava verisi. Nem, FAO-56'ya göre günlük kök bölgesi su dengesinden geliyor. İçine bilerek arızalar yerleştirildi: donmuş sensör, imkânsız değerler, biten pil, susan cihaz, gece kaçağı ve tıkalı hat.

## Bölüm 1: Günlük sistem kontrolü

Altı SQL kontrolü (eksik veri, düşük pil, donmuş sensör, hatalı ölçüm, vana kapalıyken akış, vana açıkken düşük debi) seçilen gün için çalışıyor. Python fonksiyonu sonuçları toplayıp her bulgu için yapılacak işi içeren kısa bir rapor yazıyor. Yerleştirilen bütün arızalar beklenen günlerde bulunuyor. Biten pil, cihaz susmadan yaklaşık 25 gün önce 3,5 V'un altına iniyor.

## Bölüm 2: Cihaza sığan bir model

- **Etiket:** Sonraki 6 saatin en düşük neminin tarlanın eşiğinin (FAO-56 kolay alınabilir su) altına düşüp düşmediği.
- **Zamana göre bölme:** Haziran–Temmuz ile eğitim, Ağustos ile test.
- **Sonuç (Ağustos, 5.551 saat):** Kuruma durumlarında (607 durum) recall 0,98, precision 0,54. Kuruyan tarlayı kaçırmak fazladan bir uyarıdan daha pahalı olduğu için hedef yüksek recall'du.
- **Model:** Derinliği 3 olan karar ağacı (8 yaprak). Kabaca "eşiğe 1 puandan az kaldıysa 6 saat içinde kurur" kuralını öğrendi.
- **C sürümü:** m2cgen ağacı kütüphane gerektirmeyen düz bir C fonksiyonuna çeviriyor. Test satırlarında derlenen C programı Python ile aynı cevapları verdi.
- **Not:** Bir dal günün saatini kullanıyor, çünkü sentetik su dengesi günlük ve nem gece yarısında düşüyor. Gerçek toprak yavaş yavaş kurur; model verideki kalıbı ne ise onu öğrenir.

## Nasıl çalıştırılır

1. PostgreSQL'de `tarla` adlı bir veritabanı oluşturun ve içinde `sql/tarla_kurulum.sql` dosyasını çalıştırın (örneğin pgAdmin ile).
2. `pip install -r requirements.txt`
3. Notebook'ları açın. Şifre `getpass` ile soruluyor, koda yazılmıyor.

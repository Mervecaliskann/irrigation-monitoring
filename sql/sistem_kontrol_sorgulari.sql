-- =====================================================================
-- Sezon Sağlık Raporu: 8 SQL sorgusu
-- Veri: ornek_tarla_sezonu_2026 (tarla_kurulum.sql ile yüklenir)
-- 4 tarla, 8 toprak nemi sensörü, 1 Haziran - 31 Ağustos 2026, saatlik
-- Her sorgunun üstünde: soru, amaç, sonuç ve yorum.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1) Hangi tarla kaç kez sulandı, ne kadar su aldı?
-- Amaç: Sezonun genel tablosu. 1 mm = dekara 1 ton.
-- Sonuç: Batı Tarla (mısır) 14 sulama / 704 mm / 2.814 ton
--        Doğu Bahçe (domates) 13 / 654 mm / 1.963 ton
--        Güney Zeytinlik (zeytin) 5 / 394 mm / 2.365 ton
--        Kuzey Bağ (üzüm) 7 / 391 mm / 1.954 ton
-- Yorum: Mısır ve domates (Kc yüksek) en çok su isteyenler. Zeytin seyrek
--        ama bol sulanmış; alanı büyük olduğu için toplam tonu yüksek.
--        Dekar başına (mm) ve toplam (ton) farklı hikâye anlatıyor.
-- ---------------------------------------------------------------------
SELECT t.ad, t.urun,
       COUNT(*) AS sulama_sayisi,
       ROUND(SUM(v.uygulanan_mm), 0) AS toplam_mm,
       ROUND(SUM(v.uygulanan_mm * t.alan_dekar), 0) AS toplam_ton
FROM vana_olaylari v
JOIN tarlalar t ON t.tarla_id = v.tarla_id
GROUP BY t.ad, t.urun
ORDER BY toplam_mm DESC;


-- ---------------------------------------------------------------------
-- 2) Çiftçi hangi sulama önerilerini reddetti, neden?
-- Amaç: İnsan onayının sisteme ne kattığını görmek.
-- Sonuç: 42 önerinin 3'ü reddedildi:
--        10 Temmuz Kuzey Bağ (ilaçlama), 22 Temmuz Güney Zeytinlik
--        (pompa arızası), 1 Ağustos Batı Tarla (kanal bakımı).
-- Yorum: Retlerin hiçbiri önerinin yanlış olmasından değil; hepsi sistemin
--        bilmediği saha durumları. Son kararın insanda olmasının sebebi bu.
-- ---------------------------------------------------------------------
SELECT o.tarih, t.ad, o.onerilen_mm, o.ciftci_notu
FROM oneriler o
JOIN tarlalar t ON t.tarla_id = o.tarla_id
WHERE o.karar = 'ret'
ORDER BY o.tarih;


-- ---------------------------------------------------------------------
-- 3) Cihazlar düzenli veri gönderdi mi?
-- Amaç: Her cihazın 92 gün x 24 saat = 2.208 ölçüm göndermesi gerekiyor.
-- Sonuç: 106 (Doğu Bahçe): 281 eksik, son mesaj 20 Ağustos 06:00 -> sustu.
--        108 (Batı Tarla): 72 eksik (3 gün), sezon sonuna kadar geri geldi.
--        Diğer 6 cihaz eksiksiz.
-- Yorum: İki farklı arıza tipi: kalıcı susma ve geçici kesinti.
--        Bu sorgu nedenini söylemez (bkz. 4).
-- ---------------------------------------------------------------------
SELECT c.cihaz_id, t.ad,
       COUNT(*) AS olcum,
       2208 - COUNT(*) AS eksik,
       MAX(o.zaman) AS son_mesaj
FROM olcumler o
JOIN cihazlar c ON c.cihaz_id = o.cihaz_id
JOIN tarlalar t ON t.tarla_id = c.tarla_id
GROUP BY c.cihaz_id, t.ad
ORDER BY eksik DESC;


-- ---------------------------------------------------------------------
-- 4) 106 neden sustu?
-- Amaç: Susmadan önceki günlerde batarya voltajına bakmak.
-- Sonuç: Günlük ortalama voltaj 13 Ağustos'ta 3,35 -> 20 Ağustos'ta 3,30.
--        3,30'a inince cihaz susuyor. Sezon başında 3,95'ti.
-- Yorum: Batarya bitmiş. Düşüş haftalar önce görülebilirdi; erken uyarı
--        ("106'nın paneline/bataryasına bakın") arızayı önleyebilirdi.
-- ---------------------------------------------------------------------
SELECT zaman::date AS gun, ROUND(AVG(voltaj), 2) AS ort_voltaj
FROM olcumler
WHERE cihaz_id = 106 AND zaman >= '2026-08-13'
GROUP BY gun
ORDER BY gun;


-- ---------------------------------------------------------------------
-- 5) Donmuş (hep aynı değeri gönderen) sensör var mı?
-- Amaç: Bir gün boyunca hiç değişmeyen nem değerlerini bulmak.
-- Sonuç: 103 (Güney Zeytinlik), 10-15 Temmuz: 6 gün boyunca hep 24,3.
--        Her gün 24 ölçüm var; cihaz çalışıyor ama değer donmuş.
-- Yorum: Ölçüm sayısına bakarak bulunamaz; 3. sorgu 103'ü sağlam gösteriyordu.
-- ---------------------------------------------------------------------
SELECT cihaz_id, zaman::date AS gun, MIN(nem_yuzde) AS deger, COUNT(*) AS olcum
FROM olcumler
GROUP BY cihaz_id, gun
HAVING MIN(nem_yuzde) = MAX(nem_yuzde)
ORDER BY cihaz_id, gun;


-- ---------------------------------------------------------------------
-- 6) Fiziksel olarak imkânsız (hatalı) ölçüm var mı?
-- Amaç: Nem bir yüzde; 0-100 dışındaki değerler hata.
-- Sonuç: 102'de iki kez 187 (17 Haziran 03:00, 29 Temmuz 14:00).
-- Yorum: Ortalama ve model girdisi hesaplanırken bu değerler dışarıda bırakılmalı.
-- ---------------------------------------------------------------------
SELECT cihaz_id, zaman, nem_yuzde
FROM olcumler
WHERE nem_yuzde NOT BETWEEN 0 AND 100;


-- ---------------------------------------------------------------------
-- 7) Kaçak var mı?
-- Amaç: Vana kapalıyken (açık bir vana olayı yokken) akış olan saatler.
--       NOT EXISTS: iç sorgu satır bulamazsa koşul doğru.
-- Sonuç: Kuzey Bağ, 22 Temmuz 01:00-04:00: vanalar kapalıyken 28-39 L/dk.
-- Yorum: Olası boru kaçağı. Gece ve kısa süreli olduğu için gözle fark
--        edilmesi zor; sayaç + vana verisi birlikte bakınca ortaya çıkıyor.
-- ---------------------------------------------------------------------
SELECT d.tarla_id, d.zaman, d.litre_dk
FROM debi d
WHERE d.litre_dk > 0
  AND NOT EXISTS (
    SELECT 1 FROM vana_olaylari v
    WHERE v.tarla_id = d.tarla_id
      AND d.zaman >= v.baslangic AND d.zaman < v.bitis)
ORDER BY d.zaman;


-- ---------------------------------------------------------------------
-- 8) Bir sulama hattında su az mı geçiyor?
-- Amaç: Sulama sırasındaki ortalama debiyi (EXISTS: sadece vana açıkken)
--       aylara göre beklenen değerle karşılaştırmak.
-- Sonuç: Doğu Bahçe: Haziran ve Temmuz ~450 L/dk (beklenen 450),
--        Ağustos 278 L/dk (yaklaşık %38 düşüş). Diğer tarlalar normal.
-- Yorum: Damlatıcı tıkanması ya da filtre dolması olası. Bitki, sistemin
--        "verdim" dediği sudan daha azını alıyor.
-- ---------------------------------------------------------------------
SELECT t.ad, EXTRACT(MONTH FROM d.zaman) AS ay,
       ROUND(AVG(d.litre_dk), 0) AS ort_debi,
       t.vana_debi_ldk AS beklenen
FROM debi d
JOIN tarlalar t ON t.tarla_id = d.tarla_id
WHERE EXISTS (
    SELECT 1 FROM vana_olaylari v
    WHERE v.tarla_id = d.tarla_id
      AND d.zaman >= v.baslangic AND d.zaman < v.bitis)
GROUP BY t.ad, ay, t.vana_debi_ldk
ORDER BY t.ad, ay;

# Çalışma analizi · AN3 "Grafik ve eğilim" — Tasarım

**Tarih:** 2026-12-02 · **Durum:** Onaylandı (kullanıcı: "AN3 tuvale ve koda uygula")
**Tuval:** ana tuval `StudentAnalysis.dc.html` (https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG, Öğrenci sayfası) ·
öneriler: https://claude.ai/artifact/F2ESh7b59ns2QMrzhc59q5#page-analiz (AN1/AN2/AN3, AN3 seçildi)
**Kapsam:** yalnız mobil (`StudentAnalysisPage`, `/student/reports`). Backend değişmez.

## 1. Amaç

Bugünkü ekran (8 hafta degrade çubuk + "ders bazlı net" + PDF kartı) yerine tek bir etkileşimli grafik,
derslerde önceki aya göre net oranı değişimi ve tek satırlık PDF satırı.

## 2. Ekran (yukarıdan aşağı)

1. **1D başlık** (`RoleScaffold`), uygulama içi geri yok, alt menü yok (alt ekran).
2. **Grafik kartı**
   - Ölçü segmenti: **Süre / Çalışma / Test**. Paylaşılmayan türün ölçüsü hiç çıkmaz
     (çalışma kapalı → yalnız Test + not satırı; deneme kapalı → Süre, Çalışma).
   - Seçili sütunun etiketi, değeri (28/800) ve hapı; sağda dönem düğmesi **8 hafta / 6 ay**.
   - Sütunlar: 8 ISO haftası (Pazartesi başlangıçlı, son sütun bu hafta) ya da 6 ay (son sütun bu ay).
     Sunucunun döndürmediği hafta/ay **0** ile doldurulur. Ay = o ay *başlayan* haftaların toplamı.
   - Sütuna dokununca seçilir (varsayılan: son sütun). Hap: son sütunda "Hafta sürüyor / Ay sürüyor";
     diğerlerinde tamamlanan sütunların ortalamasına göre "Ortalamanın X üstünde/altında" (yeşil/amber),
     |fark| < 0,05 ise "Ortalama kadar".
   - Ortalama çizgisi (1 px `textBody`) + açıklama: "Ortalama: haftada X (tamamlanan 7 hafta)" /
     "Ortalama: ayda X (tamamlanan 5 ay)". Ortalama son (süren) sütunu içermez.
   - Renkler: seçili `primary`, diğer `accentTeal`, değeri 0 olan 2 px gri.
3. **Derslerde net oranı · {bu ay}** kartı (deneme paylaşılıyorsa)
   - Alt yazı: "Testlerdeki net / soru oranının ay ortalaması".
   - Pencere: bu ay + önceki iki ay. Pencerede en az bir ayı olan her ders bir satır.
   - Satır: ad; alt satır — iki ay da varsa "Ekim %47 → Kasım %61", yalnız bu ay varsa
     "Kasım ayında ilk sonuç · 1 test", bu ay yoksa "Kasım ayında test yok · son sonuç Eylül %44";
     iki ay da varsa fark hapı "+14 puan" / "−3 puan" / "Aynı" (yeşil / kırmızı / gri); sağda bu ayın
     yüzdesi ya da "—"; ok simgesi.
   - Oran = `averageNet × 100` yuvarlanır. **Fark iki ayın oranından** hesaplanır; yanıttaki `delta`
     (hâkimiyet puanı farkı) **kullanılmaz**.
   - Sıra: bu ayı olanlar önce, sonra bu ayın test sayısı çok olan, sonra ad.
   - Satıra dokununca açılır (aynı anda bir satır; varsayılan ilk satır açık): üç ay için mini sütun
     (değer, ay kısa adı, "N test" ya da "sonuç yok"; bu ay `primary`, önceki aylar `accentBlue`) ve
     **"{Ders} konularına bak"** bağlantısı → Konu gelişimi (Gelişimim'den gelindiyse geri döner,
     değilse `/student/progress?studentId=` açılır).
4. **PDF satırı** (tek satır kart): simge + "PDF gelişim raporu" + alt yazı + sağda düğme.
   - Açık: "Son bir ayın özeti" + **Oluştur** (üretilirken "Hazırlanıyor…", pasif).
   - Ücretsiz (üyelik yüklendi ve Premium değil, ya da sunucu `402` döndü): "Plus üyelikte" + **Plus'a geç**
     → `/membership/paywall`.
   - Kapalı: hiç veri yoksa "Rapora girecek veri yok"; iki tür de paylaşılmıyorsa
     "Paylaşılan veri olmadığı için oluşturulamaz" + pasif **Oluştur**.
   - Başarı: SnackBar "Rapor indirildi: {dosya}". Hata: kırmızı SnackBar. `403` artık "Plus'a geç"
     göstermez; hata olarak görünür (cubit değişikliği).

## 3. Durumlar

- **Boş (hiç hafta ve performans yok):** grafik yerine boş kart; öğrencide "Çalışmaya başla"
  (`/study/timer`), ders kartında "Test sonucu gir" (`/study/test`). Öğretmen/velide yalnız metin.
- **Paylaşılmıyor (öğretmen/veli):** deneme kapalı → ders kartı yerine `NotSharedCard`; iki tür kapalı →
  grafik yerine tek "çalışma ve deneme verisini paylaşmıyor" kartı, PDF kapalı.
- **Yükleniyor / hata:** mevcut `LoadingStateView` / `ErrorStateView` (Tekrar dene). Aşağı çekince yenilenir.

## 4. Veri

- Aynı iki çağrı: `study-analysis` (haftalık dakika/seans/test) + `performance` (aylık ders oranı).
- Sayfa artık `from = bu ayın 5 ay öncesinin 1'i` gönderir (6 ay + 8 hafta + 3 ay ders penceresi için
  yeterli; tüm geçmiş çekilmez). `to` gönderilmez.
- "Şimdi" sayfaya `clock` ile verilir (test edilebilirlik).

## 5. Bilerek yapılmayanlar

- Ücretsiz üyelikte grafik geçmişi kırpılmaz (Raporlama uçlarında 30 gün kuralı yok); açık soru olarak
  kullanıcıya bildirildi.
- `report_charts.dart` silinmez: `WeeklyStudyBarChart` / `SubjectNetChart` veli çocuk detayında,
  `ReportCard` öğretmen raporlarında kullanılıyor.

*Güncelleme: 2026-12-02*

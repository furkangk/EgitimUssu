# Veli · Çocuk detayı ÇD1 (Gelişim): tasarım

Tarih: 2026-12-03 · Kapsam: yalnız mobil (`/parent/child-detail`, `ParentChildDetailPage`).
Kaynak: öneri tuvali `#page-velicocukdetay` (ÇD1 SEÇİLDİ) ve ana tuval `ParentChildDetail.dc.html`.
Kullanıcı isteği: "ÇD1 ana tuvale ve koda uygula".

## Amaç
Ana sayfadaki çocuk kartı (VA2) kısa özeti zaten gösteriyor. Çocuk detayı bu yüzden yalnız
**gelişime** odaklanır: çalışma eğilimi, derslere göre başarı ve son denemeler. Dersler, ödevler
ve ödemeler kendi sekmelerine birer satırla gider.

- **Hedef olmayanlar:** yeni sunucu ucu; öğretmen notları ve son ders (VA2'de var); bu sayfada
  ödeme beyanı.
- **Kaçınılacak:** uydurma ya da yanlış ölçü göstermek. Örnekler: Pzt–Paz çubuğu, yalnız sayaç
  olan "Planlanan ders", hâkimiyet farkını net farkı gibi sunmak.

## Yaklaşımlar
Üç düzen önerildi (ÇD1 Gelişim / ÇD2 Profil / ÇD3 Ders ders). Kullanıcı **ÇD1**'i seçti.
Kodda iki yol düşünüldü:

- **A (seçilen):** Saf mantık AN3'ün `analysis_logic.dart` dosyasından yeniden kullanılır
  (`weeklyBuckets`, `subjectTrends`, `analysisFrom`). Sayfaya özgü küçük işlevler
  `child_detail/child_detail_logic.dart` dosyasına, görünüm `child_detail_view.dart` dosyasına
  yazılır. Böylece öğrenci ve veli aynı hafta ve aynı yüzde tanımını görür.
- **B:** Hafta doldurma ve yüzdeler sayfaya ayrıca yazılır. Elendi: iki ekranda aynı ölçünün
  iki tanımı olurdu.

## Ekran (yukarıdan aşağı)

**1. Kimlik satırı**
- 48 px `ChildAvatar`, çocuğun adı ve altında "Detaylı gelişim".
- Sağda 44 px "Mesaj" hapı. Bu, `TeacherConversationPicker(compact: true)`; erişilebilirlik
  etiketi "Öğretmene mesaj".
- Düğme her zaman görünür: öğretmen listesi önceden çekilmez. Öğretmen yoksa açılan pencere bunu
  söyler (mevcut davranış).

**2. Çalışma kartı**
- Paylaşım kapalıysa (`study.isShared == false`) kartta yalnız göz-kapalı satırı olur:
  "{ad} çalışma süresini seninle paylaşmıyor."
- Açıksa üstte, seri > 0 olduğunda turuncu "N gün seri" hapı.
- Büyük süre `study.weeklyStudyMinutes` ve yanında "son 7 gün".
- Kıyas satırı:
  - Biçimi: "Önceki haftaların ortalamasından X fazla/az". Fark 5 dakikadan azsa
    "…ortalamasıyla aynı".
  - Ortalama yalnız **biten** haftalardan ve **ilk çalışmalı haftadan** itibaren hesaplanır.
  - Biten çalışmalı hafta yoksa satır görünmez.
- "Hafta hafta · çubuğa dokun": `weeklyBuckets(weeks, now)` ile son 8 hafta.
  - Boş hafta 0 değer alır. Seçili çubuk lacivert, içinde bulunulan hafta açık + kesikli kenar,
    diğerleri teal.
  - Dokunulan haftanın satırı: "{d MMM} haftası · süre · N oturum · N deneme". İçinde bulunulan
    hafta için "Bu hafta (sürüyor)" yazar.
  - "· N deneme" yalnız deneme paylaşımı açıksa yazılır.
- "Son 7 gün derslere göre": `subjectSlices` ile en çok 4 dilim ve gösterge. Dakika yoksa bölüm
  görünmez.
- Veri yoksa iki satır: "Son 7 günde çalışma yok" ve "Henüz çalışma kaydı yok. {ad} çalıştıkça
  haftalar burada görünür."
  - Bu durum ancak rapor yüklendiğinde kararlaştırılır: son 7 gün 0, 8 haftanın hepsi de 0
    olmalıdır.
  - Panonun `hasData` alanı yalnız son 7 günü kapsar. Üç hafta önce çalışmış çocuk "kayıt yok"
    görmemelidir.
- Rapor yüklenirken (ya da `initial` durumdayken) "son 7 gün" sayısı görünür, hafta alanında küçük
  bir yükleniyor göstergesi döner.
- Rapor hata verirse hafta alanında "Haftalık veriler yüklenemedi." ve "Tekrar dene" görünür;
  kıyas satırı da gizlenir.

**3. Derslere göre başarı**
- Yalnız rapor yüklendiyse ve `subjectTrends` boş değilse görünür. Sağ başlık "önceki aya göre".
- Her ders için en son ayın yüzdesi = `averageNet × 100` (net oranı). Renkler: ≥75 yeşil,
  ≥50 mavi, ≥25 turuncu, altı kırmızı. Altında 8 px çubuk.
- Değişim hapı `deltaPoints` ile gösterilir: bu ay ve önceki ay varsa "+5"/"−2". Yanıttaki
  `delta` hâkimiyet farkıdır, kullanılmaz.
- Alt satır "{Ay} · N deneme".
- Sıra: bu ay sonucu olanlar önce, sonra yüzde büyükten küçüğe, sonra ad (ana tuvaldeki gibi).
- `subjectTrends` yalnız son üç takvim ayını görür. Daha önce denemesi olan ders burada görünmez.

**4. Deneme sonuçları**
- `tests.items` tarihe göre yeniden eskiye, en çok 5 satır, sağ başlık "Son N".
- Her satırda başlık, tarih ("d MMM EEEE") ve net bulunur.
- Aynı başlıklı daha eski bir deneme varsa altına "+4,5 net · öncekine göre" yazılır
  (yeşil ya da kırmızı).

**5. Başarı ve denemeler (yer tutucu kart)**
- 3 ve 4 numaralı kartların hiçbiri gösterilmezse onların yerine bu tek kart gelir:
  - deneme paylaşımı kapalıysa "{ad} deneme sonuçlarını seninle paylaşmıyor.";
  - açık ama veri yoksa "Henüz deneme sonucu yok. {ad} deneme girdikçe burada görünür."
- Rapor yüklenirken bu kart gösterilmez.

**6. "Dersler, ödevler ve ödemeler"**
Üç satırlık kart (her satır 64 px). Satırlar `context.push` ile sekmeyi aynı çocuk seçili açar:

| Satır | Hedef | Alt metin |
|---|---|---|
| Dersler | `/parent/lessons?child=` | En yakın `upcomingLessons` için "Sıradaki: Bugün 17:00 · Matematik" (Bugün / Yarın / "Cmt 28 Kas"); yoksa "Planlanmış ders yok". |
| Ödevler | `/parent/assignments?child=` | "N açık · M tamamlandı" (açık varsa turuncu) / "Açık ödev yok · M tamamlandı" / "Ödev yok". Router artık `child` parametresini geçirir. |
| Ödemeler | `/parent/payments?child=` | `parentPaymentOverview` ile: gecikme varsa "N gecikmiş · X kalan" (kırmızı), değilse "X kalan". Kalan yoksa "Hepsi ödendi"; kayıt yoksa "Ödeme kaydı yok". |

## Sayfadan kalkanlar
- `ParentWeeklyBars` (veri hiç dolmuyor).
- `WeeklyStudyBarChart` ve `SubjectNetChart` kullanımı (öğretmen ekranlarında kalır).
- Ders ve ödev sayaç kartları.
- `ParentPaymentSection`: bu sayfada yok, sınıf `parent_widgets.dart`'ta kalır. Ana sayfa
  switch'inde erişilemeyen bir dalda atıf var.
- Eski büyük ad başlığı.

## Durumlar
- Panonun yüklenme, erişim reddi, hata ve boş durumları mevcut sayfadan aynen korunur.
- Raporun yüklenme ve hata durumları yukarıda anlatıldı.

## Test
- **Saf mantık:**
  - ortalama kıyası (ilk veri haftası, eşik, biten hafta yok);
  - deneme farkı (aynı başlık, farklı başlık);
  - ders satırı (bugün, yarın, ders yok);
  - ödev ve ödeme satırı.
- **Widget:**
  - paylaşım durumları (mevcut `child_detail_sharing_test` yeni metinlere uyarlanır);
  - çubuğa dokununca satırın değişmesi;
  - üç bağlantının doğru adrese gitmesi;
  - veri yok durumu.

## Yapımcıya kalanlar (benim kararlarım)
- Kıyas eşiği 5 dk.
- Başarı sırası yüzdeye göre (AN3 test sayısına göre sıralar).
- "Hepsi ödendi" ve "Açık ödev yok" metinleri.
- Hata satırında "Tekrar dene" bağlantısı.
- Rapor `from: analysisFrom(now)` ile çekilir.

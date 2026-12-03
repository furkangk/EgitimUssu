# Veli Ana sayfa VA2 + S1 — Tasarım

**Tarih:** 2026-12-02 · **Durum:** Onaylandı (kullanıcı: "s1" → "anatuvale ve koda uygula")
**Tasarım kaynağı:** ana tuval `ParentHome.dc.html` (4dFcjB7EX2iWbf3JywELCG, sürüm 1796214663-8936); öneri tuvali `VeliAnaCocuk.dc.html` + `VeliAnaSerit.dc.html` (1SHpFiQ8AroFQBoxELGGo5, sayfa `veliana`).

## Sorun
Kullanıcı `/parent` ana sayfasını beğenmedi. Dört şikâyeti vardı: görünüm sönük, ödeme bloğu ham (para birimi başına üç satır + 20 kartlık liste), önemli bilgi eksik, sıralama yanlış. VA2 seçildi. Sonra VA2'deki iki parçalı çocuk seçicinin 1 ya da 4–6 çocukta bozulduğu görüldü. S1 avatar şeridi seçildi: tek çocukta şerit yok, çocuk çoksa yana kayar.

Koddan bulgular:
- Sunucu dashboard yanıtı `upcomingLessons`, `teacherNotes`, `study.subjectBreakdown` ve ödeme satırı `dueDateUtc` alanlarını zaten gönderiyor; mobil mapper bunları okumuyor.
- Pzt–Paz çubuk grafiği gerçek veride hiç görünmüyor. `weeklyBreakdownMinutes` alanını yalnız mock dolduruyor.
- Çalışma özeti (`IStudyDigestDirectory`) **son 7 günü** topluyor; bu yüzden etiket "Bu hafta" değil "Son 7 gün" olmalı. Ana tuval de buna göre düzeltilir.

## Karar
Sıra yukarıdan aşağıya:
1. **Çocuk şeridi:** ortak `ChildAvatarSelector` (egitimussu-a7 oturumu yazıyor) kullanılır. Yalnız 2 ve üstü onaylı çocukta görünür.
2. **Çocuk kartı:**
   - Üst satır: avatar, ad, altında çalışma satırı ve sağda seri hapı.
   - Çalışma satırı duruma göre: "Son 7 günde {süre} çalıştı" / "Son 7 günde çalışma yok" / "{ad} çalışma süresini paylaşmıyor".
   - Üç hücre:
     - **Sıradaki ders:** saat; altında gün ve ders. Ders yoksa "Yok / Plan yok".
     - **Açık ödev:** açık ödev sayısı; altında "N tamamlandı" ya da "Ödev yok".
     - **Son deneme:** net. Altında, aynı başlıklı önceki bir deneme varsa net farkı, yoksa tarih. Paylaşılmıyorsa "Gizli / Paylaşmıyor"; deneme yoksa "— / Deneme yok".
   - Derslere göre dakika çubuğu: yalnız paylaşım açıkken ve döküm doluyken. 4'ten fazla ders varsa ilk 3 + "Diğer".
   - En altta "Detaylı gelişim" satırı.
3. **Yaklaşan dersler:** yatay kartlar, ilki lacivert. "Tümü" `/parent/lessons`'a gider. Ders yoksa kesikli kutu: "Planlanmış ders yok. Öğretmen ders planladığında burada görünür."
4. **Ödemeler kartı:**
   - Durum hapı: "N gecikmiş · N bekliyor · N bildirildi"; açık ödeme yoksa "Hepsi ödendi".
   - Para birimi başına bir blok: kalan, toplam, ödenen çubuğu ve "X ödendi".
   - En acil açık satır ve **Ödedim** düğmesi. En acil satır: önce en eski geciken, yoksa son günü en yakın bekleyen. Bildirimi onay bekleyen satır seçilmez.
   - En altta "Tüm ödemeler" → `/parent/payments`.
   - Hiç kayıt yoksa "Ödeme kaydı yok."
5. **Öğretmen notu:** `teacherNotes` listesinin en yenisi ve tarihi. Not yoksa kart gizlenir.

Kurallar:
- **Gecikme** sunucu durumundan (`Overdue`) ya da son günün yerel bugünden önce olmasından türetilir. "N gün gecikti" yerel tarihlerle hesaplanır.
- **Ödedim** Ödemeler sekmesiyle ortak `showParentPaymentDetail` penceresini açar (egitimussu-f2, 2026-12-03). Tutar alanı yok, kalan tutar bildirilir; başarıda `reloadDashboard()` çalışır.
- **Tutarlar** `Money.formatTr()` ile yazılır.

## Kapsam dışı
- **Bölüm rotaları** (`ParentHomeSection.assignments/payments`): `_SectionSummary` olduğu gibi kalıyor.
- **Backend değişikliği:** bu iş yapmıyor. Aynı anda ÇK1 oturumu `ParentFeatures.cs`'i düzenliyor. Ödeme satırına bildirim durumunu egitimussu-f2 (Veli Ödemeler) ekliyor.

## Mobil
- **`StudySummary.subjectBreakdown`:** `List<SubjectMinutes>`. JSON'da yoksa boş liste.
- **`ParentPaymentLine.dueDate` + `declarationStatus`:** egitimussu-f2 (Veli Ödemeler) ekliyor. Ana sayfa bunları okur; açık/geciken satır mantığı ana sayfanın kendi yardımcısında durur.
- **`ChildDashboard` alanları** (`upcomingLessons`, `lastLesson`, `teacherNotes`): egitimussu-a7 oturumu ekliyor (VD1 ile ortak).
- **Metinler:** tr/en ARB'de `parentHome_*` önekiyle. Eski anahtarlar silinmez; çocuk detayı ve bölüm özetleri hâlâ kullanıyor.

# Veli Dersler VD1 + ortak çocuk seçici S2 — tasarım

Tarih: 2026-12-02 (karar) · 2026-12-03 (uygulama) · Durum: uygulandı (mobil, main, commit yok)

## Karar
- Öneri tuvali (`1SHpFiQ8AroFQBoxELGGo5`, sayfa `velidersler`): kullanıcı **VD1 "Sıradaki ders önde"** düzenini seçti.
- Çok çocuk sorusu için S1 haplar / S2 yuvarlak şerit / S3 alttan liste önerildi; **S2** seçildi.
- S2, Ödemeler oturumunun seçtiği ÖM5 ile aynı seçicidir; tüm veli ekranlarında ortak kullanılır.

## Kapsam
- Yalnız mobil. Sunucu `ChildDashboardResponse` içinde `UpcomingLessons` (en çok 5), `LastLesson` ve `TeacherNotes` alanlarını zaten dönüyordu; mobil bunları okumuyordu.
- Backend değişmez.

## Ortak çocuk seçici (S2)
- `ChildAvatar`: 48 px harfli yuvarlak avatar. Renk onaylı çocuklar listesindeki sıraya göre 4 renkten biri; ÇK1 kartlarıyla aynı palet.
- `ChildAvatarSelector`:
  - 2'den az çocukta çizilmez.
  - Öğe 62 px, aralık 4.
  - Seçili çocukta 2 px boşluk + 2 px lacivert halka; ilk ad 12.5/16.
  - Şerit çağıranın kenar boşluğuna taşar; 6. çocuk yarım görünür.
  - Seçili çocuk görünür alana kaydırılır.
- Ana tuval karşılığı: `VeliCocukSecici.dc.html`. Prop'lar: `secili`, `sayi`, `on-sec(id)`.

## Dersler sayfası (VD1)
- Ayrı `ParentLessonsPage`, rota `/parent/lessons?child=<studentId>`. `ParentHomeSection.lessons` kaldırıldı.
- **Sıradaki ders kartı:**
  - Geri sayım hapı: dk/saat sonra, Yarın, n gün sonra, Şu an sürüyor.
  - Tarih karosu; renk ders adına göre 4 renkten biri.
  - Ders adı, gün satırı (Bugün/Yarın öneki), saat aralığı ve süre.
- **Sonraki dersler:** kalan yaklaşan dersler.
- **Son ders:** konu, tarih, bugüne kadar biten ders sayısı.
- **Öğretmen notları:** veliye açık notlar.
- **Boş durum:** "Planlanmış ders yok". Son ders ve notlar varsa altında yine görünür.
- "Planlanan ders" sayısı kaldırıldı: `PlannedLessonCount` birikimli bir sayaçtır, yaklaşan ders sayısı değildir.
- Seçili çocuğun sayfalar arası korunması: `ParentCubit.load(preferredStudentId:)`. Bu parametreyi Ödemeler oturumu ekledi.

## Paralel oturumlarla iş bölümü
| Ekran / iş | Oturum |
|---|---|
| Ana sayfa VA2 | e3 |
| Ödevler | 82 |
| Ödemeler | f2 |
| Çocuklarım ÇK1 | 0d |
| Seçici, avatar, ders alanları, Dersler sayfası | bu oturum |

Ana tuvalde ParentHome, ParentPayments ve ParentAssignments'ın seçicisini kendi oturumları değiştirir.

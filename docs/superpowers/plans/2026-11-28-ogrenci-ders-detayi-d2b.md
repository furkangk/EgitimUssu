# Öğrenci Ders Detayı D2b — Uygulama planı

Spec: `docs/superpowers/specs/2026-11-28-ogrenci-ders-detayi-d2b-design.md` · Dal: `feat/ogrenci-ders-detay-d2b`

## Görev 1 — Test formu ön doldurma
- [x] `TestEntryPage`'e `initialSubject` + `initialType` (General/Branch/Subject/Topic) parametresi; rota
  `/study/test?studentId&subject&type`. Kayıt mesajı türe göre ("Test kaydedildi" / "Deneme kaydedildi").
- [x] Widget testi: ders alanı dolu, tür "Konu testi" seçili açılır.

## Görev 2 — Ders detayı D2b gövdesi
- [x] `student_lesson_detail_page.dart`: `_HeaderCard` + `_TeacherCard` + `_QuickAccessGrid` + bölüm başlıklı
  listeler yerine `_SummaryCard` (tarih bloğu, ⋯ talep, ana eylem satırı, kart içi 4'lü kısayol çubuğu),
  talep durum bandı ve `_LessonTabs` (Ödevler / Notlarım / Kaynaklar).
- [x] ⋯ → seçim sayfası → mevcut `LessonChangeRequestSheet`; bekleyen talepte ⋯ pasif (durum bandı görünür).
- [x] Katıl/Haritada aç: yalnız http/https, kullanıcı bilgisi içermeyen URL; açılamazsa SnackBar.
- [x] Mesaj: `openConversationAndGo` (öğretmen rolü).
- [x] Yeni metinler `studentLessonDetail_*` ARB (tr/en).

## Görev 3 — Testler
- [x] `student_lesson_request_test.dart` yeni akışa göre: ⋯ → İptal talebi; Kaynaklar sekmesine dokun.
- [x] Yeni widget testleri: kısayollar ders parametreleriyle doğru rotaya gider; online/yüz yüze/tamamlandı ana
  eylemi; kendi derste Kaynaklar sekmesi ve Mesaj yok.

## Görev 4 — Doküman
- [x] `doc/pages/study_student.md` (ders detayı bölümü) + `doc/pages/00_pages_index.md` satırı, gerekiyorsa
  `doc/architecture/ux_rules.md`. Tarih 2026-11-28.

## Doğrulama
`flutter analyze` temiz · ilgili testler + `flutter test test/features/study` yeşil.
**Sonuç (2026-11-28):** analyze temiz; tüm mobil paket `TZ=Europe/Istanbul flutter test` → 997 test yeşil.
`LessonDetailPermissions` artık kullanılmadığı için (yalnız bu ekran içindi) testiyle birlikte silindi.

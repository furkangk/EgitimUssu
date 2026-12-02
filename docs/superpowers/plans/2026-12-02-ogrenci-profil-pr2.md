# Öğrenci Profil PR2 — uygulama planı

Spec: [`../specs/2026-12-02-ogrenci-profil-pr2-design.md`](../specs/2026-12-02-ogrenci-profil-pr2-design.md) · Dal: `main` (kullanıcı kuralı) · Commit yok (kullanıcı isteyince).

## Görev 1 — Tuvaller
- [x] Ana tuval `StudentProfile.dc.html` = PR2: gerçek çerçevelere bağlantılar (StudentTeacherDetail, StudentParents,
  StudentTeacherAdd, MessagingInbox, Achievements, StudentProfileEdit, Membership, NotificationSettings,
  PrivacySettings, AccountInfo), veli onayı / ekle / çıkış alttan sayfaları; `is_interactive`, h 960; mavi not `n_profil`.
- [x] Öneri tuvalinde PR2 başlığı "(SEÇİLDİ)".

## Görev 2 — Saf mantık (TDD)
- [x] `test/features/study/profile/profile_logic_test.dart`: sınav kısa adı/etiketi, hedef metni durumları, kişi şeridi
  sırası ve kısa ad, yalnız Approved/Pending veliler, okunmamış toplamı, rozet oranı.
- [x] `lib/features/study/presentation/profile/profile_logic.dart`.

## Görev 3 — Ekran (TDD)
- [x] ARB (`profile_*` tr/en), `flutter gen-l10n`.
- [x] Widget testleri: `test/features/study/profile/student_profile_pr2_test.dart` (kart metinleri, bekleyen veli onayı
  → approveLink + bildirim, ekle sayfası, boş durum, çıkış onayı, yan veri hatasında sayfa açılır);
  `student_profile_links_test.dart` ve `no_demo_surfaces_test.dart` yeni etiketlere güncellenir.
- [x] `profile_widgets.dart`, `profile_sheets.dart`; `student_profile_page.dart` yeniden yazılır.
- [x] `localization_test.dart` taranan dosya listesine yeni dosyalar.

## Görev 4 — Doküman + doğrulama
- [x] `doc/pages/study_student.md`, `doc/pages/00_pages_index.md`, `doc/roles/ogrenci.md`, `doc/roles/ogrenci_ux.md`
  (gerekirse), tarih satırları.
- [x] `flutter analyze` temiz, `flutter test` tamamı yeşil; `pubspec.lock` ve üretilmiş eklenti dosyaları dokunulmadan kalır.

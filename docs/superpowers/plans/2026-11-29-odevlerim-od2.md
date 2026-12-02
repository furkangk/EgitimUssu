# Plan — Öğrenci Ödevlerim ÖD2

Spec: [`../specs/2026-11-29-odevlerim-od2-design.md`](../specs/2026-11-29-odevlerim-od2-design.md) · Dal: `feat/ogrenci-odevlerim-od2` (worktree `.claude/worktrees/odevlerim-od2`, main 1e4ac8c'den) · **Commit yok** (kullanıcı topluca karar verir).

Doğrulama komutları (`mobile/`): `flutter analyze` · `flutter test` · `TZ=Europe/Istanbul flutter test test/features/assignments`.

- [x] **T1 — Model:** `AssignmentItem`'a teacherUserId, lessonSessionId, completedOnUtc, submittedOnUtc, isLate, submissionVersions; `AssignmentSubmissionVersion` sınıfı; `fromJson` ayrıştırma. Test: `test/features/assignments/data/assignment_model_test.dart` genişler (sürümler, eksik alanlar).
- [x] **T2 — Saf mantık:** `presentation/student/assignment_logic.dart` — faz (yapılacak/öğretmende/biten), gruplar (Gecikti/Bu hafta/Sonra/Tarihsiz/Öğretmende + biten), göreli metin, karo tonu, durum bandı türü, teslim geçmişi olayları, izinli işlemler. Sabit `now` ile birim testleri (`test/features/assignments/presentation/assignment_logic_test.dart`).
- [x] **T3 — Liste sayfası:** `student_assignments_page.dart` yeniden; `presentation/student/assignment_widgets.dart` (tarih karosu, hap, satır, grup); öğretmen adı/branş çözümleyici; boş/yükleme/hata; widget testi (gruplar, Biten katlanır, satır → rota).
- [x] **T4 — Detay sayfası:** `student_assignment_detail_page.dart` + rota `/student/assignments/:assignmentId` + `RouteAccess`; özet kartı, Ödev kartı, teslim geçmişi, alt çubuk (dosya paneli, Bitirdim onayı, Mesaj, indir). Widget testleri (Pending/Returned/InProgress/Approved işlemleri, onay, dosya paneli 10 MB).
- [x] **T5 — Bağlantılar + doküman:** Ç7 zaman çizelgesi ödev satırı → detay; ARB tr/en (`myAssignments_*`); `doc/pages/assignments.md`, `doc/pages/00_pages_index.md`, `doc/modules/m06_assignments.md` (mobil durum), `doc/roles/ogrenci.md`, `doc/architecture/ux_rules.md` (gerekirse); `flutter gen-l10n`, analyze, tüm testler.

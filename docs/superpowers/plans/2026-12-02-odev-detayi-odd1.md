# Öğrenci ödev detayı ÖDD1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Öğrenci ödev detayını (ÖD2) ÖDD1 "Durum yolu" tasarımına çevirmek: ödev kartı + 3 adımlı durum kartı (işlemler içinde) + katlı "Teslimlerin".

**Architecture:** Saf mantık `assignment_logic.dart`'ta (adım yolu, öğretmen notu, sürüm notu; `timelineEvents` silinir). Görsel parçalar yeni `assignment_detail_widgets.dart`'a; sayfa durumu ve yerleşim `student_assignment_detail_page.dart`'ta kalır. Backend değişmez.

**Tech Stack:** Flutter, flutter_test, ARB (gen-l10n, `generate: true`).

**Spec:** `docs/superpowers/specs/2026-12-02-odev-detayi-odd1-design.md`

## Global Constraints

- `main` dalında çalışılır; yeni dal/worktree yok. **Commit yok** (kullanıcı isteyince). `pubspec.lock` ve üretilmiş eklenti dosyalarına dokunulmaz.
- Tüm metinler `app_tr.arb` + `app_en.arb`'de; renkler yalnız `AppColors`; dokunma hedefleri ≥ 44px.
- Bugün sabiti testlerde `DateTime(2026, 11, 26, 15, 40)` (Perşembe).
- Alt sabit çubuk yok; işlemler durum kartında. `assignment-message-wide` anahtarı kalkar.

## Review Focus

- İptal edilen ödev: adım yolu yok, işlem yok, mesaj düğmesi var — Task 2 testi.
- Sürümü olmayan eski kayıt (`submittedOnUtc` var): "Teslimlerin 1" görünür, dosya adı yerine "1. teslim" — Task 2 testi.
- Öğretmen adı/branşı çözülemedi: "Öğretmenin", hap yok, avatar kişi ikonu — Task 2 testi.
- Düzeltmede not yalnız sürümde (`teacherFeedback` null) — Task 1 testi.
- 320×568 @1.5: adım etiketleri ve işlem satırı taşmaz — Task 2 dar ekran testleri.

---

### Task 1: Mantık — adım yolu, öğretmen notu, sürüm notu

**Files:**
- Modify: `mobile/lib/features/assignments/presentation/student/assignment_logic.dart`
- Test: `mobile/test/features/assignments/presentation/assignment_logic_test.dart`

**Interfaces:**
- Produces:
  - `enum AssignmentStepState { done, current, upcoming }`
  - `enum AssignmentStepTone { primary, urgent, revision, reviewing, approved }`
  - `class AssignmentStepTrack { final List<AssignmentStepState> states; final AssignmentStepTone tone; final bool firstIsRevision; }` (states uzunluğu 3)
  - `AssignmentStepTrack? assignmentSteps(AssignmentItem item, DateTime now)` — Cancelled → `null`
  - `enum TeacherNoteKind { revision, approved }`, `class TeacherNote { final TeacherNoteKind kind; final String text; }`
  - `TeacherNote? teacherNote(AssignmentItem item)`
  - `String? versionFeedback(List<AssignmentSubmissionVersion> versions, int index)` — yalnız son olmayan sürümün kırpılmış geri bildirimi
  - `AssignmentActions`: `wideMessage` **kalkar**, `resendAddsFile` (yalnız `Completed`) eklenir
  - Silinir: `TimelineKind`, `TimelineEvent`, `timelineEvents`

- [ ] **Step 1: Testleri yaz** — `group('timelineEvents')` silinir; `assignmentActions` testinde `wideMessage` satırı yerine Approved/Cancelled'da `canUpload || canComplete || canResend` yanlış kalır ve `assignmentActions(item('a', status: 'Completed')).resendAddsFile` doğru, InProgress'te yanlış. Yeni gruplar:
  - `assignmentSteps`: `item('a', due: dueOn(2, month: 12))` → states `[current, upcoming, upcoming]`, tone `primary`; `dueOn(27)` ve `dueOn(25)` → `urgent`; `ReturnedForRevision` → tone `revision`, `firstIsRevision` doğru; `InProgress`/`Completed` → `[done, current, upcoming]`, `reviewing`; `Approved` → üçü `done`, `approved`; `Cancelled` → `null`.
  - `teacherNote`: düzeltme + `feedback: ' Ekle. '` → `(revision, 'Ekle.')`; düzeltme, item notu yok, son sürüm `feedback: 'Sürüm notu'` → `(revision, 'Sürüm notu')`; Approved + `feedback: 'Çok iyi.'` → `(approved, 'Çok iyi.')`; Approved notsuz → `null`; Pending + feedback → `null`.
  - `versionFeedback`: iki sürüm (1. `feedback: 'Düzelt'`, 2. `feedback: 'x'`) → index 0 `'Düzelt'`, index 1 `null`; boşluk-only → `null`.
- [ ] **Step 2: Çalıştır, başarısız olsun** — `cd mobile && flutter test test/features/assignments/presentation/assignment_logic_test.dart` → derleme hatası (tanımsız adlar).
- [ ] **Step 3: Uygula** — imzalar yukarıda; ton kuralı: düzeltme → revision; bekleyen ve `daysUntilDue <= 1` (null değil) → urgent; diğer bekleyen → primary. `timelineEvents` ve türleri silinir.
- [ ] **Step 4: Çalıştır, geçsin** — aynı komut → tümü PASS.

### Task 2: Arayüz — ödev kartı, durum kartı, Teslimlerin

**Files:**
- Create: `mobile/lib/features/assignments/presentation/student/assignment_detail_widgets.dart`
- Modify: `mobile/lib/features/assignments/presentation/pages/student_assignment_detail_page.dart` (yeniden yerleşim; `_FilePanel`/`_BarButton` yeni dosyaya `AssignmentFilePanel`/`AssignmentBarButton` olarak taşınır; `_SummaryCard`, `_Band`, `_TimelineRow`, `_CardLabel`, `_SquareButton`, alt çubuk silinir)
- Modify: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_en.arb`
- Test: `mobile/test/features/assignments/presentation/student_assignment_pages_test.dart` (`Ödev detayı` ve `dar ekran` grupları)

**Interfaces:**
- Consumes: Task 1'in tüm Produces'u; mevcut `statusBand`, `effectiveVersions`, `assignmentActions`, `uploadWillBeLate`, `formatFileSize`, `stampOf`, `dayHeaderOf`, `teacherNameOf`, `AssignmentBox`, `AssignmentChipPill`.
- Produces (yeni dosya): `AssignmentStepTrackView({required AssignmentStepTrack track})` (anahtar `assignment-steps`), `AssignmentTeacherNote({required TeacherNote note, required String teacherName})`, `AssignmentHistoryCard({required List<AssignmentSubmissionVersion> versions, required bool open, required VoidCallback onToggle, required ValueChanged<AssignmentSubmissionVersion> onOpen})` (başlık anahtarı `assignment-history`), `AssignmentFilePanel` (eski `_FilePanel`, anahtarlar aynı), `AssignmentBarButton` (eski `_BarButton`, `expand`/`flex`/`outlined`/`busy`/`icon` aynı).

ARB — eklenecek (tr / en):
`myAssignments_stepSubmit` "Teslim et"/"Hand in" · `myAssignments_stepRevision` "Düzeltme"/"Revision" · `myAssignments_stepReviewing` "Öğretmen bakıyor"/"Teacher reviewing" · `myAssignments_stepApproved` "Onaylandı"/"Approved" · `myAssignments_stepsLabel` "Ödevin adımları"/"Assignment steps" · `myAssignments_stepDone` "tamamlandı"/"done" · `myAssignments_stepCurrent` "şu an burada"/"you are here" · `myAssignments_stepUpcoming` "sırada"/"next" · `myAssignments_statusReviewing` "Öğretmen bakıyor"/"Teacher is reviewing" · `myAssignments_statusSubmittedSub(date, teacher)` "Teslim: {date}. {teacher} değerlendirince sonucu burada görürsün."/"Handed in: {date}. You'll see the result here once it's reviewed." (gözden geçirme sonrası: bildirim vaadi kaldırıldı) · `myAssignments_statusCompletedSub(date)` "Dosya eklemeden bitirdin: {date}. İstersen yine dosya ekleyebilirsin."/"Marked done without a file: {date}. You can still add a file." · `myAssignments_noteApproved(teacher)` "{teacher} onayladı"/"{teacher} approved it" · `myAssignments_scoreUnit` "puan"/"points" · `myAssignments_history` "Teslimlerin"/"Your hand-ins" · `myAssignments_historyNoFile` "Dosya eklemeden bitirdin"/"Done without a file" · `myAssignments_historyRevision` "Düzeltme istedi:"/"Asked for changes:" · `myAssignments_addFile` "Dosya ekle"/"Add a file".
Silinecek (grep ile başka kullanım yoksa): `sectionTask`, `sectionHistory`, `evNoFile`, `evYourTurn`, `evYourTurnSub`, `evReviewing`, `evReviewingSub`, `bandSubmitted`, `bandCompleted`, `bandCompletedSub`, `message` (hepsi `myAssignments_` önekli).

- [ ] **Step 1: Widget testlerini yaz/güncelle** (`Ödev detayı` grubu; `_pumpDetail` aynı):
  - Bekleyen `hw('a1', due: dueOn(27))`: `'Yarın son gün'`, `'Verildi: 20 Kasım'`, `'Matematik'`, `'Teslim et'` adım etiketi, `assignment-steps` ve `assignment-upload` var, `assignment-history` yok. Bitirdim akışı aynen; sonunda `find.text('Öğretmen bakıyor')` 2 (etiket + başlık), `textContaining('Dosya eklemeden bitirdin:')` 1, `assignment-resend` metni `'Dosya ekle'`, `assignment-complete` yok.
  - Dosya teslimi (`dueOn(25)`): `'1 gün gecikti'`; panel metinleri aynı; teslimden sonra `textContaining('Teslim: ')` 1 ve snack aynı.
  - 10 MB üstü: değişmez.
  - Düzeltme: `'Düzeltme istendi'`, adım etiketi `'Düzeltme'`, `'Ayşe Kaya düzeltme istedi'` + alıntı 1 kez, `'Yeni çözüm yükle'`, `assignment-complete` yok; `'limit_cozum.pdf'` kapalıyken yok → `assignment-history`'ye dokununca 1, `'Teslimlerin'` ve sayı `'1'` görünür; alıntı hâlâ 1 kez.
  - Onaylı (85, 'Çok iyi.'): `find.text('Onaylandı')` 2, `'85'` ve `'puan'` 1, `'Ayşe Kaya onayladı'` 1, `assignment-upload`/`assignment-resend`/`assignment-complete` yok, `assignment-message` var.
  - Yeni — İptal `hw('x', status: 'Cancelled')`: `'İptal edildi'`, `assignment-steps` yok, `assignment-upload` yok, `assignment-message` var.
  - Yeni — eski kayıt `AssignmentItem(status: 'InProgress', submittedOnUtc: …, versions boş)` + öğretmen haritası boş: `'Öğretmenin'`, `'Matematik'` yok; geçmiş açılınca `'1. teslim'`.
  - Yeni — mesaj: `assignment-message`'a dokununca `openChat` çağrılır (sayaçlı sahte).
  - Dar ekran: düzeltme testi `assignment-history`'yi `ensureVisible` + dokunarak açar, sonra sürükler; bekleyen testte dokunmadan önce `ensureVisible(find.byKey(Key('assignment-upload')))` ve `assignment-file-submit` için de; her adımda `takeException()` null.
- [ ] **Step 2: Çalıştır, başarısız olsun** — `flutter test test/features/assignments/presentation/student_assignment_pages_test.dart` → yeni metin/anahtar bulunamaz.
- [ ] **Step 3: ARB anahtarlarını ekle, kullanılmayanları sil, `flutter gen-l10n`.**
- [ ] **Step 4: `assignment_detail_widgets.dart`'ı ve sayfayı spec §2'ye göre yaz.** Durum başlık/alt metni `statusBand` türünden eşlenir (spec tablosu); işlem satırı: Pending'de Çözüm yükle `flex: 3` + Bitirdim `flex: 2`, diğerlerinde tek geniş düğme; `_historyOpen` sayfa durumunda (varsayılan `false`). Avatar baş harfleri: adın ilk iki kelimesinin ilk harfleri, Türkçe büyük harf (`trUpper`); ad yoksa `Icons.person_outline`.
- [ ] **Step 5: Çalıştır, geçsin** — aynı komut + `flutter analyze` temiz.

### Task 3: Doğrulama ve dokümanlar

**Files:**
- Modify: `doc/pages/assignments.md` (Detay paragrafı + summary + Güncelleme tarihi), `doc/pages/00_pages_index.md` (Ödev detayı satırı), `doc/roles/ogrenci.md` (ödev detayı anlatılıyorsa)
- Öneri tuvali: `OdevDetayAdim` başlığına "(SEÇİLDİ)"

- [ ] **Step 1:** `cd mobile && flutter analyze && flutter test` → tümü yeşil (taban sayısı not edilir).
- [ ] **Step 2:** Dokümanları spec §2-3'e göre güncelle; tarih 2026-12-02.
- [ ] **Step 3:** Öneri tuvali başlığı.

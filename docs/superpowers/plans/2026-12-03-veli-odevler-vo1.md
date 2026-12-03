# Veli Ödevler VÖ1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Veli `/parent/assignments` ekranında seçili çocuğun ödevlerini tek tek, son güne göre gruplu (VÖ1) gösterir.

**Architecture:** Assignments yeni salt-okunur sözleşmeyi (`IParentAssignmentDirectory`) uygular, Teachers toplu öğretmen kartı
okuması (`ITeacherDirectory.GetCardsAsync`) ekler, Parents panel yanıtına (`ChildDashboardResponse.AssignmentItems`) ikisini
birleştirip koyar. Mobil yeni model + saf mantık + `ParentAssignmentsPage` (ParentLessonsPage deseni, `ChildAvatarSelector`).

**Tech Stack:** .NET 9 (EF Core/Npgsql, xUnit, Testcontainers), Flutter (flutter_bloc, go_router, intl, gen-l10n).

**Spec:** `docs/superpowers/specs/2026-12-02-veli-odevler-vo1-design.md` (onaylı, varsayılan kararlarla). Görsel: ana tuval
`project/ParentAssignments.dc.html` (VÖ1 + `VeliCocukSecici`).

## Global Constraints

- Salt okunur: teslim/mesaj/hatırlatma/dosya yok; süzgeç/arama/sıralama yok.
- Öğretmen notu (`TeacherFeedback`) veliye görünür; teslim dosyası/öğretmen eki **açılmaz**; paylaşım anahtarı yok (satırlar koşulsuz).
- İptal edilenler hiç gelmez; açık/öğretmende/düzeltme hepsi; onaylananlar yalnız son 30 gün; üst sınır 60 satır (aşılırsa en eski onaylananlar düşer).
- Sözleşme öğrencinin **profil kimliğini** (`query.StudentId`) alır; öğrencinin hesabı çözülmese de ödevler okunur. *(Uygulamada düzeltildi: ilk plan kullanıcı kimliği + `known?.UserId` yoksa boş diyordu; ödevler `lessonSession.StudentId` = profil kimliğiyle yazılır, HTTP yolculuk testi doğruladı.)*
- `Status` enum adı string: `Pending`, `InProgress`, `Completed`, `Approved`, `ReturnedForRevision`.
- Ders adı = öğretmenin ana branşı (`TeacherProfile.Subject`); profil yoksa ad/ders boş (uydurma yok).
- Mevcut `AssignmentSummaryResponse` sayıları kalır (Ana sayfa kullanıyor).
- Gruplar: Gecikti · Bu hafta (0–3 gün) · Sonra · Tarihsiz · Öğretmende; Onaylananlar katlı (varsayılan kapalı). Tek çocukta seçici yok.
- Renk yalnız `AppColors` token'ı; metinler tr+en ARB, anahtar `parentAssignments_<eleman>`; 44px+ hedef, 320px + 1.3x taşma yok.
- Ortak dosyalara (`ParentFeatures.cs`, `parent_contracts.dart`, `parent_models.dart`, `app_router.dart`, ARB, `parent_home_page.dart`) yalnız taze okumayla küçük ek; yeni kayıtlar yeni dosyada. Commit yok (koordinatör yapar).

## Kod gerçeğinden çıkan kararlar (spec'in açık bıraktıkları)

- **Onay/düzeltme anı saklanmıyor** (`Approve`/`ReturnForRevision` tarih yazmıyor). 30 gün penceresi ve onaylı sıralama anahtarı:
  `GradedOnUtc ?? SubmittedOnUtc ?? CompletedOnUtc ?? CreatedOnUtc`. Tuvaldeki "Düzeltme istendi · {tarih}" tarihi çizilmez;
  onay bandı alt satırında tarih yalnız puanlandıysa (`GradedOnUtc`) çıkar. Veri modeli değişmez.
- **60 sınırı:** önce açık/öğretmende/düzeltme (son güne göre artan, tarihsiz sonda), kalan kontenjana en yeni onaylılar.
- **İyelik eki** ("Elif'in", "Can'ın", "Ali'nin"): saf `turkishGenitiveSuffix(name)` (ünlü uyumu); ARB tr `{name}'{suffix} …`,
  en `{name}'s …` (suffix kullanılmaz). Ad yoksa adsız anahtarlar.
- "İlk teslim" yerine **"Teslim {an}"** (sunucu yalnız son teslimi taşır). InProgress alt satırı tuvaldeki gibi "· dosyayla".

## Review Focus

1. Onaylı ödev 30 günden eski → gelmez; tam 30 gün sınırı ve 60 sınırında en eski onaylı düşer (Task 1 testleri).
2. Son gün yerel takvimde bugün/yarın/3. gün/4. gün sınırları; UTC gece yarısı kayması (Task 4 testleri yerel `DateTime` ile).
3. Öğretmen profili olmayan ödev → satır ad/ders boş, çökme yok (Task 3 + Task 5 widget testi).
4. Çocuk değişince açık satır/katlı bölüm sıfırlanır (Task 5 widget testi, view `ValueKey(studentId)`).
5. 320 genişlik + 1.3 yazı ölçeğinde açık satır + açık Onaylananlar taşmaz (Task 5 widget testi).

---

### Task 1: Paylaşılan sözleşme + Assignments okuyucusu

**Files:**
- Create: `src/Shared/Contracts/ParentAssignmentDirectoryContract.cs`
- Create: `src/Modules/Assignments/Infrastructure/ParentAssignmentDirectory.cs`
- Modify: `src/Modules/Assignments/Infrastructure/DependencyInjection.cs` (tek `AddScoped` satırı)
- Test: `tests/Integration/RealParentAssignmentDirectoryTests.cs` (gerçek Postgres, `RealParentNotificationDirectoryTests` deseni)

**Interfaces:**
- Produces: `record ParentVisibleAssignment(Guid Id, Guid TeacherUserId, string Title, string? Description, DateTime CreatedOnUtc, DateTime? DueDateUtc, string Status, DateTime? SubmittedOnUtc, bool IsLate, int? Score, DateTime? GradedOnUtc, string? TeacherFeedback)`;
  `IParentAssignmentDirectory.GetForParentAsync(Guid studentId /* profil kimliği; uygulamada düzeltildi */, DateTime nowUtc, int take, CancellationToken) : Task<IReadOnlyCollection<ParentVisibleAssignment>>`.

- [ ] **Step 1: Failing integration tests** — `[SkippableFact]`ler, `AssignmentsDbContext`'e tohum (bir öğrenci + başka öğrenci):
  - `Returns_open_teacher_and_revision_but_never_cancelled`: Pending/InProgress/Completed/ReturnedForRevision/Cancelled → 4 satır, `Cancelled` yok, `Status` adları string, `TeacherFeedback` dolu döner; başka öğrencinin ödevi yok.
  - `Approved_only_within_30_days_by_graded_or_submitted`: onaylı (graded 10 gün önce) gelir; onaylı (graded 31 gün önce) gelmez; puansız onaylı (submitted 5 gün önce) gelir.
  - `Cap_keeps_open_first_and_drops_oldest_approved`: 3 açık + 3 onaylı, `take: 4` → 3 açık + en yeni 1 onaylı; sıra açıklar son güne göre artan, tarihsiz sonda.
  Durumlar domain metotlarıyla kurulur (`SubmitWork`, `MarkCompleted`, `ReturnForRevision`, `Approve`, `Grade`, `Cancel`).
- [ ] **Step 2:** `dotnet build tests/Integration` → derleme hatası (tip yok).
- [ ] **Step 3:** Sözleşme + `internal sealed class ParentAssignmentDirectory` (`AsNoTracking`; iki sorgu: açıklar `OrderBy(DueDateUtc == null).ThenBy(DueDateUtc).ThenBy(CreatedOnUtc).Take(take)`, onaylılar anahtar ≥ `nowUtc.AddDays(-30)` `OrderByDescending(anahtar).Take(take - açık)`; enum → `ToString()` materyalizasyondan sonra) + DI.
- [ ] **Step 4:** `dotnet test tests/Integration --filter RealParentAssignmentDirectoryTests` → PASS.

### Task 2: Teachers toplu öğretmen kartı

**Files:**
- Modify: `src/Shared/Contracts/TeacherDirectoryContract.cs` (`TeacherCard` + yeni üye)
- Modify: `src/Modules/Teachers/Infrastructure/TeacherDirectory.cs`
- Modify: `tests/Unit/StudentReportPdfGeneratorTests.cs` (`FakeTeacherDirectory` yeni üye)
- Test: `tests/Integration/RealParentAssignmentDirectoryTests.cs` (aynı dosyaya `Teacher_cards_return_name_and_subject_only_for_existing_profiles`)

**Interfaces:**
- Produces: `record TeacherCard(Guid UserId, string FullName, string Subject)`; `ITeacherDirectory.GetCardsAsync(IReadOnlyCollection<Guid> teacherUserIds, CancellationToken) : Task<IReadOnlyCollection<TeacherCard>>` (boş giriş → boş, profilsiz kimlik → kart yok).

- [ ] **Step 1:** Test: iki profil + bir profilsiz kimlik ister → 2 kart, ad + `Subject` doğru.
- [ ] **Step 2:** Derleme hatası gör.
- [ ] **Step 3:** `Where(ids.Contains(p.UserId))` projeksiyon; boşta DB'ye gitmez. Sahte dizin güncellenir.
- [ ] **Step 4:** Test PASS; `dotnet build EgitimUssu.sln -warnaserror` temiz.

### Task 3: Parents panel yanıtı

**Files:**
- Create: `src/Modules/Parents/Application/ChildAssignmentItems.cs` (yanıt kaydı + birleştirici)
- Modify: `src/Modules/Parents/Application/ParentFeatures.cs` (record gövdesine init özellik; handler'a iki bağımlılık + `with`)
- Create: `tests/Unit/ParentAssignmentFakes.cs`; Modify: `tests/Unit/ChildDashboardEnrichmentTests.cs`, `tests/Unit/StudentPrivacyFilterTests.cs`, `tests/Unit/ParentAccessRevocationTests.cs` (8 kurucu çağrısı)

**Interfaces:**
- Consumes: Task 1 + Task 2.
- Produces: `record ChildAssignmentItemResponse(Guid Id, string Title, string? Description, string? TeacherName, string? Subject, DateTime CreatedOnUtc, DateTime? DueDateUtc, string Status, DateTime? SubmittedOnUtc, bool IsLate, int? Score, DateTime? GradedOnUtc, string? TeacherFeedback)`;
  `ChildDashboardResponse.AssignmentItems { get; init; } = []` (JSON `assignmentItems`); handler sabiti `AssignmentItemsTake = 60`;
  kurucu sırası `…, IStudentPaymentSummaryDirectory paymentSummaries, IParentAssignmentDirectory assignments, ITeacherDirectory teachers, IClock clock`.

- [ ] **Step 1: Failing unit tests** (`ChildDashboardEnrichmentTests`):
  - `Dashboard_FillsAssignmentItemsWithTeacherCard`: dizin 2 satır (iki öğretmen, biri profilsiz) → 2 öğe; profilli satırda `TeacherName`/`Subject` dolu, profilsizde `null`; dizine öğrencinin **profil kimliği** (`query.StudentId`), `take == 60`, `nowUtc == Now` gider. *(Uygulamada düzeltildi: ilk plan kullanıcı kimliği diyordu.)*
  - `Dashboard_AssignmentItemsIgnoreStudySharing`: paylaşım kapalıyken de öğeler gelir.
  - `Dashboard_WhenStudentUserUnknown_StillReadsAssignmentsByProfileId`: `KnownStudent.UserId == null` → ödevler yine okunur, dizine profil kimliği gider. *(Uygulamada düzeltildi.)*
  - Boş subject (`""`) → `Subject == null`.
- [ ] **Step 2:** `dotnet test tests/Unit --filter ChildDashboardEnrichmentTests` → derleme hatası.
- [ ] **Step 3:** Uygula; öğretmen kimlikleri tekilleştirilip tek `GetCardsAsync` çağrısı.
- [ ] **Step 4:** `dotnet test tests/Unit` + `tests/Architecture` PASS; dashboard'a dokunan entegrasyon testleri (`RealCrossTenantAccessTests`, `RealParentAccessRevocationTests`, `RealMobilePaymentReconciliationTests`) PASS.

### Task 4: Mobil model, eşleme, saf mantık

**Files:**
- Create: `mobile/lib/features/parent/domain/child_assignment_item.dart`
- Modify: `mobile/lib/features/parent/domain/parent_contracts.dart` (import+export, `ChildDashboard.assignmentItems`)
- Create: `mobile/lib/features/parent/data/models/child_assignment_item_mapper.dart`; Modify: `parent_models.dart` (tek satır)
- Create: `mobile/lib/features/parent/presentation/assignments/parent_assignments_logic.dart`
- Test: `mobile/test/features/parent/parent_assignments_logic_test.dart`, `mobile/test/features/parent/parent_assignments_mapping_test.dart`

**Interfaces:**
- Produces (domain): `enum ChildAssignmentPhase { todo, withTeacher, revision, approved }`; `ChildAssignmentPhase? childAssignmentPhaseOf(String status)`;
  `class ChildAssignmentItem { id, title, description?, teacherName?, subject?, createdOnUtc, dueDateUtc?, status, submittedOnUtc?, isLate, score?, gradedOnUtc?, teacherFeedback?; phase }`.
- Produces (mapper): `List<ChildAssignmentItem> childAssignmentItemsFromJson(dynamic value)` — bilinmeyen durum / okunamayan `createdOnUtc` atlanır.
- Produces (logic): `childDaysUntilDue(item, now) → int?` (yerel takvim günü); `enum ParentAssignmentGroup { overdue, thisWeek, later, undated, withTeacher }`;
  `ParentAssignmentSections groupChildAssignments(items, now)` (`groups` sabit sırada boş olmayanlar, `approved` en yeni önce);
  `ParentAssignmentCounts countChildAssignments(items, now)` (`overdue, todo, withTeacher, approved`);
  `ChildDueTone childDueTone(item, now)` (`overdue, soon, upcoming, neutral, undated`);
  `ChildRowRelative childRowRelative(item, now)` (`none, daysPast, today, tomorrow, weekday, daysLeft, submittedOn` + `days`, `day`);
  `ChildStatusBand childStatusBand(item, now)` (`revision, noDue, overdue, dueToday, dueTomorrow, dueLater, submitted, completedNoFile, approved` + `days`, `dueDay`, `at`);
  `List<ChildAssignmentChip> childAssignmentChips(item)` (`revision, noFile, approved, score, late`);
  `String turkishGenitiveSuffix(String name)`; `String localeUpper(String s, String locale)`.

- [ ] **Step 1: Failing tests** — mantık: faz eşlemesi (5 durum + `Cancelled` → null); gün farkı yerel takvimle (23:30 son gün, ertesi 00:10 → −1); gruplama sınırları **3 gün = Bu hafta, 4 gün = Sonra**, 0 = Bu hafta, −1 = Gecikti, tarihsiz, düzeltme yapacak gruplarında, `InProgress`+`Completed` Öğretmende; sıralar (tarihliler son güne göre, Öğretmende son teslim yeni önce, onaylı `gradedOn ?? submittedOn ?? createdOn` yeni önce); sayılar; göreli metin türleri (−2, 0, 1, 3, 6, öğretmende teslim günü, onaylı none); bant türleri; haplar (geç teslim yalnız yapacak dışı); `turkishGenitiveSuffix`: Elif→in, Can→ın, Ali→nin, Defne→nin, Zeynep→in, Mert→in, Oğuz→un, Göktürk→ün, Ayşe→nin, Umut→un, İpek→in, Işık→ın; `localeUpper('Nis','tr') == 'NİS'`.
  Eşleme: tam JSON → alanlar; `assignmentItems` yok → boş; `Cancelled`/bilinmeyen atlanır.
- [ ] **Step 2:** `flutter test test/features/parent/parent_assignments_logic_test.dart test/features/parent/parent_assignments_mapping_test.dart` → FAIL.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** Aynı komut PASS.

### Task 5: Mobil sayfa + rota

**Files:**
- Create: `mobile/lib/features/parent/presentation/pages/parent_assignments_page.dart` (ParentLessonsPage kabuğu)
- Create: `mobile/lib/features/parent/presentation/assignments/parent_assignments_view.dart` (Stateful; `openId`, `showApproved`)
- Modify: `mobile/lib/core/routing/app_router.dart` (`/parent/assignments` → `ParentAssignmentsPage(initialChildId: …)`)
- Modify: `mobile/lib/features/parent/presentation/pages/parent_home_page.dart` (`ParentHomeSection.assignments` + kolu kalkar)
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb` (sona ekleme betiği), `flutter gen-l10n`
- Modify: `mobile/test/helpers/fake_parent_repository.dart` (`assignmentItems` parametresi), `mobile/test/helpers/screen_audit_fixture.dart` (dolu satırlar), `mobile/test/features/parent/parent_home_routes_test.dart`, `mobile/test/l10n/localization_test.dart` (`_migratedFiles`'a iki yeni dosya)
- Test: `mobile/test/features/parent/parent_assignments_view_test.dart`, `mobile/test/features/parent/parent_assignments_page_test.dart`

**Interfaces:**
- Consumes: Task 4.
- Produces: `ParentAssignmentsPage({String? initialChildId, DateTime? now})`; `ParentAssignmentsView({required List<ChildAssignmentItem> items, required String? childName, DateTime? now})`.

- [ ] **Step 1: Failing widget tests** — view: özet başlığı "Elif'in 9 ödevi" + çubuk sayıları ("1 gecikti" vb.); grup başlıkları sırası; satır kapalı açılır, aynı anda tek satır açık; açık satırda bant ("Yarın son gün"), açıklama, "Verildi …", öğretmen notu "Öğretmenin notu · Ayşe Kaya"; Onaylananlar varsayılan kapalı, dokununca satırlar; boş liste → "Elif'in henüz ödevi yok"; öğretmen adı/ders yok → satır çökmeden çizilir; 320×640 + `TextScaler.linear(1.3)` açık satır + açık Onaylananlar → `takeException() == null`; satır yüksekliği ≥ 44.
  Sayfa (router ile): 1 çocuk → seçici yok; 2 çocuk + `?child=can` → `dashboardRequests.last == 'can'`; 6 çocuk → seçici var; seçiciyle çocuk değişince açık satır kapanır; hata → "Tekrar dene"; onaylı çocuk yok → bağlama çağrısı.
- [ ] **Step 2:** `flutter test test/features/parent/parent_assignments_*` → FAIL.
- [ ] **Step 3:** ARB anahtarlarını ekle, `flutter gen-l10n`, sayfa/görünüm/rota/ParentHome temizliği, mevcut testleri yeni ekrana göre güncelle.
- [ ] **Step 4:** `flutter analyze` temiz; `flutter test` tamamı PASS; `dart format` yalnız dokunulan dosyalar.

### Task 6: Dokümanlar

**Files:** `doc/modules/m06_assignments.md`, `doc/modules/m09_parents.md`, `doc/modules/m02_teachers.md`, `doc/modules/00_genel_bakis.md`,
`doc/roles/veli.md`, `doc/pages/parent.md` (yeni bölüm "Ödevler (VÖ1) — `/parent/assignments`"), `doc/pages/00_pages_index.md`,
`doc/architecture/ux_rules.md` (VÖ1 yerinde açılma notu). Her birinde frontmatter `updated:` + "Güncelleme: 2026-12-03".

- [ ] **Step 1:** Koddan doğrulayarak yaz (sözleşme adları, sınırlar, kararlar).
- [ ] **Step 2:** `grep -n "2026-12-03"` ile tarihleri doğrula; spec durum satırına uygulama notu.

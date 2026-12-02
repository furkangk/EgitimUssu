# Öğrenci Hedefler ve paylaşım (H1 + dört anahtar) Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Öğrencinin Hedefler sayfasını H1 olarak kodlamak ve "Kimler görebilir?" bölümündeki dört anahtarı (Velin/Öğretmenlerin × Çalışma/Deneme) veli paneli, raporlar ve gelişim ekranında gerçekten uygulanır kılmak.

**Architecture:** Paylaşımın tek sahibi Settings (M15) `UserSetting` olur: mevcut iki bayrak "çalışma", yeni iki bayrak "deneme"; KVKK rızası Identity'de kişi bazında kalır (kişinin bayraklarından biri açıksa `granted`). Okuyucular (Parents, Reporting, ProgressTracking) `StudentPrivacy` sözleşmesinden veri türüne göre bayrak seçer; "Paylaşım düzeyi" (Standard/Limited/Hidden) kalkar. M08'deki etkisiz bayraklar/damgalar silinir. Mobilde Hedefler ve Gizlilik aynı `StudySharingCard`'ı `SettingsCubit` üzerinden kullanır.

**Tech Stack:** .NET 9 modüler monolit (EF Core + PostgreSQL, xUnit), Flutter (Cubit, go_router, flutter_test).

**Spec:** `docs/superpowers/specs/2026-11-28-hedefler-paylasim-h1-design.md` (onaylı). **Görsel kaynak:** ana tuval `https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG` (sürüm 1795880460-7d07): `StudentGoalsOverview` (H1 + rıza onayı), `PrivacySettings`, `ParentChildDetail` (Tweak `paylasim`).

## Global Constraints

- Çalışma dizini: worktree `.claude/worktrees/hedefler-h1`, dal `feat/hedefler-h1`. **Commit yok** — kullanıcı sonda topluca karar verir; her görev sonunda `git status` ile yalnız o görevin dosyalarının değiştiği doğrulanır.
- Her görev, dokunduğu kodun dokümanını aynı görevde günceller ve dokümanın "Güncelleme:" tarihini 2026-11-28 yapar (CLAUDE.md kuralı).
- Migration komutu: `dotnet ef migrations add <Ad> --project src/Modules/<Modül>/Infrastructure --startup-project src/API.Host --context <Modül>DbContext`; ardından `./scripts/check-migration-down.sh` (Down boş olamaz).
- Backend birim testleri: `dotnet test tests/Unit/EgitimUssu.Tests.Unit.csproj --nologo --filter "FullyQualifiedName~<Sınıf>"`. Gerçek Postgres testleri Docker ister: `dotnet test tests/Integration/EgitimUssu.Tests.Integration.csproj --nologo --filter "FullyQualifiedName~<Sınıf>"` (Docker yoksa `SkippableFact` atlanır — atlandığını raporla, geçti deme).
- Mobil: `cd mobile && flutter test <dosya>`; görev sonunda `flutter analyze` temiz.
- Rıza: `ConsentDocuments.Version` ("v0-taslak") ve rıza metni değişmez. Kişinin iki bayrağı da `false` → o amaç `withdrawn`; en az biri `true` → `granted`.
- UI metinleri (tuvalle birebir): "Kimler görebilir?", "Velin", "Öğretmenlerin", "Çalışma süren" / "Haftalık süre, seri ve ders dağılımı", "Deneme sonuçların" / "Deneme ve test netlerin", "Anahtarı değiştirdiğinde hemen kaydedilir.", onay başlığı "Velin çalışma verilerini görebilecek" / "Öğretmenlerin çalışma verilerini görebilecek", "Açılacak", "Açık rıza metnini oku", "Vazgeç", "Onaylıyorum"; bildirimler "Paylaşım güncellendi", "Paylaşım açıldı", "Velinle paylaşım kapandı", "Öğretmenlerinle paylaşım kapandı"; kişi durumu "ikisini de görür" / "yalnız çalışma süreni görür" / "yalnız deneme sonuçlarını görür" / "hiçbir şey görmez"; gizli veri "{ad} çalışma süresini seninle paylaşmıyor." / "{ad} deneme sonuçlarını seninle paylaşmıyor."
- Hedef sınırları: günlük 10–480 dk adım 5; haftalık 60–3000 dk adım 30 (açılışta yoksa 300); net 1–120 adım 1 (açılışta yoksa 30). Seri ipucu: `ceil(günlük × eşik / 100)` dk, eşik sunucudan okunur.
- 1D başlık; alt menü yok; uygulama içi geri düğmesi yok; sol renk şeridi, degrade, emoji, metin bağlantısı eylemi yok; dokunma hedefleri ≥ 44px.

## Review Focus

1. **Eski kayıtlı istemci gövdesi:** dört bayraktan biri eksik PUT → sessizce `false` yazılmamalı, 400 dönmeli (Task 1 testi).
2. **Hiç ayar kaydı olmayan öğrenci:** `GET /settings/users/{id}` dört bayrağı `false` döner, Hedefler kartı dört anahtarı kapalı gösterir, ilk açış onay ister (Task 1 + Task 7 testleri).
3. **Ücretsiz üyede kayıtlı net hedefi:** günlük hedefi kaydetmek 402 vermemeli ve net hedefini silmemeli (Task 5 testi).
4. **Deneme kapalı + çalışma açık veli:** paneldeki "Ders bazlı net" ve "Deneme sonuçları" gizli, haftalık süre görünür; "0 dk" yerine paylaşılmıyor kartı (Task 2 + Task 9 testleri).
5. **Paylaşım kapandıktan sonra eski PDF:** indirme reddedilir (Task 6 testi).

---

### Task 1: Settings — dört bayrak, düzeyin kaldırılması, veri taşıma

**Files:**
- Modify: `src/Modules/Settings/Domain/SettingsDomainModel.cs` (`UserSetting`, `PrivacyLevel` enum silinir)
- Modify: `src/Modules/Settings/Application/SettingsFeatures.cs` (`SetStudySharingCommand`/handler/validator, `StudySharingResponse`, `UserSettingsResponse`, `UpdateUserSettingsCommand`, `ToResponse`)
- Modify: `src/Modules/Settings/API/SettingsModule.cs` (`SetStudySharingRequest`, `UpdateUserSettingsRequest`)
- Modify: `src/Modules/Settings/Infrastructure/SettingsDbContext.cs:39` (PrivacyLevel eşlemesi kalkar), `StudentPrivacyDirectory.cs`, `SettingsPersonalDataAnonymizer.cs` (derleme gerektirirse)
- Modify: `src/Shared/Contracts/StudentPrivacyContract.cs`
- Create: migration `SplitStudySharingDropPrivacyLevel` (Settings)
- Test: `tests/Unit/UserSettingTests.cs`, `tests/Integration/RealConsentSharingTests.cs`, Create `tests/Integration/RealStudySharingMigrationTests.cs`
- Docs: `doc/modules/m15_settings.md`, `doc/modules/veri_modeli.md`, `doc/architecture/kvkk.md`

**Interfaces:**
- Produces:
  - `UserSetting.ShareTestsWithTeacher`, `UserSetting.ShareTestsWithParent` (bool); `ShareStudyDataWithTeacher/Parent` adları korunur (anlam: çalışma).
  - `void UserSetting.SetStudySharing(bool studyTeacher, bool testsTeacher, bool studyParent, bool testsParent, DateTime updatedOnUtc)`
  - `record SetStudySharingCommand(Guid UserId, bool ShareStudyWithTeacher, bool ShareTestsWithTeacher, bool ShareStudyWithParent, bool ShareTestsWithParent, string? ConsentVersion)`
  - `record StudySharingResponse(Guid UserId, bool ShareWithTeacher, bool ShareWithParent, bool ShareTestsWithTeacher, bool ShareTestsWithParent)`
  - `UserSettingsResponse`: `PrivacyLevel` çıkar; `ShareTestsWithTeacher`, `ShareTestsWithParent` eklenir (rızayla AND'li).
  - HTTP `PUT /api/settings/users/{id}/study-sharing` gövdesi `{shareWithTeacher, shareWithParent, shareTestsWithTeacher, shareTestsWithParent, consentVersion}` — dördü zorunlu (`SetStudySharingRequest` alanları `bool?`; biri `null` → 400 `settings.invalid_request`, dispatch edilmez).
  - `StudentPrivacy(bool ShareStudyDataWithParent, bool ShareStudyDataWithTeacher, StudyPrivacyLevel Level = Standard, bool ShareTestsWithParent = false, bool ShareTestsWithTeacher = false)` — `Level` bu görevde hep `Standard` döner; Task 2 siler.

- [ ] **Step 1: Failing unit tests (`tests/Unit/UserSettingTests.cs`)**

```csharp
[Fact] public void SetStudySharing_SetsFourFlagsAndTimestamp()
// setting.SetStudySharing(studyTeacher:true, testsTeacher:false, studyParent:false, testsParent:true, Now)
// Assert: ShareStudyDataWithTeacher, !ShareTestsWithTeacher, !ShareStudyDataWithParent, ShareTestsWithParent, LastUpdatedOnUtc == Now

[Fact] public async Task SetStudySharing_RecordsConsent_AnyFlagGrantsAudience()
// command (studyT:false, testsT:true, studyP:false, testsP:false, ConsentDocuments.Version)
// capturing IUserConsentDirectory: recorded (teacher:true, parent:false)

[Fact] public async Task GetUserSettings_AndsTestFlagsWithConsent()
// stored tests flags true/true, consent (Teacher:false, Parent:true)
// Assert: response.ShareTestsWithTeacher == false, response.ShareTestsWithParent == true
```
`GetUserSettings_Should_Return_Defaults_When_No_Record` dört paylaşım bayrağının `false` olduğunu da doğrular. Mevcut `PrivacyLevel` geçen testler (`UpdatePreferences_*`, `Default_*`, `UpdateUserSettings_*`) düzeysiz imzaya göre düzeltilir; anlamları korunur.

- [ ] **Step 2: Run — FAIL (derleme: `SetStudySharing` 5 parametre, `ShareTestsWith*` yok)**

Run: `dotnet test tests/Unit/EgitimUssu.Tests.Unit.csproj --nologo --filter "FullyQualifiedName~UserSettingTests"`

- [ ] **Step 3: Domain + uygulama + uç + dizin**

`UserSetting` kurucusu düzey parametresini kaybeder, iki deneme bayrağı alır (`Default` hepsini `false` kurar). Handler: sürüm kontrolü aynen → `RecordStudyAsync(teacher: studyT || testsT, parent: studyP || testsP, version)` → kayıt yoksa oluştur/varsa `SetStudySharing` → yanıt dört bayrak AND rıza. `StudentPrivacyDirectory` dört sütunu seçer, `new StudentPrivacy(studyP && c.Parent, studyT && c.Teacher, StudyPrivacyLevel.Standard, testsP && c.Parent, testsT && c.Teacher)`; kayıt yoksa dördü `false`.

- [ ] **Step 4: Migration `SplitStudySharingDropPrivacyLevel`**

Up: `ShareTestsWithTeacher`, `ShareTestsWithParent` (`boolean NOT NULL DEFAULT false`) eklenir; SQL sırasıyla:
```sql
UPDATE settings.user_settings SET "ShareTestsWithTeacher" = "ShareStudyDataWithTeacher", "ShareTestsWithParent" = "ShareStudyDataWithParent";
UPDATE settings.user_settings SET "ShareStudyDataWithTeacher" = false, "ShareStudyDataWithParent" = false, "ShareTestsWithTeacher" = false, "ShareTestsWithParent" = false WHERE "PrivacyLevel" = 'Hidden';
UPDATE settings.user_settings SET "ShareTestsWithTeacher" = false, "ShareTestsWithParent" = false WHERE "PrivacyLevel" = 'Limited';
```
sonra `PrivacyLevel` sütunu düşer. Down: `PrivacyLevel varchar(32) NOT NULL DEFAULT 'Standard'` geri eklenir, iki deneme sütunu düşer. (Şema adını üretilen migration'dan doğrula.)
Run: `./scripts/check-migration-down.sh` → exit 0.

- [ ] **Step 5: Integration tests**

`RealStudySharingMigrationTests.Migration_MapsLevelsToFourFlags` — `RealStudentParentManagementTests.cs:133` desenindeki gibi `IMigrator` ile bir önceki migration'a in, üç satır ekle (Standard/Limited/Hidden, iki çalışma bayrağı `true`), migration'ı uygula:
- Standard → dört bayrak `true`; Limited → çalışma `true`, deneme `false`; Hidden → dördü `false`.

`RealConsentSharingTests`: mevcut PUT gövdelerine iki deneme alanı eklenir; yeni `[SkippableFact] Put_Missing_TestFlag_Returns400` (gövdede `shareTestsWithParent` yok → 400) ve `Get_Returns_Four_Flags_And_No_PrivacyLevel`.

- [ ] **Step 6: Run — PASS**

Run: unit filtre `UserSettingTests` → PASS; integration filtre `RealConsentSharingTests|RealStudySharingMigrationTests` → PASS (ya da Docker yoksa SKIP olarak raporla); `dotnet build EgitimUssu.slnx -warnaserror --nologo` → 0 hata (okuyucular `Level`'ı hâlâ derler).

- [ ] **Step 7: Docs + durum** — m15 (uç gövdesi, alanlar, düzeyin kalkışı), veri_modeli (sütunlar), kvkk.md (rıza türetme kuralı). `git status`.

---

### Task 2: Okuyucular veri türüne göre — sözleşmeden düzeyin silinmesi

**Files:**
- Modify: `src/Shared/Contracts/StudentPrivacyContract.cs` (`Level`, `StudyPrivacyLevel` silinir)
- Modify: `src/Modules/Settings/Infrastructure/StudentPrivacyDirectory.cs`
- Modify: `src/Modules/Parents/Application/ParentFeatures.cs` (≈604–660 `GetChildDashboardQueryHandler`)
- Modify: `src/Modules/Reporting/Application/ReportingPolicies.cs` (`ReportVisibility`, `StudentReportPrivacyGate`), `ReportingAnalyticsFeatures.cs` (≈55–72 yanıtlar, ≈210–280 handler'lar), `StudentReportFeatures.cs` (`StudentReportData`, `BuildAsync`, üretim), PDF composer/generator, `src/Modules/Reporting/API/ReportingModule.cs` (dönüş tipleri)
- Modify: `src/Modules/ProgressTracking/Application/ProgressTrackingContracts.cs:53`, `ProgressTrackingFeatures.cs:282-305`
- Test: `tests/Unit/StudentPrivacyFilterTests.cs`, `ProgressAccessTests.cs`, `StudentReportPdfGeneratorTests.cs`, `ParentAccessRevocationTests.cs`, `ChildDashboardEnrichmentTests.cs`; Create `tests/Unit/StudentReportSharingTests.cs`; integration'da `StudyPrivacyLevel` geçen `RealParentAccessRevocationTests`, `RealNotificationReliabilityTests`, `RealStudentWeekScenarioTests` güncellenir
- Docs: `doc/modules/m09_parents.md`, `m14_reporting.md`, `m10_progress_tracking.md`

**Interfaces:**
- Consumes: Task 1 `StudentPrivacy` deneme alanları.
- Produces:
  - `record StudentPrivacy(bool ShareStudyDataWithParent, bool ShareStudyDataWithTeacher, bool ShareTestsWithParent = false, bool ShareTestsWithTeacher = false)`
  - `enum ReportVisibility { Full = 1, Hidden = 3 }` (Limited silinir)
  - `record StudentReportVisibility(ReportVisibility Study, ReportVisibility Tests)`; `Task<StudentReportVisibility> StudentReportPrivacyGate.ResolveAsync(Guid studentId, CancellationToken)` — öğrenci kendisi/Admin/kullanıcısı olmayan öğrenci → (Full, Full); veli `ShareStudyDataWithParent`/`ShareTestsWithParent`, diğer roller teacher bayrakları.
  - `record StudentStudyAnalysisResponse(bool IsStudyShared, bool IsTestsShared, IReadOnlyCollection<StudentStudyWeekResponse> Weeks)` — `GET .../study-analysis` artık bunu döner.
  - `record StudentPerformanceResponse(bool IsShared, IReadOnlyCollection<StudentPerformanceMonthResponse> Months)` — `GET .../performance`.
  - `ProgressOverviewResponse` sona `bool IsShared = true` alır; `ProgressPrivacyFilter.Empty` `IsShared=false` kurar.
  - `StudentReportData` sona `bool IsStudyShared, bool IsTestsShared`.

- [ ] **Step 1: Failing tests**

`StudentReportSharingTests` (gate + iki handler; `ICurrentUser`, `IStudentDirectory`, `IStudentPrivacyDirectory`, `IReportingProjectionReader` fake'leri):
```csharp
[Fact] Gate_Parent_StudyOnTestsOff_ReturnsFullHidden()      // Assert (Full, Hidden)
[Fact] Gate_Teacher_BothOff_ReturnsHiddenHidden()
[Fact] Gate_StudentSelf_ReturnsFullFull()
[Fact] StudyAnalysis_TestsHidden_ZeroesTestCount_KeepsMinutes() // row StudyMinutes 120, SessionCount 3 kalır; TestCount 0; IsTestsShared false
[Fact] StudyAnalysis_StudyHidden_ZeroesMinutesAndSessions()     // StudyMinutes 0, SessionCount 0, TestCount 2; IsStudyShared false
[Fact] StudyAnalysis_BothHidden_EmptyWeeks()
[Fact] Performance_TestsHidden_EmptyAndNotShared()              // IsShared false, Months boş
```
`StudentPrivacyFilterTests`: düzey testleri (Standard/Limited/Hidden/MostRestrictive) silinir; yerine `Dashboard_StudyShared_ShowsStreakAndSubjects` (eski Limited maskesi yok).
`ProgressAccessTests`: `Filter_TestsOff_StudyOn_ReturnsEmptyNotShared`, `Filter_TestsOn_ReturnsFullShared`.
`StudentReportPdfGeneratorTests`: `Pdf_StudyHidden_PrintsPaylasilmiyor` (çıktı metni "Paylaşılmıyor" içerir, çalışma süresi rakamı yok).

- [ ] **Step 2: Run — FAIL** (filtre `StudentReportSharingTests|StudentPrivacyFilterTests|ProgressAccessTests|StudentReportPdfGeneratorTests`)

- [ ] **Step 3: Implement** — sözleşme sadeleşir; Parents `isLimited` dalı ve `privacyLevel` kalkar (çalışma kartı yalnız `ShareStudyDataWithParent`'a bakar, bilinmeyen kullanıcı → gizli kuralı aynen); Reporting okuyucuları tablodaki eşlemeyi uygular (spec §6.1d); PDF: ikisi Hidden → `ReportNotShared` aynen, biri Hidden → o bölüm "Paylaşılmıyor"; ders sayısı + ödev tamamlama en az biri açıksa yazılır; `BuildSubjectsAsync` yalnız deneme Full iken. ProgressTracking filtresi deneme bayrağını kullanır.

- [ ] **Step 4: Run — PASS**; `dotnet build EgitimUssu.slnx -warnaserror --nologo` → 0 hata; integration'daki düzeltilen üç sınıf → PASS/SKIP raporu.

- [ ] **Step 5: Docs** (m09, m10, m14: tür eşleme tablosu, yeni yanıt biçimleri) + `git status`.

---

### Task 3: Veli panelinde "Deneme sonuçları"

**Files:**
- Create: `src/Shared/Contracts/StudyTestDigestContract.cs`
- Create: `src/Modules/Study/Application/StudyTestDigestComposer.cs`
- Create: `src/Modules/Study/Infrastructure/StudyTestDigestDirectory.cs`; Modify: `src/Modules/Study/Infrastructure/DependencyInjection.cs`
- Modify: `src/Modules/Parents/Application/ParentFeatures.cs` (`ChildDashboardResponse`, handler kurucusu)
- Test: Create `tests/Unit/StudyTestDigestComposerTests.cs`; Modify `StudentPrivacyFilterTests.cs`, `ChildDashboardEnrichmentTests.cs`, `ParentAccessRevocationTests.cs` (handler kurucusu)
- Docs: `doc/modules/m08_study.md`, `m09_parents.md`

**Interfaces:**
- Produces:
  - `record StudyTestDigestItem(string Title, decimal Net, DateTime TakenOnUtc)`; `interface IStudyTestDigestDirectory { Task<IReadOnlyList<StudyTestDigestItem>> GetRecentAsync(Guid studentId, int take, CancellationToken ct); }`
  - `static IReadOnlyList<StudyTestDigestItem> StudyTestDigestComposer.Compose(IEnumerable<TestResult> tests, IEnumerable<MockExam> exams, int take)`
  - `record ChildTestItemResponse(string Title, decimal Net, DateTime TakenOnUtc)`; `record ChildTestsResponse(bool IsShared, IReadOnlyCollection<ChildTestItemResponse> Items)`; `ChildDashboardResponse` yeni `Tests` alanı (JSON `tests: {isShared, items[]}`).
  - `GetChildDashboardQueryHandler` kurucusuna `IStudyTestDigestDirectory` (privacy'den sonra) eklenir.

- [ ] **Step 1: Failing tests**
```csharp
// StudyTestDigestComposerTests
[Fact] Compose_MockExam_IsOneRow_SectionsHidden()   // MockExam "TYT" TotalNet 78.5 + iki bağlı TestResult → tek satır "TYT · Genel deneme", 78.5
[Fact] Compose_SingleTest_TitleUsesTypeLabel()       // Topic → "Matematik · Konu testi"; Branch → "Branş denemesi"; General → "Genel deneme"; Subject → "Ders denemesi"
[Fact] Compose_NewestFirst_TakesFive()               // 7 kayıt → 5, TakenOnUtc azalan
// StudentPrivacyFilterTests
[Fact] Dashboard_TestsShared_ReturnsDigestItems()    // Tests.IsShared true, Items.Count == digest sayısı
[Fact] Dashboard_TestsNotShared_DoesNotCallDigest()  // spy digest çağrılmaz; Tests.IsShared false, Items boş
```
Not: tuvalle uyum için genel deneme başlığı "{ExamType} · Genel deneme" (spec §6.1e "ExamType"ı bu biçimde gösterir).

- [ ] **Step 2: Run — FAIL**
- [ ] **Step 3: Implement** — dizin son kayıtları (`TestResult` + `MockExam`, öğrenci başına) okuyup composer'a verir; paylaşım kapalıysa handler sözleşmeyi çağırmaz (bugünkü `study` deseni).
- [ ] **Step 4: Run — PASS** (filtre `StudyTestDigestComposerTests|StudentPrivacyFilterTests|ChildDashboardEnrichmentTests|ParentAccessRevocationTests`) + solution build 0 hata.
- [ ] **Step 5: Docs** + `git status`.

---

### Task 4: M08'deki etkisiz paylaşımın silinmesi

**Files:**
- Modify: `src/Modules/Study/Domain/StudyDomainModel.cs` (`StudyStudent.Share*With*` ≈830–857, `StudySession`/`TestResult` `IsSharedWith*` ≈83, 461 ve kurucu parametreleri)
- Modify: `src/Modules/Study/Application/StudyProgressFeatures.cs` (≈30, 210–255: sharing sorgu/komut/handler), `StudySessionFeatures.cs` (≈226, 279), `StudyTestFeatures.cs` (≈103), `StudyMockExamFeatures.cs` (≈106), `StudyPolicies.cs` (273, 278 DTO), `StudyContracts.cs`
- Modify: `src/Modules/Study/API/StudyModule.cs` (61–62 uçlar, `UpdateSharingRequest`), Study DI kayıtları
- Create: migration `DropLegacyStudySharing` (Study)
- Test: derleme kırılan fake'ler (`IStudyRepository` uygulayan test sınıfları); `tests/Integration/RealConsentSharingTests.cs` `Legacy_Study_Sharing_Endpoint_Is_Gone` (GET/PUT `/api/study/students/{id}/sharing` → 404)
- Docs: `doc/modules/m08_study.md`, `00_genel_bakis.md` (uç envanteri), `veri_modeli.md`, `doc/architecture/api_versioning.md` (istisna notu: "2026-11-28 M08 sharing uçları sürümsüz kaldırıldı — sahada istemci yok, ILERLEME 'Canlı üretim servisi yok'")

**Interfaces:** Produces: yok (yalnız silme). `StudySessionResponse`/`TestResultResponse` JSON'unda `isSharedWithParent/Teacher` artık yok.

- [ ] **Step 1: Failing integration test** `Legacy_Study_Sharing_Endpoint_Is_Gone` → bugün 200 döndüğü için FAIL.
- [ ] **Step 2: Sil** — alanlar, uçlar, komut/sorgu, DTO alanları; migration sütunları düşürür, Down geri ekler (`boolean NOT NULL DEFAULT false`). `./scripts/check-migration-down.sh` → 0.
- [ ] **Step 3: Run** — `grep -rn "IsSharedWith\|ShareStudyWith\|ShareTestsWith" src/Modules/Study` boş; solution build 0 hata; tüm birim testler PASS; integration testi PASS/SKIP raporu.
- [ ] **Step 4: Docs** + `git status`.

---

### Task 5: Hedef kaydı — seri eşiği korunur, değişmeyen net 402 almaz

**Files:**
- Modify: `src/Modules/Study/API/StudyModule.cs:293` (`UpdateGoalsRequest.StreakThresholdPercent` → `int? = null`)
- Modify: `src/Modules/Study/Application/StudyProgressFeatures.cs:12-19, 85-130`
- Test: `tests/Unit/MembershipGateHandlerTests.cs` (`CapturingStudyRepository`'ye ayarlanabilir `StudyGoal? ActiveGoal` döndüren `GetActiveGoalAsync`)
- Docs: `doc/modules/m08_study.md`, `m17_membership.md`

**Interfaces:** Produces: `UpdateStudyGoalsCommand(..., int? StreakThresholdPercent)`; eşik `command ?? goal?.StreakThresholdPercent ?? 60`; Premium kapısı yalnız `TargetNet`/`TargetScore` değeri mevcut hedeften **farklıysa** (ve null değilse).

- [ ] **Step 1: Failing tests**
```csharp
[Fact] UpdateGoals_NullThreshold_KeepsStoredThreshold()      // ActiveGoal eşik 75 → kayıt sonrası 75
[Fact] UpdateGoals_Free_UnchangedStoredTargetNet_Succeeds()   // ActiveGoal TargetNet 30, komut 30 → IsSuccess, TargetNet 30
[Fact] UpdateGoals_Free_ChangedTargetNet_ReturnsPremiumRequired() // ActiveGoal 30, komut 35 → "study.premium_required"
```
Mevcut `UpdateGoals_Free_WithTargetNet_ReturnsPremiumRequired` (hedef yok) aynen geçmeli.
- [ ] **Step 2: Run — FAIL** (filtre `MembershipGateHandlerTests`)
- [ ] **Step 3: Implement** — mevcut hedefi kapıdan önce yükle.
- [ ] **Step 4: Run — PASS** + `StudyStreakTests` PASS.
- [ ] **Step 5: Docs** + `git status`.

---

### Task 6: PDF indirmede güncel paylaşım denetimi

**Files:**
- Modify: `src/Modules/Reporting/Domain/StudentReport.cs` (`IncludesStudy`, `IncludesTests`)
- Modify: `src/Modules/Reporting/Application/StudentReportFeatures.cs` (üretimde bölümler kaydedilir), `ReportingPolicies.cs:187` (`StudentReportFileAuthorizer`), `ReportingAnalyticsFeatures.cs` (`ReportingErrors.ReportNoLongerShared`)
- Create: migration `AddStudentReportSections` (Reporting; mevcut satırlar `true`)
- Test: Create `tests/Unit/StudentReportDownloadPrivacyTests.cs`
- Docs: `doc/modules/m14_reporting.md`, `veri_modeli.md`, `doc/pages/teacher_reports.md`

**Interfaces:**
- Consumes: Task 2 `StudentReportPrivacyGate.ResolveAsync` → `StudentReportVisibility`.
- Produces: `StudentReportFileAuthorizer(IStudentReportRepository, StudentReportAccessChecker, StudentReportPrivacyGate)`; `ReportingErrors.ReportNoLongerShared = new("reporting.report_not_shared", "Bu rapor artık paylaşılmıyor.")` (aynı kod → uçta 403).

- [ ] **Step 1: Failing tests**
```csharp
[Fact] Download_StudySectionNowHidden_Refused()   // rapor IncludesStudy; indirenin çalışma görünürlüğü Hidden → Failure "reporting.report_not_shared"
[Fact] Download_SectionsStillShared_Allowed()
[Fact] Download_TestsHidden_ButReportHasNoTestSection_Allowed()
[Fact] Download_ByStudentSelf_Allowed()
```
- [ ] **Step 2: Run — FAIL** · **Step 3: Implement** (erişim kontrolü önce, sonra gizlilik) · migration + `./scripts/check-migration-down.sh` → 0.
- [ ] **Step 4: Run — PASS** (filtre `StudentReportDownloadPrivacyTests`) + solution build.
- [ ] **Step 5: Docs** + `git status`.

---

### Task 7: Mobil — ayar modeli, ortak paylaşım kartı, Gizlilik, kayıt akışı

**Files:**
- Modify: `mobile/lib/features/settings/domain/settings_contracts.dart` (`PrivacyLevel` silinir; `UserSettings` dört bayrak; `SettingsRepository.setStudySharing`)
- Modify: `mobile/lib/features/settings/data/models/user_settings_model.dart`, `data/repositories/settings_repository_impl.dart`, `presentation/cubit/settings_cubit.dart` (`setPrivacyLevel` silinir), `presentation/pages/privacy_settings_page.dart`
- Create: `mobile/lib/features/settings/presentation/sharing/study_sharing_logic.dart`, `study_sharing_card.dart`, `sharing_consent_sheet.dart`
- Modify: `mobile/lib/features/auth/presentation/cubit/auth_cubit.dart` (≈139)
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb` (yeni `sharing_*` anahtarları; `p21privacy_standard/limited/hidden*` ve `p21privacy_scope` silinir)
- Test: Create `mobile/test/features/settings/study_sharing_logic_test.dart`, `study_sharing_card_test.dart`; Modify `settings_cubit_test.dart`, `test/core/bloc/cubit_lifecycle_test.dart`, `test/helpers/screen_audit_fixture.dart`
- Docs: `doc/pages/settings_privacy.md`, `doc/architecture/ux_rules.md` (onaylı rıza anahtarı deseni), `doc/architecture/widgets.md`

**Interfaces:**
- Consumes: Task 1 HTTP sözleşmesi.
- Produces:
  - `class StudySharingChoice { final bool studyTeacher, testsTeacher, studyParent, testsParent; bool get teacherOn; bool get parentOn; StudySharingChoice copyWith(...) }` (settings_contracts.dart)
  - `UserSettings.sharing` (`StudySharingChoice`, rızayla AND'li sunucu değeri)
  - `Future<void> SettingsRepository.setStudySharing(String userId, {required StudySharingChoice choice, required String consentVersion})`
  - `Future<void> SettingsCubit.setStudySharing(StudySharingChoice choice)` (başarıda yeniden yükler, hatada eski duruma döner — mevcut davranış)
  - `enum SharingSwitch { studyParent, testsParent, studyTeacher, testsTeacher }`; `enum SharingAudience { parent, teacher }`
  - `SharingToggleResult toggleSharing(StudySharingChoice current, SharingSwitch sw)` → `{StudySharingChoice next, bool needsConsent, SharingAudience? closedAudience}` — `needsConsent` = kişinin iki anahtarı da kapalıyken açma; `closedAudience` = kişinin son açık anahtarı kapandı.
  - `StudySharingCard({required StudySharingChoice value, required bool busy, required SharingPeople people, required ValueChanged<StudySharingChoice> onChanged, required void Function(String message) onToast})` — kişi alt satırını "{ad} · {durum}" / "N öğretmen · {durum}" olarak kendisi kurar; onay gerekiyorsa `showSharingConsentSheet` açar.
  - `class SharingPeople { final List<String> parentNames; final List<String> teacherNames; }` + `Future<SharingPeople> loadSharingPeople(String studentId)` (`ParentRepository.listStudentLinks` → yalnız `isApproved` olanların `parentDisplayName`'i; `MessagingRepository.listStudentTeachers` → `displayName`). Boşsa alt satır "Henüz bağlı velin yok" / "Henüz öğretmenin yok"; anahtarlar yine çalışır.
  - `Future<bool> showSharingConsentSheet(BuildContext context, {required SharingAudience audience, required String what, required String body})` — "Açık rıza metnini oku" → `showLegalText(context, sharing: true)`.

- [ ] **Step 1: Failing tests**
```dart
// study_sharing_logic_test.dart
test('açık kişide ikinci anahtar onay istemez')      // current studyParent:true → toggle testsParent → needsConsent false, next.testsParent true
test('kapalı kişide ilk açılış onay ister')          // hepsi false → toggle studyTeacher → needsConsent true, next == current
test('son açık anahtar kapanınca kişi kapandı')      // studyParent:true only → toggle studyParent → closedAudience parent
// study_sharing_card_test.dart
testWidgets('Onaylıyorum anahtarı açar')             // öğretmen kapalı; switch tap → 'Öğretmenlerin çalışma verilerini görebilecek' görünür; 'Onaylıyorum' → onChanged(studyTeacher:true)
testWidgets('Vazgeç hiçbir şey değiştirmez')         // onChanged çağrılmaz
testWidgets('kapatma onaysız, kişi kapandı bildirimi') // onToast('Velinle paylaşım kapandı')
testWidgets('kişi yoksa alt satır ve anahtarlar')      // people boş → 'Henüz bağlı velin yok · hiçbir şey görmez'; anahtar tap → onay açılır
// settings_cubit_test.dart
test('setStudySharing dört bayrağı repoya geçirir')
```
- [ ] **Step 2: Run — FAIL** `cd mobile && flutter test test/features/settings/`
- [ ] **Step 3: Implement** — repo PUT gövdesi dört bayrak + `consentVersion`; `updateSettings` gövdesinden `privacyLevel` çıkar; Gizlilik sayfası iki `SwitchListTile` ve düzey panelini kaldırıp `StudySharingCard` koyar (bağlantılar, taslak notu, geri çekme ipucu, oturum politikası aynen); kayıt akışı `StudySharingChoice(studyTeacher: t, testsTeacher: t, studyParent: p, testsParent: p)` gönderir. Gizlilik sayfası kişileri `loadSharingPeople` ile yükler (öğrenci kimliği oturumdan).
- [ ] **Step 4: Run — PASS**; `flutter analyze` temiz.
- [ ] **Step 5: Docs** + `git status`.

---

### Task 8: Mobil — Hedefler sayfası (H1)

**Files:**
- Modify: `mobile/lib/features/study/domain/study_contracts.dart` (`StudyGoal.streakThresholdPercent` (int, varsayılan 60); `StudySharing`, `getSharing`, `updateSharing` silinir), `data/models/study_models.dart`, `data/repositories/study_repository_impl.dart`
- Create: `mobile/lib/features/study/presentation/goals/goal_editor_logic.dart`, `goal_card.dart`
- Modify (yeniden yazılır): `mobile/lib/features/study/presentation/pages/student_goals_overview_page.dart`
- Delete: `mobile/lib/features/study/presentation/pages/study_goals_page.dart` (+ yalnız ona ait ARB anahtarları)
- Modify: `mobile/lib/core/routing/app_router.dart` (`/study/goals` → `redirect: '/student/goals-overview'`), `route_access.dart`
- Test: Create `mobile/test/features/study/goals/goal_editor_logic_test.dart`, `student_goals_page_test.dart`; Study fake'leri (`getSharing/updateSharing` kaldırılır)
- Docs: `doc/pages/study_student.md`, `00_pages_index.md`, `doc/roles/ogrenci.md`, `ogrenci_ux.md`

**Interfaces:**
- Consumes: Task 7 `StudySharingCard`, `SharingPeople`/`loadSharingPeople`, `SettingsCubit.setStudySharing`; Task 5 sunucu davranışı (mobil eşik göndermez, Kaydet kayıtlı `targetNet`'i aynen gönderir).
- Produces:
  - `const GoalBounds daily = (min: 10, max: 480, step: 5)`, `weekly = (60, 3000, 30)`, `net = (1, 120, 1)`; `int stepGoal(int value, int delta, GoalBounds b)` (sınıra kırpar)
  - `int streakMinutes(int dailyMinutes, int percent)` = `(daily * percent / 100).ceil()`
  - `GoalCard` (başlık, değer, kalem 44px, ilerleme + açıklama + oran, yerinde düzenleyici; aynı anda tek kart açık — sayfa `editing` durumunu tutar)

- [ ] **Step 1: Failing tests**
```dart
test('günlük adım 5, 10–480 arası kırpılır')   // stepGoal(480, +5, daily) == 480; stepGoal(10, -5, daily) == 10
test('seri ipucu gerçek eşiği kullanır')        // streakMinutes(60, 60) == 36; streakMinutes(65, 75) == 49
testWidgets('kalem → + → Kaydet günlük 65 gönderir, diğer hedefler aynen')
  // fake repo updateGoals(dailyGoalMinutes:65, weeklyGoalMinutes:360, targetNet:30) bir kez
testWidgets('ücretsiz üyede net kartı kilitli ve Premium\'a geç görünür')
testWidgets('aynı anda tek düzenleyici açık')
testWidgets('/study/goals /student/goals-overview\'a yönlenir')
```
- [ ] **Step 2: Run — FAIL** `flutter test test/features/study/goals/`
- [ ] **Step 3: Implement** — tuvaldeki `StudentGoalsOverview` düzeni: üç `GoalCard` (Günlük: bugünkü dk/hedef "Bugün X kaldı"/"Bugün hedefe ulaştın"; Haftalık: "Haftalık hedef koy" anahtarı, yoksa "Haftalık hedef koymadın. Bu hafta şimdiye kadar … çalıştın."; Deneme neti: `dashboard.lastTest.net`, "Son deneme N net · K net kaldı"/"Son denemede hedefe ulaştın", ücretsizde kilit hapı + açıklama + "Premium'a geç" → `/membership/paywall`), ardından `StudySharingCard` (`SettingsCubit` + `loadSharingPeople`). Kaydet başarısında koyu SnackBar ("Günlük hedef kaydedildi" vb.).
- [ ] **Step 4: Run — PASS**; `flutter analyze` temiz.
- [ ] **Step 5: Docs** + `git status`.

---

### Task 9: Mobil — veli deneme kartı ve "Paylaşılmıyor" durumları + son doğrulama

**Files:**
- Modify: `mobile/lib/features/parent/domain/parent_contracts.dart` (`ChildTests`, `ChildTestItem`, `ChildDashboard.tests`), `data/models/parent_models.dart`
- Modify: `mobile/lib/features/reporting/domain/*` + `data/repositories/reporting_repository_impl.dart:75-125` (`StudentStudyAnalysis`, `StudentPerformance`), `presentation/cubit/student_report_cubit.dart` (`isStudyShared`, `isTestsShared`), `presentation/pages/student_analysis_page.dart`
- Modify: `mobile/lib/features/progress/domain/progress_contracts.dart` (`ProgressOverview.isShared`, varsayılan true), `data/repositories/progress_repository_impl.dart`, `presentation/pages/progress_overview_page.dart`
- Modify: `mobile/lib/features/parent/presentation/pages/parent_child_detail_page.dart` (çalışma kartı, yeni `_ChildTestsCard`, `_ChildProgressSection`)
- Create: `mobile/lib/shared/widgets/not_shared_card.dart`
- Test: `test/helpers/fake_reporting_repository.dart`, `fake_parent_repository.dart`, `fake_progress_repository.dart`, `test/features/reporting/reporting_cubit_test.dart`, `test/features/parent/parent_cubit_test.dart`; Create `test/features/parent/child_detail_sharing_test.dart`
- Docs: `doc/pages/parent.md`, `teacher_reports.md`, `progress_overview.md`, `doc/roles/veli.md`, `ogretmen.md`, `doc/architecture/widgets.md`

**Interfaces:**
- Consumes: Task 2 yanıt biçimleri, Task 3 `tests` alanı.
- Produces:
  - `NotSharedCard({required String title, required IconData icon, required String message})`
  - `ChildTests({required bool isShared, required List<ChildTestItem> items})`, `ChildTestItem({required String title, required double net, required DateTime takenOnUtc})`
  - `StudentStudyAnalysis({required bool isStudyShared, required bool isTestsShared, required List<StudentStudyWeek> weeks})`; `StudentPerformance({required bool isShared, required List<StudentPerformanceMonth> months})`

- [ ] **Step 1: Failing tests**
```dart
test('dashboard tests alanı ayrıştırılır')            // {tests:{isShared:true, items:[{title:'TYT · Genel deneme', net:78.5, takenOnUtc:...}]}}
test('rapor cubit paylaşım bayraklarını taşır')         // fake analysis isStudyShared:false → state.isStudyShared false
testWidgets('deneme kapalı: Ders bazlı net ve Deneme sonuçları yerine paylaşılmıyor kartı')
  // find.text('Elif deneme sonuçlarını seninle paylaşmıyor.') bir kez; '0 dk' yok
testWidgets('hepsi açık: Deneme sonuçları en çok 5 satır, net ve tarih')
```
- [ ] **Step 2: Run — FAIL** `flutter test test/features/parent/ test/features/reporting/`
- [ ] **Step 3: Implement** — veli çocuk detayı tuvaldeki sıra: Bireysel çalışma, Haftalık çalışma (çalışma kapalıysa ikisi yerine tek `NotSharedCard`), Ders bazlı net + Deneme sonuçları ("Son 5"; deneme kapalıysa tek `NotSharedCard`), sonra mevcut kartlar. `StudentAnalysisPage` ve `ProgressOverviewPage` öğretmen/veli kapsamında gizli türü `NotSharedCard` ile gösterir; öğrencinin kendi görünümü değişmez.
- [ ] **Step 4: Run — PASS**
- [ ] **Step 5: Son doğrulama**
  - `dotnet build EgitimUssu.slnx -warnaserror --no-incremental --nologo` → 0 uyarı/0 hata
  - `dotnet test EgitimUssu.slnx --nologo` → başarısız 0 (Docker yoksa atlanan integration sayısını raporla)
  - `./scripts/check-migration-down.sh` → 0
  - `cd mobile && flutter analyze && flutter test` → temiz / başarısız 0
  - `grep -rn "PrivacyLevel\|StudyPrivacyLevel" src mobile/lib --include="*.cs" --include="*.dart" | grep -v Migrations` → boş
- [ ] **Step 6: Docs** + `git status` (commit yok; kullanıcıya özet).

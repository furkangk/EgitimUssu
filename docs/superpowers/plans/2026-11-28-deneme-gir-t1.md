# Deneme gir T1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/study/test` ekranını onaylanan T1 tasarımına çevirmek: tür segmenti, katalog çipleri, −/+ sayaçlar, canlı net, aranabilir sınav listesi + "Diğer" ile her öğrenciye uyan genel deneme, kayıt sonrası özet ve "önceki" karşılaştırması.

**Architecture:** Hesap/doğrulama/katalog saf Dart'ta (`exam_catalog.dart`, `test_entry_logic.dart`); ekran `StatefulWidget` + küçük odaklı widget dosyaları; veri katmanına üç yeni `StudyRepository` metodu (mevcut imzalar değişmez); backend'e tek okuma ucu (`GET mock-exams`).

**Tech Stack:** Flutter (dio, get_it `injector`, flutter_bloc `AuthCubit`), .NET 9 (CQRS query + minimal API), xUnit.

**Spec:** `docs/superpowers/specs/2026-11-28-deneme-gir-t1-design.md` — her görevden önce oku; metinler (copy) ve değerler oradan birebir alınır.

## Global Constraints

- Çalışma dizini: `/Users/furkan/Projects/EgitimUssu/.claude/worktrees/deneme-gir-t1` (dal `feat/deneme-gir-t1`). **Commit atma** — kullanıcı karar verecek; her görevin sonunda yalnız testleri çalıştır.
- Kabuk dizini her komutta sıfırlanabilir: mutlak yol ya da `cd <worktree>/mobile && …` kullan.
- Mobil taban: `flutter analyze` temiz, `flutter test` 988/988. Görev sonunda ikisi de yeşil olmalı (`test/shared/all_pages_layout_test.dart` `/study/test`'i çizer).
- UI işinde önce oku: `doc/architecture/{design_system,widgets,ux_rules,anti_patterns,animations,accessibility}.md`.
- Renkler `AppColors`'tan: `primary #082B4F`, `primaryLight #EAF2FB`, `background #F7F9FC`, `border #E5E7EB`, `divider #F0F2F5`, `successText #127A5B`, `successSurface #E8F8F4`, `error`, `textSecondary #6B7280`, `tabBackground #F3F5F8`. Doğru çubuğu `#127A5B`, yanlış `#E5484D`, boş `#CBD2DC`.
- Kartlar beyaz, radius 16, 1px `border`; **sol renk şeridi yok, degrade yok, ⋯ menü yok, alttan açılan seçenek sayfası yok** (yerinde açılır). Dokunma hedefi ≥ 44 px. Font Inter (tema).
- Sayfada başlık metni yok; kabuk `RoleScaffold(semanticTitle: 'Deneme Gir', …)`; alt menü/uygulama içi geri yok; sistem geri engellenmez (`PopScope` kullanma).
- Metinler Türkçe ve sabit (mevcut dosya düzeni gibi ARB'ye taşınmaz).
- Kamu yüzü korunur: `TestEntryPage({super.key, required String studentId, String? initialSubject, String? initialType})` ve `test_entry_page.dart` içinde `const String kTestTypeTopic = 'Topic';` (D2b dalıyla birleşme için birebir).
- "Yanlış götürmez" backend'e `kNoPenaltyDivisor = 2147483647` olarak gider; `ExamPenalty` ve `recordTest` imzası değişmez.

## Review Focus

- Katalog boşken ve `initialSubject` katalogda yokken: o ders seçili çip olarak görünür, kayıt o adla yapılır (Task 4 testi).
- Sayı kutusuna rakam dışı / 3 haneden uzun yapıştırma: yalnız rakamlar, en çok 3 hane kalır (Task 2 `sanitizeCount` testi).
- Sınav değiştirip geri dönünce o sınava girilmiş doğru/yanlışlar korunur (sınav kodu başına ayrı değer haritası; Task 4 testi).
- Geçmiş gün seçilince `takenOnUtc` o günün yerel 12:00'si, bugün seçiliyse "şimdi" (Task 2 testi).
- Kaydet'e art arda iki dokunuş tek istek gönderir (Task 4 testi).

---

### Task 1: Backend — deneme listesi ucu

**Files:**
- Modify: `src/Modules/Study/Application/StudyMockExamFeatures.cs` (query + handler + response)
- Modify: `src/Modules/Study/Application/StudyContracts.cs:168` civarı (`IStudyRepository.ListMockExamsAsync`)
- Modify: `src/Modules/Study/Infrastructure/StudyRepository.cs` (EF sorgusu)
- Modify: `src/Modules/Study/API/StudyModule.cs:53` civarı (GET eşlemesi)
- Modify (fake'ler derlensin diye): `tests/Unit/MembershipGateHandlerTests.cs`, `tests/Unit/StudySessionRecoveryHandlerTests.cs`, `tests/Unit/TestResultScoringIntegrityTests.cs`
- Test: `tests/Unit/MockExamListTests.cs` (yeni)
- Docs: `doc/modules/m08_study.md`, `doc/modules/00_genel_bakis.md` (uç envanteri; "Güncelleme: 2026-11-28")

**Interfaces:**
- Produces (HTTP): `GET /api/study/students/{studentId}/mock-exams?examType={string?}&limit={int?}` → `200 [{ "id", "examType", "takenOnUtc", "totalNet" }]`, `TakenOnUtc` azalan.
- Produces (C#): `public sealed record ListMockExamsQuery(Guid StudentId, string? ExamType, int? Limit) : IQuery<Result<IReadOnlyList<MockExamSummaryResponse>>>, IStudentScopedRequest;` · `public sealed record MockExamSummaryResponse(Guid Id, string ExamType, DateTime TakenOnUtc, decimal TotalNet);` · `Task<IReadOnlyList<MockExam>> ListMockExamsAsync(Guid studentId, string? examType, DateTime? fromUtc, int limit, CancellationToken cancellationToken);`

- [ ] **Step 1: Failing tests** — `tests/Unit/MockExamListTests.cs`, mevcut fake desenleriyle (bkz. `MembershipGateHandlerTests.cs` — `StudyMembershipResolver` ve saat nasıl kuruluyor):
  - `List_ReturnsNewestFirst_FilteredByExamTypeCaseInsensitive`: TYT (1 Kas), TYT (20 Kas), LGS (25 Kas) → `examType: "tyt"` ile 2 kayıt, ilki 20 Kas.
  - `List_ClampsLimit`: `Limit = 0` → 1 kayıt döner; `Limit = 500` → en çok 100; `Limit = null` → en çok 20 (fake'e 25 kayıt).
  - `List_FreeTier_ClampsTo30Days`: Free üyelikte 40 gün önceki kayıt dönmez, Premium'da döner (`MembershipGate.ClampFrom` ile aynı kural).
- [ ] **Step 2: Run** `dotnet test tests/Unit --filter MockExamListTests` → derleme hatası/FAIL.
- [ ] **Step 3: Implement** query/handler (`ListTestResultsQueryHandler` deseni: `_membership.CurrentTierAsync` → `MembershipGate.ClampFrom(tier, null, _clock.UtcNow)`; limit `Math.Clamp(limit ?? 20, 1, 100)`), repository (`AsNoTracking`, `StudentId` eşit, `examType` verilirse `ExamType.ToUpper() == examType.Trim().ToUpper()`, `fromUtc` alt sınır, `OrderByDescending(TakenOnUtc)`, `Take(limit)`), endpoint (`ListMockExamsAsync(Guid studentId, string? examType, int? limit, IQueryDispatcher, CancellationToken)` → `Results.Ok(items)`; `.WithSummary("Öğrencinin deneme sınavlarını listeler (yeniden eskiye)")`). Üç test fake'ine `ListMockExamsAsync` ekle (boş liste döner).
- [ ] **Step 4: Run** `dotnet build` + `dotnet test tests/Unit` + `dotnet test tests/Architecture` → PASS. (Integration testleri Docker ister; çalışıyorsa `dotnet test tests/Integration --filter AuthorizationCoverage` de çalıştır, değilse raporda belirt.)
- [ ] **Step 5: Docs** — m08'e uç satırı + davranış (Free 30 gün, limit), 00_genel_bakis uç envanterine satır; tarihleri güncelle.

---

### Task 2: Mobil — sınav kataloğu ve saf giriş mantığı

**Files:**
- Create: `mobile/lib/features/study/domain/exam_catalog.dart`
- Create: `mobile/lib/features/study/presentation/test_entry/test_entry_logic.dart`
- Test: `mobile/test/features/study/domain/exam_catalog_test.dart`, `mobile/test/features/study/presentation/test_entry/test_entry_logic_test.dart`

**Interfaces (Produces):**
```dart
// exam_catalog.dart
class ExamSection { const ExamSection(this.name, this.questions); final String name; final int questions; }
class ExamDef {
  const ExamDef({required this.code, required this.group, required this.label, required this.short, required this.keywords, required this.divisor, required this.sections});
  final String code, group, label, short, keywords; final int? divisor; final List<ExamSection> sections;
  int get totalQuestions;
}
class ExamGroup { const ExamGroup(this.name, this.exams); final String name; final List<ExamDef> exams; }
const String kOtherExamCode = 'OTHER';
const List<ExamDef> kExamCatalog; // spec §4 tablosu, aynı sıra
ExamDef? examByCode(String code);
String foldTr(String text);                    // küçük harf + ı/İ→i, ş→s, ğ→g, ü→u, ö→o, ç→c, â→a, î→i
List<ExamGroup> searchExamGroups(String query); // katalog sırasında gruplar; boş gruplar düşer; boş sorgu = hepsi

// test_entry_logic.dart
enum EntryKind { topic, branch, general }
EntryKind entryKindFromType(String? type);     // Topic→topic, Branch|Subject→branch, General→general, diğer/null→topic
const int kNoPenaltyDivisor = 2147483647;
int? divisorForTargetExam(String targetExam);  // LGS→3, School|YDS→null, diğer→4 (büyük/küçük harf duyarsız)
String defaultExamCodeFor(String targetExam);  // LGS→'LGS', TYT|AYT→'TYT', YDS→'YDS', diğer→kOtherExamCode
String sanitizeCount(String raw);              // yalnız rakam, en çok 3 hane
int parseCount(String raw);                    // boş/geçersiz → 0
class NetCalc { const NetCalc({required this.q, required this.d, required this.y, required this.b, required this.over, required this.net}); final int q, d, y, b; final bool over; final double net; }
NetCalc calcNet(String q, String d, String y, int? divisor); // b = max(0, q-d-y); over = d+y>q; net = divisor==null ? d : d - y/divisor
String ruleText(int? divisor);
String formatNet(double value);                // 2 ondalık, Türkçe virgül, sondaki sıfırlar yok, eksi '−'
class EntrySection { const EntrySection({required this.name, this.q = '', this.d = '', this.y = ''}); final String name, q, d, y; EntrySection copyWith({String? q, String? d, String? y}); }
class EntryStatus { const EntryStatus(this.message, {required this.ok, this.isError = false}); final String message; final bool ok; final bool isError; }
EntryStatus singleStatus({required String? subject, required NetCalc calc, required DateTime date, required DateTime today});
EntryStatus generalStatus({required List<EntrySection> sections, required int? divisor, required DateTime date, required DateTime today});
DateTime takenOnUtcFor(DateTime pickedDay, DateTime now); // aynı gün → now.toUtc(); değilse DateTime(y,m,d,12).toUtc()
String trDayLabel(DateTime day, DateTime today);        // 'Bugün' | 'Dün' | '28 Kasım'
({String text, bool up})? comparisonOf(double net, double? previous); // null previous → null; '+1,75 net · önceki 12,5' / '−2 net · önceki 15'
```
Durum metinleri spec §2.5'ten birebir.

- [ ] **Step 1: Failing tests** (değerler önceki prototip koşusundan):
  - `calcNet('20','15','3',4)` → `b=2, net=14.25`, `formatNet` → `'14,25'`; `calcNet('20','14','3',3).net` → `formatNet` `'13'`; `calcNet('20','16','2',null).net == 16`.
  - Bölüm toplamları: TYT örneği `[32/5, 14/3, 24/6, 11/4]` (soru 40/20/40/20, bölen 4) toplam `formatNet` → `'76,5'`; LGS `[16/2,12/4,15/3,8/1,9/0,7/2]` (bölen 3) → `'63'`; KPSS `[24/3,18/6,19/4,12/3,6/2,4/1]` (bölen 4) → `'78,25'`; okul `[15/3,12/5,14/2,8/1]` (bölen null) → `'49'`.
  - `formatNet(-2) == '−2'`, `formatNet(10.666) == '10,67'`.
  - `sanitizeCount('1a2b34') == '123'`; `parseCount('') == 0`.
  - `ruleText(4) == '4 yanlış 1 doğruyu götürür'`, `ruleText(null) == 'Yanlışlar neti düşürmez'`.
  - `divisorForTargetExam('LGS') == 3`, `('School') == null`, `('yds') == null`, `('TYT') == 4`, `('None') == 4`; `defaultExamCodeFor('AYT') == 'TYT'`, `('School') == 'OTHER'`.
  - `entryKindFromType('Subject') == EntryKind.branch`, `(null) == EntryKind.topic`.
  - `singleStatus`: ders null → `'Dersi seç.'` ok=false; 20/15/3 → `'20 soru · 15 doğru · 3 yanlış · 2 boş'` ok; 10/8/5 → taşma mesajı isError; ileri tarih → `'İleri bir tarih seçilemez.'` isError.
  - `generalStatus`: boş liste → `'Denemedeki en az bir dersi ekle.'`; `[Geometri q:'' ]` → `'Geometri için soru sayısını gir.'`; taşma önce gelir; hepsi boş → `'Bölüm sonuçlarını gir.'`; geçerli → `'Toplam 120 soru · 76,5 net'`.
  - `takenOnUtcFor(DateTime(2026,11,27), DateTime(2026,11,28,15,40))` == `DateTime(2026,11,27,12).toUtc()`; aynı gün → `now.toUtc()`.
  - `trDayLabel`: bugün `'Bugün'`, dün `'Dün'`, 3 Kasım `'3 Kasım'`.
  - `comparisonOf(14.25, 12.5)` → `('+1,75 net · önceki 12,5', up: true)`; `comparisonOf(13, 15)` → `('−2 net · önceki 15', up: false)`; previous null → null.
  - Katalog: 17 sınav + kod benzersiz; `examByCode('TUS')!.totalQuestions == 200`; `searchExamGroups('kpss')` tek grup 3 sınav; `('yks')` → TYT, AYT×3, YDT; `('dil')` → YDT + YDS, e-YDS, YÖKDİL; `('msu')` → MSÜ; `('yökdil')` → YÖKDİL; `('burs')` → İOKBS; `('xyz')` → boş; `('')` → 6 grup.
- [ ] **Step 2: Run** `cd mobile && flutter test test/features/study/domain/exam_catalog_test.dart test/features/study/presentation/test_entry/test_entry_logic_test.dart` → FAIL.
- [ ] **Step 3: Implement** iki dosyayı (Flutter import'u yok; yalnız Dart).
- [ ] **Step 4: Run** aynı komut → PASS; `flutter analyze` temiz.

---

### Task 3: Mobil — veri katmanı

**Files:**
- Modify: `mobile/lib/features/study/domain/study_contracts.dart` (modeller + `StudyRepository`'ye 3 metot; **mevcut imzalara dokunma** — test fake'leri `noSuchMethod` ile yeni metotları tolere eder, imza değişikliğini tolere etmez)
- Modify: `mobile/lib/features/study/data/repositories/study_repository_impl.dart` (HTTP + `_mock` modu)
- Modify (gerekirse): `mobile/lib/features/study/data/models/study_models.dart` (JSON eşleme, mevcut `TestResult` eşlemesini yeniden kullan)
- Test: `mobile/test/features/study/data/study_mock_exam_repository_test.dart` (`test/features/pagination/cursor_pagination_test.dart`'taki `HttpClientAdapter` sahte deseni)

**Interfaces (Produces):**
```dart
class MockExamSectionInput { const MockExamSectionInput({required this.subject, this.testName, required this.totalQuestions, required this.correct, required this.wrong, required this.blank, required this.penaltyDivisor}); final String subject; final String? testName; final int totalQuestions, correct, wrong, blank, penaltyDivisor; }
class MockExamSummary { const MockExamSummary({required this.id, required this.examType, required this.takenOnUtc, required this.totalNet}); final String id, examType; final DateTime takenOnUtc; final double totalNet; }
class MockExamResult { const MockExamResult({required this.id, required this.examType, required this.takenOnUtc, required this.totalNet, required this.sections}); final String id, examType; final DateTime takenOnUtc; final double totalNet; final List<TestResult> sections; }
// StudyRepository:
Future<MockExamResult> createMockExam(String studentId, {required String examType, required DateTime takenOnUtc, required List<MockExamSectionInput> sections});
Future<List<MockExamSummary>> listMockExams(String studentId, {String? examType, int limit = 5});
Future<List<TestResult>> listRecentTests(String studentId, {String? subject, String? topic, int limit = 20});
```

- [ ] **Step 1: Failing tests** (sahte adaptör istekleri kaydeder):
  - `createMockExam` → `POST {base}/students/s1/mock-exams`, gövde `{examType:'TYT', takenOnUtc:<iso utc>, subjects:[{subject:'Türkçe', testName:'TYT Deneme 5', totalQuestions:40, correct:32, wrong:5, blank:3, penaltyDivisor:4}]}`; yanıttaki `totalNet` 76.5 ve `subjects` → `sections` eşlenir.
  - `listMockExams('s1', examType:'TYT', limit:5)` → `GET {base}/students/s1/mock-exams` query `examType=TYT&limit=5`; dizi yanıtı `MockExamSummary` listesine.
  - `listRecentTests('s1', subject:'Matematik', topic:'Türev', limit:20)` → `GET {base}/students/s1/test-results` query `subject, topic, limit`; `{items:[…], nextCursor:null}` yanıtından `TestResult` listesi. `topic` null ise query'de yok.
  - `_mock` modunda üçü ağ çağırmadan makul değer döner (`createMockExam` netleri `correct - wrong/penaltyDivisor` ile toplar; listeler boş).
- [ ] **Step 2: Run** `cd mobile && flutter test test/features/study/data/study_mock_exam_repository_test.dart` → FAIL.
- [ ] **Step 3: Implement** (`_base` ve `_apiClient` kullanım deseni dosyadaki `recordTest`/`listTestsPage` gibi).
- [ ] **Step 4: Run** test → PASS; `flutter analyze`; `flutter test` tamamı yeşil (fake'ler kırılmadı).

---

### Task 4: Mobil — Deneme gir ekranı

**Files:**
- Rewrite: `mobile/lib/features/study/presentation/pages/test_entry_page.dart` (durum + yükleme + kayıt; `kTestTypeTopic` burada)
- Create (`mobile/lib/features/study/presentation/test_entry/`): `entry_parts.dart` (kart, çip — seçili/normal/kesikli ekle —, segment, `CountStepperRow`, `InlineNameField`), `exam_picker.dart` (yerinde açılan aranabilir liste), `sections_card.dart` (bölüm satırları + Diğer ekleme alanı + toplam), `entry_summary_view.dart`
- Modify: `mobile/lib/core/routing/app_router.dart:230` — `/study/test` builder'ına D2b ile **birebir aynı** iki satır: `initialSubject: state.uri.queryParameters['subject'],` ve `initialType: state.uri.queryParameters['type'],`
- Test: `mobile/test/features/study/presentation/test_entry/test_entry_page_test.dart`
- Docs: `doc/pages/study_student.md` (Deneme gir bölümü yeniden), `doc/roles/ogrenci.md` (deneme girişi: sınav listesi + Diğer + özet), gerekiyorsa `doc/pages/00_pages_index.md`; tarih 2026-11-28.

**Interfaces:**
- Consumes: Task 2'nin tüm sembolleri; Task 3'ün `createMockExam`, `listMockExams`, `listRecentTests`; mevcut `recordTest`, `listSubjects`, `createSubject`, `addTopic`; `StudentRepository.getByUser(userId)` (`targetExam`); oturum: `context.read<AuthCubit>().state.session!.userId` (bkz. `student_profile_edit_page.dart:41`).
- Davranış ve metinler: spec §2, §5, §6, §7 birebir. Sayı kutuları sınav kodu başına ayrı değer haritasında (`Map<String, List<EntrySection>>`), Diğer bölümleri ayrı listede. Sayaç kutusu `TextEditingController` −/+ ile senkron, `inputFormatters` ile `sanitizeCount`.

- [ ] **Step 1: Failing widget tests** (injector'a sahte `StudyRepository` (`noSuchMethod` deseni) ve `StudentRepository`; `AuthCubit` sağlanır — mevcut sayfa testlerindeki kurulumu örnek al, örn. `test/features/study/presentation/pages/student_calendar_page_test.dart`):
  1. Varsayılan açılış (targetExam `TYT`, katalog Matematik[Türev, İntegral], Fizik): "Konu testi" seçili; Soru `+` 20 kez değil — kutuya `20`, Doğru `15`, Yanlış `3` yaz → Boş `2`, net `14,25`, kural `4 yanlış 1 doğruyu götürür`, durum `20 soru · 15 doğru · 3 yanlış · 2 boş`; `−`/`+` değeri bir değiştirir. Sayfada "Deneme gir" metni **yok**.
  2. Ders seçilmeden Kaydet pasif, durum `Dersi seç.`; `initialSubject: 'Geometri'` (katalogda yok) → seçili "Geometri" çipi, kayıt `subject: 'Geometri'` ile. "Yeni ders" → `Kimya` yaz → Ekle → `createSubject(name:'Kimya')` çağrılır ve Kimya seçili olur; "Yeni konu" → `addTopic` çağrılır ve konu seçili olur.
  3. Konu kaydı: Matematik + Türev + 20/15/3 → `recordTest(testType:'Topic', topic:'Türev', penaltyDivisor:4, totalQuestions:20, blank:2)`; sahte `listRecentTests` önceki Topic Türev net 12.5 döner → özet `Test kaydedildi`, `14,25`, hap `+1,75 net · önceki 12,5`; "Tamam" sayfayı kapatır. Kaydet'e iki kez hızlı dokunuş → `recordTest` bir kez.
  4. `initialType: 'General'`, targetExam `LGS` → "Genel deneme" seçili, alan `LGS` / `6 bölüm · 90 soru`, kural `3 yanlış 1 doğruyu götürür`; "Süre (dk)" **görünmez**.
  5. Sınav listesi: alana dokun → "Sınav ara" görünür; `kpss` yaz → 3 KPSS satırı; `xyz` → `“xyz” listede yok. Diğer'i seçip dersleri kendin ekleyebilirsin.` + "Diğer" satırı; temizle, `TUS` seç → liste kapanır, alan `TUS` / `2 bölüm · 200 soru`. TYT'ye girilmiş değerler TUS'a geçip TYT'ye dönünce korunur.
  6. Diğer: bölüm yok → `Denemedeki dersleri ekle` + katalog çipleri; "Matematik" ekle, "Yeni ders" → `Geometri` yaz → Ekle; aynı adı tekrar ekleyememe; `Geometri dersini çıkar` ile çıkar; "Götürmez" seç → kural `Yanlışlar neti düşürmez`. Geçerli Diğer kaydı → `createMockExam(examType:'OTHER', sections[0].penaltyDivisor: kNoPenaltyDivisor)`; özette hap yok.
  7. TYT kaydı (değerler spec örneği) → `createMockExam(examType:'TYT', 4 bölüm, penaltyDivisor:4, testName: girilen ad)`; sahte `listMockExams` önceki 72.25 → hap `+4,25 net · önceki 72,25`; "Yeni sonuç gir" → form, tür Genel ve TYT korunur, doğru/yanlış boş.
  8. Kayıt hatası (`ApiException('Sunucu hatası')`) → durum satırında mesaj, form ekranı kalır. Katalog yükleme hatası → `ErrorStateView` + "Tekrar dene" → ikinci denemede form gelir. Profil yükleme hatası → `targetExam = 'None'` ile form gelir (kural 4).
- [ ] **Step 2: Run** `cd mobile && flutter test test/features/study/presentation/test_entry/test_entry_page_test.dart` → FAIL.
- [ ] **Step 3: Implement** ekranı ve parçaları; router satırları.
- [ ] **Step 4: Run** test → PASS; ardından `flutter analyze` temiz ve `flutter test` tamamı yeşil (özellikle `test/shared/all_pages_layout_test.dart`; ekran yükleme hatasında çökmemeli).
- [ ] **Step 5: Docs** güncelle.

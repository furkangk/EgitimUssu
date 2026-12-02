# Çalışma analizi AN3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `StudentAnalysisPage`'i AN3 tasarımına (tek etkileşimli grafik + derslerde aylık net oranı + tek satır PDF) çevirmek.

**Architecture:** Saf hesaplar `reporting/presentation/analysis/analysis_logic.dart`'ta (kova üretme, ortalama, ders eğilimi);
üç widget dosyası (grafik kartı, ders kartı, PDF satırı) kendi seçim durumunu tutar; sayfa `StudentReportCubit`'i
`from` ile yükler ve durumları seçer. Backend değişmez.

**Tech Stack:** Flutter, flutter_bloc (Cubit), go_router, intl `DateFormat`, ARB (`app_tr.arb` şablon + `app_en.arb`).

**Spec:** `docs/superpowers/specs/2026-12-02-calisma-analizi-an3-design.md`

## Global Constraints

- Çalışma `main` dalında; commit yalnız kullanıcı isteyince. `pubspec.lock` ve üretilmiş eklenti dosyaları commit'lenmez.
- Aynı çalışma alanında paralel oturum var (Profil PR2, Ödev detayı ÖDD1): ARB'ye anahtarlar `perf_` bloğunun hemen
  arkasına değil, `share_reportBlocked` girdisinden sonra eklenir; dokunmadan önce dosya yeniden okunur.
- Renkler yalnız `AppColors` token'larından; metin kontrastı ≥ 4.5:1 (gri etiketler `textSecondary`/`textBody`).
- Dokunma hedefleri ≥ 44 px; ikon düğmelerde `Semantics`/`tooltip`.
- `delta` (hâkimiyet puanı farkı) ekranda kullanılmaz; fark iki ayın oranından.

## Review Focus

- Ayın son günü / yılbaşı: `now = 2027-01-03` → 6 ay penceresi Ağu 2026–Oca 2027, hafta penceresi yıl sınırını aşar (Task 1 testi).
- Sunucu çalışmasız haftayı döndürmez → o hafta 0 (Task 1 testi).
- Çalışma paylaşılmıyor ama deneme paylaşılıyor → yalnız Test ölçüsü, not satırı (Task 3 testi).
- `402` sonrası satır "Plus'a geç"e döner; `403` hata SnackBar'ı olur, Plus göstermez (Task 2 + Task 3 testi).
- Bu ay testi olmayan ders "—" ve "son sonuç" alt satırıyla listelenir, fark hapı yok (Task 1 testi).

---

### Task 1: Saf analiz hesapları

**Files:**
- Create: `mobile/lib/features/reporting/presentation/analysis/analysis_logic.dart`
- Test: `mobile/test/features/reporting/analysis_logic_test.dart`

**Interfaces — Produces:**
- `enum AnalysisMetric { minutes, sessions, tests }`, `enum AnalysisRange { weeks, months }`
- `class AnalysisBucket { DateTime start; int minutes; int sessions; int tests; bool isCurrent; int valueOf(AnalysisMetric m) }`
- `List<AnalysisBucket> weeklyBuckets(List<StudentStudyWeek> weeks, DateTime now, {int count = 8})` — Pazartesi hizalı, eskiden yeniye, son = bu hafta, eksik hafta 0.
- `List<AnalysisBucket> monthlyBuckets(List<StudentStudyWeek> weeks, DateTime now, {int count = 6})` — ay = `weekStart` ayı.
- `double completedAverage(List<AnalysisBucket> b, AnalysisMetric m)` — son kova hariç ortalama; kova yoksa 0.
- `List<AnalysisMetric> availableMetrics({required bool studyShared, required bool testsShared})`
- `DateTime analysisFrom(DateTime now)` → `DateTime(now.year, now.month - 5, 1)`
- `class SubjectMonth { int year; int month; int percent; int testCount }`
- `class SubjectTrend { String subject; List<SubjectMonth?> months /* 3: önce-önceki, önceki, bu */; SubjectMonth? current; SubjectMonth? previous; int? deltaPoints; SubjectMonth? lastEarlier }`
- `List<SubjectTrend> subjectTrends(List<StudentPerformanceMonth> perf, DateTime now)` — sıra: bu ayı olan önce, bu ayın test sayısı azalan, ad.

- [x] **Step 1: Failing tests** (`now = DateTime(2026, 11, 26, 15)`):
  - `weeklyBuckets 8 hafta, son kova 23 Kas ve isCurrent, eksik hafta 0` — girdi 5 Eki…23 Kas'tan 19 Eki'si eksik; `starts.first == DateTime(2026,10,5)`, `buckets[2].minutes == 0`.
  - `monthlyBuckets 6 ay Haz–Kas, ay = hafta başlangıcının ayı` — 26 Eki haftası Ekim'e, 2 Kas haftası Kasım'a.
  - `yıl sınırı` — `now = DateTime(2027,1,3)`: hafta son kovası `DateTime(2026,12,28)`, ay kovaları Ağu 2026…Oca 2027.
  - `completedAverage son kovayı saymaz` — [10, 20, 99] → 15.
  - `availableMetrics` — (true,true)→3; (false,true)→[tests]; (true,false)→[minutes, sessions].
  - `subjectTrends` — Matematik Eyl .38/2, Eki .47/2, Kas .61/5; Kimya Kas .62/1; Fizik Eyl .44/1; Biyoloji Haz .5/1:
    sıra [Matematik, Kimya, Fizik]; Matematik `deltaPoints == 14`; Kimya `previous == null`, `deltaPoints == null`;
    Fizik `current == null`, `lastEarlier.month == 9`; Biyoloji listede yok.
  - `analysisFrom(DateTime(2026,11,26)) == DateTime(2026,6,1)`.
- [x] **Step 2:** `flutter test test/features/reporting/analysis_logic_test.dart` → FAIL (dosya yok).
- [x] **Step 3:** `analysis_logic.dart`'ı yaz. Tarih anahtarı `DateTime(y, m, d)` (saat yok); hafta başı `now - (weekday-1)` gün.
- [x] **Step 4:** Aynı komut → PASS.

### Task 2: Cubit — `from` ve `403`

**Files:**
- Modify: `mobile/lib/features/reporting/presentation/cubit/student_report_cubit.dart` (generateAndOpenReport catch bloğu)
- Test: `mobile/test/features/reporting/reporting_cubit_test.dart` ('403 de premium/paylasim kilidi olarak gosterilir')

- [x] **Step 1:** Testi `'403 hata olarak gosterilir, Plus kilidi acmaz'` yap: `reportStatus == ReportingStatus.failure`, `errorMessage == 'Bu rapora erisim yetkiniz yok.'`.
- [x] **Step 2:** `flutter test test/features/reporting/reporting_cubit_test.dart` → 1 FAIL.
- [x] **Step 3:** `locked = error.statusCode == 402` (403 → `failure`); yorum güncellenir.
- [x] **Step 4:** Aynı komut → PASS. (`load(studentId, from:)` imzası zaten var; değişmez.)

### Task 3: ARB + widget'lar + sayfa

**Files:**
- Modify: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_en.arb` (`analysis_*` anahtarları, `share_reportBlocked` arkasına)
- Create: `mobile/lib/features/reporting/presentation/analysis/analysis_chart_card.dart`
- Create: `mobile/lib/features/reporting/presentation/analysis/analysis_subjects_card.dart`
- Create: `mobile/lib/features/reporting/presentation/analysis/analysis_report_row.dart`
- Modify (yeniden yaz): `mobile/lib/features/reporting/presentation/pages/student_analysis_page.dart`
- Modify: `mobile/lib/features/progress/presentation/pages/progress_overview_page.dart` (`_AnalysisLink` → `fromProgress: true`)
- Test: `mobile/test/features/reporting/student_analysis_page_test.dart`

**Interfaces:**
- Consumes: Task 1'in tümü; `homeDuration(l10n, minutes)` (`study/presentation/home/week_card.dart`); `NotSharedCard`; `MembershipCubit` (opsiyonel sağlayıcı, `ProviderNotFoundException` → bilinmiyor).
- Produces:
  - `AnalysisChartCard({required List<StudentStudyWeek> weeks, required DateTime now, required bool studyShared, required bool testsShared})`
  - `AnalysisSubjectsCard({required List<SubjectTrend> trends, required DateTime now, required ValueChanged<String> onOpenTopics})`
  - `enum ReportRowMode { open, plus, empty, blocked }`; `AnalysisReportRow({required ReportRowMode mode, required bool generating, VoidCallback? onGenerate, VoidCallback? onPlus})`
  - `StudentAnalysisPage({required String studentId, String? title, DateTime Function()? clock, bool fromProgress = false})`

Metinler (tr) spec §2–3'ten birebir; `en` karşılıkları aynı anahtarlarla. Ay adları `DateFormat('MMM'/'MMMM', l10n.localeName)`.

- [x] **Step 1: Failing widget tests** (`clock = DateTime(2026,11,26,15)`, `FakeReportingRepository` injector'a, rota stub'ları `/study/timer`, `/study/test`, `/membership/paywall`, `/student/progress`):
  - `8 haftalık süre: bu hafta seçili, Hafta sürüyor, ortalama açıklaması` — "Bu hafta (23–29 Kasım)", "3 sa 20 dk", "Hafta sürüyor", "Ortalama: haftada 3 sa 47 dk (tamamlanan 7 hafta)".
  - `sütuna dokununca değer ve ortalamaya fark` — 2 Kas sütunu → "4 sa 15 dk", "Ortalamanın 28 dk üstünde".
  - `6 ay ve Test ölçüsü` — "6 ay" → "Kasım (sürüyor)"; "Test" → "6 test".
  - `dersler: fark hapı ve sıra, satır açılır` — "Ekim %47 → Kasım %61", "+14 puan", Kimya "Kasım ayında ilk sonuç · 1 test", Fizik "—"; Kimya'ya dokununca "Kimya konularına bak".
  - `konularına bak, Gelişimim'den gelindiyse geri döner` — `fromProgress: true` → pop; `false` → "ROTA /student/progress?studentId=student-1".
  - `deneme paylaşılmıyor: Test ölçüsü yok, ders kartı yerine paylaşmıyor kartı`.
  - `çalışma paylaşılmıyor: yalnız Test ölçüsü ve not satırı`.
  - `ikisi de kapalı: tek paylaşmıyor kartı, Oluştur pasif`.
  - `boş öğrenci: Çalışmaya başla ve Test sonucu gir rotaları`.
  - `ücretsiz üyelik: Plus üyelikte + Plus'a geç → paywall`; `402 sonrası Plus'a geç`; `403 sonrası hata SnackBar'ı, Oluştur kalır`.
  - `Oluştur → Rapor indirildi SnackBar'ı`.
  - `en dili ve 320 genişlikte taşma yok` (`tester.takeException()` null).
- [x] **Step 2:** `flutter test test/features/reporting/student_analysis_page_test.dart` → FAIL.
- [x] **Step 3:** ARB anahtarları (tr+en) + `flutter gen-l10n`; üç widget; sayfa (`BlocProvider(StudentReportCubit.create()..load(id, from: analysisFrom(now)))`, `RefreshIndicator`, durum seçimi spec §3); `_AnalysisLink` `fromProgress: true`.
- [x] **Step 4:** Aynı komut → PASS; `flutter analyze` temiz.

### Task 4: Dokümanlar ve son doğrulama

**Files:**
- Modify: `doc/pages/teacher_reports.md` §2 (ekranın mevcut dokümanı; yeni sayfa md'si açılmadı), `doc/pages/00_pages_index.md`, `doc/pages/progress_overview.md` (köprü cümlesi), `doc/roles/ogrenci.md` (§ `/student/reports` satırı), `doc/modules/m14_reporting.md` (mobil tablo satırı + `403` notu). Her birinde "Güncelleme" tarihi 2026-12-02.
- Uygulamada eklenen: `analysis_format.dart` (kart zemini, ay/hafta biçimi, `AnalysisPill`); grafik kartında dar ekran/büyük yazı için dönem düğmesi alt satıra iner (yazı ölçeği 1,5 testi).

- [x] **Step 1:** Dokümanları koda göre yaz.
- [x] **Step 2:** `flutter analyze` → No issues; `flutter test` (tam) → paralel oturumun yarım işinden kaynaklanmayan kırık yok.
- [x] **Step 3:** Commit yok; kullanıcıya özet.

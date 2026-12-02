# Öğrenci Performans sekmesi (PF1-B) — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Tuvalde onaylanan PF1-B tasarımını öğrencinin Performans sekmesine (`/student/performance`) Flutter'da uygulamak.

**Architecture:** Sayfa (`StudentTestsPage`) yerinde yeniden yazılır; sınıf adı ve dosya yolu korunur. Tüm hesap saf bir dosyada (`performance_logic.dart`) yapılır ve saat dışarıdan verilir; sayfa yalnız yükleme + seçim durumunu (dönem, açık ders, seçili seri, seçili nokta) tutar. Grafik `CustomPaint` + dokunulabilir noktalardır; yeni bağımlılık yok.

**Tech Stack:** Flutter, go_router, get_it (`injector`), flutter_bloc (yalnız `MembershipCubit` okumak için), intl, ARB l10n (tr/en).

**Spec:** [`docs/superpowers/specs/2026-11-28-performans-pf1b-design.md`](../specs/2026-11-28-performans-pf1b-design.md)

## Global Constraints

- Worktree `.claude/worktrees/performans-pf1b`, dal `feat/ogrenci-performans-pf1b`. **Commit YOK** (kullanıcı sonda karar verir). Ana klasörde başka oturumun commit edilmemiş işi var: her komut worktree içinde çalışır.
- Backend, `TestEntryPage`, `screen_audit_fixture.dart` ve diğer sayfalar değişmez.
- Görünen metinler tr/en ARB'de, önek `perf_`, anahtar deseni `^[a-z][a-zA-Z0-9]*_[a-zA-Z0-9]+$`. Yeni sunum dosyaları `test/l10n/localization_test.dart` içindeki `_migratedFiles` listesine eklenir.
- Renk ve ölçüler spec §2'den birebir; köşe yalnız 9 (dönem parçası) / 12 / 16 / tam yuvarlak; dokunma hedefi ≥ 44; kartın solunda renkli şerit, degrade, FAB, alttan açılan sayfa ve uygulama içi geri düğmesi yok.
- Süre biçimi `homeDuration` (`home/week_card.dart`: "3 sa 20 dk"); net ondalığı Türkçede virgül.
- Her görev sonunda `cd mobile && flutter analyze --fatal-infos` temiz ve ilgili testler yeşil; son görevde tam `flutter test` (taban 988).
- `flutter pub get`'in değiştirdiği `pubspec.lock` ve üretilmiş eklenti dosyaları işin parçası değildir; sonda geri alınır.

## Review Focus

1. **Büyük yazı / dar ekran:** 320×568, metin ölçeği 1.5, zengin veri (6 ders, çok serili ders, 6 noktalı grafik) → `FlutterError` yok. Ortak fikstür tek seans + tek test içerdiği için bunu yakalamaz (Task 3).
2. **Bozuk test verisi:** negatif net, soru sayısı 0, D+Y+B ≠ toplam, bilinmeyen `testType` ("Practice") → çökme yok, oran 0–100 arasında, tür adı "Test" (Task 1, 2).
3. **Hedef çizgisi:** hedef serinin soru sayısından büyükse (fikstür: 70 > 40) ya da başka derse aitse çizilmez (Task 1).
4. **Tarih sınırı:** Pazartesi 00:00 ve ayın 1'i 00:00 yerel; gece yarısını geçen seans bittiği güne yazılır; `TZ=Europe/Istanbul` ve UTC'de aynı sonuç (Task 1).
5. **Üyelik sağlayıcısı olmayan ağaç:** `MembershipCubit` yoksa sayfa çökmez, ücretsiz notu göstermez (Task 3).

---

### Task 1: Hesap ve biçim (saf Dart)

**Files:**
- Create: `mobile/lib/features/study/presentation/performance/performance_logic.dart`
- Create: `mobile/lib/features/study/presentation/performance/performance_format.dart`
- Test: `mobile/test/features/study/presentation/performance/performance_logic_test.dart`
- Test: `mobile/test/features/study/presentation/performance/performance_format_test.dart`

**Interfaces — Produces:**

```dart
enum PerfPeriod { week, month }
DateTime perfPeriodStart(PerfPeriod period, DateTime nowLocal);

class PerfSummary { final int minutes, days, sessionCount, questions, correct, wrong, blank; final int? netRatioPercent; }
class PerfTopic { final String name; final int minutes; }            // konusuz seans: name == ''
class PerfSeries {
  final String key, subject, testType; final String? topic;
  final List<TestResult> points;                                      // eski → yeni
  int get maxQuestions; List<TestResult> get chartPoints;             // son 6
}
class PerfSubject {
  final String name; final int minutes, sessionCount;
  final List<PerfTopic> topics; final List<PerfSeries> series;        // en yeni sonucu olan seri önce
  final TestResult? lastTest; final double? lastDiff;
}
class PerfData { final PerfSummary summary; final List<PerfSubject> subjects; final List<String> idleSubjects; final bool isEmpty; }

PerfData buildPerformance({required List<StudySession> sessions, required List<TestResult> tests, required PerfPeriod period, required DateTime now});
double? perfTargetFor(PerfSeries series, StudyGoal? goal);
String perfAbbreviation(String subject);                              // 'Matematik' → 'Ma'

String perfNet(String localeName, double value);                      // tr: '22,5' · en: '22.5'
String perfSignedNet(String localeName, double diff);                 // '+3,5' · '−1' (U+2212) · '0'
```

- [x] **Step 1: Başarısız testleri yaz** (`performance_logic_test.dart`; `now = DateTime(2026, 11, 26, 15)` Perşembe; zamanlar yerel kurulup `.toUtc()` ile verilir)
  - `perfPeriodStart`: hafta → `DateTime(2026, 11, 23)`, ay → `DateTime(2026, 11, 1)`; Pazartesi günü çağrılınca aynı gün 00:00.
  - `özet yalnız dönemdeki tamamlanmış seansları sayar`: 23 Kas 30 dk, 24 Kas 30+25 dk, 22 Kas 80 dk (hafta dışı), `Discarded` 99 dk → hafta: `minutes 85, days 2, sessionCount 3`; ay: `minutes 165, days 3, sessionCount 4`.
  - `gece yarısını geçen seans bittiği güne yazılır`: 22 Kas 23:40 başlar, 23 Kas 00:20 biter → haftaya dahil.
  - `net oranı test oranlarının ortalamasıdır`: 26/40 ve 14/20 → `netRatioPercent 68`; `questions 60, correct 43, wrong 12, blank 5`.
  - `bozuk test verisi`: `totalQuestions 0` olan test orana girmez; net −3 / 20 → oran 0'a kırpılır; dönemde test yoksa `netRatioPercent == null`.
  - `seriler ders + tür + konuya göre ayrılır ve eski→yeni sıralanır`: Matematik Branch ×3 (2, 16, 25 Kas), Matematik Topic "Türev" ×2, Kimya Topic "Mol" ×1 → Matematik'te 2 seri, ilki Branch (en yeni sonuç 25 Kas); `lastTest.net == 26`, `lastDiff == 3.5`; Kimya `lastDiff == null`.
  - `seri dönemden bağımsızdır`: hafta seçiliyken 2 Kas sonucu seride durur.
  - `grafik son 6 sonucu alır`: 8 sonuçlu seri → `chartPoints.length == 6`, ilki 3. sonuç.
  - `dersler süreye göre sıralanır, testi olan süresiz ders listede kalır, kalanı idle olur`: hafta → `subjects` adları `[Matematik, Kimya]`, `idleSubjects == ['Edebiyat']`.
  - `konular süreye göre sıralanır, konusuz seans boş adla toplanır`.
  - `isEmpty` yalnız hiç seans ve test yokken doğru.
  - `perfTargetFor`: hedef 30, ders boş, Branch 40 soru → 30; hedef 70 → null; hedef dersi "Fizik" → null; Topic serisi → null; hedef yok → null.
  - `perfAbbreviation`: `'Matematik' → 'Ma'`, `'türkçe' → 'Tü'`, `'F' → 'F'`, `'' → '?'`.
  - `performance_format_test.dart`: `perfNet('tr', 22.5) == '22,5'`, `perfNet('en', 22.5) == '22.5'`, `perfNet('tr', 26) == '26'`, `perfNet('tr', 9.25) == '9,25'`; `perfSignedNet('tr', 3.5) == '+3,5'`, `perfSignedNet('tr', -1) == '−1'`, `perfSignedNet('tr', 0) == '0'`.
- [x] **Step 2: Testleri çalıştır, başarısız olduklarını gör** — `cd mobile && flutter test test/features/study/presentation/performance/` → derleme hatası (dosyalar yok).
- [x] **Step 3: `performance_logic.dart` ve `performance_format.dart` dosyalarını yaz.** Seansın günü `(endedAtUtc ?? startedAtUtc).toLocal()`; ders ve konu adları `trim()` edilir; seri anahtarı `'$subject|$testType|${topic ?? ''}'`; dersler `minutes` azalan, eşitlikte ad artan; `perfNet` `StudyFormat.net` üzerine kurulur.
- [x] **Step 4: Testleri çalıştır** — aynı komut → hepsi geçer. Ayrıca `TZ=Europe/Istanbul flutter test test/features/study/presentation/performance/` ve `TZ=UTC …` → geçer.

### Task 2: Parçalar (widget)

**Files:**
- Create: `mobile/lib/features/study/presentation/performance/perf_period_segment.dart`
- Create: `mobile/lib/features/study/presentation/performance/perf_summary_card.dart`
- Create: `mobile/lib/features/study/presentation/performance/net_line_chart.dart`
- Create: `mobile/lib/features/study/presentation/performance/perf_subject_card.dart`
- Modify: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_en.arb` (yeni `perf_*` anahtarları; ardından `flutter gen-l10n`)
- Modify: `mobile/test/l10n/localization_test.dart` (`_migratedFiles`'a dört yeni dosya)
- Test: `mobile/test/features/study/presentation/performance/perf_widgets_test.dart`

**Interfaces — Consumes:** Task 1'in tipleri. **Produces:**

```dart
PerfPeriodSegment({required PerfPeriod value, required ValueChanged<PerfPeriod> onChanged})
PerfSummaryCard({required PerfSummary summary})
AnswerSplitBar({required int correct, required int wrong, required int blank, required int total})   // perf_summary_card.dart
PerfDiffPill({required double diff, String? prefix})                                                  // perf_summary_card.dart
NetLineChart({required List<TestResult> points, required int maxQuestions, required int selected, required ValueChanged<int> onSelect, double? target})
PerfSubjectCard({required PerfSubject subject, required int maxMinutes, required PerfPeriod period, required bool expanded, required VoidCallback onToggle,
  required String? seriesKey, required ValueChanged<String> onSeries, required int? pointIndex, required ValueChanged<int> onPoint,
  required double? Function(PerfSeries) targetFor, required bool showFreeNote, required VoidCallback onStudy, required VoidCallback onAddTest, required VoidCallback onPlus})
```

ARB metinleri (tr · en): `perf_thisWeek` Bu hafta · This week; `perf_thisMonth` Bu ay · This month; `perf_studyTime` Çalışma süresi · Study time; `perf_daysSessions` "{days} gün · {sessions} çalışma" · "{days} days · {sessions} sessions"; `perf_questionsSolved` Çözülen soru · Questions solved; `perf_netRatio` "Net oranı %{value}" · "Net ratio {value}%"; `perf_noTestsInPeriod` Bu dönemde test sonucu yok · No test results in this period; `perf_answerSplit` "{correct} doğru · {wrong} yanlış · {blank} boş" · "{correct} correct · {wrong} wrong · {blank} blank"; `perf_sessionsLastNet` "{sessions} çalışma · son test {net} net" · "{sessions} sessions · last test {net} net"; `perf_sessionsNoTest` "{sessions} çalışma · test yok" · "{sessions} sessions · no tests"; `perf_typeGeneral` Genel deneme · Mock exam; `perf_typeBranch` Branş denemesi · Branch exam; `perf_typeSubject` Ders denemesi · Subject exam; `perf_typeTopic` Konu testi · Topic test; `perf_typeOther` Test · Test; `perf_resultTitle` "{date} · {net} net" · "{date} · {net} net"; `perf_fromPrevious` "Öncekinden {diff}" · "{diff} vs previous"; `perf_same` Aynı · Same; `perf_questionsAnswerSplit` "{total} soru · {correct} doğru · {wrong} yanlış · {blank} boş" · "{total} questions · {correct} correct · {wrong} wrong · {blank} blank"; `perf_oneMoreResult` Gelişimi görmek için aynı testten bir sonuç daha gir. · Add one more result of the same test to see your progress.; `perf_noTestsForSubject` Bu dersten henüz test sonucu girmedin. · You have not added a test result for this subject yet.; `perf_freeNote` Ücretsiz üyelikte son 30 günün sonuçları görünür. · The free plan shows results from the last 30 days.; `perf_goPlus` Plus'a geç · Go Plus; `perf_topicsThisWeek` Konulara göre süre · bu hafta · Time by topic · this week; `perf_topicsThisMonth` Konulara göre süre · bu ay · Time by topic · this month; `perf_noTopic` Konu belirtilmemiş · No topic; `perf_noSubject` Ders belirtilmemiş · No subject; `perf_study` Çalış · Study; `perf_addTest` Test sonucu gir · Add test result; `perf_target` "Hedef {value}" · "Target {value}"; `perf_chartLabel` "{series} net grafiği, {count} sonuç" · "{series} net chart, {count} results"; `perf_pointLabel` "{date}, {net} net" · "{date}, {net} net"; `perf_idleWeek` "Bu hafta çalışmadığın dersler: {subjects}" · "Subjects you have not studied this week: {subjects}"; `perf_idleMonth` "Bu ay çalışmadığın dersler: {subjects}" · "Subjects you have not studied this month: {subjects}"; `perf_topicProgress` Konu gelişimi · Topic progress; `perf_topicProgressSub` Güçlü ve eksik konuların · Your strong and weak topics; `perf_history` Çalışma geçmişi · Study history; `perf_historySub` Tüm çalışma ve test kayıtların · All your study and test records; `perf_emptyTitle` Henüz gösterecek bir şey yok · Nothing to show yet; `perf_emptyBody` İlk çalışmanı ya da test sonucunu kaydettiğinde derslerin burada sıralanır. · Your subjects appear here once you log your first study session or test result.; `perf_startStudying` Çalışmaya başla · Start studying; `perf_loading` Performansın yükleniyor · Loading your performance; `perf_summaryLabelWeek` Bu hafta genel özeti · This week's summary; `perf_summaryLabelMonth` Bu ay genel özeti · This month's summary.

- [x] **Step 1: Başarısız testleri yaz** (`perf_widgets_test.dart`, tr yerelinde `MaterialApp`)
  - `PerfSummaryCard`: `PerfSummary(minutes 975, days 20, sessionCount 24, questions 175, correct 115, wrong 42, blank 18, netRatioPercent 61)` → `16 sa 15 dk`, `20 gün · 24 çalışma`, `175`, `Net oranı %61`, `115 doğru · 42 yanlış · 18 boş` bulunur.
  - `PerfSummaryCard` testsiz dönem: `questions 0, netRatioPercent null` → `0` ve `Bu dönemde test sonucu yok` bulunur, `AnswerSplitBar` bulunmaz.
  - `PerfPeriodSegment`: "Bu hafta"ya dokununca `onChanged(PerfPeriod.week)`.
  - `NetLineChart`: 3 nokta → 3 `Semantics` düğmesi (etiket `25 Kas, 26 net`); ilkine dokununca `onSelect(0)`; seçili noktanın değeri (`26`) metin olarak görünür; `target: 30` → `Hedef 30` bulunur, `target: null` → bulunmaz; net −2 ve net > soru sayısı olan noktalarla çizim hatası yok.
  - `PerfSubjectCard` kapalı: ad, `8 sa 5 dk`, `9 çalışma · son test 26 net`, `+3,5` bulunur; dokununca `onToggle`.
  - `PerfSubjectCard` açık, iki seri: iki çip (`Branş denemesi`, `Türev · Konu testi`); ikinci çipe dokununca `onSeries(key)`; `Konulara göre süre · bu ay`, konu adları, `Çalış`, `Test sonucu gir` bulunur; `showFreeNote: true` → not ve `Plus'a geç` bulunur.
  - `PerfSubjectCard` açık, tek sonuçlu seri → grafik yok, `Gelişimi görmek için…` bulunur; testsiz ders → `Bu dersten henüz test sonucu girmedin.`; bilinmeyen tür (`Practice`) → seri adı `Test`.
- [x] **Step 2: Çalıştır, başarısız olduğunu gör** — `flutter test test/features/study/presentation/performance/perf_widgets_test.dart`.
- [x] **Step 3: ARB anahtarlarını iki dosyaya ekle, `flutter gen-l10n` çalıştır, dört widget dosyasını spec §2 ölçüleriyle yaz.** Grafik: `LayoutBuilder` + `Stack`; çizgi ve kılavuzlar `CustomPaint`, her nokta 44×44 `Semantics(button, selected)` + `GestureDetector`; y konumu `net.clamp(0, maxQuestions)`; yalnız ilk ve son tarih etiketi; tarih `DateFormat('d MMM', localeName)`.
- [x] **Step 4: Çalıştır** — aynı komut + `flutter test test/l10n/localization_test.dart` → geçer; `flutter analyze --fatal-infos` temiz.

### Task 3: Sayfa

**Files:**
- Modify (yeniden yaz): `mobile/lib/features/study/presentation/pages/student_tests_page.dart`
- Modify: `mobile/test/features/study/no_demo_surfaces_test.dart` (Performans beklentileri)
- Test: `mobile/test/features/study/presentation/performance/student_performance_page_test.dart`

**Interfaces — Produces:** `StudentTestsPage({super.key, DateTime Function()? clock})`.

- [x] **Step 1: Başarısız testleri yaz** (`student_performance_page_test.dart`; sahte `StudyRepository` + `StudentRepository`, `clock: () => DateTime(2026, 11, 26, 15)`; gezinme testlerinde `GoRouter`)
  - `zengin veri`: özet (`Çözülen soru`, `Net oranı`), süreye göre ilk ders kartı açık ve grafiği görünür, diğer dersler kapalı; "Bu hafta"ya dokununca süreler ve `Bu hafta çalışmadığın dersler: …` satırı değişir.
  - `kart aç/kapa`: ikinci derse dokununca o açılır, ilki kapanır.
  - `nokta seçimi`: grafikte ilk noktaya dokununca sonuç satırı o tarihi gösterir.
  - `boş öğrenci`: `Henüz gösterecek bir şey yok`, `Çalışmaya başla`, `Test sonucu gir`; dönem düğmesi yok.
  - `üyelik`: `MembershipCubit` yok → not yok; yüklenmiş ücretsiz üyelik → `Ücretsiz üyelikte son 30 günün sonuçları görünür.`; Premium → yok.
  - `gezinme`: `Çalış` → `/study/timer?studentId=student&subject=Matematik`; `Test sonucu gir` → `/study/test?studentId=student&subject=Matematik`; `Konu gelişimi` → `/student/progress?studentId=student`; `Çalışma geçmişi` → `/study/history?studentId=student`.
  - `yalnız üç çağrı`: sahte depo `getWeeklySummary` / `getStreak` çağrılırsa hata fırlatır; sayfa yine yüklenir.
  - `dar ekran, büyük yazı`: 320×568, `TextScaler.linear(1.5)`, zengin veri, tr ve en → toplanan `FlutterError` listesi boş (tüm kartlar sırayla açılarak).
  - `hata`: `listTests` `ApiException` fırlatır → mesaj + "Tekrar dene" → ikinci denemede içerik.
- [x] **Step 2: Çalıştır, başarısız olduğunu gör.**
- [x] **Step 3: Sayfayı yeniden yaz.** Yükleme sırası `listTests`, `listSessions`, `getGoals`; `StudentScope.resolve` aynen; üyelik `context.select<MembershipCubit, bool>` + `ProviderNotFoundException` yakalanır (yalnız `MembershipStatus.loaded` ve Premium değilse not); seçim durumu `_period`, `_openSubject` (ilk yüklemede listenin ilk dersi), `Map<String, String> _seriesBySubject`, `Map<String, int> _pointBySeries`; itilen rotadan dönünce `_load()`.
- [x] **Step 4: `no_demo_surfaces_test.dart` beklentilerini yeni ekrana çevir:** İngilizce testte `This month` bulunur / `Bu ay` bulunmaz (veri verilerek); "hedef belirlenmeden…" testinde `Hedefe kalan`, `Hedef net takibi`, `Konu eksiği`, `Demo` yok ve `Test sonucu gir` var; "gerçek net hedefi…" testi hedef 30 + 40 soruluk iki sonuçla `Hedef 30` etiketini arar.
- [x] **Step 5: Çalıştır** — `flutter test test/features/study/ test/l10n/ test/shared/all_pages_layout_test.dart` → geçer; `flutter analyze --fatal-infos` temiz.

### Task 4: Temizlik, doküman, son doğrulama

**Files:**
- Delete: `mobile/lib/features/study/presentation/performance/personal_records.dart`, `mobile/test/features/study/presentation/performance/personal_records_test.dart` (başka worktree'de kullanılmıyorsa)
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb` (artık kullanılmayan `study_*` anahtarları; `flutter gen-l10n`)
- Modify: `doc/pages/study_student.md`, `doc/pages/00_pages_index.md`, `doc/roles/ogrenci.md`, `doc/roles/ogrenci_ux.md` (Performans anlatımı; "Güncelleme: 2026-11-28")

- [x] **Step 1:** Yeniden yazım sonrası hiçbir `lib/**.dart` dosyasında geçmeyen `study_*` anahtarlarını yeniden hesapla; her birini kardeş worktree'lerin `mobile/lib` klasöründe ara. Hiçbir yerde kullanılmayanları iki ARB'den sil, kalanları birleştirme notu olarak raporla. `personal_records.dart` için aynısı.
- [x] **Step 2:** `flutter gen-l10n`, `flutter analyze --fatal-infos`, tam `flutter test` → hepsi yeşil; sayı 988 tabanıyla karşılaştırılır. `TZ=Europe/Istanbul` ve `TZ=UTC` ile `test/features/study/`.
- [x] **Step 3:** Zengin veriyle 390×844 ve 320×568@1.5 ekran görüntüsü al ve bak (taşma, üst üste binme, tuvalle fark).
- [x] **Step 4:** Dokümanları güncelle (kod gerçeğine göre); `pubspec.lock` ve üretilmiş eklenti dosyalarını geri al; `git status --short` ile değişen dosyaları listele; ana klasörün durumunun oturum başındakiyle aynı olduğunu doğrula.

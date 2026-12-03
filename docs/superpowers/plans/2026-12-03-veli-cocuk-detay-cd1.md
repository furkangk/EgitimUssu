# Veli · Çocuk detayı ÇD1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `ParentChildDetailPage` ekranını ÇD1 Gelişim düzenine çevirmek. Sırasıyla: kimlik + Mesaj,
Çalışma kartı (8 hafta), Derslere göre başarı, Deneme sonuçları, üç sekme bağlantısı.

**Architecture:**
- **Saf mantık:** AN3 `analysis_logic.dart` yeniden kullanılır. Sayfaya özgü işlevler
  `parent/presentation/child_detail/child_detail_logic.dart` dosyasına yazılır.
- **Görünüm:** veriyi parametreyle alan `ParentChildDetailView`.
- **Sayfa:** yalnız Cubit'leri (`ParentCubit`, `StudentReportCubit`) bağlar.

**Tech Stack:** Flutter, flutter_bloc, go_router, intl, ARB l10n.

**Spec:** `docs/superpowers/specs/2026-12-03-veli-cocuk-detay-cd1-design.md`

## Global Constraints
- **Sunucu:** yalnız mobil; sunucu ve uç değişmez.
- **Git:** `main` dalında çalışılır, commit yok (kullanıcı isteyince). `pubspec.lock` ve platform
  dosyaları dokunulmaz.
- **Metinler:**
  - kullanıcıya görünen her metin ARB'de olur, tr ve en aynı anahtar kümesiyle;
  - anahtar biçimi `childDetail_<eleman>`;
  - Türkçe karakterler doğru yazılır.
- **Renkler:** yalnız `AppColors` sabitleri.
  - Kart: beyaz, `AppColors.border`, yarıçap 20, `AppShadows.soft`.
  - Bağlantı kartı yarıçapı 16.
- **Ölçüler:**
  - başarı yüzdesi = `averageNet × 100`, yanıttaki `delta` kullanılmaz;
  - "son 7 gün" = `study.weeklyStudyMinutes`.
- **Dokunma hedefi:** en az 44 px (Mesaj düğmesi 44, bağlantı satırları 64).

## Review Focus
- **Saat dilimi:** UTC `weekStart` gece yarısıysa haftalar yerel Pazartesi'ye eşleşmeli
  (`weeklyBuckets` gün anahtarı kullanır). Testte `DateTime.utc` haftası ile yerel `now` birlikte
  verilir.
- **Az veri:** biten çalışmalı hafta tek ise ortalama o haftadır; hiç yoksa kıyas satırı yok.
  Task 1'de test edilir.
- **Aynı başlıklı deneme:** fark yalnız aynı başlık (büyük/küçük harf ve boşluk farkı yok sayılır)
  arasında hesaplanır. "TYT · Genel deneme" ile "LGS · Genel deneme" karşılaştırılmaz. Task 1.
- **Rapor hatası:** pano yüklü, rapor hatalı. Hafta alanı hata satırını, deneme kartı panodan
  gelen denemeleri gösterir. Task 3.
- **Deneme kapalı, çalışma açık:** hafta satırında "· N deneme" yazmaz. Task 3.

---

### Task 1: Saf mantık

**Files:**
- Create: `mobile/lib/features/parent/presentation/child_detail/child_detail_logic.dart`
- Test: `mobile/test/features/parent/child_detail_logic_test.dart`

**Interfaces:**
- Consumes:
  - `analysis_logic.dart`: `AnalysisBucket`, `SubjectMonth`, `subjectTrends(performance, now)`;
  - `parent_lessons_logic.dart`: `dayRelation`, `DayRelation`;
  - `ChildTestItem`, `ChildUpcomingLesson` (`parent_contracts.dart`).
- Produces:
  - `int? studyAverageDiff(List<AnalysisBucket> buckets, int last7Minutes)`: son 7 gün eksi biten
    haftaların ortalaması (yuvarlanır). Son kova (süren hafta) hariçtir; ilk `minutes > 0` biten
    kovadan başlanır. Biten çalışmalı kova yoksa `null`.
  - `const int kStudySameThreshold = 5;` (dk; mutlak fark bundan küçükse "aynı").
  - `class ChildTestRow { final ChildTestItem item; final double? delta; }` ve
    `List<ChildTestRow> childTestRows(List<ChildTestItem> items, {int limit = 5})`:
    - tarihe göre yeniden eskiye sıralanır, ilk `limit` satır alınır;
    - `delta` = net eksi aynı başlıklı (trim + lowercase) bir sonraki eski denemenin neti;
    - eski deneme tüm `items` içinde aranır, yoksa `null`.
  - `class ChildSubjectRow { final String subject; final SubjectMonth month; final int? deltaPoints; }`
    ve `List<ChildSubjectRow> childSubjectRows(List<StudentPerformanceMonth> performance, DateTime now)`:
    - sıra: `current` olanlar önce, sonra `month.percent` büyükten küçüğe, sonra ders adı;
    - `month` = `current ?? previous ?? months[0]`;
    - `deltaPoints` = gösterilen ay eksi pencerede hemen önceki ay (ikisi de varsa), yoksa `null`.
  - `ChildUpcomingLesson? nextChildLesson(List<ChildUpcomingLesson> lessons, DateTime nowUtc)`:
    `endAtUtc` şu andan sonra olanlar arasında en erken `startAtUtc`; yoksa `null`.

- [ ] **Step 1: Write the failing tests** (`child_detail_logic_test.dart`)

```dart
AnalysisBucket b(int minutes, {bool current = false}) => AnalysisBucket(
  start: DateTime(2026, 11, 2), minutes: minutes, sessions: 0, tests: 0, isCurrent: current);

test('ortalama ilk çalışmalı biten haftadan, süren hafta hariç', () {
  // biten: 0, 0, 100, 200 ; süren: 999
  expect(studyAverageDiff([b(0), b(0), b(100), b(200), b(999, current: true)], 245), 95);
});
test('biten çalışmalı hafta yoksa null', () {
  expect(studyAverageDiff([b(0), b(0), b(300, current: true)], 300), isNull);
});
test('tek biten hafta: ortalama o hafta', () {
  expect(studyAverageDiff([b(0), b(120), b(0, current: true)], 60), -60);
});
test('deneme farkı yalnız aynı başlıkla, 5 satır sınırı', () {
  final rows = childTestRows([
    item('TYT · Genel deneme', 78.5, 24), item('Matematik · Konu testi', 17.5, 22),
    item('tyt · genel deneme ', 74, 17), item('LGS · Genel deneme', 70, 16),
    item('A', 1, 15), item('B', 1, 14),
  ]);
  expect(rows.length, 5);
  expect(rows.first.delta, 4.5);
  expect(rows[1].delta, isNull);
  expect(rows.firstWhere((r) => r.item.title.startsWith('LGS')).delta, isNull);
});
test('ders satırı: en son ay, önceki aya göre puan', () {
  final now = DateTime(2026, 11, 26);
  final rows = childSubjectRows([
    perf('Matematik', 2026, 11, 0.82, 4), perf('Matematik', 2026, 10, 0.77, 3),
    perf('Kimya', 2026, 10, 0.55, 2),
  ], now);
  expect(rows.map((r) => r.subject), ['Matematik', 'Kimya']);
  expect(rows.first.month.percent, 82);
  expect(rows.first.deltaPoints, 5);
  expect(rows.last.month.month, 10);
  expect(rows.last.deltaPoints, isNull);
});
test('sıra: bu ay olanlar önce, sonra yüzde', () {
  final rows = childSubjectRows([
    perf('Türkçe', 2026, 11, 0.77, 1), perf('Fen', 2026, 11, 0.71, 2),
    perf('Matematik', 2026, 11, 0.64, 2), perf('Tarih', 2026, 10, 0.95, 1),
  ], DateTime(2026, 11, 26));
  expect(rows.map((r) => r.subject), ['Türkçe', 'Fen', 'Matematik', 'Tarih']);
});
test('sıradaki ders: bitmemiş en erken ders', () {
  final now = DateTime.utc(2026, 11, 26, 12);
  expect(nextChildLesson([
    lesson('b', DateTime.utc(2026, 11, 27, 14)), lesson('a', DateTime.utc(2026, 11, 26, 14)),
    lesson('old', DateTime.utc(2026, 11, 26, 9)), // 1 saatlik, bitti
  ], now)!.id, 'a');
  expect(nextChildLesson(const [], now), isNull);
});
```
(`item(title, net, day)` = `ChildTestItem(title:, net:, takenOnUtc: DateTime.utc(2026, 11, day, 12))`.
`perf(...)` = `StudentPerformanceMonth(subject:, year:, month:, masteryScore: 0, averageNet:, testCount:, delta: 0)`.
`lesson(id, start)` = `ChildUpcomingLesson(id:, subject: 'Matematik', startAtUtc: start, endAtUtc: start.add(Duration(hours: 1)))`.
Kurucu parametre adları sözleşmeden doğrulanır.)

- [ ] **Step 2: Run it to verify it fails**
  - Run: `cd mobile && flutter test test/features/parent/child_detail_logic_test.dart`
  - Expected: FAIL (dosya ya da işlev yok).
- [ ] **Step 3: Implement the four functions and the two classes** (Interfaces'teki imzalarla).
- [ ] **Step 4: Run it to verify it passes.** Aynı komut; beklenen: hepsi PASS.

---

### Task 2: Kompakt Mesaj düğmesi + Ödevler `?child=`

**Files:**
- Modify: `mobile/lib/features/messaging/presentation/widgets/teacher_conversation_picker.dart`
- Modify: `mobile/lib/core/routing/app_router.dart` (`/parent/assignments` rotası)
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb`. Yeni anahtar `childDetail_message`:
  "Mesaj" / "Message".
- Test:
  - `mobile/test/features/messaging/conversation_identity_test.dart` (yeni test);
  - `mobile/test/features/parent/parent_home_routes_test.dart` (yeni test).

**Interfaces:**
- Produces:
  - `TeacherConversationPicker({required String studentId, MessagingRepository? repository, bool compact = false})`.
    `compact` olduğunda:
    - 44 px yüksek hap: `OutlinedButton.icon`, `StadiumBorder`, kenar `AppColors.border`,
      metin `AppColors.primary` 14/w700;
    - ikon `Icons.chat_bubble_outline_rounded`, metin `childDetail_message`;
    - `Semantics(label: p21chat_messageTeacher)`, görünen metin `ExcludeSemantics`.
  - `/parent/assignments?child=<id>`: `ParentHomePage(section: assignments, initialChildId: ...)`.

- [ ] **Step 1: Write the failing tests.**
  - `compact: true` ile "Mesaj" metni görünür. Düğme yüksekliği
    (`tester.getSize(find.byType(OutlinedButton)).height`) 44'tür.
  - Dokununca öğretmen seçme penceresi açılır (mevcut `PickerRepo` ile).
  - Bulucu: `find.byKey(const ValueKey('teacher-picker-compact'))` (`.icon` alt sınıfına
    `byType` güvenilmez). Yükseklik `tapTargetSize: shrinkWrap` + `minimumSize: Size(0, 44)` ile
    tam 44 olur.
  - Rota testi: iki onaylı çocukla `/parent/assignments?child=<ikinci>` açılınca ikinci çocuğun
    panosu istenir (`dashboardRequests.last == '<ikinci>'`). Mevcut `?child=` testlerinin kurulumu
    örnek alınır.
- [ ] **Step 2: Run them, expect FAIL.**
  `flutter test test/features/messaging/conversation_identity_test.dart test/features/parent/parent_home_routes_test.dart`
- [ ] **Step 3: Implement** (parametre, ARB anahtarı, rota).
  ARB sonrası `flutter gen-l10n` çalıştırılır (ya da `flutter test` üretir).
- [ ] **Step 4: Run them, expect PASS.**

---

### Task 3: Görünüm `ParentChildDetailView`

**Files:**
- Create: `mobile/lib/features/parent/presentation/child_detail/child_detail_view.dart`
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb`
- Test: `mobile/test/features/parent/child_detail_view_test.dart`

**Interfaces:**
- Consumes:
  - Task 1'in bütün işlevleri;
  - `weeklyBuckets(weeks, now)`, `subjectSlices(..., otherLabel:)`,
    `parentPaymentOverview(dashboard, now)`, `formatParentMoney(minor, currency)`;
  - `ChildAvatar(name:, colorIndex:, size: 48)`, `StudentReportState`, `ReportingStatus`.
- Produces:
  - `ParentChildDetailView({required ChildDashboard dashboard, required String childName, required int colorIndex, required StudentReportState report, required VoidCallback onRetryReport, required VoidCallback onLessons, required VoidCallback onAssignments, required VoidCallback onPayments, Widget? messageButton, DateTime? now})`
  - `StatefulWidget`; seçili hafta indeksini tutar, varsayılanı son kovadır.
  - Bir `Column` döndürür; kaydırmayı sayfa sağlar.

Görünüm spec'teki "Ekran" bölümünü aynen uygular. Ölçü ve renkler ana tuval
`ParentChildDetail.dc.html` ile aynıdır:

- **Kartların ikon karoları:** 32 px, yarıçap 10. Renkler:

  | Kart | Zemin | İkon |
  |---|---|---|
  | Çalışma | `tealSurface` | `tealText` |
  | Başarı | `infoSurface` | `infoText` |
  | Deneme | `purpleSurface` | `purpleText` |
  | Dersler | `successSurface` | `successText` |
  | Ödevler | `warningSurfaceStrong` | `warningText` |
  | Ödemeler | `primaryLight` | `primary` |

- **Çubuklar:**
  - alan 112 px; en düşük çubuk 4 px; aralık 6 px;
  - seçili `primary`; süren hafta `tealSurface` + `tealText` kesikli kenar (1 px düz kenar yeterli);
  - diğerleri `accentTeal`; etiketler 10 px `d MMM`.
- **Dağılım çubuğu:** 10 px; renkler `heatMidText` (#0B3B3D), `tealText`, `accentTeal`, `heatMid`.
- **Başarı tonları:**

  | Yüzde | Metin | Çubuk |
  |---|---|---|
  | ≥75 | `successText` | `accentGreen` |
  | ≥50 | `infoText` | `accentBlue` |
  | ≥25 | `warningText` | `accentOrange` |
  | altı | `errorText` | `accentRed` |

- **Değişim hapı:** artış `successSurface` / `successText`, azalış `errorSurfaceStrong` /
  `errorText`. Metin "+5" / "−2" (eksi işareti U+2212).

**ARB anahtarları** (tr / en):

| Anahtar | Türkçe | İngilizce |
|---|---|---|
| `childDetail_subtitle` | Detaylı gelişim | Detailed progress |
| `childDetail_studyTitle` | Çalışma | Study |
| `childDetail_last7Days` | son 7 gün | last 7 days |
| `childDetail_cmpMore` | Önceki haftaların ortalamasından {duration} fazla | {duration} more than the average of previous weeks |
| `childDetail_cmpLess` | Önceki haftaların ortalamasından {duration} az | {duration} less than the average of previous weeks |
| `childDetail_cmpSame` | Önceki haftaların ortalamasıyla aynı | Same as the average of previous weeks |
| `childDetail_weeksHint` | Hafta hafta · çubuğa dokun | Week by week · tap a bar |
| `childDetail_thisWeek` | Bu hafta (sürüyor) | This week (in progress) |
| `childDetail_weekOf` | {date} haftası | Week of {date} |
| `childDetail_sessions` | {count} oturum | {count} sessions |
| `childDetail_tests` | {count} deneme | {count} tests |
| `childDetail_bySubject` | Son 7 gün derslere göre | Last 7 days by subject |
| `childDetail_noStudyTitle` | Son 7 günde çalışma yok | No study in the last 7 days |
| `childDetail_noStudyBody` | Henüz çalışma kaydı yok. {name} çalıştıkça haftalar burada görünür. | No study records yet. Weeks appear here as {name} studies. |
| `childDetail_weeksError` | Haftalık veriler yüklenemedi. | Weekly data could not be loaded. |
| `childDetail_retry` | Tekrar dene | Try again |
| `childDetail_successTitle` | Derslere göre başarı | Success by subject |
| `childDetail_vsPrevMonth` | önceki aya göre | vs previous month |
| `childDetail_monthTests` | {month} · {count} deneme | {month} · {count} tests |
| `childDetail_deltaUp` | Önceki aya göre artı {points} | Up {points} vs previous month |
| `childDetail_deltaDown` | Önceki aya göre eksi {points} | Down {points} vs previous month |
| `childDetail_successBar` | {subject} başarısı | {subject} success |
| `childDetail_lastN` | Son {count} | Last {count} |
| `childDetail_netDiff` | {diff} net · öncekine göre | {diff} net · vs previous |
| `childDetail_testsCardTitle` | Başarı ve denemeler | Success and tests |
| `childDetail_noTestsBody` | Henüz deneme sonucu yok. {name} deneme girdikçe burada görünür. | No test results yet. They appear here as {name} enters tests. |
| `childDetail_linksTitle` | Dersler, ödevler ve ödemeler | Lessons, assignments and payments |
| `childDetail_lessons` | Dersler | Lessons |
| `childDetail_assignments` | Ödevler | Assignments |
| `childDetail_payments` | Ödemeler | Payments |
| `childDetail_nextLesson` | Sıradaki: {when} · {subject} | Next: {when} · {subject} |
| `childDetail_noLesson` | Planlanmış ders yok | No planned lessons |
| `childDetail_assignOpen` | {open} açık · {done} tamamlandı | {open} open · {done} completed |
| `childDetail_assignNoOpen` | Açık ödev yok · {done} tamamlandı | No open assignments · {done} completed |
| `childDetail_assignNone` | Ödev yok | No assignments |
| `childDetail_payLate` | {count} gecikmiş · {amount} kalan | {count} overdue · {amount} left |
| `childDetail_payRemaining` | {amount} kalan | {amount} left |
| `childDetail_payAllPaid` | Hepsi ödendi | All paid |
| `childDetail_payNone` | Ödeme kaydı yok | No payment records |

Var olan anahtarlar yeniden kullanılır:
- `share_studyHidden`, `share_testsHidden`, `share_testsTitle`, `share_netValue`;
- `parentHome_streak`, `parentHome_hoursMinutes`, `parentHome_minutes`;
- `parentHome_today`, `parentHome_tomorrow`, `parentHome_other`.

**Biçimler:**
- "Bugün 17:00" = gün etiketi + `HH:mm`. Gün etiketi `dayRelation` ile Bugün / Yarın, değilse
  `DateFormat('EEE d MMM')`.
- Ay = `DateFormat('MMMM')`.
- Net = `NumberFormat.decimalPattern(locale)..maximumFractionDigits = 2`.

- [ ] **Step 1: Write the failing widget tests** (`child_detail_view_test.dart`).
  Kurulum:
  - `now = DateTime(2026, 11, 26, 14)`;
  - `MaterialApp(locale: tr)` + `SingleChildScrollView` içinde görünüm;
  - pano `parent_lessons_view_test.dart` içindeki `_dashboard` örneğine benzer kurulur;
  - rapor `StudentReportState(status: ReportingStatus.loaded, weeks: [...], performance: [...])`.

  Testler:
  - `'son 7 gün, kıyas ve 8 hafta'`:
    - `weeklyStudyMinutes: 245`;
    - haftalar `DateTime.utc` Pazartesileriyle verilir: 9 Kas 250 dk / 9 oturum / 3 deneme ve
      16 Kas 225 dk (ikisi de biten hafta; ortalama 238);
    - beklenenler: `find.text('4 sa 5 dk')` ve
      `find.text('Önceki haftaların ortalamasından 7 dk fazla')`.
  - `'çubuğa dokununca hafta satırı değişir'`:
    - başta `find.text('Bu hafta (sürüyor) · 0 dk · 0 oturum · 0 deneme')` görünür;
    - `9 Kas haftası, 4 sa 10 dk` semantik etiketli çubuğa dokunulur;
    - sonra `find.text('9 Kas haftası · 4 sa 10 dk · 9 oturum · 3 deneme')` görünür.
  - `'deneme kapalı: hafta satırında deneme sayısı yok, tek Başarı ve denemeler kartı'`:
    - `tests: ChildTests(isShared: false)`;
    - beklenenler: `'Bu hafta (sürüyor) · 0 dk · 0 oturum'`, `'Başarı ve denemeler'`,
      `'Elif deneme sonuçlarını seninle paylaşmıyor.'`; `'Derslere göre başarı'` yok.
  - `'başarı satırı: net oranı yüzdesi, önceki aya göre fark, ay ve deneme sayısı'`:
    - Matematik Kasım 0.82 (4 deneme) ve Ekim 0.77;
    - beklenenler: `'%82'`, `'+5'`, `'Kasım · 4 deneme'`.
  - `'deneme satırı ve öncekine göre fark'`:
    - iki "TYT · Genel deneme" (78,5 ve 74);
    - beklenenler: `'Son 2'`, `'78,5 net'`, `'+4,5 net · öncekine göre'`.
  - `'son 7 gün 0, eski haftalar var: grafik ve az kıyası'`:
    - `weeklyStudyMinutes: 0`, `hasData: false`; rapor 9 Kas 120 dk;
    - beklenenler: `'Önceki haftaların ortalamasından 2 sa az'`; `'Son 7 günde çalışma yok'` yok.
  - `'rapor yüklenirken: son 7 gün sayısı ve gösterge, boş durum yok'`:
    - `status: ReportingStatus.loading`, `weeklyStudyMinutes: 0`;
    - beklenenler: `'0 dk'` ve `CircularProgressIndicator`; `'Son 7 günde çalışma yok'` yok.
  - `'dar ekran, büyük yazı: taşma yok'`:
    - 320 px genişlik, `TextScaler.linear(1.3)`, uzun ad;
    - beklenen: `tester.takeException()` null.
  - `'veri yok durumu'`:
    - pano `hasData: false` ve 0 dk; rapor boş; denemeler açık ve boş;
    - beklenenler: `'Son 7 günde çalışma yok'`,
      `'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.'`, `'Planlanmış ders yok'`,
      `'Ödev yok'`, `'Ödeme kaydı yok'`.
    - Panoda `paymentSummaries` ve `paymentLines` boş verilir. Bu durumda `parentPaymentOverview`
      sonucunda `main == null` olur ve satır "Ödeme kaydı yok" yazar.
  - `'rapor hatası: hata satırı ve tekrar dene'`:
    - `status: ReportingStatus.failure`;
    - beklenenler: `'Haftalık veriler yüklenemedi.'`; `'Tekrar dene'` dokununca `onRetryReport`
      bir kez çağrılır.
  - `'bağlantılar: ders, ödev, ödeme satırları ve geri çağrılar'`:
    - bugün 17:00'de Matematik dersi (`DateTime(2026, 11, 26, 17).toUtc()`: saat diliminden
      bağımsız); `openCount: 2, completedCount: 7`;
    - TRY kalan 150000 ve gecikmiş tek satır;
    - beklenenler: `'Sıradaki: Bugün 17:00 · Matematik'`, `'2 açık · 7 tamamlandı'`,
      `'1 gecikmiş · 1.500 ₺ kalan'`;
    - üç satıra dokununca ilgili geri çağrı bir kez çağrılır.
- [ ] **Step 2: Run them, expect FAIL.**
  `flutter test test/features/parent/child_detail_view_test.dart`
- [ ] **Step 3: Implement the view and the ARB keys** (tablodaki metinlerle).
- [ ] **Step 4: Run them, expect PASS.**

---

### Task 4: Sayfayı bağla, eski testleri uyarla, tam doğrulama

**Files:**
- Modify (yeniden yazılır): `mobile/lib/features/parent/presentation/pages/parent_child_detail_page.dart`
- Modify: `mobile/test/features/parent/child_detail_sharing_test.dart` (ParentChildDetailPage testleri)
- Modify: `mobile/lib/features/parent/presentation/widgets/parent_widgets.dart`.
  `ParentWeeklyBars` başka kullanıcı kalmadığı için silinir. Kullanılmayan `p20parent_weekly`,
  `p21parent_progress`, `p21parent_subjectNet` vb. ARB anahtarları **silinmez**.

**Interfaces:**
- Consumes:
  - Task 3: `ParentChildDetailView`;
  - Task 2: `TeacherConversationPicker(compact: true)`;
  - `analysisFrom(now)`.

Sayfa davranışı:
- Pano durumları (yükleniyor, erişim reddi, hata, boş) mevcut koddan aynen korunur.
- Yüklü durumda `BlocProvider<StudentReportCubit>` oluşturulur:
  `StudentReportCubit.create()..load(studentId, from: analysisFrom(DateTime.now()))`.
  Rapor iki türden biri paylaşılıyorsa yüklenir; ikisi de kapalıysa yüklenmez ve
  `StudentReportState(status: loaded)` boş verilir.
- `onRetryReport` aynı `load` çağrısını yapar.
- Bağlantılar `context.push` ile açılır: `/parent/lessons?child=`, `/parent/assignments?child=`,
  `/parent/payments?child=` (`Uri.encodeQueryComponent`).
- `childName`: onaylı bağdaki ad, yoksa panodaki ad, o da yoksa `finance_ogrenci`.
- `colorIndex`: onaylı çocuklar listesindeki sıra (ana sayfadaki gibi).
- Kaydırma `ListView(padding: 16,16,16,24)` ile yapılır.

- [ ] **Step 1: Update `child_detail_sharing_test.dart` page tests to ÇD1 texts** (şimdi FAIL eder):
  - deneme kapalı: `'Elif deneme sonuçlarını seninle paylaşmıyor.'` ve `'Başarı ve denemeler'`
    birer kez; `'Derslere göre başarı'` ve `'Son 5'` yok; çalışma paylaşmıyor metni yok.
  - çalışma kapalı: `'Elif çalışma süresini seninle paylaşmıyor.'` bir kez; `'Çalışma'` bir kez;
    `'son 7 gün'` yok; `textContaining('0 dk')` yok.
  - hepsi açık, 7 deneme: `'Son 5'`, `'Deneme 0'`…`'Deneme 4'` var, `'Deneme 5'` yok;
    `'24 Kas Salı'`, `'78,5 net'` var.
  - hepsi açık, deneme yok: `'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.'`.
  - bağlantı adresleri (GoRouter):
    - kurulum: `/` sayfayı açar, üç hedef rota adresi yazdırır;
    - "Ödevler" satırına dokununca `/parent/assignments?child=student`,
      "Ödemeler" satırına dokununca `/parent/payments?child=student` görünür.
  - çalışma kapalı, deneme açık, veri yok: çalışma paylaşmıyor metni +
    `'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.'`.
- [ ] **Step 2: Run, expect FAIL.**
  `flutter test test/features/parent/child_detail_sharing_test.dart`
- [ ] **Step 3: Rewrite the page; delete `ParentWeeklyBars`.**
- [ ] **Step 4: Run, expect PASS.** Aynı komut.
- [ ] **Step 5: Full verification.**
  `cd mobile && flutter analyze && flutter test`. Beklenen: analiz temiz, testlerin hepsi geçer.
  `all_pages_layout_test` ve `parent_children_ck1_test` de buna dahildir.

---

### Task 5: Doküman ve hafıza

**Files:**
- Modify:
  - `doc/pages/parent.md`: Çocuk detayı bölümü ÇD1'e göre yeniden yazılır; ödeme beyanı notu
    düzeltilir.
  - `doc/roles/veli.md`: çocuk detayı akışı.
  - `doc/pages/00_pages_index.md`: satır açıklaması.
  - `doc/architecture/widgets.md`: `TeacherConversationPicker` `compact` satırı; varsa
    `ParentWeeklyBars` satırı silinir.
  - Her birinde "Güncelleme: 2026-12-03".
- Modify: hafıza `veli_cocuk_detay_onerileri.md` + `MEMORY.md` satırı (KODLANDI, COMMIT YOK,
  test sayısı).

- [ ] **Step 1: Update the docs** (kod gerçeğine göre: ekran sırası, ölçü tanımları, durumlar).
- [ ] **Step 2: Grep for stale mentions.**
  `grep -rn "ParentWeeklyBars\|Haftalık çalışma\|Ders bazlı net" doc/` sonucu yalnız tarihî
  denetim kayıtlarında kalır.
- [ ] **Step 3: Patch the main canvas.** Önce `canvas.json` ve `ParentChildDetail.dc.html` yeniden
  okunur (taban `1796287707-5e86` ya da daha yeni). Değişiklikler:
  - "Yalnız çalışma" Tweak'inde hafta satırına "· N deneme" yazılmaz;
  - Can örneğinde "Açık ödev yok · 4 tamamlandı" ve "Hepsi ödendi" gösterilir;
  - `rapor` Tweak'i eklenir (Yüklendi / Yüklenemedi: hata satırı + Tekrar dene);
  - not `n_veli_cocukdetay` güncellenir: son üç ay, sıra.
- [ ] **Step 4: Update memory.**

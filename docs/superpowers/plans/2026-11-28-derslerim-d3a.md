# Derslerim D3-A + Yeni Ders Formu Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Öğrencinin Derslerim sekmesini D3-A tasarımına (kompakt noktalı ay + zaman çizelgesi kartları + Takvim/Liste) ve ders ekle/düzenle formunu v2'ye (serbest tarih/saat, düzgün tekrar düzenleme, onaylı silme) taşımak.

**Architecture:** Saf mantık iki dosyaya ayrılır (takvim: `lessons_calendar_logic.dart`, form: `study_entry_form_logic.dart`) ve birim testlenir. `StudentCalendarPage` `SfCalendar` yerine kendi `LessonsMonthGrid` ve `LessonTimelineCard` widget'larını kullanır. `StudyEntryFormSheet` aynı adla tam sayfa `RoleScaffold` formuna dönüşür; takvim onu `Navigator.push` ile açar. Backend değişmez.

**Tech Stack:** Flutter, `flutter_bloc`, `go_router`, `get_it` (`injector`), `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-11-28-derslerim-d3a-design.md` · Görsel: ana tuval `StudentLessons` + `StudentLessonForm`.

## Global Constraints

- Renkler yalnız `AppColors` token'larıyla (ör. `primary`, `primaryLight`, `background`, `border`, `divider`, `textPrimary`, `textSecondary`, `textBody`, `warningSurface`, `warningSurfaceStrong`, `warningBorder`, `warningText`, `warning`, `successSurface`, `successText`, `tealSurface`, `tealText`, `errorSurfaceStrong`, `error`, `dashedBorder`).
- Kartlarda **sol renkli şerit yok**. Alttan seçenek sayfası / `PopupMenuButton` yok. Yüzen düğme yok.
- Dokunma hedefleri ≥ 44px; ikon-yalnız düğmelerde `tooltip`/`Semantics` etiketi.
- Formda hazır süre çipleri ve "kaydır" kısayolu yok; tarih `showDatePicker`, saat `showTimePicker`.
- Görünen metin Türkçe; kesme işareti ASCII `'` ("Perşembe'ye").
- Bölüm başlığı yok ("Ders araçları" yazısı kalkar).
- Platform dosyaları (`pubspec.lock`, `GeneratedPluginRegistrant.swift`, `windows/flutter/*`) commit'lenmez.

## Review Focus

- Ay sınırını aşan hafta (ör. 30 Kasım–6 Aralık): komşu ayın günleri soluk ama seçilebilir; seçince o ayın verisi yüklenir. → Task 4 testi `selecting next-month day reloads`.
- Tekrarlı dersi düzenleyip yalnız saati değiştirme: kural (`BYDAY`, `UNTIL`) korunmalı. → Task 2 `parse→build round-trip`, Task 3 `edit recurring keeps rule`.
- `FREQ=MONTHLY` kural: tekrar alanına dokunulmadıkça aynen gönderilir. → Task 2 `monthly preserved`.
- Gece yarısını aşan saat (23:00 → 00:30): bitiş ≤ başlangıç sayılır, hata gösterilir (gün aşan ders desteklenmez). → Task 2 `formError` testi.
- Boş gün + "Ders ekle": form seçili günün tarihiyle açılır. → Task 4 `add opens form with selected day`.

---

### Task 1: Takvim saf mantığı

**Files:**
- Create: `mobile/lib/features/study/presentation/lessons/lessons_calendar_logic.dart`
- Test: `mobile/test/features/study/presentation/lessons/lessons_calendar_logic_test.dart`

**Interfaces:**
- Consumes: `CalendarOccurrence` (`scheduling_contracts.dart`: `startAtUtc`, `endAtUtc`, `completed`, `conflictsWithLesson`, `isTeacher`, `isSelf`).
- Produces:
  - `enum LessonStatus { none, done, skipped, conflict }`
  - `LessonStatus lessonStatusOf(CalendarOccurrence occ, DateTime nowUtc)` — öncelik: `completed`→done; `conflictsWithLesson`→conflict; geçmiş (`endAtUtc < nowUtc`) ve `isSelf`→skipped; yoksa none. Öğretmen dersi yalnız `done` alabilir.
  - `List<List<DateTime>> monthGrid(DateTime month)` — Pazartesi başlangıçlı, ayı kapsayan 5 ya da 6 haftalık yerel gün listesi.
  - `int weekIndexOf(List<List<DateTime>> grid, DateTime day)` — yoksa 0.
  - `List<CalendarOccurrence> occurrencesOn(List<CalendarOccurrence> all, DateTime day)` — yerel güne göre, başlangıca göre sıralı.
  - `String weekdayDative(DateTime day)` — "Pazartesi'ye, Salı'ya, Çarşamba'ya, Perşembe'ye, Cuma'ya, Cumartesi'ye, Pazar'a".
  - `class AgendaDay { final DateTime day; final List<CalendarOccurrence> items; }`
  - `List<AgendaDay> agendaDays(List<CalendarOccurrence> all, {required DateTime from, required DateTime until, int alwaysShowDays = 7})` — `from`'dan `until`'e (dahil) her gün; ilk `alwaysShowDays` gün boş olsa da yer alır, sonrası yalnız dersi olan günler.

- [ ] **Step 1: Failing tests** — `monthGrid(DateTime(2026,11))` 6 satır, `[0][0]==DateTime(2026,10,26)`, `[5][6]==DateTime(2026,12,6)`; `monthGrid(DateTime(2026,2))` 4 ya da 5 satır ve her satır 7 gün; `weekIndexOf(grid, DateTime(2026,11,26))==4`; `weekdayDative(DateTime(2026,11,26))=="Perşembe'ye"`, `DateTime(2026,11,29)` → `"Pazar'a"`; `lessonStatusOf` dört durum + öğretmen geçmiş dersi `none`; `agendaDays` 10 günlük aralık, ders 2. ve 9. günde → 7 gün + 9. gün = 8 eleman.
- [ ] **Step 2: Run** `cd mobile && flutter test test/features/study/presentation/lessons/lessons_calendar_logic_test.dart` → FAIL (dosya yok).
- [ ] **Step 3: Implement** yukarıdaki imzalar.
- [ ] **Step 4: Run** aynı komut → PASS.
- [ ] **Step 5: Commit** `feat(mobile): derslerim takvim saf mantigi`.

### Task 2: Form saf mantığı

**Files:**
- Create: `mobile/lib/features/scheduling/presentation/study_entry_form_logic.dart`
- Test: `mobile/test/features/scheduling/presentation/study_entry_form_logic_test.dart`

**Interfaces:**
- Produces:
  - `class RecurrenceDraft { final bool weekly; final Set<int> weekdays; final DateTime? until; final String? preservedRule; }` (`weekdays` 1=Pzt…7=Paz)
  - `RecurrenceDraft parseRecurrence(String? rule, {required DateTime anchor})` — boş → `weekly:false, weekdays:{anchor.weekday}`; `FREQ=WEEKLY;BYDAY=..` → günler; `FREQ=DAILY` → 1..7; `FREQ=MONTHLY` → `weekly:true, weekdays:{anchor.weekday}, preservedRule: rule`; `UNTIL=YYYYMMDDTHHMMSSZ` → yerel tarih (yalnız gün).
  - `String? buildRecurrence({required bool weekly, required Set<int> weekdays, required DateTime? until})` — tek sefer `null`; haftalık `FREQ=WEEKLY;BYDAY=MO,TH;UNTIL=<until yerel 23:59 → UTC, "yyyyMMddTHHmmssZ">` (gün sırası Pzt→Paz; eski formdaki `_untilStamp` biçimi).
  - `String durationLabel(int minutes)` — 45→"45 dk", 60→"1 sa", 90→"1 sa 30 dk".
  - `String? formError({required String subject, required int startMinutes, required int endMinutes, required bool weekly, required Set<int> weekdays, DateTime? startDate, DateTime? endDate})` — öncelik ve metin: boş ad → "Ders adını yaz."; `end<=start` → "Bitiş saati başlangıçtan sonra olmalı."; haftalık + gün yok → "En az bir gün seç."; haftalık + `endDate==null` → "Bitiş tarihini seç."; `endDate<startDate` → "Bitiş tarihi başlangıç tarihinden önce olamaz."; yoksa `null`.
  - `List<CalendarOccurrence> teacherConflicts(List<CalendarOccurrence> teacher, {required bool weekly, required DateTime date, required Set<int> weekdays, DateTime? until, required int startMinutes, required int endMinutes})` — yerel saat aralığı kesişen öğretmen oluşumları; tek seferde aynı gün, haftalıkta `date..until` aralığında seçili haftagünleri.
  - `String conflictText(List<CalendarOccurrence> conflicts)` — "Matematik dersinle çakışıyor: Perşembe 17:00–18:00." (ders+gün+saat tekilleştirilir, ", " ile birleşir).

- [ ] **Step 1: Failing tests** — parse/build round-trip `FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20270131T205900Z` (Europe/Istanbul'da `until`=31 Ocak 2027; testi `TZ=Europe/Istanbul` ile koş); DAILY → 7 gün; MONTHLY → `preservedRule` dolu; `durationLabel` üç değer; `formError` her dal + 23:00→00:30 hata; `teacherConflicts` örtüşen/örtüşmeyen ve haftalık aralık dışı; `conflictText` iki aynı oluşumu tek yazar.
- [ ] **Step 2: Run** `cd mobile && TZ=Europe/Istanbul flutter test test/features/scheduling/presentation/study_entry_form_logic_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `feat(mobile): ders formu saf mantigi ve tekrar ayristirma`.

### Task 3: Yeni ders formu (v2)

**Files:**
- Modify (yeniden yaz): `mobile/lib/features/scheduling/presentation/widgets/study_entry_form_sheet.dart`
- Test: `mobile/test/features/scheduling/presentation/widgets/study_entry_form_sheet_test.dart`

**Interfaces:**
- Consumes: Task 2'nin tüm fonksiyonları; `SchedulingRepository.createStudyEntry/updateStudyEntry/deleteStudyEntry`; `StudyRepository.listSubjects`; `RoleScaffold`.
- Produces:
  - `StudyEntryFormSheet({required String studentId, StudyScheduleEntry? initial, DateTime? initialDate, List<CalendarOccurrence> teacherOccurrences = const []})` — kendi `RoleScaffold`'u olan tam sayfa; kayıt/silme başarısında `Navigator.pop(true)`, × ile `pop()`.
  - `Future<bool> confirmDeleteStudyEntry(BuildContext context, {required String title, required bool recurring})` — aşağıdaki onay sayfası; Task 4 de kullanır.

Düzen (tuval `StudentLessonForm`): başlık satırı (`Dersi düzenle`/`Ders ekle` 20/w800 + düzenlemede çöp 44px `tooltip: 'Dersi sil'` + × 44px `tooltip: 'Kapat'`); çakışma varsa `warningSurfaceStrong` kutu + `conflictText`; beyaz kart r16 kenarlık `border`, iç boşluk 16: **Ders** (katalog `ChoiceChip`'leri 44px + "Yeni ders" kesikli çip → ad `TextField`; katalog boşsa ad alanı doğrudan) + **Konu** `TextField` · **Zaman** (segment `Tek sefer`/`Her hafta`; tek → `Tarih` alanı; haftalık → 7 gün düğmesi (44px, seçili `primary`) + yan yana `Başlangıç tarihi`/`Bitiş tarihi`; yan yana `Başlangıç saati`/`Bitiş saati` alanları (değer 18/w700); altında `formError ?? 'Süre: ${durationLabel}'`, hata `error` renginde) · **Hatırlatma** (Kapalı/15 dk/30 dk/1 sa/1 gün — eski değer kümesi `0,15,30,60,1440`) · **Not** (3 satır, 180 karakter). Altta beyaz şerit + 52px `FilledButton` (`formError != null || saving` → pasif). Silme onayı `showModalBottomSheet`: "Ders silinsin mi?", tekrarlıysa "… dersinin tüm tekrarları takviminden kaldırılacak.", değilse "… takviminden kaldırılacak."; [Vazgeç] dolu `primary`, [Dersi sil] `error` çerçeveli.
Tekrar: düzenlemede `parseRecurrence(initial.recurrenceRule, anchor: start)`; kullanıcı tekrar segmentine/günlere/bitiş tarihine dokunmadıysa ve `preservedRule != null` ise gönderilen kural `preservedRule`; aksi halde `buildRecurrence`.

- [ ] **Step 1: Failing widget tests** (sahte `SchedulingRepository` + `StudyRepository` `injector`'a; `TZ=Europe/Istanbul`):
  - `edit recurring prefills days and end date`: kural `FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20270131T205900Z` → "Sal" ve "Per" seçili (`Semantics selected`), "31 Ocak 2027" metni görünür.
  - `edit recurring keeps rule when only notes change`: not yazıp kaydet → `updateStudyEntry` çağrısındaki `recurrenceRule` girdiyle aynı.
  - `invalid time disables save`: 17:00–16:00 girdi → "Bitiş saati başlangıçtan sonra olmalı." görünür, kaydet `onPressed == null`.
  - `delete asks and deletes`: çöp → "Ders silinsin mi?" → "Dersi sil" → `deleteStudyEntry(id)` çağrıldı, rota `true` ile kapandı.
  - `conflict info shown`: aynı gün 17:00–18:00 öğretmen oluşumu + form 17:30–18:30 → "Matematik dersinle çakışıyor" metni; kaydet etkin.
  - `no duration chips`: "30 dk"/"45 dk" çip metinleri yok.
- [ ] **Step 2: Run** `cd mobile && TZ=Europe/Istanbul flutter test test/features/scheduling/presentation/widgets/study_entry_form_sheet_test.dart` → FAIL.
- [ ] **Step 3: Implement** formu yukarıdaki düzenle.
- [ ] **Step 4: Run** → PASS.
- [ ] **Step 5: Commit** `feat(mobile): ders formu v2 serbest tarih/saat ve onayli silme`.

### Task 4: Derslerim sayfası (D3-A)

**Files:**
- Create: `mobile/lib/features/study/presentation/lessons/lessons_month_grid.dart`
- Create: `mobile/lib/features/study/presentation/lessons/lesson_timeline_card.dart`
- Modify (yeniden yaz): `mobile/lib/features/study/presentation/pages/student_calendar_page.dart`
- Test: `mobile/test/features/study/presentation/pages/student_calendar_page_test.dart`

**Interfaces:**
- Consumes: Task 1 fonksiyonları; Task 3 `StudyEntryFormSheet(... teacherOccurrences: ...)`; `filterLessons`/`LessonFilter`; `SchedulingFormat.colorFromHex/hm/monthYear/weekdayLong`.
- Produces:
  - `LessonsMonthGrid({required List<List<DateTime>> weeks, required DateTime month, required DateTime selected, required DateTime today, required Map<DateTime, List<Color>> dots, required bool compact, required ValueChanged<DateTime> onSelect, required VoidCallback onToggleCompact})` — haftagünü başlığı (Pzt…Paz), gün düğmesi 46px (28px daire: seçili dolu `primary`, bugün `primary` halka, ay dışı `textMuted`), en çok 3 nokta (5px); altta 44px daraltma düğmesi "Yalnız bu haftayı göster"/"Tüm ayı göster". Gün düğmeleri `Key('day-yyyy-mm-dd')`.
  - `LessonTimelineCard({required CalendarOccurrence occ, required LessonStatus status, required bool expanded, required bool isLast, VoidCallback? onTap, VoidCallback? onStart, VoidCallback? onEdit, VoidCallback? onDelete})` — saat sütunu 44px, nokta 12px + `0x26` alfalı halka + 2px `border` çizgisi (son öğede yok), kart beyaz r16 + `AppShadows.soft` (çakışmada `warningSurface`/`warningBorder`); haplar: Öğretmen (`primaryLight`/`primary`) · Kendi (`tealSurface`/`tealText`); durum: Çalışıldı (`successSurface`/`successText`), Atlandı (`divider`/`textBody`), Çakışıyor (`warningSurfaceStrong`/`warningText`); alt satır `recurrenceSummary` (+ öğretmende ` · locationLabel`), çakışmada "Özel dersinle çakışıyor". Öğretmen: sağda chevron. Kendi: sağda aşağı ok (açıkken döner); açıkken `Başla` / `Düzenle` / çöp (`tooltip: 'Dersi sil'`).
  - Sayfa sırası: filtre çipleri (44px, `Tümü/Kendi/Öğretmen`) + Takvim/Liste ikon düğmesi (`tooltip: 'Takvim görünümü'`/`'Liste görünümü'`) → ay satırı (‹ `monthYear` › `Bugün`) → **Takvim:** `LessonsMonthGrid` → gün başlığı ("Bugün · " + `weekdayLong`, gün ay) + "N ders"/"Ders yok" → boşsa kesikli kutu "Bu güne ders eklenmemiş." → kartlar → 48px `FilledButton` "`${weekdayDative(day)} ders ekle`" → **Liste:** `agendaDays(from: bugün (görünen ay bu ay ise) yoksa ayın 1'i, until: ay sonu)`; gün etiketi "Bugün · …"/"Yarın · …", boş gün "Ders yok" → altta 2'li karo (Dersler ve konular → `/study/catalog?studentId=`, Ödevlerim → `/student/assignments`). Öğretmen kartı → `_openLessonDetail` (mevcut). `Başla` → `/study/timer?studentId=&subject=&topic=&lessonId=<entryId>`. Düzenle/Ekle → `Navigator.push(MaterialPageRoute(builder: (_) => StudyEntryFormSheet(...)))`, `true` dönerse `_load()`. Sil → formdaki ile aynı onay sayfası (paylaşılan `confirmDeleteStudyEntry(BuildContext, {required String title, required bool recurring}) → Future<bool>` fonksiyonu Task 3 dosyasında tanımlanır, burada çağrılır).
  - Kaldırılanlar: `SfCalendar`, `_ViewSwitcher`, `_DateNavigator`, `_ModeSwitcher`, FAB, `PopupMenuButton`, "Ders araçları" yazısı.

- [ ] **Step 1: Failing widget tests** (sahte repo bugün + yarın öğretmen/kendi oluşumları döner):
  - `renders D3-A shell`: `find.byType(FloatingActionButton)` yok, "Tümü" ve `monthYear(now)` var, `find.byType(SfCalendar)` yok, "Ders araçları" yok.
  - `own card expands to actions`: kendi dersine dokun → "Başla", "Düzenle" ve `Tooltip('Dersi sil')` görünür; tekrar dokun → kaybolur.
  - `compact shows one week`: daraltma düğmesine dokun → yalnız seçili haftanın 7 `day-*` anahtarı kalır.
  - `list mode groups days`: liste ikonuna dokun → "Bugün · " ile başlayan metin var.
  - `add opens form with selected day`: yarını seç → "…'ya/'ye ders ekle" düğmesi → `StudyEntryFormSheet` açılır ve tarih alanında yarının `longDate`'i görünür.
  - `selecting next-month day reloads`: ızgaradaki sonraki aya ait bir güne dokun → `getStudentCalendar` ikinci kez yeni aralıkla çağrılır.
- [ ] **Step 2: Run** `cd mobile && TZ=Europe/Istanbul flutter test test/features/study/presentation/pages/student_calendar_page_test.dart` → FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** → PASS; ardından `cd mobile && flutter analyze --fatal-infos` temiz ve `TZ=Europe/Istanbul flutter test` tamamı yeşil.
- [ ] **Step 5: Commit** `feat(mobile): derslerim D3-A takvim, zaman cizelgesi kartlari ve liste`.

### Task 5: Dokümanlar

**Files:**
- Modify: `doc/pages/study_student.md` (Derslerim bölümü: D3-A düzeni, form v2, kaldırılanlar), `doc/roles/ogrenci_ux.md` (§9a), `doc/roles/ogrenci.md` (Derslerim yeteneği satırı varsa), `doc/architecture/ux_rules.md` (yerinde açılan kart eylemi + ekle düğmesinin yüzmemesi kuralı varsa ilgili madde), her birinin "Güncelleme: 2026-11-28".

- [ ] **Step 1:** Yukarıdaki dosyaları koda göre güncelle; `grep -rn "SfCalendar\|Aylık/Haftalık/Günlük" doc/pages/study_student.md doc/roles/ogrenci_ux.md` öğrenci Derslerim için eski anlatım bırakmasın.
- [ ] **Step 2: Commit** `docs: derslerim D3-A ve ders formu v2`.

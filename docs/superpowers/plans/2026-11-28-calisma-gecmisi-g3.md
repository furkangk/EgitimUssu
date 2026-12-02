# Öğrenci Çalışma geçmişi G3 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/study/history` ekranını G3'e çevirmek: Çalışmalar (ay ısı takvimi + seçili günün kayıtları, yerinde düzenle/sil/ekle) ve Testler (fark hapı, yerinde düzenle/sil) sekmeleri.

**Architecture:** Repository'ye 5 istemci metodu (aralıklı seans listesi, seans/test düzenle-sil) eklenir; saf hesaplar `history_logic.dart`'ta, durum `StudyHistoryCubit`'te; UI `study/presentation/history/` altında küçük widget dosyaları. K6'daki kesikli düğme, çerçeveli düğme, alt onay sayfası ve alt çizgili sekme ortak hâle getirilip yeniden kullanılır.

**Tech Stack:** Flutter, flutter_bloc (Cubit), go_router, intl, ARB (tr şablon + en).

**Spec:** `docs/superpowers/specs/2026-11-28-calisma-gecmisi-g3-design.md`

## Global Constraints

- Çalışma alanı: worktree `.claude/worktrees/gecmis-g3`, dal `feat/ogrenci-calisma-gecmisi-g3`. **Commit yok** — kullanıcı sonda karar verir.
- Backend değişmez. Rota ve `StudyHistoryPage({required String studentId})` imzası değişmez.
- Tüm görünür metin ARB'de (`hist_*` anahtarları, tr + en). Süre biçimi `homeDuration` ("45 dk", "1 sa 10 dk", "2 sa").
- Dokunma hedefi ≥ 44px; renkler `AppColors` token'ı (yeni: `heatMid` #8FD3D5, `heatMidText` #0B3B3D).
- Kartlarda sol renk şeridi, gölge, degrade, yüzen düğme yok. Uygulama içi geri düğmesi yok.
- Gün = `startedAtUtc.toLocal()` takvim günü.
- Doğrulama: `flutter analyze` temiz, `flutter test` tamamı yeşil (`TZ=Europe/Istanbul` ile de study testleri).

## Review Focus

- **Ay sınırında seans** (yerel 30 Kasım 23:30 = UTC 20:30): Kasım'da görünmeli → Task 2 `minutesByDay` testi + Task 3 from/to testi.
- **Yaz saati / gün farkı**: gün anahtarı `DateTime(y,m,d)` yerel; `DateTime.utc` ile fark hesabı → Task 2 `monthCells` testinde Mart 2026.
- **Düzenle sırasında ay/gün değişimi**: açık form kapanmalı, eski kayda kaydedilmemeli → Task 5 widget testi (gün değiştirince form yok).
- **Test düzenlemede D+Y > Soru**: Kaydet kapalı, istek gitmez → Task 5 widget testi.
- **Silme/düzenleme API hatası**: liste değişmez, snackbar'da sunucu mesajı → Task 3 cubit testi.

---

### Task 1: Repository istemci metotları

**Files:**
- Modify: `mobile/lib/features/study/domain/study_contracts.dart` (StudyRepository arayüzü)
- Modify: `mobile/lib/features/study/data/repositories/study_repository_impl.dart`
- Test: `mobile/test/features/study/data/study_repository_history_test.dart`

**Interfaces:**
- Produces:
  - `Future<List<StudySession>> listSessionsBetween(String studentId, {required DateTime fromUtc, required DateTime toUtc})` — `GET $_base/students/{id}/sessions` `{from, to (ISO-8601 UTC), after?, limit: 100}`, imleç bitene dek.
  - `Future<StudySession> editSession(String sessionId, {required String subject, String? topic, required int effectiveMinutes, String? personalNote})` — `PUT $_base/sessions/{id}`.
  - `Future<void> deleteSession(String sessionId)` — `DELETE $_base/sessions/{id}`.
  - `Future<TestResult> editTest(TestResult original, {required int totalQuestions, required int correct, required int wrong, required int blank})` — `PUT $_base/test-results/{id}`; gövde `subject, topic, testType, testName, totalQuestions, correct, wrong, blank, penaltyDivisor: null, durationMinutes, takenOnUtc` (orijinalden).
  - `Future<void> deleteTest(String testResultId)` — `DELETE $_base/test-results/{id}`.
  - Mock dalı: `_mock` iken listSessionsBetween `_mockSessions` içinden aralığa düşenleri, edit'ler güncellenmiş kopyayı (test için net = D − Y/4) döner, delete'ler no-op.

- [x] **Step 1: Failing test** — `_FakeApiClient extends ApiClient` (lesson_session_repository_impl_test kalıbı) `get/put/delete` çağrılarını kaydeder:
  - `listSessionsBetween iki sayfayı birleştirir ve from/to gönderir`: 1. yanıt `nextCursor: 'c1'`, 2. yanıt `null`; `queries[0]['from'] == '2026-10-31T21:00:00.000Z'`, `queries[1]['after'] == 'c1'`, sonuç 3 öğe.
  - `editSession PUT gövdesi`: path `/api/study/sessions/s1`, data `{'subject':'Fizik','topic':'Kuvvet','effectiveMinutes':40,'personalNote':null}`.
  - `editTest orijinal alanları korur`: data `testType=='Topic'`, `testName==null`, `penaltyDivisor==null`, `takenOnUtc` orijinalin ISO'su, `correct==16`.
  - `deleteSession / deleteTest doğru yolu çağırır`.
- [x] **Step 2:** `cd mobile && flutter test test/features/study/data/study_repository_history_test.dart` → FAIL (metot yok).
- [x] **Step 3:** Arayüze 5 imza, impl'e gövdeler (mevcut `listSessionsPage` mapper'ı `StudyMappers.session`/`StudyMappers.test` yeniden kullanılır). Test sahteleri `noSuchMethod` kullandığı için başka test bozulmaz.
- [x] **Step 4:** Aynı komut → PASS.

### Task 2: Saf hesaplar (`history_logic.dart`)

**Files:**
- Create: `mobile/lib/features/study/presentation/history/history_logic.dart`
- Test: `mobile/test/features/study/presentation/history/history_logic_test.dart`

**Interfaces:**
- Produces:
  - `enum HeatLevel { none, low, mid, high }`; `HeatLevel heatLevelFor(int minutes)` — 0 → none, 1–29 low, 30–59 mid, ≥60 high.
  - `DateTime dayOf(DateTime any)` → yerel `DateTime(y, m, d)` (UTC girdiyi önce `toLocal()`).
  - `List<DateTime?> monthCells(DateTime month)` — Pazartesi başlangıçlı, baştaki boşluklar `null`, uzunluk 7'nin katı.
  - `List<DateTime?> weekRowOf(List<DateTime?> cells, DateTime day)` — `day`'i içeren 7'li satır.
  - `Map<DateTime, int> minutesByDay(Iterable<StudySession> sessions)` — anahtar `dayOf(startedAtUtc)`.
  - `List<StudySession> sessionsOn(Iterable<StudySession> sessions, DateTime day)` — o günün kayıtları, `startedAtUtc` azalan.
  - `TestResult? previousComparable(List<TestResult> all, TestResult t)` — aynı `subject`, `testType`, konu (`trim`, boş = null) ve daha erken `takenOnUtc` olanların en yenisi.
  - `bool monthNeedsFreeNote(DateTime month, DateTime now)` — `DateTime(month.year, month.month, 1)` < `dayOf(now) − 30 gün`.

- [x] **Step 1: Failing tests:**
  - `heatLevelFor`: 0→none, 29→low, 30→mid, 59→mid, 60→high.
  - `monthCells(DateTime(2026,11))`: ilk 6 öğe `null`, 7. öğe `DateTime(2026,11,1)`, uzunluk 42, son gerçek gün 30.
  - `monthCells(DateTime(2026,3))` (yaz saati ayı): 31 gün, tekrarsız ve sıralı.
  - `weekRowOf(... , DateTime(2026,11,26))` → `[23..29]`.
  - `minutesByDay`: UTC `2026-11-30T20:30Z` başlayan 30 dk'lık seans `TZ=Europe/Istanbul`'da `DateTime(2026,11,30)` anahtarında (testte yerel saat dilimine göre beklenen anahtar `dayOf` ile hesaplanır).
  - `previousComparable`: Matematik/Topic/Türev 9 Kas & 24 Kas, Matematik/Branch 16 Kas → 24 Kas'ın öncesi 9 Kas; 16 Kas'ın öncesi null; konu `' Türev '` ile `'Türev'` eşit.
  - `monthNeedsFreeNote(DateTime(2026,10), DateTime(2026,11,26))` true; `(DateTime(2026,11), …)` false.
- [x] **Step 2:** `flutter test test/features/study/presentation/history/history_logic_test.dart` → FAIL.
- [x] **Step 3:** Uygula (tarih farkı için `DateTime.utc(y,m,d)` kullan; DST'de 23 saatlik gün kaymasın).
- [x] **Step 4:** PASS.

### Task 3: `StudyHistoryCubit`

**Files:**
- Create: `mobile/lib/features/study/presentation/history/study_history_cubit.dart`
- Test: `mobile/test/features/study/presentation/history/study_history_cubit_test.dart`

**Interfaces:**
- Consumes: Task 1 repository metotları, Task 2 `dayOf`.
- Produces:
  - `enum HistoryLoad { loading, ready, failure }`
  - `class StudyHistoryState extends Equatable` alanları: `DateTime month` (ayın 1'i, yerel), `DateTime selectedDay`, `HistoryLoad sessionsStatus`, `List<StudySession> sessions` (ayın Completed seansları), `String? sessionsError`, `HistoryLoad testsStatus`, `List<TestResult> tests` (takenOn azalan), `String? testsError`, `bool canGoPrevious`, `bool canGoNext`; `copyWith`.
  - `StudyHistoryCubit(StudyRepository repo, {required String studentId, DateTime Function()? clock, AppLocalizations? l10n})`
  - `Future<void> load()` — ay seansları + testler (birbirinden bağımsız hata).
  - `Future<void> reloadTests()`
  - `Future<void> showPreviousMonth()` / `showNextMonth()` — ay değişir, seçili gün: içinde bulunulan ay → bugün, geçmiş ay → ayın son günü; seanslar yeniden yüklenir. Sınır: en eski = bu ay − 23, en yeni = bu ay.
  - `void selectDay(DateTime day)` — gelecek gün yok sayılır.
  - `Future<String?> addManual({required String subject, String? topic, required int minutes})` — seçili güne; bugünse `clock()`, geçmişse yerel 12:00; başarıda ay yeniden yüklenir; dönüş null = başarı, aksi hata metni.
  - `Future<String?> editSession(StudySession s, {required String subject, String? topic, required int minutes, String? note})` — başarıda listede yerinde değiştirir.
  - `Future<String?> deleteSession(StudySession s)` — başarıda listeden çıkarır.
  - `Future<String?> editTest(TestResult t, {required int total, required int correct, required int wrong})` — boş = total − correct − wrong; başarıda yerinde değiştirir.
  - `Future<String?> deleteTest(TestResult t)`.
  - Hata metni: `ApiException.message`, değilse `l10n.hist_actionFailed`.

- [x] **Step 1: Failing tests** (sahte repo `implements StudyRepository` + `noSuchMethod`, saat `DateTime(2026,11,26,15,40)`):
  - `load ay aralığını ister ve yalnız Completed tutar`: `fromUtc == DateTime(2026,11,1).toUtc()`, `toUtc == DateTime(2026,12,1).toUtc()`; Running seans dışarıda; `selectedDay == DateTime(2026,11,26)`; `canGoNext == false`.
  - `showPreviousMonth Ekim'e geçer, seçili 31 Ekim`, ardından `showNextMonth` → Kasım / 26.
  - `selectDay gelecek günü yok sayar` (27 Kasım).
  - `addManual geçmiş gün yerel öğlen gönderir`: seçili 24 Kasım → `studiedOnUtc == DateTime(2026,11,24,12).toUtc()`.
  - `deleteSession API hatasında listeyi korur ve mesajı döner`: repo `ApiException(message: 'yok')` → dönüş `'yok'`, `sessions` aynı.
  - `editTest boşu hesaplar`: total 20, D 16, Y 3 → repo'ya `blank: 1`; dönen sonuç listede.
  - `testler takenOn azalan sıralanır`.
- [x] **Step 2:** `flutter test test/features/study/presentation/history/study_history_cubit_test.dart` → FAIL.
- [x] **Step 3:** Uygula (TimerRecordsCubit kalıbı: `isClosed` kontrolleri, `lookupAppLocalizations(const Locale('tr'))` varsayılanı).
- [x] **Step 4:** PASS.

### Task 4: K6 parçalarını ortaklaştırma

**Files:**
- Modify: `mobile/lib/features/study/presentation/timer/timer_form_parts.dart` — `TimerDashedButton({required String label, required VoidCallback onTap, Key? key})` ve `TimerOutlineButton({required String label, required VoidCallback? onPressed})` buraya taşınır (gövdeler `timer_records_view.dart`'taki `_DashedAddButton`/`_DashedRRectPainter`/`_OutlineButton`).
- Modify: `mobile/lib/features/study/presentation/timer/timer_records_view.dart` — yeni public widget'ları kullanır.
- Modify: `mobile/lib/features/study/presentation/timer/discard_confirm_sheet.dart` — `Future<bool> showDangerConfirm(BuildContext, {required String title, required String body, required String keepLabel, required String confirmLabel, Key? keepKey, Key? confirmKey})` eklenir; `showDiscardConfirm` bunu `krono-confirm-back`/`krono-confirm-discard` anahtarlarıyla çağırır.
- Create: `mobile/lib/features/study/presentation/widgets/underline_tab_bar.dart` — `UnderlineTabBar({required List<String> labels, required int selected, required ValueChanged<int> onChanged})` (TimerModeTabs görünümü); `TimerModeTabs` buna devreder.

- [x] **Step 1:** Taşımayı yap; davranış değişmez.
- [x] **Step 2:** `flutter test test/features/study/presentation/timer` → mevcut K6 testleri PASS (anahtarlar ve metinler aynı).

### Task 5: Ekran (UI + ARB + renkler)

**Files:**
- Modify: `mobile/lib/core/theme/app_colors.dart` — `heatMid` #8FD3D5, `heatMidText` #0B3B3D.
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb` (+ `flutter gen-l10n`) — `hist_*` anahtarları; kullanılmayan `p19list_sessions/tests/weekly/manualSession/noSessions/startSessionHint/noTests/startTestHint/noData/noStudyThisWeek/weekTotal/sessionCount/subjectDistribution/addManual/subjectRequired/topicOptional/minutesRequired/add/subjectMinutesRequired/testCounts` silinir (başka kullanım yoksa; `grep` ile doğrula).
- Create: `mobile/lib/features/study/presentation/history/history_month_card.dart` — `HistoryMonthCard`
- Create: `mobile/lib/features/study/presentation/history/history_session_tile.dart` — `HistorySessionTile` (+ özel `_SessionEditForm`)
- Create: `mobile/lib/features/study/presentation/history/history_add_form.dart` — `HistoryAddForm`
- Create: `mobile/lib/features/study/presentation/history/history_test_card.dart` — `HistoryTestCard` (+ özel `_TestEditForm`)
- Rewrite: `mobile/lib/features/study/presentation/pages/study_history_page.dart`
- Test: `mobile/test/features/study/presentation/history/study_history_page_test.dart`

**Interfaces:**
- Consumes: Task 2–4.
- Produces (anahtarlar testler için): `hist-tab-0/1`, `hist-prev-month`, `hist-next-month`, `hist-day-YYYY-MM-DD`, `hist-compact`, `hist-session-{id}`, `hist-edit`, `hist-delete`, `hist-save`, `hist-cancel`, `hist-add-open`, `hist-add-submit`, `hist-test-{id}`, `hist-step-total/correct/wrong-minus/plus`, `hist-free-note`.

ARB (tr) metinleri spec'teki kopya ile birebir; yer tutuculu olanlar: `hist_monthSummary(total, days)` "{total} · {days} gün çalıştın", `hist_addFor(day)` "{day} için çalışma ekle", `hist_deleteSessionBody(title, duration)`, `hist_deleteTestBody(title, net)`, `hist_netDiffUp(v)` "+{v} net", `hist_netDiffDown(v)` "−{v} net", `hist_dyb(d, y, b)` "{d} doğru · {y} yanlış · {b} boş", `hist_testSub(day, type, q)` "{day} · {type} · {q} soru", `hist_blankInfo(n)` "Boş: {n} · Net kaydedince yeniden hesaplanır.".

Davranış (spec §Ekran):
- Sayfa `BlocProvider(create: StudyHistoryCubit(injector<StudyRepository>(), studentId)..load())`, `RoleScaffold(semanticTitle: l10n.hist_title)`; üstte `UnderlineTabBar([hist_tabSessions, hist_tabTests])`.
- Açık kart / düzenleme / ekleme formu sayfa `State`'inde tutulur (`String? _openId`, `String? _editingId`, `bool _adding`); gün, ay ya da sekme değişince üçü de sıfırlanır.
- Premium: `context.select<MembershipCubit, bool>` — `ProviderNotFoundException` → true.
- Sil → `showDangerConfirm` (anahtarlar `hist-confirm-keep` / `hist-confirm-delete`) → cubit → snackbar (`hist_deleted` / `hist_testDeleted` ya da hata).
- "Test sonucu gir" → `await context.push('/study/test?studentId=…')` → `reloadTests()`.

- [x] **Step 1: Failing widget tests** (`MaterialApp` + tr yerelleştirme + `BlocProvider<MembershipCubit>` yok; sahte repo; saat `DateTime(2026,11,26,15,40)` cubit'e enjekte edilecek şekilde sayfaya `@visibleForTesting DateTime Function()? clock` parametresi eklenir):
  - `takvim ve bugünün kayıtları`: "Kasım 2026", "1 sa 10 dk · 2 gün çalıştın" (iki gün: 45 + 25), `hist-day-2026-11-26` seçili; "Matematik · Türev" görünür; "Seanslar"/"Haftalık" yok.
  - `güne dokununca o günün kayıtları`: `hist-day-2026-11-24` → "Fizik · Newton yasaları"; boş gün → "Bu gün çalışma kaydı yok." ve "24 Kasım için çalışma ekle" metni (tarih biçimi `d MMMM`).
  - `kart açılır, düzenle kaydeder`: satıra dokun → "Mola"; `hist-edit` → süre artı → `hist-save` → repo.editSession `effectiveMinutes == 50`; "Kayıt güncellendi".
  - `gün değişince form kapanır` (Review Focus).
  - `sil onayı`: `hist-delete` → "Bu kayıt silinsin mi?" → `hist-confirm-delete` → repo.deleteSession çağrıldı, satır yok.
  - `testler: fark hapı ve D+Y>Soru`: `hist-tab-1` → "+2,25 net" (tr ondalık virgül), "İlk sonuç"; düzenle → Doğru'yu Soru'yu aşana dek artır → "Doğru ve yanlış toplamı soru sayısını geçemez." ve `hist-save` kapalı.
- [x] **Step 2:** `flutter test test/features/study/presentation/history/study_history_page_test.dart` → FAIL.
- [x] **Step 3:** Widget'ları ve sayfayı uygula; `flutter gen-l10n`.
- [x] **Step 4:** PASS; `flutter test test/shared/role_scaffold_routes_test.dart` PASS (rota).

### Task 6: Dokümanlar ve tam doğrulama

**Files:**
- Modify: `doc/pages/study_student.md` (Çalışma geçmişi bölümü G3), `doc/pages/00_pages_index.md` (satır açıklaması), `doc/modules/m08_study.md` (mobil istemci: PUT/DELETE sessions & test-results, sessions from/to), `doc/roles/ogrenci.md` + `doc/roles/ogrenci_ux.md` (geçmişte düzenle/sil, takvim), `doc/architecture/design_system.md` (heatMid token'ları), `doc/architecture/ux_rules.md` (yerinde düzenleme + alttan silme onayı kalıbı tekrar kullanımı, varsa ilgili madde); her birinde "Güncelleme: 2026-11-28".

- [x] **Step 1:** Dokümanları koda göre güncelle.
- [x] **Step 2:** `cd mobile && flutter analyze` → "No issues found!"
- [x] **Step 3:** `flutter test` → tamamı PASS; `TZ=Europe/Istanbul flutter test test/features/study` → PASS.

## Uygulama notları (2026-11-28)

- Görevler bu oturumda sırayla uygulandı; commit yok (kullanıcı kararı bekleniyor).
- Plan dışı küçük ekler: `TimerTextField.maxLines` (not alanı), `TimerStepper.stackedLabel` + değer `FittedBox` (320px + 1,5 yazı ölçeğinde "1 sa 10 dk" taşmasın), `history_format.dart` (metin biçimleri), 320 genişlik taşma testi.
- Kullanılmayan 19 `p19list_*` ARB anahtarı silindi (`p19list_weekly`, `p19list_noStudyThisWeek`, `p19list_topicOptional` başka ekranlarda kullanıldığı için kaldı).
- Doğrulama: `flutter analyze` temiz; `flutter test` tamamı yeşil; `TZ=Europe/Istanbul flutter test test/features/study` yeşil.

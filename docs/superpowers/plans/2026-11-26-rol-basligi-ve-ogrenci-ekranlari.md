# Rol başlığı (1D) + alt menü (S2) + Çalışma (Ç7) + Kronometre (K6) — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Tuvalde onaylanan yeni üst başlığı ve alt menüyü üç rolün oturumlu tüm ekranlarına, yeni Çalışma gövdesini ve yeni Kronometre ekranını öğrenci tarafına Flutter'da uygulamak.

**Architecture:** Tek bir `RoleScaffold` (1D başlık + gövde + isteğe bağlı alt menü) tüm sayfaların iskeleti olur; başlık verisi (branş / sınıf / çocuk sayısı / foto) uygulama genelinde tek `HeaderProfileCubit`'ten gelir. Üç alt menü kamu API'lerini (enum + `current`) korur, çizimi ortak `S2NavBar`'a devreder. Çalışma ve Kronometre ekranlarının hesap mantığı saf fonksiyonlara (birim testli), görünümleri küçük dosyalara bölünür. Backend değişmez.

**Tech Stack:** Flutter, flutter_bloc (Cubit), go_router, get_it (`injector`), ARB l10n (tr/en).

**Spec:** [`docs/superpowers/specs/2026-11-26-rol-basligi-ve-ogrenci-ekranlari-design.md`](../specs/2026-11-26-rol-basligi-ve-ogrenci-ekranlari-design.md)

## Global Constraints

- Dal `feat/p22-siniflar`. **Commit YOK** (kullanıcı kararı: sonda topluca karar verilecek). Değişiklikler çalışma alanında kalır; her görev sonunda dokunulan dosyaların listesi raporlanır. Başlangıçta zaten değişmiş olan `docs/superpowers/plans/2026-11-13-22-siniflar-backend.md`, `mobile/pubspec.lock`, `mobile/macos/…`, `mobile/windows/…`, `doc/_tools/__pycache__/` bu işe ait değildir: dokunulmaz, incelemede yok sayılır.
- **Uygulama içi geri düğmesi yok** (kullanıcı kararı): itilen ekranlarda AppBar kaldırılır, geri dönüş sistem geri tuşu/hareketiyle olur. Hiçbir yeni widget "Geri" düğmesi çizmez.
- Görünen metinler tr/en ARB'de; anahtar deseni `^[a-z][a-zA-Z0-9]*_[a-zA-Z0-9]+$`; önekler: başlık `rolehdr_`, Çalışma `stuhome_`, Kronometre `krono_`. Yeni/dokunulan sunum dosyaları `test/l10n/localization_test.dart` içindeki `_migratedFiles` listesine eklenir.
- Renk/ölçü değerleri spec'ten birebir; köşe yalnız 12/16/20/24/28(başlık)/tam yuvarlak; tek gölge `AppShadows.soft`; dokunma hedefi ≥ 44.
- Her görevin sonunda: `cd mobile && flutter analyze --fatal-infos` temiz ve ilgili testler yeşil; son görevde tam `flutter test`.
- CLAUDE.md doküman bakımı: her görev kendi dokümanını aynı görevde günceller, "Güncelleme: 2026-11-26".

## Review Focus

1. **Sağlayıcısı olmayan ağaç:** birçok mevcut widget testi `HeaderProfileCubit` (ve bazıları `AuthCubit`) vermeden sayfa pompalıyor → `RoleHeader` çökmeden yalnız rol/ad yedeğine düşmeli (Task 1 testi).
2. **Geri dönüş:** AppBar kaldırıldıktan sonra itilen ekrandan **sistem geri** (Android geri / `handlePopRoute`) önceki ekrana dönmeli; hiçbir ekranda "Geri" düğmesi olmamalı (Task 3–5 rota testleri).
3. **Boş/eksik veri:** hedefsiz öğrenci (goal 0), hiç seansı olmayan öğrenci ("Kaldığın yerden" gizli), teslim tarihi olmayan ödev (çizelgede en sonda), haftalık özet hatası (kart yine çizilir) (Task 6–7 testleri).
4. **Yanlışlıkla iptal:** × tek dokunuşta seansı silmemeli; yalnız onaydan sonra `discard` çağrılmalı (Task 8 testi).
5. **Küçük ekran / büyük yazı:** 320×568 ve 1.5 metin ölçeğinde başlık adı/hapları ve kadran taşmamalı (`all_pages_layout_test` Task 9'da tam koşar).

---

### Task 1: Renkler, `HeaderProfileCubit`, `RoleHeader`, `RoleScaffold`

**Files:**
- Modify: `mobile/lib/core/theme/app_colors.dart` (yeni sabitler)
- Create: `mobile/lib/shared/role_header/header_profile_cubit.dart`, `mobile/lib/shared/role_header/header_profile_state.dart`
- Create: `mobile/lib/shared/widgets/role_header.dart`, `mobile/lib/shared/widgets/role_scaffold.dart`
- Modify: `mobile/lib/app/app.dart` (cubit sağlama + oturum değişiminde yükleme)
- Modify: `mobile/lib/l10n/app_tr.arb`, `app_en.arb`; `mobile/test/l10n/localization_test.dart`
- Test: `mobile/test/shared/role_header_test.dart`, `mobile/test/shared/header_profile_cubit_test.dart`
- Docs: `doc/architecture/widgets.md` (RoleHeader, RoleScaffold satırları), `doc/architecture/design_system.md` (yeni renkler)

**Interfaces:**
- Produces:
  - `AppColors`: `headerPill = 0xFF163E66`, `headerPillText = 0xFFDCE6F2`, `avatarSilhouette = 0xFF8FA6C1`, `amberInk = 0xFF2A1A00`, `navInactive = 0xFF6B7686`, `navBorder = 0xFFECEFF3`, `successText = 0xFF127A5B`, `warningText = 0xFF9A5B00`, `tealText = 0xFF13706F`, `tealSurface = 0xFFE3F5F5`, `purpleText = 0xFF6B3FD8`, `purpleSurface = 0xFFF1EBFE`, `infoText = 0xFF1E63C7`, `dashedBorder = 0xFFC7CDD6`.
  - `enum HeaderRole { teacher, student, parent, other }`; `HeaderRole headerRoleOf(List<String> roles)` (sıra: Teacher > Student > Parent > other).
  - `class HeaderProfileState { final String? userId; final HeaderRole role; final String? subject; final String? gradeLevel; final int? childCount; final String? photoUrl; }`
  - `class HeaderProfileCubit extends Cubit<HeaderProfileState> { HeaderProfileCubit({TeacherRepository?, StudentRepository?, ParentRepository?}); static HeaderProfileCubit create(); Future<void> loadFor(UserSession? session); Future<void> reload(); }` — aynı `userId` için ikinci `loadFor` ağ çağrısı yapmaz; `reload` zorlar; repo hatası → yalnız `role` dolu state.
  - `class RoleHeaderAction { const RoleHeaderAction({required IconData icon, required String tooltip, required VoidCallback onPressed}); }`
  - `class RoleHeader extends StatelessWidget { const RoleHeader({List<RoleHeaderAction> actions = const [], String? semanticTitle}); }` — geri düğmesi **yok**. Yükseklik **en az** 100 (`minHeight`, sabit değil). Başlıkta zil hariç en fazla **2** eylem düğmesi (veli Mesajlar dahil; fazlası gövdeye). Öğretmen fotoğrafı: `profilePhotoUrl` sunucu indirme rotası olduğundan öğretmen profil sayfasındaki mevcut fotoğraf yükleyicisi yeniden kullanılır; yüklenemezse siluet.
  - `class RoleScaffold extends StatelessWidget { const RoleScaffold({required Widget body, Widget? bottomNavigationBar, Widget? floatingActionButton, List<RoleHeaderAction> actions = const [], String? semanticTitle, Color? backgroundColor}); }` — `Scaffold(body: Column[RoleHeader, Expanded(body)])`, `AnnotatedRegion<SystemUiOverlayStyle>(SystemUiOverlayStyle.light)`.
  - Profil rotaları: öğretmen `/teacher-profile`, öğrenci `/student/profile`, veli `/parent/profile` (`app_router.dart` satır 213/311/525'te doğrulandı); avatar dokunuşu öğrenci/veli için `context.go` (sekme kökü), öğretmen için `context.push`.

- [ ] **Step 1: Yazılı testler (başarısız)** — `role_header_test.dart`:
  - `testWidgets('öğrenci: ad, sınıf ve rol hapı görünür')` → `HeaderProfileState(role: student, gradeLevel: '12')` ile `find.text('12. sınıf')`, `find.text('Öğrenci')`, `find.text(<fullName>)`.
  - `testWidgets('öğretmen: branş hapı')` → `subject: 'Matematik'` → `find.text('Matematik')`, `find.text('Öğretmen')`.
  - `testWidgets('veli: çocuk sayısı ve Mesajlar düğmesi')` → `childCount: 2` → `find.text('2 çocuk')`, `find.byTooltip('Mesajlar')`.
  - `testWidgets('okunmamış 0 iken rozet yok, 120 iken 99+')`.
  - `testWidgets('HeaderProfileCubit sağlanmamışsa çökmez, yalnız rol hapı')` → AuthCubit rolü Student, cubit yok → `find.text('Öğrenci')`, exception yok.
  - `testWidgets('itilen ekranda da geri düğmesi çizilmez')` → `Navigator.push` sonrası `find.byIcon(Icons.arrow_back)` ve `find.byIcon(Icons.arrow_back_ios_new_rounded)` 0, `find.byType(BackButton)` 0.
  - `testWidgets('320 genişlik, 1.5 metin ölçeği: veli başlığında Mesajlar + zil ile uzun ad taşmaz')` → ad `'Ayşegül Karaosmanoğlu Yılmaz'`, `childCount: 12`, `tester.takeException()` null.
  - `header_profile_cubit_test.dart`: `loadFor` öğretmen → `subject` dolar; repo hata fırlatır → state `role` dolu, alanlar null; aynı kullanıcı ikinci kez → repo çağrı sayısı 1; `loadFor(null)` sonra başka rolde `loadFor(veli)` → `subject`/`gradeLevel` null, `childCount` yeni değer (eski haplar kalmaz).
- [ ] **Step 2:** `cd mobile && flutter test test/shared/role_header_test.dart test/shared/header_profile_cubit_test.dart` → derleme hatasıyla FAIL.
- [ ] **Step 3:** Renkleri, state/cubit'i, `RoleHeader`/`RoleScaffold`'u yaz. Sağlayıcı yokluğu: `BlocProvider.of<T>(context, listen: true)` çağrısını `ProviderNotFoundException` yakalayan küçük bir yardımcıyla sar (AuthCubit ve HeaderProfileCubit için). Sınıf biçimi: `gradeLevel` yalnız rakamsa `rolehdr_grade(n)`, değilse olduğu gibi. ARB: `rolehdr_teacher, rolehdr_student, rolehdr_parent, rolehdr_grade({grade}), rolehdr_children({count}), rolehdr_back, rolehdr_notifications, rolehdr_messages, rolehdr_profile`. `app.dart`'ta `NotificationsCubit` yanına `BlocProvider(create: (_) => HeaderProfileCubit.create())` + mevcut oturum dinleyicisinde `loadFor(session)`.
- [ ] **Step 4:** Aynı testler PASS; `flutter analyze --fatal-infos` temiz; `flutter test test/l10n` PASS.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 2: S2 alt menü (üç rol)

**Files:**
- Create: `mobile/lib/shared/widgets/s2_nav_bar.dart`
- Modify: `mobile/lib/shared/widgets/app_bottom_nav.dart`, `mobile/lib/features/study/presentation/widgets/student_bottom_nav.dart`, `mobile/lib/features/parent/presentation/widgets/parent_widgets.dart` (yalnız `ParentBottomNav`)
- Test: `mobile/test/shared/s2_nav_bar_test.dart`; mevcut `test/shared/design_reference_test.dart`, `test/shared/responsive_widgets_test.dart`, `test/features/study/presentation/widgets/student_nav_tab_test.dart` yeşil kalmalı
- Docs: `doc/architecture/widgets.md` (üç menü satırı + S2NavBar), `doc/architecture/ux_rules.md` (seçili sekme kuralı)

**Interfaces:**
- Produces: `class S2NavItem { const S2NavItem({required IconData icon, required IconData selectedIcon, required String label, required bool selected, required VoidCallback? onTap}); }`, `class S2NavBar extends StatelessWidget { const S2NavBar({required List<S2NavItem> items}); }`. `AppBottomNav`, `StudentBottomNav`, `ParentBottomNav` ve enum'ları **imza olarak aynen kalır**.
- İkon çiftleri (çizgi → dolu): öğretmen `home_outlined→home_rounded`, `calendar_month_outlined→calendar_month`, `group_outlined→group`, `account_balance_wallet_outlined→account_balance_wallet`, `grid_view_outlined→grid_view_rounded`; öğrenci `timer_outlined→timer`, `menu_book_outlined→menu_book`, `bar_chart_outlined→bar_chart`, `person_outline→person`; veli `home_outlined→home_rounded`, `group_outlined→group`, `notifications_none→notifications`, `person_outline→person`.

- [ ] **Step 1: Test (başarısız)** — `s2_nav_bar_test.dart`: seçili öğede `selectedIcon` ve `AppColors.primary` renkli etiket (`FontWeight.w700`); seçili olmayanda çizgi ikon + `AppColors.navInactive`; seçili öğenin üstünde 28×2 çizgi (`find.byKey(const ValueKey('s2-indicator'))` bir tane); seçili öğeye dokunma `onTap` çağırmaz; 4 ve 5 öğe 320 genişlikte taşmaz.
- [ ] **Step 2:** `flutter test test/shared/s2_nav_bar_test.dart` → FAIL.
- [ ] **Step 3:** `S2NavBar`'ı spec §2 ölçüleriyle yaz; üç menüyü ona devret (etiket kaynakları değişmez, `Semantics(selected:)` korunur).
- [ ] **Step 4:** Yeni + üç mevcut test dosyası PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 3: Öğretmen ve ortak ekranlar → `RoleScaffold`

**Files:**
- Modify (sekme kökleri, `AppPageHeader` → `RoleScaffold` + `bottomNavigationBar`): `features/dashboard/.../dashboard_page.dart`, `students_page.dart`, `payments_page.dart`, `assignments_page.dart`, `scheduling_page.dart`, `lesson_sessions_page.dart`, `shared/widgets/teacher_program_shell.dart`, `more_page.dart`. Sayfa içi "Merhaba …"/sayfa adı başlığı kalkar (`semanticTitle`'a gider).
- Modify (itilen, `AppBar` → `RoleScaffold(actions: …)`): öğretmen/ortak sayfalardaki her `AppBar(` — liste: `grep -rln "AppBar(" mobile/lib/features | grep -v -e features/auth -e features/study -e features/parent` (lesson_detail, lesson_note_view/form, payment_declarations, payment_form, lesson_requests, student_invitations, teacher_profile, progress_overview, student_analysis, teacher_reports, account_info, device_sessions, öğretmen student_assignments, settings/membership sayfaları). Ayrıca `notifications_page.dart` `_Header` ve `messaging` `MessagingHeader`: inbox'ta kaldır; sohbette karşı tarafın adı/avatarı başlığın **altında** tek satır olarak kalır (`MessagingHeader(showBack: false)` parametresi eklenir).
- Modify: öğretmen profil düzenleme kaydı başarılıysa `context.read<HeaderProfileCubit>().reload()` (sağlayıcı yoksa yut).
- Test: mevcut `test/shared/design_flow_test.dart`, `test/flows/three_role_journey_test.dart` + yeni `mobile/test/shared/role_scaffold_routes_test.dart`
- Docs: `doc/pages/dashboard.md` ve dokunulan sayfa md'leri (başlık/geri notu), `doc/architecture/ux_rules.md` (itilen ekranda geri düğmesi başlıkta)

**Interfaces:**
- Consumes: `RoleScaffold`, `RoleHeaderAction`, `HeaderProfileCubit.reload()` (Task 1).

- [ ] **Step 1: Test (başarısız)** — `role_scaffold_routes_test.dart`: GoRouter ile `/dashboard` → `find.byType(RoleHeader)` 1, `find.byType(AppBottomNav)` 1; `/dashboard`'dan `push(<ders detayı rotası>)` (gerçek rota adını `app_router.dart`'tan al) → `find.byType(AppBar)` 0, `find.byType(BackButton)` 0; `await tester.binding.handlePopRoute()` (sistem geri) → yeniden `/dashboard`; `/messages` → `RoleHeader` 1.
- [ ] **Step 2:** `flutter test test/shared/role_scaffold_routes_test.dart` → FAIL.
- [ ] **Step 3:** Sayfaları dönüştür; her `AppBar` eylemi `RoleHeaderAction`'a, `bottom:` (TabBar) varsa gövdenin üstüne taşınır. Kullanılmayan `AppPageHeader` dosyasını **bu görevde silme** (öğrenci sayfaları Task 4'te).
- [ ] **Step 4:** Yeni test + `design_flow_test`, `three_role_journey_test`, `test/features/dashboard`, `test/features/messaging`, `test/features/notifications`, `test/shared/all_pages_layout_test.dart` PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 4: Öğrenci ekranları → `RoleScaffold` (Kronometre hariç)

**Files:**
- Modify (sekme kökleri): `student_home_page.dart` (yalnız iskelet; gövde Task 6), `student_calendar_page.dart`, `student_tests_page.dart`, `student_profile_page.dart`.
- Modify (itilen, `AppBar` →): `achievements_page`, `student_goals_overview_page`, `student_lesson_detail_page`, `student_profile_edit_page` (+ kayıtta `HeaderProfileCubit.reload()`), `student_teacher_page`, `study_goals_page`, `study_history_page`, `study_notes_page`, `subject_catalog_page`, `test_entry_page`; öğrenci `student_assignments` sayfası Task 3'te değilse burada.
- Delete: `mobile/lib/shared/widgets/app_page_header.dart` (artık kullanılmıyorsa; `grep -rn AppPageHeader mobile/lib` boş olmalı).
- Test: `test/features/study/student_profile_links_test.dart`, `test/features/study/no_demo_surfaces_test.dart` (beklentiler Task 6'da güncellenir; bu görevde başlık kaynaklı kırılma varsa düzelt)
- Docs: `doc/pages/study_student.md` (Navigasyon: başlık/geri), `doc/architecture/widgets.md` (AppPageHeader satırı kaldırıldı)

- [ ] **Step 1: Test (başarısız)** — `role_scaffold_routes_test.dart`'a ekle: öğrenci `/student-home` → `RoleHeader` 1, `StudentBottomNav` 1; `push('/study/history?studentId=s')` → `AppBar` 0, `BackButton` 0; `handlePopRoute()` → `/student-home`.
- [ ] **Step 2:** FAIL doğrula.
- [ ] **Step 3:** Dönüştür; `AppPageHeader`'ı sil.
- [ ] **Step 4:** `flutter test test/features/study test/shared/role_scaffold_routes_test.dart test/shared/all_pages_layout_test.dart` PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 5: Veli ekranları → `RoleScaffold`

**Files:**
- Modify: `parent_home_page.dart` (başlıktaki Mesajlar/Bildirimler IconButton'ları kalkar — `RoleHeader` veli için Mesajlar'ı kendisi koyar), `parent_children_page.dart`, `parent_notifications_page.dart`, `parent_profile_page.dart`, `parent_child_detail_page.dart`, `student_parents_page.dart` (veli tarafı `AppBar`'lar).
- Modify: `parent_widgets.dart` — `ParentHeader` silinir (kullanım kalmazsa).
- Test: `test/features/parent/parent_home_routes_test.dart` güncellenir: `byTooltip('Mesajlar')` → `/messages` ve `byTooltip('Bildirimler')` → `/notifications` korunur; `'Merhaba, Test'` beklentisi → oturum adı (`FakeAuthRepository.defaultSession` `fullName`'i) ve `'Veli'` hapı.
- Docs: `doc/pages/parent.md` (başlık: Mesajlar + zil; ParentHeader kaldırıldı), `doc/architecture/widgets.md` (ParentBottomNav satırı)

- [ ] **Step 1:** `parent_home_routes_test.dart` beklentilerini güncelle → FAIL.
- [ ] **Step 2:** `flutter test test/features/parent` → FAIL doğrula.
- [ ] **Step 3:** Dönüştür, `ParentHeader`'ı sil.
- [ ] **Step 4:** `flutter test test/features/parent test/flows test/shared/all_pages_layout_test.dart` PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 6: Çalışma sekmesi gövdesi (Ç7)

**Files:**
- Modify: `features/study/presentation/cubit/study_home_cubit.dart`, `study_home_state.dart` (haftalık özet)
- Create: `features/study/presentation/home/week_bars.dart`, `features/study/presentation/home/home_timeline.dart` (saf mantık), `features/study/presentation/home/week_card.dart`, `home_shortcuts.dart`, `home_timeline_view.dart` (görünümler)
- Modify: `student_home_page.dart` (yeni gövde; eski kart sınıfları ve kullanılmayan `dashboard_stats.dart` `WeeklyStat` silinir)
- Test: `test/features/study/presentation/home/week_bars_test.dart`, `home_timeline_test.dart`, `test/features/study/student_home_c7_test.dart`; `no_demo_surfaces_test.dart` güncellenir
- Docs: `doc/pages/study_student.md` (`/student-home` satırı: Ç7), `doc/roles/ogrenci.md` (Çalışma sekmesi)

**Interfaces:**
- Produces:
  - `StudyHomeState` + `final WeeklySummary? weekly;` (cubit `getDashboard` ile **paralel** `getWeeklySummary`; haftalık hata sayfayı hataya düşürmez → `weekly: null`).
  - `enum WeekBarKind { past, today, future }`; `class WeekBar { final int weekdayIndex; final int minutes; final WeekBarKind kind; final double heightFraction; }`; `List<WeekBar> buildWeekBars(WeeklySummary? weekly, DateTime today)` — 7 öğe Pazartesi başlangıçlı (`weekly.weekStartDate` varsa ondan, yoksa `today`'in haftası), `heightFraction` = dakika / haftanın maksimumu (maks 0 ise hepsi 0), gelecek günler `minutes` ne olursa olsun `future`.
  - `enum HomeTimelineKind { lesson, assignment }`; `enum HomeDayLabel { today, tomorrow, date, none }`; `class HomeTimelineEntry { final DateTime? at; final HomeTimelineKind kind; final String title; final String subtitle; final HomeDayLabel dayLabel; final String route; }`; `List<HomeTimelineEntry> buildHomeTimeline({required List<…> lessons, required List<…> assignments, required DateTime now})` — ders/ödev tipleri ve filtreler (gelecek dersler, teslim edilmemiş ödevler, en fazla 3 ödev) mevcut `_UpcomingLessonCardState`/`_UpcomingAssignmentsCardState` mantığından alınır; en yakın 2 ders; zamana göre artan, `at == null` en sonda. Ders tipi `LessonSchedule` (öğretmen adı **yok**), ödev tipi `AssignmentItem` (ders adı **yok**) → alt satırlar: ders = `stuhome_privateLesson` ("Özel ders") + ` · ` + biçim (`lessonFormat` Online/Yüz yüze, yoksa `locationLabel`, ikisi de yoksa yalnız "Özel ders"); ödev = teslim metni (`stuhome_dueTomorrow` "teslim yarın", `stuhome_dueOn({date})` "teslim {29 Kasım}", `stuhome_noDue` "teslim tarihi yok"). Ödev yükleme hatası: çizelgenin altında satır içi "Ödevler alınamadı" + "Tekrar dene" (dersler yine görünür); ders ve ödev ikisi de boşsa tek boş durum metni "Yaklaşan ödev yok" korunur (mevcut ARB anahtarı).
  - ARB `stuhome_thisWeek({total})`, `stuhome_streak({days})`, `stuhome_today`, `stuhome_todayOfGoal({done},{goal})`, `stuhome_todayOnly({done})`, `stuhome_start`, `stuhome_lesson`, `stuhome_assignment`, `stuhome_tomorrow`, `stuhome_noDue`, gün kısaltmaları `stuhome_mon…stuhome_sun`; süre biçimi `{h} sa {m} dk` / `{m} dk` için `stuhome_hoursMinutes`, `stuhome_minutes`.

- [ ] **Step 1: Saf mantık testleri (başarısız)** — `week_bars_test.dart`: `today = Çarşamba`, perDay Pzt 30 / Sal 60 / Çar 45 / Per 90 → Pzt `past` 0.5, Sal `past` 1.0, Çar `today` 0.75, Per `future` (90 olsa da), Cmt/Paz `future`; `weekly == null` → 7 öğe, hepsi 0, Çar `today`. `home_timeline_test.dart`: bugün 16:00 ders + yarın 23:59 ödev + 29 Kas ödev + tarihsiz ödev → sıra [ders, yarın, 29 Kas, tarihsiz], etiketler [today, tomorrow, date, none]; 4 ödev verilince 3'ü alınır.
- [ ] **Step 2:** `flutter test test/features/study/presentation/home` → FAIL.
- [ ] **Step 3:** Saf fonksiyonları yaz → PASS.
- [ ] **Step 4: Sayfa testi (başarısız)** — `student_home_c7_test.dart` (pompa düzeni `no_demo_surfaces_test.dart` gibi): `find.text('Bu hafta')` yok ama `find.textContaining('Bu hafta')` var; `find.text('7 gün seri')`; `find.text('Çalışmaya başla')` dokununca `/study/timer?studentId=` push edilir (GoRouter'lı pompa); `'Hızlı erişim'`, `'Yaklaşan dersler'`, `'Yaklaşan ödevler'` **yok**; hedef 0 iken `'/ 0 dk'` yok; `getWeeklySummary` hata fırlatınca sayfa hata görünümüne düşmez. `no_demo_surfaces_test.dart`: `'7'` → `'7 gün seri'`, `'Çalışmaya Başla'` → `'Çalışmaya başla'`; `'Ödevler alınamadı'`, `'Tekrar dene'`, `'Yaklaşan ödev yok'` korunur.
- [ ] **Step 5:** FAIL doğrula → görünümleri spec §3 ölçüleriyle yaz, eski gövdeyi kaldır → PASS; analyze temiz.
- [ ] **Step 6:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 7: Kronometre — hazırlık ve Kayıtlarım (K6)

**Files:**
- Create: `features/study/presentation/timer/timer_prep_view.dart` (Kronometre sekmesi), `timer_records_view.dart`, `timer_records_cubit.dart`, `timer_mode_tabs.dart` (Kronometre/Kayıtlarım alt çizgili sekmeler)
- Modify: `features/study/presentation/pages/study_timer_page.dart` → yalnız `RoleScaffold` + cubit durumuna göre görünüm seçimi (aktif seans → Task 8 görünümü; özet → Task 8; aksi halde sekmeler). Eski hazırlık widget'ları buradan kaldırılır; veri yükleyicileri (`_loadRecentSessions`, `_loadScheduledSubjects`, `_loadCatalog`, `_resolveCatalogIds`) `timer_prep_view.dart`'a taşınır, davranışları korunur.
- Test: `test/features/study/presentation/timer/timer_prep_view_test.dart`, `timer_records_cubit_test.dart`
- Docs: `doc/pages/study_student.md` (`/study/timer` satırı yeniden yazılır)

**Interfaces:**
- Consumes: `StudyTimerCubit.start(studentId, subject, topic, {lessonId, subjectId, topicId, targetMinutes})`, `StudyRepository.listSessions`, `createManualSession(studentId, {subject, topic, effectiveMinutes, studiedOnUtc})`, `SchedulingRepository.getStudentCalendar` (`CalendarOccurrence.entryId/source/subject/topic`).
- Produces:
  - `enum TimerMode { stopwatch, records }`; `enum PrepSource { program, free, manual }` (varsayılan `program`; program dersi yoksa `manual`).
  - `class TimerRecordsCubit extends Cubit<TimerRecordsState> { TimerRecordsCubit(StudyRepository repo); Future<void> load(String studentId); Future<bool> addManual({required String studentId, required String subject, String? topic, required DateTime day, required int minutes}); }`; `TimerRecordsState { status, List<StudySession> items /* en yeni 10, Running/Paused hariç */, String? error }`.
  - `StudyTimerPage` yeni parametresi yok; Task 8 `onOpenRecords` geri çağrısıyla sekmeyi değiştirir: `void Function() onOpenRecords`.
  - ARB `krono_tabStopwatch, krono_tabRecords, krono_resume, krono_srcProgram, krono_srcFree, krono_srcManual, krono_freeHint, krono_topicsOf({subject}), krono_target, krono_minutes({n}), krono_start, krono_privateLesson({teacher}), krono_ownPlan, krono_addForgotten, krono_addTitle, krono_subject, krono_date, krono_duration, krono_cancel, krono_add, krono_sourceStopwatch, krono_sourceManual, krono_allHistory`.

- [ ] **Step 1: Test (başarısız)** — `timer_records_cubit_test.dart`: `load` Running/Paused seansları dışlar, en yeni 10; `addManual(minutes: 30)` `createManualSession(effectiveMinutes: 30)` çağırır ve yeniden yükler; repo hatası → `false` + `error`. `timer_prep_view_test.dart`: son seans yoksa `'Kaldığın yerden devam et'` yok, varsa var ve dokununca `start` son seansın ders/konusuyla çağrılır; `Serbest` sekmesinde konu çipleri yok; hedef `−` 5'te durur, `+` 180'de durur, varsayılan `'45 dk'`; konu çipi çoklu seçilir; `Kayıtlarım` sekmesi formu `Ekle` ile `addManual` çağırır.
- [ ] **Step 2:** `flutter test test/features/study/presentation/timer` → FAIL.
- [ ] **Step 3:** Spec §4 hazırlık + Kayıtlarım'ı yaz; serbest çalışma için mevcut sayfadaki serbest çalışma ders/konu değerlerini aynen kullan. Program kartı alt satırı: `source == 'Teacher'` → "Özel ders" (öğretmen adı yok), `'Self'` → "Kendi planın"; en yakın 3 gelecek oluşum (`startAtUtc >= now`). Elle ekleme formu `study_history_page.dart`'taki manuel seans formunun doğrulamalarını (ders zorunlu, süre > 0, gelecek tarih yok) aynen kullanır. `study_student.md`'ye not: K6 ile manuel ekleme kronometreye geri geldi (2026-08-19'daki "ikinci manuel ekleme yok" kararı kullanıcı onayıyla değişti; aynı backend ucu kullanılır).
- [ ] **Step 4:** PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 8: Kronometre — çalışırken, mola, onaylı iptal, özet (K6)

**Files:**
- Create: `features/study/presentation/timer/tick_dial.dart`, `timer_running_view.dart`, `discard_confirm_sheet.dart`, `timer_summary_view.dart`, `timer_math.dart`
- Modify: `study_timer_page.dart` (görünüm seçimi), `timer_accumulator.dart` gerekirse
- Modify: `features/study/presentation/cubit/study_timer_cubit.dart` — hedef süre seans kimliğiyle `SharedPreferences`'a yazılır (`krono_target_<sessionId>`), `restore`'da okunur, `complete`/`discard`'da silinir (uygulama yeniden açılınca kadran boş kalmasın)
- Test: `test/features/study/presentation/timer/timer_math_test.dart`, `timer_running_view_test.dart`
- Docs: `doc/pages/study_student.md` (aktif seans/özet/iptal), `doc/architecture/animations.md` (kadran dolumu animasyonsuz: saniyelik yeniden çizim — yeni desen yoksa dokunma)

**Interfaces:**
- Consumes: `StudyTimerState.elapsedSeconds/breakSeconds/breakCount/isRunning/targetMinutes/completedSummary`, `StudyTimerCubit.pause/resume/complete/discard/acknowledgeSummary`, Task 7 `onOpenRecords`.
- Produces: `int filledTicks({required int elapsedSeconds, required int? targetMinutes})` (0…60; `round(elapsed / (target×60) × 60)`, üst sınır 60; hedef null veya 0 → 0); `String formatClock(int seconds)` (`< 3600` → `MM:SS`, aksi `HH:MM:SS`); `Future<bool> showDiscardConfirm(BuildContext, {required int elapsedMinutes})`.
- ARB `krono_running({subject}), krono_onBreak, krono_targetOf({n}), krono_left({m},{s}), krono_reached, krono_breakClock({clock}), krono_pause, krono_finish, krono_continue, krono_cancelSession, krono_confirmTitle, krono_confirmBody({minutes}), krono_confirmBack, krono_confirmDiscard, krono_total, krono_break, krono_breakCount({n},{clock}), krono_saved, krono_net, krono_goal, krono_goalReached, krono_goToRecords`.

- [ ] **Step 1: Test (başarısız)** — `timer_math_test.dart`: `filledTicks(elapsed: 1350, target: 45)` = 30; `(2700, 45)` = 60; `(5400, 45)` = 60; `(600, null)` = 0; `formatClock(75)` = `'01:15'`; `formatClock(3725)` = `'01:02:05'`. `timer_running_view_test.dart`: çalışırken `find.byKey(ValueKey('tick'))` 60 tane, `'Mola ver'` ve `'Bitir'` var; `isRunning=false` → yalnız `'Devam et'`, `'Molada'` görünür; `byTooltip('Seansı iptal et')` dokununca sheet açılır ve `discard` **çağrılmaz**; `'Çalışmaya dön'` → sheet kapanır, `discard` çağrılmaz; `'İptal et'` → `discard` bir kez; özet görünümünde `'Kayıtlarıma git'` → `acknowledgeSummary` + `onOpenRecords` çağrılır ve `TimerRecordsCubit.load` yeniden çağrılır (yeni kayıt listede). `study_timer_cubit_test.dart`'a: `start(targetMinutes: 45)` sonrası yeni cubit `restore` → `targetMinutes == 45` (SharedPreferences `krono_target_<sessionId>`, `SharedPreferences.setMockInitialValues`); `complete`/`discard` anahtarı siler.
- [ ] **Step 2:** FAIL doğrula.
- [ ] **Step 3:** Spec §4 çalışırken/özet/iptal'i yaz; çentikler `Transform.rotate` ile 6°'lik 60 kutu (her 5.si 18px), renkler spec'ten.
- [ ] **Step 4:** PASS; analyze temiz.
- [ ] **Step 5:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

### Task 9: Bütünleşik doğrulama ve doküman kapanışı

**Files:**
- Modify: `doc/architecture/widgets.md` §5 (tutarlılık notu: 1D/S2 standardı), `doc/pages/00_pages_index.md` (değişen sayfa notları), `doc/INDEX.md` (yeni spec/plan satırı gerekirse)
- Test: tam paket

- [ ] **Step 1:** `cd mobile && flutter analyze --fatal-infos` → `No issues found!`
- [ ] **Step 2:** `cd mobile && flutter test` → tümü yeşil (özellikle `test/shared/all_pages_layout_test.dart`: 390×844, 320×568@1.5, EN — taşma/hata yok). Kırmızıysa ilgili görevin dosyasında düzelt, yeniden koş.
- [ ] **Step 3:** `grep -rn "AppPageHeader\|ParentHeader\|AppBar(" mobile/lib/features | grep -v features/auth` → yalnız gerekçeli istisnalar (raporla).
- [ ] **Step 4:** Dokümanlar — **commit atma**; dokunulan dosyaları raporla.

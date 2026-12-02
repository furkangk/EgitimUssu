# Öğretmenlerim Ö1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/student/teacher` ekranını Ö1 tasarımına (kişi satırları) çevirmek; öğretmen ayrıntısını ve "Öğretmen ekle"yi tam sayfa itilen rotalar yapmak; listeyi öğretmen–öğrenci bağından beslemek.

**Architecture:** Veri: `loadMyTeachers` bağ listesini (`MessagingRepository.listStudentTeachers`) okuyup her öğretmenin profilini paralel çeker (404 → profilsiz satır). UI: `StudentTeacherPage` (liste) → `context.push` ile `StudentTeacherDetailPage` ve `StudentTeacherJoinPage`; dönüşte liste kendini yeniler (ux_rules §2). Backend değişmez.

**Tech Stack:** Flutter, go_router, get_it (`injector`), flutter_bloc (`StudentInvitationsCubit`), ARB l10n (`flutter gen-l10n`, `generate: true`).

**Spec:** `docs/superpowers/specs/2026-11-28-ogretmenlerim-o1-design.md`

## Global Constraints

- Çalışma dizini: `/Users/furkan/Projects/EgitimUssu/.claude/worktrees/ogretmenlerim-o1` (dal `feat/ogretmenlerim-o1`). Bütün komutlar `.../ogretmenlerim-o1/mobile` içinden. Ana ağaca (`/Users/furkan/Projects/EgitimUssu/mobile`) dokunma.
- **Commit yok** (kullanıcı sonda karar verir). `pubspec.lock`, `GeneratedPluginRegistrant.swift`, `generated_plugin_registrant.cc`, `generated_plugins.cmake` asla stage edilmez.
- Renkler yalnız `AppColors` token'larından; gölge `AppShadows.soft`; kart: beyaz, `AppColors.border` kenar, radius 16; dokunma hedefi ≥ 44.
- Kullanıcıya görünen her metin tr/en ARB'de (`lib/l10n/app_tr.arb`, `app_en.arb`), ardından `flutter gen-l10n`. Türkçe karakterler tam yazılır.
- Uygulama içi geri düğmesi yok, `AppBar` yok, `PopScope(canPop:false)`/`WillPopScope` yok. Ekranlar `RoleScaffold(semanticTitle: ...)`.
- Gezinme `context.push(...)` (go_router); `Navigator.push` yok.
- Degrade, bölüm başlığı ("Hakkında" vb.), metin-bağlantısı eylem, bottom sheet yok.
- Son doğrulama: `flutter analyze --fatal-infos` → "No issues found!"; `flutter test` → hepsi geçer (başlangıç 988).

## Review Focus

1. Bağlı ama profili olmayan öğretmen (profil ucu 404) → satır bağdaki adla görünür, ekran hataya düşmez. (Task 1 testi)
2. Ayrıntıya `extra` olmadan doğrudan gelinmesi (rota geri yükleme / derin bağlantı) → sayfa profili kendisi çeker. (Task 2 testi)
3. Seyrek profil (başlık/biyografi yok, deneyim 0, eğitim boş, ücret 0) → boş kart/etiket çizilmez, değerler "—". (Task 2 testi)
4. Kod gönderilirken geri gidilmesi → dispose sonrası `setState`/istisna yok; liste yine yenilenir. (Task 3 testi)
5. 320×568 + 1.5 yazı ölçeğinde liste/ayrıntı/katılım taşmaz. (Task 3 — all_pages_layout_test'e yeni rotalar)

---

### Task 1: Bağdan beslenen Ö1 liste ekranı

**Files:**
- Create: `mobile/lib/features/study/presentation/teachers/my_teachers.dart` (veri: `MyTeacher`, `loadMyTeachers`)
- Create: `mobile/lib/features/study/presentation/teachers/teacher_widgets.dart` (`TeacherAvatar`, `TeacherVerifiedBadge`, `teacherFormatLabel`)
- Modify: `mobile/lib/features/study/presentation/pages/student_teacher_page.dart` (tamamen yeniden yazılır; eski `_TeacherCard`/`_TeacherStat`/`_StatDivider`/`_TeacherMeta`/katılım diyaloğu silinir)
- Modify: `mobile/lib/l10n/app_tr.arb`, `mobile/lib/l10n/app_en.arb` (+ `flutter gen-l10n`)
- Modify: `mobile/test/helpers/screen_audit_fixture.dart` (öğrenci fixture'ında bir bağlı öğretmen)
- Test: `mobile/test/features/study/presentation/teachers/my_teachers_test.dart`, `mobile/test/features/study/presentation/teachers/student_teacher_page_test.dart`

**Interfaces:**
- Produces:
  - `class MyTeacher { const MyTeacher({required String teacherUserId, required String displayName, TeacherProfile? profile}); }` — `displayName` = `profile?.fullName` ya da bağdaki `displayName` ya da `''`.
  - `Future<List<MyTeacher>> loadMyTeachers({required String studentId, required MessagingRepository links, required TeacherRepository profiles})` — sıralama `displayName.toLowerCase()`.
  - `class TeacherAvatar extends StatelessWidget { const TeacherAvatar({required String teacherUserId, required String name, String? photoUrl, double size = 48}); }` — foto yoksa baş harfler; ton `teacherUserId.codeUnits` toplamı % 4 ile şu çiftlerden: (`primaryLight`,`primary`), (`tealSurface`,`tealText`), (`warningSurfaceStrong`,`warningText`), (`purpleSurface`,`purpleText`).
  - `class TeacherVerifiedBadge extends StatelessWidget { const TeacherVerifiedBadge({double size = 16}); }` — `Icons.verified_rounded`, renk `AppColors.infoText`, `Semantics(label: l10n.myTeachers_verified)`.
  - `String teacherFormatLabel(AppLocalizations l, String lessonFormat)` — `'InPerson'`→`dashboard_modeInPerson`, `'Online'`→`dashboard_modeOnline`, diğer→`teacherProfile_onlineInPerson` (eski `_formatLabel` mantığı).
  - Liste rotaları (Task 2/3 tanımlar): satır → `context.push('/student/teacher/${t.teacherUserId}?studentId=$studentId', extra: t)`; ekle satırı → `context.push('/student/teacher/join')`. Her iki `await` sonrası `_studentId = null; await _load();`.
- Yeni ARB anahtarları (tr / en):
  - `myTeachers_addTitle`: "Öğretmen ekle" / "Add teacher"
  - `myTeachers_addSubtitle`: "Öğretmeninin verdiği davet koduyla katıl" / "Join with the invite code from your teacher"
  - `myTeachers_noProfile`: "Profil henüz hazır değil" / "Profile not ready yet"
  - `myTeachers_unknownTeacher`: "Öğretmen" / "Teacher"
  - `myTeachers_verified`: "Doğrulanmış öğretmen" / "Verified teacher"
  - `myTeachers_messageA11y`: "{name} ile mesajlaş" / "Message {name}" (placeholder `name`: String)
  - Değişen: `p21_text30` → "Öğretmeninden aldığın davet koduyla ekleyebilirsin." / "Add your teacher with the invite code they gave you."
  - `p21_teacherCount` başka yerde kullanılmıyorsa iki ARB'den (ve `@` meta'sından) silinir.

- [x] **Step 1: Yükleyici testlerini yaz** (`my_teachers_test.dart`, sahte `MessagingRepository` = `FakeMessagingRepository()..teachers = [...]`, sahte `TeacherRepository` yalnız `getProfile`)
  - `loads linked teachers even when they have no lessons`: bağlar `[StudentTeacher('t2','Mehmet Öztürk'), StudentTeacher('t1','Ayşe Kaya')]`, iki profil → sonuç kimlikleri `['t1','t2']` (ada göre), `profile` dolu.
  - `profile 404 keeps the row with the link display name`: `getProfile('t2')` `ApiException(statusCode: 404, ...)` atar → `t2` satırı `displayName == 'Mehmet Öztürk'`, `profile == null`.
  - `other profile errors propagate`: `statusCode: 500` → `loadMyTeachers` aynı `ApiException`'ı fırlatır.
- [x] **Step 2:** `flutter test test/features/study/presentation/teachers/my_teachers_test.dart` → derleme hatasıyla FAIL.
- [x] **Step 3:** `my_teachers.dart`'ı yaz (`Future.wait`, 404'ü `ApiException.statusCode == 404` ile yakala). → Step 1 testleri PASS.
- [x] **Step 4: Liste widget testlerini yaz** (`student_teacher_page_test.dart`; düzen `test/shared/all_pages_layout_test.dart` gibi: `registerAuditRepositories('Student')`, `AuthCubit.restoreSession`, `AppRouter(initialLocation: '/student/teacher', enablePreviewRoutes: false)`, `EgitimUssuApp`; bağları `(injector<MessagingRepository>() as FakeMessagingRepository).teachers = [...]` ile ver)
  - `shows a row per linked teacher with subject and format`: iki bağ → iki ad metni; fixture profilinin `subject` + `·` + biçim etiketi metni görünür; `find.bySemanticsLabel('Ayşe Kaya ile mesajlaş')` bulunur; `find.byIcon(Icons.person_add_alt_1_rounded)` YOK (başlık eylemi kaldırıldı); `p21_teacherCount` metni yok.
  - `teacher without profile shows link name and no-profile line`: fixture `getProfile` o kimlik için 404 → ad + "Profil henüz hazır değil".
  - `empty list still offers add teacher`: bağ yok → "Henüz öğretmenin yok", "Öğretmeninden aldığın davet koduyla ekleyebilirsin." ve "Öğretmen ekle" görünür.
- [x] **Step 5:** testleri çalıştır → FAIL.
- [x] **Step 6:** ARB anahtarlarını ekle, `flutter gen-l10n`; `teacher_widgets.dart` ve yeni `student_teacher_page.dart`'ı yaz. Düzen: `RoleScaffold(semanticTitle: l.study_myTeachers, body: RefreshIndicator(ListView(padding 16)))`; kart (beyaz, r16, `border`, `soft`, `clipBehavior: antiAlias`) içinde satırlar arası `Divider(height: 1, color: AppColors.divider)`; satır = `InkWell` (min yükseklik 72, iç boşluk 12/14) [`TeacherAvatar` 48 · ad (15/w700) + rozet · alt satır 13 `textSecondary`: profil varsa `"${subject} · ${teacherFormatLabel}"`, yoksa `myTeachers_noProfile`] + sağda 44×44 mesaj düğmesi (zemin `primaryLight`, ikon `chat_bubble_outline_rounded` `primary`, r14, `Semantics(label: myTeachers_messageA11y)`; `studentId` boşsa gizli; `openConversationAndGo(context, counterpartUserId:, counterpartRole: kParticipantRoleTeacher, studentId:)`). Kartın altında 12 boşluk + "Öğretmen ekle" satırı (min 64, beyaz r16 `border`; solda 40×40 r12 `primaryLight` + `Icons.add_rounded`; başlık 15/w700 `primary`, alt metin 12 `textSecondary`; sağda `chevron_right_rounded` `textMuted`). Boşken: `EmptyStateView(title: p21_text29, subtitle: p21_text30)` + aynı ekle satırı. Yükleme/hata: mevcut `LoadingStateView`/`ErrorStateView`. Ad boşsa `myTeachers_unknownTeacher`.
- [x] **Step 7:** fixture: `registerAuditRepositories` öğrenci için `FakeMessagingRepository()..teachers = [StudentTeacher('teacher', 'Ayşe Kaya')]` (önce bu listeye dayanan mevcut testleri `grep -rn "FakeMessagingRepository" test` ile kontrol et; bozulan olursa yalnız `role == 'Student'` dalında doldur).
- [x] **Step 8:** `flutter test test/features/study/presentation/teachers/` → PASS; `flutter analyze --fatal-infos` → temiz.
- [x] **Step 9:** Commit yok (Global Constraints).

### Task 2: Tam sayfa öğretmen ayrıntısı

**Files:**
- Create: `mobile/lib/features/study/presentation/pages/student_teacher_detail_page.dart`
- Modify: `mobile/lib/core/routing/app_router.dart` (yeni `GoRoute` `/student/teacher/:teacherUserId`, `/student/teacher`'dan SONRA ve Task 3'ün `/student/teacher/join`'undan SONRA tanımlanır), `mobile/lib/core/routing/route_access.dart` (`'/student/teacher/:teacherUserId': _student`), `mobile/test/core/routing/role_route_access_test.dart` (öğrenci listesine `'/student/teacher/teacher'`)
- Modify: ARB (+ `flutter gen-l10n`): `myTeachers_location`: "Konum" / "Location", `myTeachers_lessonFormat`: "Ders biçimi" / "Lesson format"
- Test: `mobile/test/features/study/presentation/teachers/student_teacher_detail_page_test.dart`

**Interfaces:**
- Consumes: `MyTeacher`, `TeacherAvatar`, `TeacherVerifiedBadge`, `teacherFormatLabel` (Task 1).
- Produces: `class StudentTeacherDetailPage extends StatefulWidget { const StudentTeacherDetailPage({required String teacherUserId, String? studentId, MyTeacher? initial}); }`; rota builder: `StudentTeacherDetailPage(teacherUserId: state.pathParameters['teacherUserId']!, studentId: state.uri.queryParameters['studentId'], initial: state.extra is MyTeacher ? state.extra as MyTeacher : null)`.

- [x] **Step 1: Testleri yaz**
  - `row tap opens full-page detail and system back returns to list`: liste rotasında öğretmen adına dokun → `pumpAndSettle` → "Deneyim", "Eğitim", "Saatlik", "Konum", "Ders biçimi", "Mesaj gönder" görünür ve rota yolu `/student/teacher/teacher`; `await tester.binding.handlePopRoute()` (sistem geri) → yol `/student/teacher`, ad satırı yine görünür. `find.byType(BackButton)` ve `find.byType(AppBar)` yok.
  - `detail renders from id alone`: `initialLocation: '/student/teacher/teacher'` (extra yok) → fixture profilinin adı ve "Deneyim" görünür.
  - `sparse profile hides empty parts`: `TeacherRepository` sahtesi `headline: null, biography: null, experienceYears: 0, educationLevel: '', hourlyRateAmount: 0` → üç kutuda "—" (`find.text('—')` × 3); biyografi kartı yok.
  - `profile 404 shows name and message only`: `initial: MyTeacher(teacherUserId:'x', displayName:'Zeynep Arslan')`, profil 404 → ad + "Mesaj gönder", "Deneyim" yok.
- [x] **Step 2:** çalıştır → FAIL.
- [x] **Step 3:** sayfayı yaz. `initial?.profile` varsa hemen çiz, yoksa `injector<TeacherRepository>().getProfile(id)` (404 → profilsiz görünüm; diğer hata → `ErrorStateView(onRetry)`). `studentId` boşsa `StudentScope.resolve` (oturumdaki kullanıcıyla) ile çöz. Gövde: `CustomScrollView` → `SliverPadding(16)` + `SliverList` [profil kartı (avatar 64, ad 19/w800 + rozet 18, branş hapı: `primaryLight` zemin `primary` yazı 12/w700, başlık varsa 14 `textBody`) · 12 · 3 eşit bilgi kutusu (beyaz, `border`, r12, değer 15/w800, etiket 12 `textSecondary`; etiketler `teacherProfile_experience`, `teacherProfile_education`, `p21_text32`; değerler `p21_experienceYears(n)` / eğitim / `"${StudyFormat.net(amount)} ${sembol}"` — boş/0 → "—") · 12 · Konum + Ders biçimi satır kartı (32×32 r10 `tabBackground` ikon kutusu, etiket 12, değer 14/w600; ilçe varsa `"şehir · ilçe"`) · 12 · biyografi varsa kartı (14/1.55 `textBody`)] + `SliverFillRemaining(hasScrollBody: false)` içinde alta hizalı 52 yüksekliğinde tam genişlik `FilledButton.icon` "Mesaj gönder" (`primary`, r12). Profil yoksa yalnız profil kartı (avatar + ad) ve düğme.
- [x] **Step 4:** rotayı/erişimi ekle, testleri çalıştır → PASS; `flutter test test/core/routing/` → PASS.
- [x] **Step 5:** Commit yok.

### Task 3: Tam sayfa "Öğretmen ekle", düzen testleri ve dokümanlar

**Files:**
- Create: `mobile/lib/features/study/presentation/pages/student_teacher_join_page.dart`
- Modify: `app_router.dart` (`/student/teacher/join`, `:teacherUserId`'den ÖNCE), `route_access.dart` (`'/student/teacher/join': _student`), `role_route_access_test.dart` (`'/student/teacher/join'`), `mobile/test/shared/all_pages_layout_test.dart` (öğrenci listesine `'/student/teacher/join'` ve `'/student/teacher/teacher'`)
- Modify: ARB (+ `flutter gen-l10n`): `myTeachers_joinIntro`: "Öğretmeninden aldığın 8 karakterlik davet kodunu yaz. Bağlantı kurulunca öğretmenin listende görünür." / "Enter the 8-character invite code from your teacher. Once connected, your teacher appears in your list."
- Modify (doküman, aynı tur): `doc/pages/study_student.md` (`/student/teacher` satırı + §"Kodla katıl" paragrafı + yeni iki rota satırı + "Öğretmenlerim'in Kodla katıl eylemi başlıkta" cümlesi), `doc/pages/00_pages_index.md` (Öğretmenlerim satırı + iki yeni satır + "Son güncelleme"), `doc/roles/ogrenci.md` (Öğretmenlerim anlatımı: bağdan beslenir, satır→tam sayfa ayrıntı, gövdede "Öğretmen ekle"→tam sayfa form; §"Öğretmenlerim → Kodla katıl" paragrafı: "dialog açık kalır" → "form sayfası açık kalır"), `doc/architecture/ux_rules.md` §2 istisna cümlesi ("kodla katıl diyaloğunda `canPop: !saving`" → artık tam sayfa, kilit yok). Her dosyanın altındaki "Güncelleme" tarihini 2026-11-28'e çek.
- Test: `mobile/test/features/study/presentation/teachers/student_teacher_join_page_test.dart`

**Interfaces:**
- Consumes: `StudentInvitationsCubit(injector<StudentInvitationRepository>(), '')` → `Future<bool> claim(String code)`, durum `saving`/`error`; `InviteCodeField(controller:, enabled:)`.
- Produces: `class StudentTeacherJoinPage extends StatefulWidget { const StudentTeacherJoinPage(); }` — controller, `GlobalKey<FormState>` ve cubit State'te; `dispose`'da kapanır.

- [x] **Step 1: Testleri yaz**
  - `add row opens full-page join form`: listede "Öğretmen ekle"ye dokun → yol `/student/teacher/join`; "Davet kodu" alanı, `myTeachers_joinIntro` metni, "Kodla katıl" düğmesi görünür; `AlertDialog` yok.
  - `invalid code shows field error and stays`: "ABC" gir, "Kodla katıl" → `p21_codeInvalid` görünür, yol değişmez.
  - `successful claim shows snackbar and returns to a reloaded list`: sahte davet deposu claim başarılı; geçerli kod (örn. `K7PX4M2Q`) → "Öğretmen bağlantın kuruldu." görünür, yol `/student/teacher`, sahte bağ listesine eklenen yeni öğretmen adı (claim sırasında `teachers` listesine ekle) listede görünür.
  - `back during claim does not throw`: claim bir `Completer`'da bekler; dokun → `handlePopRoute()` → `completer.complete(...)` → `pumpAndSettle` → `tester.takeException()` null, yol `/student/teacher`.
- [x] **Step 2:** çalıştır → FAIL.
- [x] **Step 3:** sayfayı yaz: `RoleScaffold(semanticTitle: myTeachers_addTitle, body: ListView(padding: 20/16))` [başlık `myTeachers_addTitle` 20/w800 · 6 · `myTeachers_joinIntro` 14 `textBody` · 16 · `Form(InviteCodeField)` · hata varsa `colorScheme.error` metni · 16 · 52 yükseklikte `FilledButton` `p21_join` (kaydederken `CircularProgressIndicator` ve `onPressed: null`)]. Başarıda `if (!mounted) return; ScaffoldMessenger.of(context).showSnackBar(p21_claimSuccess); context.pop();`. `PopScope` yok.
- [x] **Step 4:** rotaları/erişimi/düzen testini ekle → `flutter test test/features/study/presentation/teachers/ test/core/routing/ test/shared/all_pages_layout_test.dart` PASS.
- [x] **Step 5:** dokümanları güncelle (yukarıdaki liste).
- [x] **Step 6: Tam doğrulama:** `flutter analyze --fatal-infos` → "No issues found!"; `flutter test` → "All tests passed!" (988 + yeni testler). Çıktıyı rapora koy.
- [x] **Step 7:** Commit yok; `git status --short` ile platform dosyalarının değişiklik listesinde kaldığını ama stage edilmediğini doğrula.

# Veli Çocuklarım ÇK1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `/parent/children` ekranını ÇK1 tasarımına çevirmek ve liste ucunun "son 7 gün" süresini canlı + gizliliğe uygun vermek.

**Architecture:** Backend'de `ListChildrenQueryHandler`, çocuk detayının kullandığı `IStudentPrivacyDirectory` + `IStudyDigestDirectory`'yi onaylı bağlar için çağırır ve yanıta `IsStudyShared` ekler. Mobilde liste sayfası yeniden yazılır (saf mantık `children_logic.dart`, görünüm `children_widgets.dart`); "Çocuk ekle" ayrı tam sayfa (`ParentAddChildPage` + küçük `ParentClaimCubit`).

**Tech Stack:** .NET 9 (xUnit), Flutter (flutter_bloc, go_router, gen-l10n).

**Spec:** `docs/superpowers/specs/2026-12-02-veli-cocuklarim-ck1-design.md`

## Global Constraints
- Çalışma `main` üzerinde; **commit yok** (kullanıcı isteyince). Platform dosyaları (`pubspec.lock`, eklenti kayıtları) dokunulmaz.
- Paralel oturumlar ARB ve doc dosyalarını değiştiriyor: ARB'ye yalnız nokta düzenleme (ekle/sil), dosya biçimlendirme yok; `dart format` yalnız değişen dosyalara.
- ARB sonrası `flutter gen-l10n` (üretilen `app_localizations*.dart` git'te izlenmiyor).
- Metinler (tr): "Son 7 gün", "Açık ödev", "Biten ders", "Paylaşmıyor", "Çalışma bilgisi", "Son ders {date}", "Henüz ders yok", "Onay bekliyor", "{name} onaylayınca çalışmasını, derslerini ve ödevlerini burada görürsün.", "{date} tarihinde istendi", "Çocuk ekle", "Davet koduyla bağlan", "Çocuğunu ekle", "Çocuğunun ya da öğretmeninin paylaştığı 8 karakterlik davet kodunu yaz. Kod doğruysa bağlantı hemen kurulur.", "Çocuğun kodu kendi uygulamasındaki Velilerim bölümünden oluşturabilir.", "Çocuğunla bağlantın kuruldu.", "Erişim kaldırıldı", "Talep reddedildi", süre "{h} sa {m} dk" / "{h} sa" / "{m} dk".
- Renkler `AppColors`: avatar paleti sırayla (primaryLight/primary), (tealSurface/tealText), (purpleSurface/purpleText), (warningSurfaceStrong/warningText); açık ödev > 0 → `warningText`; bekleyen hap `warningSurfaceStrong`/`warningText`, kesikli halka `warningBorder`; geçmiş avatar `tabBackground`/`textSecondary`.
- Dokunma hedefleri ≥ 44 px; 320 px genişlik + 1.5 yazı ölçeğinde taşma yok.

## Review Focus
1. Öğrenci kullanıcısı çözülemeyen onaylı bağ → süre gizli ("Paylaşmıyor"), özet hiç çağrılmaz (Task 1 testi).
2. Yalnız geçmiş bağı olan veli → boş durum formu + geçmiş satırı birlikte görünür (Task 4 testi).
3. Ekle sayfasında hatalı/kullanılmış kod → sayfa açık kalır, hata metni görünür, çift dokunuş tek istek (Task 3 testi).
4. Uzun çocuk adı + 320 px + 1.5 ölçek → kart taşmaz, ad tek satırda kısalır (Task 4 testi).
5. Eski sunucu `isStudyShared` göndermezse → "Paylaşmıyor" (kapalı varsay) (Task 2 testi).

---

### Task 1: Backend — liste ucu canlı süre + gizlilik

**Files:**
- Modify: `src/Modules/Parents/Application/ParentFeatures.cs` (`ChildProgressSummaryResponse`, `ListChildrenQueryHandler`, `ToProgressSummary`)
- Test: `tests/Unit/ParentChildrenListTests.cs` (yeni)
- Doc: `doc/modules/m09_parents.md`

**Interfaces:**
- Produces: `ChildProgressSummaryResponse(int CompletedLessonCount, DateTime? LastLessonCompletedAtUtc, int OpenAssignmentCount, int WeeklyStudyMinutes, bool IsStudyShared)` → JSON `progress.isStudyShared`.
- `ListChildrenQueryHandler(IParentRepository repository, IStudentPrivacyDirectory privacy, IStudyDigestDirectory studyDigest, IClock clock)`.
- `ToProgressSummary(this ChildProgressSnapshot? snapshot, int weeklyStudyMinutes, bool isStudyShared)`.

- [ ] **Step 1: Failing tests** (`ParentChildrenListTests`, sahteler `StudentPrivacyFilterTests` desenindeki gibi dosya içinde; sahte depo birden çok bağ ve `KnownStudent?` döndürebilsin; sahte özet çağrı sayar):
  - `List_StudyShared_UsesLiveDigestMinutes`: özet 180 dk → `Progress.WeeklyStudyMinutes == 180`, `IsStudyShared == true`.
  - `List_StudyNotShared_MasksMinutes_AndSkipsDigest`: paylaşım kapalı → 0, `false`, özet çağrı sayısı 0.
  - `List_UnknownStudentUser_FailsClosed`: `GetKnownStudentAsync` null → 0, `false`, özet çağrılmaz.
  - `List_PendingLink_HasNoProgress`: bekleyen bağ → `Progress == null`.
  - `List_SharedChild_KeepsSnapshotLessonAndAssignmentCounts`: snapshot'ta `RegisterCompletedLesson` ×2 ve `SetAssignmentCounts(3, 1, 2, now)` → `CompletedLessonCount == 2`, `OpenAssignmentCount == 1`.
- [ ] **Step 2:** `dotnet test tests/Unit --filter ParentChildrenListTests` → derleme hatası/FAIL.
- [ ] **Step 3:** İşleyiciyi ve kaydı değiştir (çocuk detayı işleyicisindeki paylaşım okuma bloğunun aynısı; yorumla P15/N-27 fail-closed'a işaret et).
- [ ] **Step 4:** Aynı filtre PASS; ardından `dotnet test tests/Unit --filter "Parent|StudentPrivacy|ChildDashboard"` PASS.
- [ ] **Step 5:** `m09_parents.md`: liste ucu satırı + davranış notu (canlı 7 gün özeti, `isStudyShared`, fail-closed), "Güncelleme" tarihi.

### Task 2: Mobil veri — `isStudyShared`

**Files:**
- Modify: `mobile/lib/features/parent/domain/parent_contracts.dart` (`ChildProgressSummary`)
- Modify: `mobile/lib/features/parent/data/models/parent_models.dart` (`ParentMappers.progress`)
- Modify: `mobile/lib/features/parent/data/repositories/parent_repository_impl.dart` (mock çocuklar `isStudyShared: true`)
- Test: `mobile/test/features/parent/parent_children_mapping_test.dart` (yeni)

**Interfaces:**
- Produces: `ChildProgressSummary({..., this.isStudyShared = false})`, alan `final bool isStudyShared`.

- [ ] **Step 1: Failing test:** `ParentMappers.progress({'completedLessonCount':12,'openAssignmentCount':2,'weeklyStudyMinutes':245,'isStudyShared':true})!.isStudyShared == true`; anahtar yokken `false`; `'lastLessonCompletedAtUtc':'2026-11-28T10:00:00Z'` çözülür.
- [ ] **Step 2:** `flutter test test/features/parent/parent_children_mapping_test.dart` → FAIL.
- [ ] **Step 3:** Alan + eşleme (`json['isStudyShared'] as bool? ?? false`) + mock.
- [ ] **Step 4:** PASS.

### Task 3: Mobil — "Çocuk ekle" tam sayfası

**Files:**
- Create: `mobile/lib/features/parent/presentation/cubit/parent_claim_cubit.dart`
- Create: `mobile/lib/features/parent/presentation/pages/parent_add_child_page.dart`
- Modify: `mobile/lib/core/routing/app_router.dart` (`/parent/children/add`, `/parent/children`'dan önce ya da sonra fark etmez — sabit yol), `mobile/lib/core/routing/route_access.dart` (`'/parent/children/add': _parent`), `mobile/test/core/routing/role_route_access_test.dart` (parent listesine ekle)
- Modify: ARB tr/en (Task 4'ün anahtarlarıyla birlikte eklenebilir)
- Test: `mobile/test/features/parent/parent_add_child_test.dart` (yeni)

**Interfaces:**
- Produces: `class ParentClaimState { final bool saving; final String? error; }`, `class ParentClaimCubit extends Cubit<ParentClaimState> { ParentClaimCubit(ParentRepository repository); Future<bool> claim(String code); }` — kodu `trim().toUpperCase()` yapar; `saving` iken `false` döner (istek yok); `ApiException` → `error = message`; başarı → `true`.
- `ParentAddChildPage` (`StatefulWidget`, `StudentTeacherJoinPage` deseni): başlık "Çocuk ekle", tanıtım, `InviteCodeField` (Key `invite-code`), altında ipucu satırı, "Kodla bağlan" (52 px). Başarıda `SnackBar("Çocuğunla bağlantın kuruldu.")` + `context.pop(true)`.

- [ ] **Step 1: Failing tests:**
  - cubit: `claim(' abcd2345 ')` → depo `ABCD2345` alır, `true`; ikinci eşzamanlı çağrı `false` ve depo çağrısı 1; `ApiException(message:'kod-410', statusCode:410)` → `false`, `state.error == 'kod-410'`.
  - sayfa (GoRouter: `/` düğmesi `push('/parent/children/add')` sonucunu kaydeder): kod gir + "Kodla bağlan" → push sonucu `true`, "Çocuğunla bağlantın kuruldu." görünür; hata durumunda sayfa açık kalır ve "kod-410" görünür.
  - `RouteAccess.canAccess('/parent/children/add', AppRole.parent)` true, öğrenci için false.
- [ ] **Step 2:** FAIL. **Step 3:** Uygula. **Step 4:** PASS.

### Task 4: Mobil — Çocuklarım ekranı (ÇK1)

**Files:**
- Create: `mobile/lib/features/parent/presentation/children/children_logic.dart`
- Create: `mobile/lib/features/parent/presentation/children/children_widgets.dart`
- Modify (yeniden yaz): `mobile/lib/features/parent/presentation/pages/parent_children_page.dart`
- Modify: ARB tr/en (`parentChildren_*` ekle; `p21parent_codeHelp`, `p21parent_pendingHelp`, `p21parent_noLinks` sil), `mobile/test/l10n/localization_test.dart` (yeni dosyaları listeye ekle)
- Modify: `mobile/test/features/parent/parent_claim_invite_test.dart` ("Onaylı" beklentisi → kart adı/“Son 7 gün”)
- Test: `mobile/test/features/parent/parent_children_ck1_test.dart` (yeni), `mobile/test/features/parent/children_logic_test.dart` (yeni)

**Interfaces:**
- Consumes: Task 2 `isStudyShared`; Task 3 rota `/parent/children/add` (`context.push<bool>` → `true` ise `ParentCubit.refresh`).
- Produces (`children_logic.dart`): `class ChildGroups { final List<ChildLink> linked, pending, history; bool get isEmpty => linked.isEmpty && pending.isEmpty; }`, `ChildGroups groupChildLinks(List<ChildLink> links)` (sıra korunur; Approved → linked, Pending → pending, diğerleri → history); `({int hours, int minutes}) splitMinutes(int total)` (negatif → 0); `String childInitial(String name)` (ilk harf, `tr` büyük harf; boşsa "?").

- [ ] **Step 1: Failing tests**
  - `children_logic_test`: gruplama 4 durumla; `splitMinutes(245) == (hours:4, minutes:5)`, `splitMinutes(120) == (2,0)`, `splitMinutes(-3) == (0,0)`; `childInitial('ilknur') == 'İ'`, `childInitial('  ') == '?'`.
  - `parent_children_ck1_test` (sahte depo: Elif onaylı 245 dk/2 ödev/12 ders/paylaşıyor, Can onaylı paylaşmıyor, Deniz Pending, Zeynep Revoked; `MaterialApp.router` + `/parent/children/add` ve `/parent/child-detail` sahte rotaları):
    1. "Elif Yılmaz", "4 sa 5 dk", "Son 7 gün", "Açık ödev", "Biten ders" görünür; "Onaylı" ve ilişki metni yok.
    2. Can kartında "Paylaşmıyor" ve "Çalışma bilgisi".
    3. Deniz: "Onay bekliyor" + "Deniz Yılmaz onaylayınca…"; karta dokununca rota değişmez.
    4. Elif kartına dokununca `/parent/child-detail` açılır, `extra == studentId`.
    5. Kod alanı (Key `invite-code`) yok; "Çocuk ekle" satırına dokununca ekle rotası açılır.
    6. "Zeynep Yılmaz" başta görünmez; "Geçmiş bağlantılar" satırına dokununca görünür + "Erişim kaldırıldı".
    7. Yalnız Zeynep (Revoked) → kod alanı ve "Çocuğunu ekle" görünür, geçmiş satırı da var.
    8. 320×640, `textScaler 1.5`, çok uzun ad → `tester.takeException()` null.
- [ ] **Step 2:** FAIL. **Step 3:** ARB + `flutter gen-l10n`; mantık; bileşenler (`ChildSummaryCard`, `PendingChildCard`, `AddChildRow`, `ChildHistorySection`, `EmptyAddChildCard`); sayfa (`RoleScaffold` + `ParentBottomNav(current: ParentNavTab.children)`, `RefreshIndicator`, hata/yükleniyor durumları korunur; boş durumda form `ParentCubit.claimInvite`'ı çağırır, başarıda aynı SnackBar). **Step 4:** PASS + `parent_claim_invite_test` PASS.

### Task 5: Doküman + son doğrulama

**Files:** `doc/pages/parent.md`, `doc/pages/00_pages_index.md` (satır 138 + yeni `/parent/children/add`), `doc/roles/veli.md`, `docs/superpowers/plans/` (bu plan checkbox'ları).

- [ ] **Step 1:** Dokümanlar + "Güncelleme: 2026-12-02".
- [ ] **Step 2:** `cd mobile && flutter analyze` temiz; `flutter test` tam paket yeşil; `dotnet build` + `dotnet test tests/Unit` yeşil (başka oturumun bozduğu test varsa ayrı raporla).
- [ ] **Step 3:** Öneri tuvalinde `CocukKart` başlığına "(SEÇİLDİ)".

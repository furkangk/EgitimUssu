---
title: "Ortak Widget Kataloğu (Shared Widgets)"
summary: "Tüm ekranlarda aynı kuralla kullanılması gereken paylaşılan Flutter bileşenlerinin tek listesi: amaç, API, varyant, kullanım kuralı ve durum"
tags: [mimari, widget, flutter]
authority: code
code_refs:
  - mobile/lib/shared/widgets/**
updated: 2026-12-03
---

# 🧩 Ortak Widget Kataloğu (Shared Widgets)

> **Kapsam:** Tüm ekranlarda **aynı kuralla** kullanılması gereken paylaşılan Flutter bileşenlerinin tek listesi:
> amaç, API, varyant, kullanım kuralı ve **durum**. Atomic Design'da bu katman = **moleküller** (atom/token →
> [`design_system.md`](design_system.md), organizma/ekran → [`mobile_flutter.md`](mobile_flutter.md) §13).
>
> **Otorite:** Bir widget kodda varsa **kod doğruluk kaynağıdır** (sınıf adı, parametreler buradan alınır). Token
> değerleri → [`design_system.md`](design_system.md). Karmaşık widget'ın derin tasarımı kendi dosyasındadır (ör. tab → [`../tab_widget.md`](../tab_widget.md)).
>
> **Güncelleme:** 2026-12-03 (veli `ChildAvatar` + `ChildAvatarSelector`, S2) · 2026-12-02 (`ConversationTile` rol hapı, MS4) · 2026-11-28 (`NotSharedCard`; paylaşım kartı; ortak `AppSwitch`; Hedefler kart bileşenleri) · 2026-11-27 (RoleScaffold üst boşluk + başlık düğmesi tekrar itme/semantik düzeltmeleri) · 2026-11-26 (RoleHeader + RoleScaffold + S2NavBar alt menü) · 2026-11-16 (dar ekran ve %200 metin ölçeği: dropdown uzun seçenekleri satıra sarar, hata kartında tekrar düğmesi ayrı satırdadır, boş durum kısa alanda kaydırılabilir).

---

## Nasıl kullanılır

- **Yeni ekran yaparken:** Önce bu kataloğa bak — ihtiyacın olan widget 🟢 ise **import et, yeniden yazma**.
- **🔴/🟡 ise:** Buradaki API + kurala göre `mobile/lib/shared/widgets/` altında oluştur/tamamla, sonra durumu güncelle.
- **Tutarlılığı zorlayan şey kod tekrarıdır:** Bir bileşen iki sayfada farklı yazılmaz; tek `shared/widgets/` sürümü kullanılır.

**Durum:** 🟢 kodda mevcut · 🟡 kısmen (varyant/eksik) · 🔴 planlanan (henüz kod yok).
**Konum:** Mevcut olanlar `mobile/lib/shared/widgets/`.

> ⚠️ **Ad uyumu:** Tasarım metinlerinde kısa takma adlar geçer (`AppButton`, `EmptyState`); **koddaki gerçek adlar**
> farklı olabilir (`AppPrimaryButton`, `EmptyStateView`). Kod adları esastır — aşağıda "Kod (sınıf @ dosya)" sütununda.

---

## 1. Temel / Atomik Widget'lar

| Katalog | Kod (sınıf @ dosya) | API (özet) | Kural / Varyant | Durum |
|---------|---------------------|------------|-----------------|-------|
| AppButton | `AppPrimaryButton` @ `app_primary_button.dart` | `label, onPressed, isLoading` | Tam genişlik `FilledButton`; loading'de spinner. **Sadece primary var**; outline/danger/icon/small **yok** | 🟡 |
| AppTextField | `AppTextField` @ `form_fields.dart` | `controller, labelText, hintText?, validator?, keyboardType?, textCapitalization?, minLines/maxLines, maxLength?, readOnly, onTap?, suffixIcon?` | Üstte `AppFieldLabel` + `TextFormField`; radius 18 (`appInputDecoration`) | 🟢 |
| AppDropdownField | `AppDropdownField<T>` @ `form_fields.dart` | `value, labelText, items, onChanged` | Label + `DropdownButtonFormField`; alan genişliğiyle sınırlı (`isExpanded`), seçenek yüksekliği metne göre büyür (`itemHeight: null`) | 🟢 |
| AppDateTimeField | `AppDateTimeField` @ `form_fields.dart` | `controller, labelText, validator, hintText?` | `AppTextField` + takvim ikonu | 🟢 |
| AppFieldLabel | `AppFieldLabel` @ `form_fields.dart` | `text` | Form alanı etiketi (w700) | 🟢 |
| AppCard | _(yok)_ | `child, padding?` | Beyaz zemin + `border` + `softShadow`, radius 16, padding 14-16 | 🔴 |
| RoleHeader | `RoleHeader` @ `role_header.dart` | `actions` (en fazla 2, `RoleHeaderAction`), `semanticTitle?` | Üç rolün (öğretmen/öğrenci/veli) tüm oturumlu ekranlarındaki lacivert 1D başlığı: 60px avatar (foto/siluet; dokununca rolün profili), ad, haplar (öğretmen branş+rol, öğrenci "{n}. sınıf"+rol, veli rol+"{n} çocuk"), eylem düğmeleri (veli için yerleşik Mesajlar), amber rozetli bildirim zili. **Geri düğmesi yok.** Zil/Mesajlar/öğretmen avatarı hedef rota zaten açıksa (`GoRouterState.uri.path`) tekrar itmez; düğmelerde `Tooltip(excludeFromSemantics: true)` — etiket yalnız `Semantics`'ten bir kez okunur. Veri `HeaderProfileCubit`'ten (uygulama kökünde, `shared/role_header/`); `AuthCubit`/`HeaderProfileCubit`/`NotificationsCubit` sağlanmamışsa çökmez, yalnız rol hapına düşer. Minimum yükseklik 100 (+ üst güvenli alan). `AppPageHeader`'ın yerini aldı (eski widget silindi) | 🟢 |
| RoleScaffold | `RoleScaffold` @ `role_scaffold.dart` | `body, bottomNavigationBar?, floatingActionButton?, actions, semanticTitle?, backgroundColor?` | `Scaffold(body: Column[RoleHeader, Expanded(MediaQuery.removePadding(removeTop: true, body))])` + açık status bar (`SystemUiOverlayStyle.light`). Üst güvenli alanı yalnız başlık karşılar; gövdeden üst dolgu kaldırılır, böylece dolgusuz `ListView`/`GridView` başlığın hemen altında başlar (çift boşluk yok). Kök varsayılanı koyu stil (`MaterialApp.builder`). AppBar'lı iskeletlerin yerine geçer | 🟢 |
| AppBottomNav | `AppBottomNav` @ `app_bottom_nav.dart` | `current` (`AppNavTab`) | Tüm ana ekranların ortak alt navigasyon menüsü (master page): 5 sabit sekme (Ana sayfa/Program/Öğrenciler/Finans/Diğer), ikonlar + etiketler + hedef rotalar tek yerde. Sayfa yalnızca aktif sekmeyi (`AppNavTab`) bildirir; widget `context.go` ile yönlendirir. Görünüm ortak `S2NavBar`'a devredilir (S2: düz beyaz, seçili dolu ikon + primary + üstte 28×2 çizgi; pasif çizgi ikon + `navInactive`). Ana sekmeye uymayan alt sayfalar `AppNavTab.none`. Tek tanım → tüm sayfalara yansır | 🟢 |
| S2NavBar | `S2NavBar`, `S2NavItem` @ `shared/widgets/s2_nav_bar.dart` | `items` (`icon`, `selectedIcon`, `label`, `selected`, `onTap`) | Üç rolün (öğretmen `AppBottomNav`, öğrenci `StudentBottomNav`, veli `ParentBottomNav`) ortak düz alt menüsü (veli ekranlarında `RoleScaffold.bottomNavigationBar` olarak verilir; eski `ParentHeader` silindi): beyaz, üstte 1px `navBorder`, iç boşluk 10/8/22(+güvenli alan), 23px ikon, 11px etiket. Seçili: dolu ikon + `primary` + w700 + 28×2 çizgi; diğerleri çizgi ikon + `navInactive` + w500. Seçili sekmeye dokunmak bir şey yapmaz; gölge/hap yok | 🟢 Seçili sekme ekran okuyucuya "düğme" değil yalnız "seçili" duyurulur (dokununca bir şey yapmaz; 2026-12-03). |
| TeacherProgramShell | `TeacherProgramShell` @ `teacher_program_shell.dart` | `navigationShell` | Takvim/Dersler dallarını ve yerel ekran durumunu koruyan ortak Program kabuğu | 🟢 |
| StudentBottomNav | `StudentBottomNav` @ `features/study/presentation/widgets/student_bottom_nav.dart` | `current` (`StudentNavTab`) | Öğrenci paneline özgü alt navigasyon (öğretmen `AppBottomNav` / veli `ParentBottomNav`'dan ayrı): 4 sekme — 🏠 Çalışma (`/student-home`) · 📚 Derslerim (`/student/lessons`) · 📊 Performans (`/student/performance`) · 👤 Profil (`/student/profile`). Görünüm ortak `S2NavBar` (S2) ile aynı; `context.go`. Dördü de **gerçek ekranlara** gider; `StudentPlaceholderPage` kodda **yok** | 🟢 |
| StaleDataBanner | `StaleDataBanner` @ `stale_data_banner.dart` | `savedAt: DateTime` | Kökte CacheStore.staleSince dinlenir; son kayıt zamanı, bağlantı ikonu, tr/en ARB metni ve liveRegion. Yalnız cache gerçekten kullanıldığında görünür; tazeleme/çıkış kaldırır | 🟢 |
| NotSharedCard | `NotSharedCard` @ `not_shared_card.dart` | `title, icon, message, iconColor?` | Öğrenci bir veri türünü paylaşmadığında öğretmen/veli ekranlarında o kartın yerine geçer: beyaz kart (r20, `AppShadows.soft`), başlık + `background` zeminli yuvarlak kutuda göz-kapalı ikon ve 13/500 mesaj. Mesaj "{ad} … seninle paylaşmıyor." (ad yoksa "Öğrenci"); veli çocuk detayı, çalışma analizi ve gelişim ekranlarında kullanılır | 🟢 |
| AppSwitch | `AppSwitch` @ `app_switch.dart` | `on, label, onTap, enabled=true` | 52×32 anahtar, ≥48 dokunma alanı. Açık: lacivert dolgu + 24px beyaz düğme; kapalı: 2px `textSecondary` çerçeve, `tabBackground` zemin + 16px gri düğme; 160 ms kayma. `Semantics(button, toggled, label)`. Paylaşım kartı ve Hedefler düzenleyicisi aynı anahtarı kullanır | 🟢 |
| AppAvatar | _(yok)_ | `imageUrl?, size, initials?` | Dairesel; görsel yoksa baş harf | 🔴 |
| AppBadge | _(yok)_ | `text/count, color` | Durum/sayaç rozeti (10-12px) | 🔴 |
| AppSegmentedTab | `EgitimUssuTabBar` (tasarım) @ _(yok)_ | `tabs, selectedIndex, onChanged` | 2-4 sekme; aktif lacivert+beyaz, pasif şeffaf+gri. **Derin tasarım →** [`../tab_widget.md`](../tab_widget.md) | 🔴 |

## 2. Bileşik Widget'lar (Kart / Liste Tile)

| Katalog | Kod | API (özet) | Kural | Durum |
|---------|-----|------------|-------|-------|
| MetricCard | _(yok)_ | `title, value, subtitle?, icon?, trend?, progress?` | KPI/özet kartı; ana değer büyük (24-32) | 🔴 |
| LessonCard | _(yok)_ | `subject, studentName, time, type, status` | Tip badge (Online/Yüz Yüze), durum badge | 🔴 |
| StudentListTile | _(yok)_ | `name, grade, lastLessonText, score, avatarUrl?, onTap` | Skor renk kuralı: ≥85 yeşil / 70-84 turuncu / ≤69 kırmızı | 🔴 |
| AssignmentTile | _(yok)_ | `title, studentName, dueDate, submittedCount, totalCount, status` | Teslim oranı + progress bar | 🔴 |
| PaymentTile | _(yok)_ | `studentName, period, amount, status` | Durum renk: Ödendi yeşil / Bekliyor turuncu / Gecikti kırmızı | 🔴 |
| NotificationTile | _(yok)_ | `icon, title, description, date, type` | Tip renk: Ders mor · Ödev yeşil · Not mavi · Ödeme kırmızı | 🔴 |
| ProfileMenuTile | _(yok)_ | `icon, label, onTap, isDanger?` | Profil menü satırı; danger=kırmızı (Çıkış) | 🔴 |
| SectionHeader | _(yok)_ | `title, actionText?, onActionTap?` | Bölüm başlığı + opsiyonel aksiyon (örnek: [`mobile_flutter.md`](mobile_flutter.md) §17) | 🔴 |

## 2b. Öğrenci Çalışma Sekmesi Ortak Bileşenleri (`study_tab_widgets.dart`)

> Konum: `mobile/lib/features/study/presentation/widgets/study_tab_widgets.dart` (öğrenci ekranları — Çalışma/Kronometre/
> Ders Detayı/Derslerim/Profil — bunlara dayanır; Performans PF1-B ile kendi `performance/` parçalarını kullanır, 2026-11-29). `StudyCard`/`StudySectionHeader`/`StudyStatTile`/
> `StudyComingSoonCard`/`StudySessionTile` zaten burada tanımlıydı; aşağıdakiler Task 2 ile eklendi.

| Katalog | Kod (sınıf @ dosya) | API (özet) | Kural / Varyant | Durum |
|---------|---------------------|------------|-----------------|-------|
| StudyDemoBadge | `StudyDemoBadge` @ `study_tab_widgets.dart` | _(argümansız)_ | Backend'i olmayan veri/eylemler için dürüst "Demo" pill'i (10px, `AppColors.warning` üstünde `warningSurfaceStrong` zemin) | 🟢 |
| StudyIconChip | `StudyIconChip` @ `study_tab_widgets.dart` | `icon, color, size=44` | Gradient ikon madalyonu (kart başlıkları / hızlı erişim); renk `AppColors` token'ından gelir | 🟢 |
| StudyPressable | `StudyPressable` @ `study_tab_widgets.dart` | `child, onTap` | Basılınca `AnimatedScale` ile 0.97'ye küçülen dokunma sarmalayıcısı (90ms) | 🟢 |
| StudyQuickAccessCard | `StudyQuickAccessCard` @ `study_tab_widgets.dart` | `icon, color, label, onTap` | Dashboard hızlı erişim kartı: `StudyPressable` + `StudyCard` + `StudyIconChip` + etiket | 🟢 |
| StudyProgressBar | `StudyProgressBar` @ `study_tab_widgets.dart` | `value (0..1), color?, trailingLabel?` | Hedef ilerleme barı; `value` `0..1` aralığına kırpılır, varsayılan renk `accentTeal`, zemin `tabBackground` | 🟢 |
| StudyOwnershipBadge | `StudyOwnershipBadge` @ `study_tab_widgets.dart` | `isOwn` | Kendi (öğrenci) / öğretmen dersi ayrım rozeti: `👤 Kendi` (teal) / `👨‍🏫 Öğretmen` (accentBlue) | 🟢 |

## 2c. Mesajlaşma Ekranı Ortak Bileşenleri (`messaging_widgets.dart`)

> Konum: `mobile/lib/features/messaging/presentation/widgets/messaging_widgets.dart`
> (P10 Task 4 / D-08). **`flutter_chat_ui` paketi kullanılmadı ve pubspec'ten kaldırıldı** — paket
> kendi teması, kendi girdi alanı ve kendi model tipleriyle geliyor, `AppColors`/`AppShadows`
> token'larına oturmuyordu; kullanılmayan ağır bağımlılık bırakmak da D-18'in ta kendisiydi.

| Katalog | Kod (sınıf @ dosya) | API (özet) | Kural / Varyant | Durum |
|---------|---------------------|------------|-----------------|-------|
| MessagingHeader | `MessagingHeader` @ `messaging_widgets.dart` | `title, subtitle?, trailing?` | Geri düğmeli üst bar (bildirim merkezindekiyle aynı dil); `trailing` engelleme menüsünü taşır | 🟢 |
| ConversationTile | `ConversationTile` @ `messaging_widgets.dart` | `conversation, title, onTap` | Gelen kutusu satırı (MS4, 2026-12-02): baş-harf avatarı + ad ve hemen yanında rol hapı (`_RolePill`, 20px, 11/700: öğrenci `infoSurface`/`infoText`, veli `tealSurface`/`tealText`, öğretmen `primaryLight`/`primary`; en az 20px yükseklik, büyük yazıda büyür; uzun ad kısalır, hap ve saat görünür kalır; hap + 72px ad satıra sığmazsa (dar ekran + büyük yazı) hap adın altına iner) + göreli zaman (`textSecondary`) + önizleme + okunmamış rozeti + kilit/engel ikonu. Ayrı rol satırı yok, kart iki satır. Min yükseklik 56 (ux_rules §6), `splashColor: primaryLight` | 🟢 |
| MessageBubble | `MessageBubble` @ `messaging_widgets.dart` | `message, isMine, onRetry` | Kendi mesajı sağda `primary` zeminde, karşı taraf solda `surface`; silinmişte `tabBackground` + italik "Bu mesaj silindi"; altında saat / "Gönderiliyor…" / hata + "Tekrar dene". Okundu ✓✓ **yalnız kendi** mesajında | 🟢 |
| MessageComposer | `MessageComposer` @ `messaging_widgets.dart` | `enabled, onSend, disabledHint?` | 1-5 satır büyüyen alan + 48px yuvarlak gönder düğmesi. `enabled: false` iken alan **hiç çizilmez**, yerine `errorSurface` zeminli açıklama gelir — boşuna yazdırmak yerine neden söylenir | 🟢 |
| TeacherConversationPicker | `TeacherConversationPicker` @ `teacher_conversation_picker.dart` | `studentId, repository?, compact` (false) | Çocuğa yetkili öğretmen listesinden seçip sohbeti açar (öğretmen yoksa pencere bunu söyler). Varsayılan: "Öğretmene mesaj" çerçeveli düğme. `compact: true` (veli çocuk detayı ÇD1, 2026-12-03): 44 px hap, `StadiumBorder`, `border` kenar, `primary` metin 14/700, ikon + "Mesaj"; erişilebilirlik etiketi "Öğretmene mesaj"; ekran okuyucu dokunma eylemi ve meşgulken devre dışı hâli sarmalayıcıda | 🟢 |

Yardımcılar: `initialsOf(name)` (baş harfler), `relativeTime(utc)` (bugün→saat, dün→"Dün", <7 gün→gün kısaltması, öncesi→`gg.aa`), `clockTime(utc)`.

## 3. Durum Görünümleri

| Katalog | Kod (sınıf @ dosya) | API | Kural | Durum |
|---------|---------------------|-----|-------|-------|
| LoadingState | `LoadingStateView` @ `state_views.dart` | `message='Yukleniyor...'` | Ortalı spinner + metin | 🟢 |
| ErrorState | `ErrorStateView` @ `state_views.dart` | `message, onRetry?` | errorContainer kart; mesajın altında ayrı satırda "Tekrar dene", dar alanda metni sıkıştırmaz | 🟢 |
| EmptyState | `EmptyStateView` @ `state_views.dart` | `title, subtitle` | İkon + ortalı başlık + açıklama; kısa alanda kaydırılabilir | 🟢 |
| SessionRequired | `SessionRequiredView` @ `session_required_view.dart` | `title?, subtitle?` | Oturum yokken sahte kullanıcı uydurmak yerine kilit ikonu + "Giriş yap" (D-17) | 🟢 |
| PremiumLock | `PremiumLock` @ `premium_lock.dart` | `child, message?` | Premium'da `child` doğrudan; Free'de bulanık + `IgnorePointer` önizleme (`premiumLockPreviewKey`) + kilit kartı. Kararı **kökteki `MembershipCubit`** verir (K-09) — ekran kendi tier'ını hesaplamaz (D-10) | 🟢 |
| PremiumLockCard | `PremiumLockCard` @ `premium_lock.dart` | `message, title?` | Cubit'e bağlı **değil**; sunucudan `402 *_premium_required` alan ekranlar kendi mesajıyla gösterir. Varsayılan başlık "Plus üyelik gerekiyor", düğme "Plus'a geç" → `kPaywallRoute` (`/membership/paywall`) | 🟢 |

## 4. Önerilen Tamamlama Sırası (🔴/🟡)

Ekranların çoğu bunlara dayanır; sıra: **AppCard → AppSegmentedTab → MetricCard →
StudentListTile → LessonCard → AssignmentTile → PaymentTile → NotificationTile → AppAvatar → AppBadge →
ProfileMenuTile → SectionHeader**. (AppHeader ve AppBottomNav 🟢 tamamlandı.) `AppButton`'ı tam varyant setine (outline/danger/icon/small) genişlet.

## 5. Bilinen Tutarlılık Notları

- **`form_fields.dart` artık `AppColors`'a bağlı:** Eski sabit-kodlu renkler (`_appFieldBorder`, `_appFieldFocus`, `_appFieldText`, `_appFieldError`) kaldırıldı; `AppColors.border/primary/textPrimary/accentRed` kullanılıyor.
- **`AppPrimaryButton`** yalnızca primary varyantı sağlıyor; tasarımdaki `AppButton` varyantları (outline/danger/icon/small) eksik (🟡).
- **Standart (2026-11-26):** 1D rol başlığı (`RoleHeader`) ve S2 alt menü (`S2NavBar`) üç rol (öğretmen/öğrenci/veli) için tek standarttır; sayfa iskeleti `RoleScaffold`'dır (AppBar yok). Uygulama içi geri düğmesi yoktur (kullanıcı kararı, 2026-11-26) — geri yalnız sistem geri tuşu/hareketidir. Admin ekranları kapsam dışıdır.
- **Eski `AppPageHeader` (silindi, 2026-11-26)**: her ana ekranın başlığı artık `RoleHeader`/`RoleScaffold`'dır; bildirim zili ve rozet oradadır.
- **`AppBottomNav` öncesi** alt navigasyon menüsü 7 sayfada ayrı ayrı kopyalanmıştı (her biri kendi `_XxxBottomNav` + `_BottomNavItem`/`_NavItem` sınıfıyla); etiketler ("Ogrenciler"/"Öğrenciler", "Diger"/"Diğer") ve üst kenarlık (`border`/`divider`) sayfadan sayfaya tutarsızdı, hatta assignments sayfası 5. sekmede "Finans" yerine "Ödevler" gösteriyordu. Artık tek `AppBottomNav` widget'ında toplandı: 5 kanonik sekme, tutarlı etiket/renk, hedef rotalar tek yerde. Sayfa sadece `current: AppNavTab.x` veriyor; assignments gibi ana sekmeye uymayan sayfalar `AppNavTab.none` kullanıyor.
- **Renk migrasyonu:** Tüm sayfa/widget'lardaki yerel renk sabitleri **ve** token'a birebir eşleşen inline `Color(0x…)` literalleri `AppColors`'a taşındı.
- **Gölge migrasyonu:** Tüm ekranlardaki elle yazılmış `BoxShadow`'lar tek `AppShadows.soft` (`core/theme/app_shadows.dart`) token'ına indirgendi; ekran başına ayrı gölge yok.
- **Semantik durum token'ları:** Hata/aciliyet tint'leri `AppColors`'a semantik token oldu (`error`/`errorSurface`/`errorSurfaceStrong`/`errorBorder`, `warning*`, `infoSurface`, `successSurface`); aciliyet-kademeli kartlar (geciken ödev/ödeme) bunları kullanıyor. Geriye yalnızca near-white yüzeyler ve gradient durakları gibi tekil/özel literaller kaldı.
- Yeni widget eklerken renk/spacing **doğrudan değer yazma**, [`design_system.md`](design_system.md) token'larından çağır.

*Güncelleme: 2026-11-27 — §5 tutarlılık notu: 1D/S2 standardı, geri düğmesi yok, RoleScaffold iskeleti.*

> **Bakım (KALICI KURAL):** `shared/widgets/` altında bir widget eklen/değiştirilince bu katalogdaki **satırı ve durumu**
> aynı turda güncelle (kod adı + API). Karmaşık bir widget kendi md'sini hak ediyorsa onu oluştur ve buradan link ver. Bkz. kökteki `CLAUDE.md`.

---

> İlgili: token'lar → [`design_system.md`](design_system.md) · mobil mimari/ekranlar → [`mobile_flutter.md`](mobile_flutter.md) ·
> tab detay → [`../tab_widget.md`](../tab_widget.md) · sayfalar → [`../pages/00_pages_index.md`](../pages/00_pages_index.md)

### 3.1 Ayar ekranı bileşenleri (P05, `features/settings/presentation/widgets/settings_widgets.dart`)

`settings` feature'ına özel oldukları için `shared/` altına alınmadılar; başka bir feature aynı desene
ihtiyaç duyduğunda taşınmalıdır.

| Bileşen | API | Kural |
|---------|-----|-------|
| `SettingsScaffold` | `title, child` | Geri butonlu sade AppBar + `SafeArea` |
| `SettingsSectionTitle` | `text` | Büyük harf, `textSecondary`, harf aralığı 0.6 |
| `SettingsPanel` | `children` | 18 radius kart + `AppShadows.soft` + `border` |
| `SettingsDivider` | — | 1px `AppColors.divider` |
| `SettingsSwitchRow` | `icon, title, subtitle, value, onChanged, isSaving` | Kaydederken `AbsorbPointer` + %60 opaklık (çift istek yok) |
| `SettingsChoiceRow` | `title, subtitle, selected, onTap, isSaving` | Radyo benzeri tekli seçim |
| `SettingsHint` | `text` | Panel altı açıklama metni |
| `settingsErrorListener` | `BlocConsumer` listener'ı | Kaydetme hatasını SnackBar ile bildirir; yükleme hatası `ErrorStateView`'e bırakılır |

### 3.2 Öğretmen uygunluk düzenleyici (P06, `features/teacher_profile/presentation/widgets/availability_editor.dart`)

`teacher_profile` feature'ına özeldir; başka bir feature haftalık ızgaraya ihtiyaç duyduğunda `shared/`'a taşınmalıdır.

| Bileşen | API | Kural |
|---------|-----|-------|
| `AvailabilityEditor` | `slots, onChanged, onSave, isSaving` | **Kontrollü** widget — listeyi sahiplenmez; 7 gün kartı + gün başına "+" düğmesi |
| `availabilitySlotOverlaps` | `(slots, candidate, {ignore})` | Aynı günde kesişme testi; **bitişik** aralık (`18:00-20:00` + `20:00-21:00`) çakışma değildir |
| `availabilitySlotError` | `(existing, candidate, {ignore})` | Görünen hata metni ya da `null`; kural UI'dan bağımsız olduğu için dropdown sürmeden test edilir |
| `availabilityDayNames` / `availabilityTimeOptions` | sabit | Pazartesi=`dayOfWeek 1` (ISO-8601) · 06:00–23:30, 30 dk adım |

- Slot bazlı "Online" / "Yüz yüze" anahtarları seçiliyken de **ikon + metin** taşır — renk tek başına durum göstergesi olmaz ([`accessibility.md`](accessibility.md)).
- Renk/gölge/radius token'ları `AppColors` + `AppShadows.soft`; hata kutusu `errorSurface`/`errorBorder`/`error` semantik token'ları.

### 3.4 Üyelik / Plus'a geç bileşenleri (P09; PL1 2026-12-02, `features/membership/presentation/widgets/membership_widgets.dart`)

`membership` feature'ına özeldirler; premium kilidi ise **ortak** olduğu için `shared/widgets/premium_lock.dart`'tadır (§3 tablosu).

| Bileşen | API | Kural |
|---------|-----|-------|
| `MembershipScaffold` | `title, child` | Üyelik + paywall ekranlarının ortak kabuğu (`AppColors.background` + `AppBar`) |
| `MembershipPanel` | `child, padding?` | Beyaz, 20 radius, `AppColors.border` kenarlıklı bölüm kartı |
| `MembershipSectionTitle` | `text` | Bölüm başlığı |
| `MembershipTierBadge` | `isPremium` | Ücretsiz/Plus rozeti (sunucu seviyesi `Premium`); renk `textSecondary` / `amber` |

`PlanCard` ve `FeatureComparisonTable` **2026-12-02'de silindi** (PL1): Plus'a geç vitrininin parçaları
(`_Showcase` lacivert kart, `_PricesCard`/`_PriceTile` yan yana fiyat, `_ReferralRow`) yalnız o ekranda
kullanıldığı için `paywall_page.dart` içinde özeldir; haklar `premium_features.dart` → `premiumBenefitsFor(role)`.
Ayrıntı: [`../pages/paywall.md`](../pages/paywall.md).

---

### 3.3 Gelişim ve rapor grafikleri (P08, `features/progress/...` + `features/reporting/...`)

İlgili feature'lara özeldirler; üçüncü bir feature aynı grafiğe ihtiyaç duyduğunda `shared/`'a taşınmalıdır.
(`WeeklyStudyBarChart` ve `SubjectNetChart` bugün `reporting` ekranlarından **ve** veli çocuk detayından
kullanılıyor — `shared/`'a taşıma adayı.)

| Bileşen | Dosya | API | Kural |
|---------|-------|-----|-------|
| `ProgressSnapshotChart` | `progress/presentation/widgets/progress_snapshot_chart.dart` | `seriesBySubject` | Ders başına `LineChart` çizgisi, y 0–100 sabit; renkler aksan token'larından **deterministik** sırayla; tek noktalı seri de çizilir (nokta görünür) |
| `ReportCard` | `reporting/presentation/widgets/report_charts.dart` | `title, subtitle?, trailing?, child` | 20 radius + `AppShadows.soft` + `skyBorder` — rapor ekranlarının ortak kabuğu |
| `WeeklyStudyBarChart` | aynı dosya | `weeks` | Son **12** hafta (daha uzun seri okunmaz); dokununca dakika + oturum sayısı tooltip'i |
| `SubjectNetChart` | aynı dosya | `performance` | Ders başına **en güncel ay**; % net metni + delta oku; renk tek başına gösterge değil |

- Grafik geçişleri `250 ms` / `Curves.easeOut` ([`animations.md`](animations.md)); `Curves.linear` kullanılmaz.
- Boş seri geldiğinde grafik `SizedBox.shrink()` döner — çağıran ekran boş durum metnini kendisi yazar.
  Paylaşım kapalıysa ekran grafik yerine `NotSharedCard` çizer (sunucu bayrakları `isStudyShared` / `isTestsShared` / `isShared`).

---

*Ortak Widget Kataloğu | Güncelleme: 2026-11-17 (P09: `PremiumLock` + `PremiumLockCard`) · 2026-09-04 (P08: gelişim/rapor grafikleri) · 2026-09-04 (P06: öğretmen uygunluk düzenleyici) · 2026-09-03 (P05: `SessionRequiredView` + ayar ekranı bileşenleri)*

## Cursor sayfası sınırı (P19 Task 7)

| Katalog | Kod | API | Kural | Durum |
|---|---|---|---|---|
| Sayfalı liste sınırı | `PagedListBoundary` @ `paged_list_boundary.dart` | `builder(ScrollController), hasMore, isLoading, onLoadMore, errorMessage?` | Alt240px'de devam; kısa sayfa görünümü doldurur; hata otomatik istek döngüsü başlatmaz, tr/en yeniden deneme düğmesi verir. Son sayfada istek yok; controller dispose edilir. İstek tekilliği/cursor/geç yanıt kontrolü sahibi cubit veya ekran state'idir. | 🟢 |

*Güncelleme: 2026-11-16 — P19 Task 7.*

*Güncelleme: 2026-11-16 — P20 Task 3: StaleDataBanner.*

## 16 Kasım 2026 — Program ve tipografi

`TeacherProgramShell` / `TeacherProgramScope` (`shared/widgets/teacher_program_shell.dart`) mevcut Takvim/Dersler rotalarını `StatefulShellRoute.indexedStack` içinde sunar. Seçili dal, tarih/görünüm ve liste kaydırması korunur; görünür olan dal gerçek kaynağı tazeler. Öğretmen menüsü 5 öğedir, `lessons` eski çağrılar için Program olarak seçili görünür. Tüm yeni etiketler tr/en ARB’dedir.

Güncelleme: 2026-11-16

`ErrorStateView.retryLabel` isteğe bağlıdır; eski çağrılarda Türkçe varsayılan korunur, Program ekranı tr/en ARB etiketini geçirir. Boş filtre ortak `EmptyStateView`, ilk yükleme hatası tekrar denenebilir hata kartı kullanır.

## 16 Kasım 2026 — Ekran onarımı

`AdaptiveCardGrid`: küçük kart gruplarının sütun sayısını kullanılabilir genişlik ve sistem yazı ölçeğinden hesaplar. Varsayılan `maxColumns=2`, `minCardWidth=140`, `spacing=12`; satırlar doğal içerik yüksekliğinde eşitlenir. Sabit `childAspectRatio` kullanmaz. Uzun/sayfalı listeler için değil, metrik ve hızlı eylem grupları içindir.

## P21 T1 — Davet bileşenleri

| Bileşen | Durum | Sözleşme |
|---|---|---|
| `InviteCodeField` | 🟢 | Controller + enabled; 8 karakter, karışan harf/rakam reddi, tr/en doğrulama. |
| `InviteCodeCard` | 🟢 | Gerçek code + expiresOnUtc; yerel tarih, kopyala, sistem paylaşımı, iPad kaynak alanı; paylaşım iptalinde sahte başarı yok. |

Güncelleme: 2026-11-16


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

`LegalTextSheet` (`mobile/lib/shared/widgets/legal_text_sheet.dart`): paketli sürümlü taslak aydınlatmayı ve yalnız iki çalışma paylaşımı amacının metnini seçilebilir/kaydırılabilir içerikte açar. Taslak/hukuk onayı durumu ve metnin Türkçe olduğu tr/en başlıklarla belirtilir. Kayıt ve Gizlilik tarafından ortak kullanılır.

Güncelleme: 2026-11-17


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.

Güncelleme: 2026-11-26

## Paylaşım kartı ve rıza sayfası

| Bileşen | Kod | API (özet) | Kural | Durum |
|---------|-----|------------|-------|-------|
| StudySharingCard | `StudySharingCard` @ `features/settings/presentation/sharing/study_sharing_card.dart` | `value, busy, people, onChanged, onToast, hint?, closeLocation?` | "Kimler görebilir?" kartı: Velin/Öğretmenlerin × Çalışma süren/Deneme sonuçların, ortak `AppSwitch` (52×32, ≥48 dp dokunma alanı); ilk açılışta onay sayfası; Gizlilik ve Hedefler sayfalarında ortak | 🟢 |
| showSharingConsentSheet | `showSharingConsentSheet` @ `sharing_consent_sheet.dart` | `audience, what, body` → `Future<bool>` | Alttan açık rıza onayı; yalnız "Onaylıyorum" true döner | 🟢 |
| toggleSharing | `toggleSharing` @ `study_sharing_logic.dart` | `(StudySharingChoice, SharingSwitch)` → `SharingToggleResult` | Saf mantık: onay gerekir mi, kişi kapandı mı | 🟢 |

Güncelleme: 2026-11-28

## Hedefler kart bileşenleri (`features/study/presentation/goals/goal_card.dart`)

`study` feature'ına özeldir (H1 Hedefler sayfası); başka bir ekran aynı karta ihtiyaç duyarsa `shared/`'a taşınır.

| Bileşen | API (özet) | Kural |
|---------|------------|-------|
| `GoalCard` | `icon, tone, title, value?, valueMuted, badge?, editKey?, editLabel?, onEdit?, children` | Beyaz kart (r16, `border`, `AppShadows.soft`, iç boşluk 14/16): 40px ikon karosu, 13/600 gri başlık, 20/800 değer ya da `badge`, 44px kalem (`onEdit` null → kalem yok); `children` 12 aralıkla |
| `GoalTone` | `daily` / `weekly` / `net` | Karo zemini/ikon rengi + çubuk/iz rengi (`primaryLight`/`primary` + teal; `tealSurface`/`tealText` + teal; `successSurface`/`successText` + `accentGreen`) |
| `GoalProgress` | `fraction, caption, ratio, tone, semanticLabel` | 8px yuvarlak çubuk (250 ms easeOut), altında 12/500 açıklama + 12/700 oran; oran sığmazsa alt satıra iner (ölçüm `goalMeasureStyle` ile — ortam `DefaultTextStyle`'ı + yazı ölçeği, yani çizilen Inter) |
| `GoalEditor` | `children, cancelLabel, saveLabel, onCancel, onSave, busy` | Üst `divider` çizgisi, içerik, iki sütun 48px Vazgeç (çerçeveli) / Kaydet (`TimerPrimaryButton`); 200 ms soluk + 4px iniş |
| `GoalStepper` | `label, valueText, widestValueText, decreaseLabel, increaseLabel, onDecrease?, onIncrease?` | 44px −/+ (`StepSquareButton`), ortada 20/800 değer kutusu (en az 84, `widestValueText` genişliğinde sabit — adımlarken düğmeler kaymaz); yerleşim en geniş değere göre seçilir, satıra sığmazsa etiket üste geçer. Sınırda düğme null → pasif |
| `GoalSwitchRow` / `GoalHint` / `GoalNote` | — | `AppSwitch`'li satır (min 44) · 12/17 ipucu · 13/18 açıklama |
| `GoalPremiumPill` / `GoalUpgradeButton` | `label` / `label, onPressed` | Ücretsiz üyede değer yerine kilitli "Plus" hapı (`warningSurfaceStrong`/`warningText`) · lacivert çerçeveli 44px "Plus'a geç" |

`StepSquareButton` (`features/study/presentation/timer/timer_form_parts.dart`): Kronometre (`TimerStepper`) ve Hedefler adımlayıcısının ortak 44px kare −/+ düğmesi.

Güncelleme: 2026-11-28

Güncelleme: 2026-12-02 — §3.4: `PlanCard` + `FeatureComparisonTable` silindi (PL1 vitrin, ekrana özel parçalar); `PremiumLockCard` metni "Plus".

## Veli çocuk seçici (S2 / ÖM5, `features/parent/presentation/widgets/`)

Özellik klasöründe; yalnız veli ekranları kullanır (Ana sayfa, Ödevler, Ödemeler, Dersler, Çocuklarım kartı).

| Widget | Dosya | Parametre | Not | Durum |
|---|---|---|---|---|
| ChildAvatar | `child_avatar.dart` | `name`, `colorIndex`, `size` (48) | İlk adın baş harfi (Türkçe İ/I), harf `size*0.375` w800. Renk `childAvatarColors(i)`: primaryLight/primary · tealSurface/tealText · purpleSurface/purpleText · warningSurfaceStrong/warningText, 4'ten sonra başa sarar; i = onaylı çocuklar listesindeki sıra. Ekran okuyucudan gizli (ad yanında yazar). `childInitial(name)` ayrıca dışa açık. | 🟢 |
| ChildAvatarSelector | `child_avatar_selector.dart` | `children` (`List<ChildLink>`), `selectedId`, `onSelect(studentId)` | 2'den az çocukta `SizedBox.shrink`. Yatay şerit: öğe 62, aralık 4, yükseklik 76; avatar 48 + 2 px boşluk + 2 px primary halka (seçili), ad 12.5/16 (seçili w800 primary, diğerleri w600 textSecondary, üç nokta). `Clip.none` ile çağıranın 16 px yatay boşluğuna taşar; seçili çocuğu görünür alana kaydırır. Ad satırı sistem yazı boyutuyla en çok 1.5x büyür, şerit yüksekliği onunla uzar. Semantics: düğme + selected + tam ad. Ana tuvaldeki karşılığı `VeliCocukSecici.dc.html`. | 🟢 |

*Güncelleme: 2026-12-03 — veli çocuk seçici (S2) ve harfli avatar.*

*Güncelleme: 2026-12-03 — `TeacherConversationPicker` satırı (`compact` hap, ÇD1; ekran okuyucu dokunma eylemi) · `S2NavBar` seçili sekme semantiği.*

---
title: "Tasarım Sistemi (Design System) — Platformlar Arası"
summary: "Mobil ve web için ortak görsel dil: renk, tipografi, spacing, radius, gölge token'ları + Atomic/Bileşen Tabanlı Design ilkeleri"
tags: [mimari, tasarim-sistemi, design-tokens]
authority: derived
updated: 2026-12-02
---

# 🎨 Tasarım Sistemi (Design System) — Platformlar Arası

> **Kapsam:** Mobil (Flutter) ve web (Angular) için **ortak görsel dil**: renk, tipografi, spacing, radius, gölge
> token'ları + Bileşen Tabanlı / Atomic Design ilkeleri. Bu doküman token'ların **tek doğruluk kaynağıdır**;
> platform uygulamaları (Flutter `AppColors`, Angular Tailwind config) buradaki değerleri bağlar.
>
> **Platform uygulamaları:** Flutter → [`mobile_flutter.md`](mobile_flutter.md) §11-12 (Dart `app_colors.dart` vb.) ·
> Angular → [`web_angular.md`](web_angular.md) (Tailwind `theme.extend`). Çelişki halinde **bu dosya esastır.**
>
> **Güncelleme:** 2026-11-29 (`errorText`) · 2026-11-28 (G3 geçmiş takvimi `heatMid`/`heatMidText`) · 2026-11-26 (rol başlığı/alt menü renkleri; K6 kronometre `textBody`/`skyDashed`) · 2026-06-28

---

## 1. Tasarım İlkeleri

EğitimÜssü; öğretmen, öğrenci ve veli rollerine hizmet eden özel ders platformudur. Tasarım dili **modern, sade,
güven veren ve eğitim odaklıdır**.

- **Rol-duyarlı sadelik:** Her rol yalnızca kendine gereken bilgiyi görür (öğretmen=operasyon hızı, öğrenci=motivasyon,
  veli=sade özet).
- **Kart tabanlı okunabilirlik:** Yoğun veri ekranları kartlara bölünür; sayılar büyük ve net.
- **Tutarlılık:** Renk/tipografi/spacing değerleri **iki platformda da aynıdır** (bu dosya).
- **Erişilebilirlik:** Renk tek başına durum göstergesi olamaz; metin/badge ile desteklenir.

## 2. Bileşen Tabanlı Tasarım (Atomic / CBD)

Faz 0.6 hedefi olan "UI tasarım sistemi ve bileşen kütüphanesi" doğrultusunda **her iki platform Atomic Design** uygular.

- **Atomik bileşenler:** En küçük yapı taşları (buton, input, etiket, avatar, badge) merkezi bir klasörde toplanır
  (Flutter `shared/widgets`, Angular `shared/components`).
- **Smart vs. Dumb:** Görsel sunum yapan bileşenler (Dumb) ile veri/iş mantığını yöneten bileşenler (Smart) ayrılır.
- **Bileşik bileşenler:** `MetricCard`, `LessonCard`, `StudentListTile` gibi atomlardan oluşan moleküller paylaşılır.

## 3. Renk Paleti (Kanonik)

> **Ana renk (primary): `#082B4F` / `0xFF082B4F`** — INDEX §0 kanonik değeriyle aynı.

| Token | HEX | Flutter | Kullanım |
|-------|-----|---------|----------|
| `primary` | `#082B4F` | `0xFF082B4F` | Ana buton, aktif tab, seçili bottom nav, koyu dashboard kartı |
| `primaryDark` | `#061F3A` | `0xFF061F3A` | Basılı/koyu varyant |
| `primaryLight` | `#EAF2FB` | `0xFFEAF2FB` | Hafif arka plan, bilgi kartı |
| `secondary` / `accentBlue` | `#3D8BFF` | `0xFF3D8BFF` | İkincil vurgu, link |
| `accentGreen` | `#20B486` | `0xFF20B486` | Başarı, tamamlandı, ödeme alındı, devam oranı. **Tek istisna:** "Plus'a geç" lacivert vitrin kartındaki ana eylem (yeşil zemin + `primary` yazı, 52px, radius 14) — lacivert zeminde `primary` düğme görünmediği için; başka yerde ana buton `primary` kalır |
| `accentOrange` | `#FFA726` | `0xFFFFA726` | Uyarı, yaklaşan ders, bekleyen ödeme, streak |
| `accentRed` | `#FF5A5F` | `0xFFFF5A5F` | Hata, geciken ödev, iptal, durdur |
| `accentTeal` | `#20A4A9` | `0xFF20A4A9` | Çalışma süresi grafikleri, motivasyon |
| `background` | `#F7F9FC` | `0xFFF7F9FC` | Genel scaffold arka planı |
| `surface` / `card` | `#FFFFFF` | `0xFFFFFFFF` | Kart, input, sheet, modal zemini |
| `textPrimary` | `#111827` | `0xFF111827` | Ana metin |
| `textSecondary` | `#6B7280` | `0xFF6B7280` | İkincil metin |
| `textMuted` | `#9CA3AF` | `0xFF9CA3AF` | Soluk/placeholder |
| `border` | `#E5E7EB` | `0xFFE5E7EB` | Kart/input kenarlığı |
| `divider` | `#F0F2F5` | `0xFFF0F2F5` | Ayraç |

**Ek aksanlar (kod kaynaklı):** Yukarıdaki kanonik palette tam karşılığı olmayan ama ekranlarda yaygın kullanılan,
`AppColors`'a eklenen renkler. İdeali: zamanla kanonik token'lara indirgemek.

| Token | HEX | Flutter | Kullanım |
|-------|-----|---------|----------|
| `amber` | `#FFB84D` | `0xFFFFB84D` | Streak, ödeme/uyarı vurgusu (accentOrange'ın daha açık tonu) |
| `skyBorder` | `#D7E7F8` | `0xFFD7E7F8` | Mavi tonlu yumuşak kart/chip kenarlığı |
| `tabBackground` | `#F3F5F8` | `0xFFF3F5F8` | Segment/tab track zemini |
| `purple` | `#8B5CF6` | `0xFF8B5CF6` | Ödevlerde mor aksan |
| `headerPill` | `#163E66` | `0xFF163E66` | Rol başlığı hap ve eylem düğmesi zemini |
| `headerPillText` | `#DCE6F2` | `0xFFDCE6F2` | Başlık hap yazısı; avatar siluet zemini |
| `avatarSilhouette` | `#8FA6C1` | `0xFF8FA6C1` | Avatar siluet figürü |
| `amberInk` | `#2A1A00` | `0xFF2A1A00` | Amber rozet üzerindeki yazı |
| `navInactive` | `#6B7686` | `0xFF6B7686` | Alt menü pasif sekme |
| `navBorder` | `#ECEFF3` | `0xFFECEFF3` | Alt menü üst çizgisi |
| `successText` / `warningText` | `#127A5B` / `#9A5B00` | `0xFF127A5B` / `0xFF9A5B00` | Durum rozeti/hap yazıları |
| `tealText` / `tealSurface` | `#13706F` / `#E3F5F5` | `0xFF13706F` / `0xFFE3F5F5` | Turkuaz hap yazı / zemin |
| `purpleText` / `purpleSurface` | `#6B3FD8` / `#F1EBFE` | `0xFF6B3FD8` / `0xFFF1EBFE` | Mor hap yazı / zemin |
| `infoText` | `#1E63C7` | `0xFF1E63C7` | Bilgi rozeti yazısı |
| `dashedBorder` | `#C7CDD6` | `0xFFC7CDD6` | Kesik çizgili kenar |
| `textBody` | `#4B5563` | `0xFF4B5563` | Kronometre (K6): seçili olmayan segment yazısı, "Kaldığın yerden" etiketi, Vazgeç |
| `skyDashed` | `#9CB4CF` | `0xFF9CB4CF` | Kronometre (K6): "Unuttuğun bir çalışmayı ekle" kesik kenarı |
| `heatMid` / `heatMidText` | `#8FD3D5` / `#0B3B3D` | `0xFF8FD3D5` / `0xFF0B3B3D` | Çalışma geçmişi (G3) ay takvimi orta kademe (30–59 dk); az = `tealSurface`/`tealText`, çok = `tealText` zemin + beyaz |

**Semantik durum renkleri (hata/aciliyet):** Aciliyet-kademeli kartlar (geciken ödev/ödeme) ve uyarı alanları için.
Her durumun rolleri: `accent` (metin/ikon/chip) · `surface` (en açık kart zemini) · `surfaceStrong` (avatar/chip zemini) · `border`.
Aciliyet kademesi: **error > warning > info > success** (geciken → yaklaşan → ileride).

| Token | HEX | Rol |
|-------|-----|-----|
| `error` | `#D32F2F` | Hata/geciken — accent |
| `errorSurface` | `#FFF5F5` | Hata — açık zemin |
| `errorSurfaceStrong` | `#FFEBEE` | Hata — avatar/chip zemini |
| `errorBorder` | `#FFCDD2` | Hata — kenarlık |
| `errorText` | `#B3261E` | Açık hata zemini (`errorSurfaceStrong`) üzerindeki metin; `error` bu zeminde 4.5:1'in altında kalır (Performans fark hapı) |
| `warning` | `#E65100` | Aciliyet/uyarı — accent |
| `warningSurface` | `#FFF9F0` | Uyarı — açık zemin |
| `warningSurfaceStrong` | `#FFF3E0` | Uyarı — avatar/chip zemini |
| `warningBorder` | `#FFE0B2` | Uyarı — kenarlık |
| `infoSurface` | `#E8F1FF` | "Yaklaşan" kademe zemini (accent: `accentBlue`) |
| `successSurface` | `#E8F8F4` | "İleride" kademe zemini (accent: `accentGreen`) |

**Durum renk kuralı (skor/oran):** ≥85 → yeşil · 70-84 → turuncu · ≤69 → kırmızı.

## 4. Tipografi

Önerilen font: **Inter** (alternatif: SF Pro Display, Nunito Sans).

| Stil | Boyut | Ağırlık | Satır yüks. | Kullanım |
|------|------:|---------|------------:|----------|
| `h1` | 28 | w800 | 1.2 | Ana metrik / büyük başlık |
| `h2` | 22 | w700 | 1.25 | Sayfa başlığı |
| `h3` | 18 | w700 | 1.3 | Bölüm başlığı |
| `title` | 16 | w700 | 1.35 | Kart başlığı |
| `body` | 14 | w500 | 1.45 | Gövde metni |
| `caption` | 12 | w500 | 1.35 | Açıklama |
| `small` | 10 | w500 | 1.3 | Badge, bottom nav etiketi |

Hiyerarşi özeti: sayfa başlığı 18-22 bold · kart başlığı 14-16 semi/bold · ana metrik 24-32 bold ·
açıklama 12-14 medium · badge 10-12 semi-bold · bottom nav etiketi 10-11.

## 5. Spacing

| Token | px | Token | px |
|-------|---:|-------|---:|
| `xs` | 4 | `xl` | 20 |
| `sm` | 8 | `xxl` | 24 |
| `md` | 12 | `xxxl` | 32 |
| `lg` | 16 |  |  |

Sayfa kuralları: yatay padding **16** · kart iç padding 14-16 · kartlar arası 12 · section başlığı↔içerik 8-12 ·
bottom nav üst boşluğu 8.

## 6. Radius & Gölge

| Token | px | Kullanım |
|-------|---:|----------|
| `sm` | 8 | küçük öğe |
| `md` | 12 | buton, input, segment tab |
| `lg` | 16 | kart |
| `xl` | 20 | büyük kart |
| `pill` | 999 | chip/pill, avatar (dairesel) |

Bottom sheet üst köşeler: 24. **Gölge:** tek, yumuşak token. Flutter karşılığı `AppShadows.soft`
(`core/theme/app_shadows.dart`): `BoxShadow(color: 0x12082B4F /* primary @ ~%7 */, blurRadius: 24, offset: (0, 12))`.
Tüm kart/sheet/panel **bu tek token'ı** kullanır; ekran başına ayrı `BoxShadow` yazılmaz. Keskin kontrasttan kaçınılır.

## 7. Platform Bağlama (Binding)

| Token grubu | Flutter | Angular |
|-------------|---------|---------|
| Renk | `core/theme/app_colors.dart` (`AppColors`) | Tailwind `theme.extend.colors` |
| Tipografi | `core/theme/app_text_styles.dart` | Tailwind `fontSize` + global CSS |
| Spacing | `core/theme/app_spacing.dart` | Tailwind `spacing` (4px tabanlı zaten uyumlu) |
| Radius | `core/theme/app_radius.dart` | Tailwind `borderRadius` |
| Gölge | `core/theme/app_shadows.dart` (`AppShadows.soft`) ✅ | Tailwind `boxShadow` |
| Karanlık mod | (planlanan) | Tailwind native dark mode (öğrenci çalışma seansları için) |

> **Kural:** Değerler doğrudan kodda yazılmaz; her platform yukarıdaki token sınıfları/konfigürasyonu üzerinden çağırır.
> Tab/segment widget'ına özgü ek token'lar → [`../tab_widget.md`](../tab_widget.md).

> **Durum (Flutter):** `core/theme/app_colors.dart` (`AppColors`) §3 paletiyle oluşturuldu ve **tüm ekran sayfaları**
> (auth, dashboard, students, payments, scheduling, lesson_sessions, assignments, more, teacher_profile, notifications)
> sayfa-içi `static const` renk sabitlerinden `AppColors` token'larına taşındı; sayfalarda artık yerel renk sabiti **yok**.
> Öğretmen-paneli varyant değerleri kanonik token'lara yakınsatıldı (ör. `#10233D→textPrimary`, `#6B7A90→textSecondary`,
> `#E5EEF7→border`, `#F4F8FC→background`). Token karşılığı olmayan birkaç renk `AppColors`'a ek token olarak eklendi:
> `amber #FFB84D`, `skyBorder #D7E7F8`, `tabBackground #F3F5F8`, `purple #8B5CF6`. Inline `Color(0x…)` literallerinden
> token'a **birebir eşleşenler** de taşındı (`form_fields.dart` dâhil). Geriye yalnızca (a) `const BoxShadow` içindeki
> alpha'lı gölge tonları (`withValues` const'ı bozar) ve (b) kanonik karşılığı olmayan semantik tint'ler
> kaldı (near-white yüzeyler, gradient durakları, Google mavisi gibi). **Hata/aciliyet** tint'leri için semantik token'lar
> eklendi (`error*`/`warning*`/`infoSurface`/`successSurface`) ve aciliyet kartları bunları kullanıyor. **Gölgeler** tek
> `AppShadows.soft` token'ına indirgendi — tüm ekranlardaki elle yazılmış `BoxShadow`'lar kaldırıldı (kartların
> seçili/normal iki-durumlu gölgesi dâhil tek desende birleşti). `app_theme.dart` (Material ThemeData bootstrap'ı) da aynı
> `AppColors` paletini kullanır; birincil/yüzey/metin/çizgi renkleri ekranlarla tutarlıdır. Tipografi/spacing/radius token sınıfları (`app_text_styles`/`app_spacing`/`app_radius`)
> henüz yok (planlanan).

---

*Tasarım Sistemi | Güncelleme: 2026-11-28*

## 16 Kasım 2026 — PDF taslaklarıyla hizalama

- Ortak `AppTheme` artık Inter kullanır; font `mobile/assets/fonts/inter/Inter.ttf` ve OFL lisansıyla paketlenir. Ağdan font indirme gerekmez. Önceki Plus Jakarta Sans başlık tanımı ve pakette bulunmayan Inter fallback'i kaldırıldı.
- Başlıklar 28/22/18/16, gövde 14, açıklama 12; ortak alan ve buton köşeleri 12 px, kart köşesi 16 px. Program seçicisi kanonik primary/surface renklerindedir.
- Öğretmen alt menüsü 5 hedef gösterir; metinler ARB, seçili durum semantiği vardır. Büyük yazı `FittedBox` ile küçültülmez; etiketler satıra sarılır.
- Öğrenci hızlı işlemleri profil altında; normal genişlikte üç sütun, dar ekranda/büyük yazıda alt alta. Metin kesilmez. Diğer profili kompakt yatay karttır, menü açıklamaları sarılır.
- PDF görsel kaynaktır; örnek kişi/puan/tarih/ücretler çalışma zamanı verisi değildir. Takvim tarihleri gerçek tarihten türetilir. PDF s.25 ve s.34'teki 14 Kasım Cuma, s.16'daki 2026 Kasım takvimiyle tutarsızdır. PDF s.43'teki 64=mavi / 48=turuncu gösterimi §3 skor kuralıyla çelişir; bunlar uygulama kuralı yapılmadı.
- PDF s.28/29/51/55'teki planlanan veya kaldırılmış özellikler (uzun vadeli hedef, satın alma, sahte hesap/2FA satırları), s.42 davet girişi ve s.46–48 sohbet adları yalnız görsel gerekçeyle uygulanmadı. Mevcut P21/P28 işlev kapsamları korunur.

Güncelleme: 2026-11-16

Güncelleme: 2026-12-02 — `accentGreen` satırına "Plus'a geç" vitrin CTA istisnası (PL1).

---
title: "Plus'a geç ekranı (PL1 lacivert vitrin)"
summary: "M17 'Plus'a geç' vitrini (PL1): rolün bugün kapılı Plus hakları, tek eylem 30 gün ücretsiz deneme, katalogdan hesaplanan aylık/yıllık fiyatlar ve Arkadaşını getir; satın alma P28'e kadar yok"
tags: [sayfa, membership, paywall, plus, premium, fiyatlandirma, m17]
status: "🟡"
authority: code
code_refs:
  - mobile/lib/features/membership/presentation/pages/paywall_page.dart
  - mobile/lib/features/membership/domain/premium_features.dart
  - mobile/lib/features/membership/presentation/widgets/membership_widgets.dart
  - mobile/lib/shared/widgets/premium_lock.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-12-03
---

# Plus'a geç (Paywall)

> **Route:** `/membership/paywall` (Üyelik ekranından `?from=membership`) · **Feature:** `membership` · **Veri:** 🟡 (katalog + deneme gerçek, **satın alma yok**)
> **Giriş:** `/membership` durum kartındaki "Plus'a geç" / "Planları gör" · her `PremiumLockCard`'ın "Plus'a geç" düğmesi
> **Tasarım:** PL1 "lacivert vitrin" — 2026-12-02 onaylandı; ana tuvalde `Paywall.dc.html` (ortak sayfa)
> **Güncelleme:** 2026-12-03

---

## 0. Ad: kullanıcıya "Plus", sunucuda `Premium`

Ürün adı kullanıcıya **Plus**'tır (2026-12-02). Ekran başlığı, Üyelik ekranı, `/more` alt yazısı,
Hedefler'deki kilit hapı ve `PremiumLockCard` "Plus" der. **Değişmeyenler:** sunucudaki seviye
değeri (`MembershipTier.Premium`), plan kodları (`teacher-premium-monthly` …), kod tanımlayıcıları
(`isPremium`, `PremiumLock`, `PremiumBenefit`) ve **sunucunun döndürdüğü hata metinleri**
(ör. `PDF rapor Premium üyelik gerektirir.`) — bunlar sunucudan geldiği gibi gösterilir.

## 1. Düzen (yukarıdan aşağı)

| Bölüm | Kaynak | Not |
|-------|--------|-----|
| **Vitrin kartı** (lacivert `AppColors.primary`, radius 24) | `GET /me` + `premium_features.dart` | Rol hapı (`{Rol} Plus` / `Deneme sürüyor` / `Plus üyesin`), role göre başlık, haklar, tek eylem, dipnot |
| **Fiyatlar** (beyaz `MembershipPanel`) | `GET /plans?role=` (**anonim** uç) | Aylık ve yıllık **yan yana** iki karo |
| **Arkadaşını getir** satırı | `GET /referral-code` (ödül ayı) | "Kodunu paylaş, ikinize de {n} ay Plus"; dokununca Üyelik ekranına gider (kod orada) |

Rol, oturumun rollerinden `membershipRoleFor()` ile çözülür ve **`AppRouter`'ın rol
yönlendirmesiyle birebir aynıdır** (veli > yalnız-öğrenci > öğretmen).

### 1.1 Vitrin kartının üç hâli

| Üyelik | Hap | Başlık | Alt satır | Haklar altı | Eylem | Dipnot |
|--------|-----|--------|-----------|-------------|-------|--------|
| Ücretsiz | `Öğretmen Plus` / `Öğrenci Plus` / `Veli Plus` | Rol başlığı (aşağıda) | — | Ücretsiz'deki karşılığı | Yeşil **"30 gün ücretsiz dene"** | "Ödeme bilgisi istemez. 30 gün sonra kendiliğinden Ücretsiz'e dönersin." |
| Ücretsiz, deneme kullanıldı | `Öğretmen Plus` / `Öğrenci Plus` / `Veli Plus` | Rol başlığı | — | Ücretsiz'deki karşılığı | — (düğme yok; satın alma P28'de) | "Ücretsiz deneme hakkını kullandın." |
| Deneme sürüyor | `Deneme sürüyor` | "Plus denemen sürüyor" | "{tarih} tarihine kadar · {n} gün kaldı" | "Açık" | Beyaz çerçeveli **"Üyeliğini yönet"** | "Deneme bitince kendiliğinden Ücretsiz'e dönersin. Ödeme alınmaz." |
| Plus | `Plus üyesin` | "Tüm Plus hakların açık" | "{tarih} tarihine kadar" | "Açık" | Beyaz çerçeveli **"Üyeliğini yönet"** | "Planını ve bitiş tarihini Üyelik ekranında görürsün." |

- Deneme düğmesi yalnız Ücretsiz kullanıcıda, **denemeyi daha önce kullanmamışsa** (`/me` `hasUsedTrial == false`;
  eski sunucu alanı göndermezse `false` sayılır) ve rolün **denemesi olan ilk planı** (`hasTrial`;
  katalog sırasıyla — bugün yalnız aylık planlarda deneme var) varsa çıkar. Gün sayısı plandan
  (`trialDays`) okunur. Kalan gün = `effectiveUntilUtc − şimdi` süresinin yukarı yuvarlanmış gün
  karşılığı (son saatlerde de "1 gün kaldı"); tarih `DateFormat.yMMMMd(locale)`.
- Düğme `MembershipCubit.startTrial(plan.code)` çağırır; başarı/hata mesajı SnackBar'dır ve cubit
  yeni `/me`'yi yükleyince kart kendiliğinden "Deneme sürüyor" hâline geçer.

### 1.2 Rol başlıkları ve haklar (`premium_features.dart` → `premiumBenefitsFor(role)`)

| Rol | Başlık | Hak → Ücretsiz'deki karşılığı |
|-----|--------|-------------------------------|
| Öğretmen | "Öğrenci sınırı kalksın, raporlar PDF olsun" | Sınırsız öğrenci → "Ücretsiz'de en fazla {maxStudents} öğrenci" (canlı `/me`'den) · PDF öğrenci raporu → "Ücretsiz'de yok" |
| Öğrenci | "Tüm geçmişini gör, hedef netini takip et" | Tüm çalışma ve deneme geçmişi → "Ücretsiz'de son 30 gün" · Hedef net takibi → "Ücretsiz'de yok" · PDF gelişim raporu → "Ücretsiz'de yok" |
| Veli | "Çocuğunun haftası cebine gelsin" | Haftalık gelişim özeti → "Ücretsiz'de gelmez" · Ödev uyarıları → yeni ödev ve teslim edilmeyen ödev · Ders ve ödeme bildirimleri → biten ders, ödeme, geciken ödeme |

### 1.3 Fiyatlar

- **Aylık** karo: fiyat + "her ay" + (denemesi varsa) "İlk ay ücretsiz" (30 gün altı denemede "{n} gün ücretsiz"); denemeyi kullanmış kullanıcıda bu not yazılmaz.
- **Yıllık** karo: fiyat + "yılda bir" + "ayda {yıllık/12}" (kesirliyse iki hane: `ayda 207,50 TL`).
- **Kazanç rozeti sabit yazılmaz, katalogdan hesaplanır:** `kazanç = aylık×12 − yıllık`;
  `ay = round(kazanç / aylık)`; `ay ≥ 1` → "{ay} ay bedava", değilse "%{oran} indirim". Kazanç
  yoksa rozet ve yeşil vurgu çıkmaz. **Tek plan varsa** (aylık ya da yıllık) rozet ve "ayda …" yazılmaz.
- `TRY` kullanıcıya "TL" yazılır; tam sayı fiyat kuruşsuz (`2.490 TL`).
- Rolün satışta planı yoksa fiyat kartı yerine boş durum ("Satışta plan yok") çıkar, deneme düğmesi de çıkmaz.

## 2. Gezinme: Üyelik ↔ Plus'a geç döngüsü yok

"Üyeliğini yönet" ve "Arkadaşını getir" Üyelik ekranına götürür. Vitrin Üyelik ekranından
açıldıysa (Üyelik düğmeleri `/membership/paywall?from=membership` iter →
`PaywallPage(fromMembership: true)`) **geri döner** (`pop`); başka yerden (kilit kartı)
açıldıysa `/membership`'i **iter**. Böylece yığında iki Üyelik kopyası oluşmaz.

## 3. ⚠️ Haklar neden PRD §9'un tamamı değil?

Kök `CLAUDE.md` kuralı: **kod gerçeği ile doküman çelişirse kod esastır.** Vitrin yalnız sunucunun
bugün gerçekten uyguladığı kapıları satar:

| Hak | Nerede uygulanıyor | Yanıt |
|-----|--------------------|-------|
| `Entitlement.MaxStudents` | `Students/Application/StudentProfileFeatures.cs` | `409 students.free_limit_reached` |
| `Entitlement.PdfReports` | `Reporting/Application/StudentReportFeatures.cs` (rol bakmaksızın kullanıcı başına) | `402 reporting.premium_required` |
| `PremiumFeature.TargetTracking` | `Study/Application/StudyProgressFeatures.cs` | `402 study.premium_required` |
| `MembershipGate.HistoryWindowDays` | Study geçmiş/test/net sorguları | Sessiz kısma (Free = son 30 gün) |
| Veli bildirimleri | `Notifications/Infrastructure/` — `ParentWeeklySummaryService`, `ParentEventNotificationHandler`, `AssignmentDueNotificationHandlers`, `PaymentOverdueNotificationHandler` | Yalnız `Premium` veliye yazılır |

PRD §9'un kalan satırları (reklamsız kullanım, gelir/boş zaman analizi, streak, motivasyon,
profil öne çıkarma) **kodda kısıtlanmıyor**; vitrinde "Plus'a özel" diye gösterilmez.

İki yerde PRD'den bilinçli sapma var, **ikisi de kod gerçeği yönünde**:

- PRD öğrenci için "Geçmiş çalışma kayıtları ❌ Free" diyor; kodda Free **son 30 günü** görür.
- PRD öğretmen için "maks. 5–10 öğrenci" diyor; kodda Free limiti `Entitlement.MaxStudents`'tan
  (bugün 5) canlı okunur.

## 4. Satın alma neden yok?

`POST /api/membership/checkout` ucu yoktur; satın alma **P28** gerçek ödeme akışına aittir.
Ekranda satın alma düğmesi ve "yakında" vaadi yoktur. Bugün Plus olmanın **çalışan** iki yolu:
**ücretsiz deneme** (`POST /subscriptions/start-trial`, kullanıcı başına bir kez, ödeme bilgisi
istemez, süre bitince kendiliğinden Ücretsiz) ve **referans ödülü** ([`membership.md`](membership.md)).

> "Ödeme bilgisi istemez" dipnotu **P28'e kadar** doğrudur; satın alma gelince deneme akışıyla
> birlikte yeniden yazılmalıdır.

## 5. Bilinen açık

- ~~Denemesi bitmiş kullanıcı düğmeyi görür.~~ ✅ Düzeltildi (2026-12-03): `GET /me` `hasUsedTrial` döndürür;
  denemesini kullanmış Ücretsiz kullanıcıda düğme yerine "Ücretsiz deneme hakkını kullandın." dipnotu çıkar.
- Yeşil zemin + lacivert yazılı ana düğme (vitrin CTA'sı) yalnız bu lacivert kartın içinde kullanılır;
  genel ana düğme kuralı (`AppColors.primary`) değişmedi.

---

*Sayfa dokümanı | Güncelleme: 2026-12-03 — deneme kullanıldıysa düğme yerine dipnot (`/me` `hasUsedTrial`). Önceki: 2026-12-02 — PL1 lacivert vitrin: karşılaştırma tablosu ve plan kartları kaldırıldı; rol hakları + tek deneme düğmesi + yan yana fiyatlar (yıllık kazanç katalogdan) + Arkadaşını getir; ad "Premium" → "Plus"; Üyelik'e dönüşte `?from=membership` ile pop. Önceki: 2026-11-26 (`RoleScaffold` başlığı), 2026-11-15 (P20 T1: satın alma düğmesi gizlendi, metinler ARB'de).*

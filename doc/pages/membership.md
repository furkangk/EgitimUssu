---
title: "Üyelik Ekranı (Mevcut plan, iptal, referans)"
summary: "M17 üyelik ekranı: etkin seviye ve dönem sonu, abonelik iptali, referans kodu paylaşımı ve kod kullanma; premium kararının mobil tek kaynağı MembershipCubit"
tags: [sayfa, membership, uyelik, premium, referans, m17]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/membership/presentation/pages/membership_page.dart
  - mobile/lib/features/membership/presentation/cubit/membership_cubit.dart
  - mobile/lib/features/membership/domain/membership_contracts.dart
  - mobile/lib/features/membership/data/repositories/membership_repository_impl.dart
  - mobile/lib/features/membership/presentation/widgets/membership_widgets.dart
updated: 2026-12-02
---

# Üyelik

> **Route:** `/membership` · **Feature:** `membership` · **Veri:** 🟢 `/api/membership`
> **Giriş:** `/more` → "Uyelik" satırı (P05'te "Yakında" pasifti, P09 Task 6'da aktifleşti — D-15)
> **State:** `MembershipCubit` — **uygulama kökünde** (`app/app.dart`) tek örnek olarak sağlanır
> **Güncelleme:** 2026-12-02

---

## 1. Neden kökte tek cubit?

K-09 "entitlement tek noktadan" kararının mobil karşılığı: premium kararının **tek** kaynağı
`GET /api/membership/me` yanıtıdır. `PremiumLock` (bkz. [`../architecture/widgets.md`](../architecture/widgets.md))
ve `/more` rozeti bu cubit'i okur; hiçbir ekran kendi tier alanını taşımaz.

Cubit oturum değiştiğinde `AuthCubit` dinleyicisinden tazelenir
(`membershipRoleFor(session.roles)` ile rolün plan kataloğu da çekilir).

## 2. İçerik

| Bölüm | Kaynak | Not |
|-------|--------|-----|
| Durum kartı | `GET /me` | Seviye rozeti (`Ücretsiz` / `Plus`), başlık (`Ücretsiz üyelik` / `Ücretsiz deneme sürüyor` / `Plus üyelik aktif` / `Abonelik iptal edildi`), dönem sonu, plan kodu, öğrenci limiti |
| Eylem | — | Free → "Plus'a geç"; Plus → "Planları gör" + "Aboneliği iptal et". İkisi de `/membership/paywall?from=membership` iter: vitrindeki "Üyeliğini yönet" / "Arkadaşını getir" buraya **geri döner** (ikinci Üyelik kopyası itilmez — [`paywall.md`](paywall.md) §2) |
| Referans kodun | `GET /referral-code` | Kod, kopyala düğmesi (`Clipboard`), ödül ayı ("… 1 ay Plus yazılır"), kaç kişi kullandı |
| Kod kullan | `POST /referral/redeem` | Girilen kod **büyük harfe** çevrilip gönderilir; boş kod sunucuya hiç gitmez |

## 3. Kritik davranışlar (sunucu kuralının mobil karşılığı)

- **İptal ≠ anında kapanma.** Sunucu `Cancelled` dönse de `tier` dönem sonuna kadar `Premium`
  kalır. Ekran kilit göstermez; "Erişimin \<tarih\> tarihine kadar sürüyor" der.
- **İptal düğmesi yalnız yürüyen abonelikte** çıkar. Aboneliği olmayan ya da zaten iptal edilmiş
  kullanıcıya gösterilse sunucudan `404 membership.subscription_not_found` alınırdı.
- **Fail-safe.** `/me` okunamazsa kullanıcı Free kabul edilir (premium açılmaz) **ama** hata
  mesajı gösterilir — sessizce yutulmaz.
- Referans ödülü hesap başına **bir kez** ve kendi kodu kullanılamaz; ikisi de sunucuda
  zorunlu, mobil yalnız hata mesajını gösterir.

## 4. Henüz olmayan

| Eksik | Neden | Nerede gelecek |
|-------|-------|----------------|
| Otomatik yenileme anahtarı | `UserSubscription.AutoRenew` domainde var ama ne `GET /me` döner ne de değiştiren bir uç vardır | P09 Task 4 |
| Fatura geçmişi | Ödeme kaydı yok | P09 Task 4 |

---

*Sayfa dokümanı | Güncelleme: 2026-11-16*

## P20 T1 — ortak plan yüzeyleri

Mevcut üyelik/iptal/referans davranışları korunur. Paywall’a gidildiğinde işlevsiz satın alma düğmesi ve henüz sunulmayan Premium vaatleri gösterilmez; yalnız gerçek plan kataloğu, deneme ve referans yer alır. Ortak üyelik rozeti/plan kartı sabit metinleri tr/en ARB’den gelir.

## P21 Task 2 — Öğrenci erişimi

Öğrenci Profil → Üyeliğim bu gerçek ekrana gider; `MembershipCubit` sunucu üyeliğini yükler. Yükleme başarısızken Profil sayfasında Premium/Free varsayımı gösterilmez. Satın alma kapsamı P28'dir.

Güncelleme: 2026-11-16

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

*Güncelleme: 2026-12-02 — Ad "Premium" → "Plus" (rozet, başlık, "Plus'a geç", referans metni; sunucu seviyesi `Premium` değişmedi). Plus'a geç vitrini PL1'e geçti; Üyelik düğmeleri vitrini `?from=membership` ile açar.*

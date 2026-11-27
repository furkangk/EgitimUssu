---
title: "Gizlilik ve Güvenlik Ayarları Ekranı"
summary: "Çalışma verisi gizlilik seviyesi (M15-4) ve oturum sonlandırma politikası (M15-3) ayar ekranı"
tags: [sayfa, settings, gizlilik, guvenlik, ayarlar]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/settings/presentation/pages/privacy_settings_page.dart
  - mobile/lib/features/settings/presentation/cubit/settings_cubit.dart
updated: 2026-11-17
---

# Gizlilik ve Güvenlik (`/settings/privacy`)

> **Feature:** `settings` · **Dosya:** `mobile/lib/features/settings/presentation/pages/privacy_settings_page.dart`
> **State:** `SettingsCubit` · **Veri:** 🟢 `GET`/`PUT /api/settings/users/{userId}` · **Güncelleme:** 2026-11-16

## Amaç
Öğrencinin çalışma verisinin ne kadarının paylaşılacağını ve girişte diğer oturumlara ne olacağını seçmesi.

## İçerik

**Çalışma verisi gizliliği** (`privacyLevel`, M15-4) — tekli seçim:

| Seçenek | Anlamı |
|---------|--------|
| Standart | Öğretmen ve onaylı veli çalışma özetini + detayını görür |
| Sınırlı | Yalnız haftalık toplam süre görünür; seri ve ders kırılımı gizlenir |
| Gizli | Hiçbir çalışma verisi paylaşılmaz (ders/ödev/ödeme etkilenmez) |

> Veli dashboard'undaki karşılığı: [`../modules/m09_parents.md`](../modules/m09_parents.md) gizlilik matrisi.

**Oturum güvenliği** (`sessionTerminationPolicy`, M15-3) — tekli seçim:

| Seçenek | Anlamı |
|---------|--------|
| Tüm cihazlarda açık kal (`KeepLatest`) | Birden fazla cihazda aynı anda oturum |
| Yalnız son cihazda kal (`TerminateOtherSessions`) | Yeni giriş diğer refresh oturumlarını iptal eder |

## Davranış
`settings_notifications.md` ile aynı: iyimser güncelleme + anında `PUT`, hata olursa geri alma + SnackBar,
oturum yoksa boş durum, mock fallback yok.

## İlgili
- Modül: [`../modules/m15_settings.md`](../modules/m15_settings.md) §3.1 / §3.2 · [`../modules/m01_identity.md`](../modules/m01_identity.md)
- Kardeş ekran: [`settings_notifications.md`](settings_notifications.md) · Giriş noktası: [`more.md`](more.md)

---

*Gizlilik ve Güvenlik Ayarları Ekranı | Güncelleme: 2026-11-17*

## 16 Kasım 2026 — Ekran onarımı

SettingsPanel seçim kontrollerine Material atası sağlar. Gizlilik ve oturum seçimi satırları 320 dp / 1,5× yazıda çizim hatası olmadan doğrulandı.


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

İki bağımsız çalışma paylaşımı anahtarı etkin sunucu değerini gösterir; kapatmak rızayı geri alır. Metin/sürüm bağlantıları okunabilir taslakları açar. Yazım sırasında kontroller kilitlenir; hata sonrası sunucudan etkin değer okunur, bilinmeyen durumda paylaşım açıkmış gibi gösterilmez. PrivacyLevel ve oturum politikası mevcut kontrolleri yerelleştirilmiştir.

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

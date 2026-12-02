---
title: "Gizlilik ve Güvenlik Ayarları Ekranı"
summary: "Dört anahtarlı çalışma paylaşımı (veli/öğretmen × çalışma/deneme) ve oturum sonlandırma politikası (M15-3) ayar ekranı"
tags: [sayfa, settings, gizlilik, guvenlik, ayarlar]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/settings/presentation/pages/privacy_settings_page.dart
  - mobile/lib/features/settings/presentation/cubit/settings_cubit.dart
  - mobile/lib/features/settings/presentation/sharing/study_sharing_card.dart
updated: 2026-11-28
---

# Gizlilik ve Güvenlik (`/settings/privacy`)

> **Feature:** `settings` · **Dosya:** `mobile/lib/features/settings/presentation/pages/privacy_settings_page.dart`
> **State:** `SettingsCubit` · **Veri:** 🟢 `GET`/`PUT /api/settings/users/{userId}` · **Güncelleme:** 2026-11-28

## Amaç
Öğrencinin çalışma süresi ve deneme sonuçlarını velisi ve öğretmenleriyle paylaşıp paylaşmayacağını ve girişte diğer oturumlara ne olacağını seçmesi.

## İçerik

**Kimler görebilir?** — ortak `StudySharingCard` (Hedefler sayfasındakiyle aynı bileşen): Velin ve Öğretmenlerin için ikişer anahtar — "Çalışma süren" (haftalık süre, seri, ders dağılımı) ve "Deneme sonuçların" (deneme ve test netleri). Kişi satırı "{ad} · {durum}" gösterir (durum: ikisini de görür / yalnız çalışma süreni görür / yalnız deneme sonuçlarını görür / hiçbir şey görmez); bağlı kişi yoksa "Henüz bağlı velin yok" / "Henüz öğretmenin yok", anahtarlar yine çalışır. Adlar `loadSharingPeople` ile (onaylı veli bağlantıları + öğrencinin öğretmenleri) yüklenir; bu uçlar öğrenci **profil** kimliği istediğinden oturum kullanıcısının profili önce `StudentScope.existing` ile bulunur (profil oluşturmaz). Öğrenci profili olmayan roller (öğretmen/veli) ya da sorgu hatası → kart boş kişilerle çalışır.

- Kişinin iki anahtarı da kapalıyken biri açılırsa alttan **açık rıza onayı** çıkar ("Açılacak" özeti, "Açık rıza metnini oku", Vazgeç / Onaylıyorum); yalnız Onaylıyorum açar. Açık kişide ikinci anahtar ve her kapatma onaysız, anında kaydedilir.
- Bildirimler: "Paylaşım güncellendi", "Paylaşım açıldı", kişinin son anahtarı kapanınca "Velinle paylaşım kapandı" / "Öğretmenlerinle paylaşım kapandı".
- Kayıt: `PUT /api/settings/users/{id}/study-sharing` dört bayrak + `consentVersion`. Gizlilik düzeyi (Standart/Sınırlı/Gizli) kaldırıldı.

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

*Gizlilik ve Güvenlik Ayarları Ekranı | Güncelleme: 2026-11-28*

## 16 Kasım 2026 — Ekran onarımı

SettingsPanel seçim kontrollerine Material atası sağlar. Gizlilik ve oturum seçimi satırları 320 dp / 1,5× yazıda çizim hatası olmadan doğrulandı.


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Dört paylaşım anahtarı (kişi başına çalışma/deneme) etkin sunucu değerini gösterir; kapatmak rızayı geri alır. Metin/sürüm bağlantıları okunabilir taslakları açar. Yazım sırasında kontroller kilitlenir; hata sonrası sunucudan etkin değer okunur, bilinmeyen durumda paylaşım açıkmış gibi gösterilmez. Oturum politikası kontrolleri yerelleştirilmiştir.

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

Güncelleme: 2026-11-28

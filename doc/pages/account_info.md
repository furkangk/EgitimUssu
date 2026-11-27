---
title: "Hesap Bilgileri Ekranı"
summary: "Gerçek hesap bilgisi, silme talebi/iptali, parola sıfırlama ve cihaz oturumları"
tags: [sayfa, more, account]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/more/presentation/pages/account_info_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-17
---

# Hesap bilgileri

`/account-info` üretimde öğretmen, öğrenci ve veliye açıktır. Menü girişleri Daha Fazla/Profil’dedir. `AccountCubit` ve `AccountRepository` gerçek `/api/identity/me` verisini gösterir: ad, e-posta, rol, doğrulama ve oluşturulma tarihi. Sahte son parola değişimi, üyelik tarihi ve 2FA satırları kaldırıldı.

Parola sıfırlama `/password-reset?email=...`, cihaz oturumları `/account/sessions`, gizlilik `/settings/privacy` yollarına bağlıdır. Silme GET/POST/DELETE `/api/identity/account/deletion-request` üzerinden çalışır. Açık teyit sonrası 30 günlük talep açılır; sunucu tarihleri yerel saatte gösterilir, tekrar aynı tarihi döner. Bekleyen talep iptal edilebilir. Ağ hatası başarı sayılmaz; tek uçuş ve dispose koruması vardır.

`/account-info-preview` yalnız debug preview tercihiyle kayıtlıdır; üretim rotası bundan bağımsızdır.

İlgili: [Identity](../modules/m01_identity.md), [Gizlilik](settings_privacy.md).

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

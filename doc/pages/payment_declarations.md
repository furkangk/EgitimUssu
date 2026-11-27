---
title: "Ödeme Beyanları"
summary: "Velinin kalıcı ödeme beyanı ve öğretmenin onay/ret akışı"
tags: [sayfa, payments, ogretmen, veli]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/payments/presentation/pages/payment_declarations_page.dart
  - mobile/lib/features/payments/presentation/widgets/declare_paid_sheet.dart
updated: 2026-11-17
---

# Ödeme beyanları

`/payment-declarations` yalnız öğretmen/Admin rotasıdır; Ödemeler başlığından açılır. Bekleyen beyanlar gerçek kayıt açıklaması, para birimi, tutar ve veli notuyla listelenir. Kaydı okunamayan beyanın onayı kapanır; para birimi uydurulmaz. Onay teyidi tahsilat oluşturacağını açıklar. Ret tahsilat üretmez. Başarı/409 sonrası kaynak yeniden okunur; finans ekranına dönünce bakiye yenilenir.

Veli panelindeki `DeclarePaidSheet` seçilen kaydın kalan tutarını önerir; para birimi sabittir. GET `my-declaration` açılışta kalıcı durumu döndürür. Okuma hatasında beyan gönderilmez; Yenile ile tekrar okunur. Declared/Confirmed yazmayı kapatır, Rejected yeniden beyana izin verir. Tüm tutarlar int kuruş; yalnız JSON sınırında ana birime çevrilir. İşlemler idempotent ve tek uçuşludur, 409 görünür kalır. Uygulama para transferi yapmaz.

İlgili: [Ödemeler](payments_list.md), [Veli paneli](parent.md), [M07](../modules/m07_payments.md).

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

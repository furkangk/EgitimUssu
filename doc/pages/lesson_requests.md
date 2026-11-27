---
title: "Öğretmen Ders Talepleri"
summary: "Bekleyen ders erteleme taleplerini kabul veya ret"
tags: [sayfa, scheduling, ogretmen]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/scheduling/presentation/pages/lesson_requests_page.dart
  - mobile/lib/features/scheduling/presentation/cubit/lesson_requests_cubit.dart
updated: 2026-11-17
---

# Ders talepleri

`/lesson-requests` yalnız öğretmen/Admin içindir; Program üstünden açılır. Mevcut öğretmen talepleri GET’i yalnız bekleyen kayıtları okur. Neden, orijinal oluşum ve önerilen zaman görünür. Kabul teyit ister, ret talebi kapatır. Kabul önerilen zaman varsa yalnız ilgili oluşumu taşır; tarihsiz eski talepler backend’in mevcut davranışıyla çözülür.

İşlemler tek uçuşlu/idempotenttir. Başarı ve 409 sonrasında liste sunucudan okunur; hata başarıya çevrilmez. Sayfadan Program’a dönüşte ders/tatil penceresi yenilenir. İptal türü ve ücret teyidi P21 T6 ile uygulanmıştır.

İlgili: [Program](scheduling.md), [M04](../modules/m04_scheduling.md).

Güncelleme: 2026-11-17


## P21 T6 — Oluşum talebi ve kaynak erişimi

Gelen kutusunda Erteleme talebi / İptal talebi ayrımı gösterilir. İptal kabulü ücret tercihi kapalı başlayan bir teyit açar; mevcut iptal politikası yalnız öğretmen seçerse uygulanır. Ret dersi değiştirmez. Kabul/ret sonrası kaynak yeniden okunur; eşzamanlı karar 409 olarak görünür.

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

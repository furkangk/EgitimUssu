---
title: "Ders Notu Görüntüleme Ekranı"
summary: "Taşınan ders notunu gösterir; eksik payload boş durum, yerel kaynak varsa dosya kaydetme"
tags: [sayfa, lesson-sessions, note]
status: "🟡"
authority: code
code_refs:
  - mobile/lib/features/lesson_sessions/presentation/pages/lesson_note_view_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-16
---

# Ders Notu Görüntüleme (`/lesson-sessions/detail/note`)

> **Feature:** `lesson_sessions` · **Dosya:** `mobile/lib/features/lesson_sessions/presentation/pages/lesson_note_view_page.dart`
> **State:** Yok (Stateless) · **Veri:** Route payload · **Güncelleme:** 2026-11-16

## Amaç
Bir ders notunu görüntüleme: başlık, meta (boyut/tarih), tam not metni ve varsa yerel dosyayı kaydetme.

## Notlar
- Veri `route.extra` ile `LessonNoteViewPayload`: `title`, `meta`, `noteText`, `accent`, `sourceFilePath`.
- Ayrı backend okuması yok; yalnız verilen payload görüntülenir. Eksik payload örnek not üretmez.

## İlgili
- Modül: [`../modules/m06_assignments.md`](../modules/m06_assignments.md) (M06)

## 16 Kasım 2026 — Ekran onarımı

Kaynak dosya yolu yoksa indirme kapalıdır. Android/iOS kaydetme çağrısına dosya baytları verilir; masaüstünde seçilen yola kopyalanır. Dosya yokluğu/hatası bildirilir. Kapat, geri yığın yoksa Dersler sayfasına döner. Metinler tr/en ARB’dedir; yerel dosya kaydetme gerçek cihazda doğrulanmadı.

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

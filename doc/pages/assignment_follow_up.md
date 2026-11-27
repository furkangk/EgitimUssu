---
title: "Ödev / Ders Sonrası Takip Ekranı"
summary: "Ödev oluşturma/takip formu; tamamlanmış ders seçimi + son tarih, gerçek /api/assignments backend'ine bağlı"
tags: [sayfa, assignments, form, ogretmen]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/assignments/presentation/pages/assignment_follow_up_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-16
---

# Ödev / Ders Sonrası Takip (`/assignments/new`, `/assignments/:lessonSessionId`)

> **Feature:** `assignments` · **Dosya:** `mobile/lib/features/assignments/presentation/pages/assignment_follow_up_page.dart`
> **State:** `AssignmentFollowUpCubit` / `AssignmentFollowUpState` · **Veri:** Gerçek API · **Güncelleme:** 2026-11-16

## Amaç
Ödev oluşturma/takip: tamamlanmış ders seçimi, başlık, açıklama ve son tarih. Dashboard'dan veya ders detayından açılır.

## Route
- `/assignments/new` (lessonSessionId boş) veya `/assignments/:lessonSessionId`.
- `AssignmentFormContext` (studentName, lessonName, lockSelection) ile ön-doldurma.

## State / API
- Öğretmenin tamamlanmış, kendisine ait oturumları ve öğrenci adları yüklenir. Serbest giriş ilk uygun oturumu seçer; kimlikli bağlantı yalnız aynı oturumu seçer. Geçersiz kimlik veya yükleme hatasında kayıt kapalıdır.
- `GET /api/assignments/lesson-sessions/{lessonSessionId}/follow-up` ile mevcut özet, konular, öneriler ve görünürlük alınır; POST sırasında korunur.
- Mevcut takipte ödev varsa backend tekrar oluşturmayı reddettiği için mevcut ödevler gösterilir ve kayıt kapatılır.
- `AssignmentFollowUpCubit.create()` → `POST /api/assignments/lesson-sessions/{lessonSessionId}/follow-up`.

## İlgili
- Tasarım: [`../architecture/mobile_flutter.md`](../architecture/mobile_flutter.md) §13.9 · Modül: M06

## 16 Kasım 2026 — Ekran onarımı

Yerel dosya yolunu URL gibi gönderen ek alanı kaldırıldı. Dosya paylaşımı ders detayındaki mevcut **Kaynaklar** akışındadır; ödev formu yüklenmemiş dosyayı paylaşılmış göstermez. Seçenekler dar ekranda sarılır; yeni metinler tr/en ARB’den gelir.

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

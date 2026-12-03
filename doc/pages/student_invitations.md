---
title: "Davetler"
summary: "Öğretmenin gerçek öğrenci/veli kodlarını oluşturduğu, paylaştığı ve yönettiği ekran"
tags: [sayfa, students, davet]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/students/presentation/pages/student_invitations_page.dart
updated: 2026-11-16
---

# Davetler (`/student-invitations`)

Yalnız Teacher rolü. Öğrenciler sayfasından açılır. Öğrenci seçimi öğretmenin yaşayan bağlarından gelir; boş seçimde Kod oluştur pasiftir. Öğrenci/veli ayrımı vardır. `StudentInvitationRepository` gerçek create/list/cancel uçlarını kullanır; mutasyonlar idempotent ve tek uçuşludur. Başarı sonrası liste yeniden okunur; hata görünür kalır.

Kartta öğrenci, davet türü, durum, kullanılabilir kod ve yerel süre bulunur. Kod kopyalanabilir veya sistem paylaşımı açılır. Yenileme eski kodu geçersiz kılar; iptal teyitlidir. Kullanılmış kod tekrar gösterilmez. Öğrenci kabulü, öğrenci Profil'indeki "+ Ekle" → "Öğretmen ekle" ile açılan tam sayfa `/student/teacher/join` formudur (2026-11-28; eski `/student/teacher` listesi 2026-12-03'te silindi).

[M03 sözleşmeleri](../modules/m03_students.md) · [Öğrenci listesi](students_list.md)

Güncelleme: 2026-11-16

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

*Güncelleme: 2026-11-28 — Öğrenci kabulü artık `/student/teacher` → "Öğretmen ekle" → tam sayfa `/student/teacher/join` formunda (Ö1).*

*Güncelleme: 2026-12-03 — Öğrenci kabulü Profil'den açılır; eski `/student/teacher` listesi silindi.*

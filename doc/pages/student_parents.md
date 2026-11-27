---
title: "Velim"
summary: "Öğrencinin veli taleplerini, erişimini ve davet kodunu yönetmesi"
tags: [sayfa, parents, students]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/parent/presentation/pages/student_parents_page.dart
  - mobile/lib/features/parent/presentation/cubit/student_parents_cubit.dart
updated: 2026-11-26
---

# Velim (`/student/parents`)

Yalnız Student rolü. Profil → Velim girişi gerçek öğrenci kimliğini çözer. Pending/Approved ve geçmiş bağlar sunucudan, veli adı Parents profilinden gelir; ad yoksa nötr metin gösterilir.

Bekleyen bağ onay/ret, onaylı bağ erişim kaldırma için teyit ister. Başarıdan sonra liste yenilenir. 409'da yalnız sunucuda onaylandığı görülen bağ bilgi mesajıyla gösterilir; aksi hata kalır. Çift dokunma tek uçuşlu; kapanmış Cubit'e geç yanıt yazılmaz. Yükleme/boş/hata/yenileme durumları vardır.

Öğretmen bağı olmadan veli kodu üretilebilir. Sekiz karakterli kod, süre, kopyala ve sistem paylaşımı T1 ortak widget'ını kullanır. Yenileme eski bekleyen kodu geçersiz kılar. Kodla claim doğrudan Approved bağ kurduğu için yalnız amaçlanan veliye paylaşılması açıklanır. Ayrı link talebi Pending kalır.

Uçlar: `GET /api/parents/students/{studentId}/links`, mevcut `children/{linkId}/approve|reject|revoke`, `POST /api/students/profiles/{studentId}/self-parent-invite`.

Güncelleme: 2026-11-26 — AppBar yerine `RoleScaffold` (geri düğmesi yok, sistem geri).

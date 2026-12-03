// PRD §9 (Free vs. Plus) farklarının mobil karşılığı — "Plus'a geç" vitrini (PL1).
//
// ⚠️ **Kod gerçeği esastır** (kök `CLAUDE.md`). Bu liste PRD §9'un tamamını değil, sunucunun
// **bugün gerçekten uyguladığı** farkları taşır. Gerekçe: uygulanmayan bir kısıtlamayı vitrinde
// "Plus'a özel" diye satmak, kullanıcıya zaten bedava kullandığı şeyi satmaktır.
//
// Bugün uygulanan kapılar ve yerleri:
// - `Entitlement.MaxStudents`  → `Students/Application/StudentProfileFeatures.cs` (409)
// - `Entitlement.PdfReports`   → `Reporting/Application/StudentReportFeatures.cs` (402; rol
//   bakmaksızın kullanıcı başına — öğretmenin öğrenci raporu ve öğrencinin kendi raporu)
// - `PremiumFeature.TargetTracking` → `Study/Application/StudyProgressFeatures.cs` (402)
// - `MembershipGate.HistoryWindowDays` → Study geçmiş/test/net sorguları (Free = son 30 gün)
// - Veli bildirimleri → `Notifications/Infrastructure` (haftalık özet, ödev, ders/ödeme
//   işleyicileri yalnız Premium veliye yazar)
//
// Ürün adı kullanıcıya "Plus"tur; sunucudaki seviye değeri (`Premium`) değişmez.

/// Vitrinde listelenen, bugün sunucuda kapılı tek bir Plus hakkı.
enum PremiumBenefit {
  /// Öğretmen: bağlanabilecek öğrenci sınırı kalkar.
  unlimitedStudents,

  /// Öğretmen: öğrencinin PDF gelişim raporu.
  pdfStudentReport,

  /// Öğrenci: 30 günden eski çalışma ve deneme kayıtları.
  fullHistory,

  /// Öğrenci: hedef net takibi.
  targetTracking,

  /// Öğrenci: kendi PDF gelişim raporu.
  pdfProgressReport,

  /// Veli: haftalık gelişim özeti bildirimi.
  weeklySummary,

  /// Veli: yeni ödev ve teslim edilmeyen ödev uyarıları.
  assignmentAlerts,

  /// Veli: biten ders, ödeme ve geciken ödeme bildirimleri.
  lessonPaymentAlerts,
}

/// Rolün bugün gerçekten farklılaşan hakları, vitrindeki sırasıyla.
List<PremiumBenefit> premiumBenefitsFor(String role) => switch (role) {
  'Student' => const <PremiumBenefit>[
    PremiumBenefit.fullHistory,
    PremiumBenefit.targetTracking,
    PremiumBenefit.pdfProgressReport,
  ],
  'Parent' => const <PremiumBenefit>[
    PremiumBenefit.weeklySummary,
    PremiumBenefit.assignmentAlerts,
    PremiumBenefit.lessonPaymentAlerts,
  ],
  _ => const <PremiumBenefit>[
    PremiumBenefit.unlimitedStudents,
    PremiumBenefit.pdfStudentReport,
  ],
};

# Veli Ana sayfa VA2 + S1 — Plan

Spec: [`../specs/2026-12-02-veli-ana-sayfa-va2-design.md`](../specs/2026-12-02-veli-ana-sayfa-va2-design.md) · Dal: `main` (commit yok, kullanıcı karar verir)

Ortak çalışma: aynı ağaçta paralel oturumlar var.
- egitimussu-a7: Veli Dersler VD1 + ortak `ChildAvatarSelector` + `ChildDashboard.upcomingLessons/lastLesson/teacherNotes`.
- egitimussu-f2: Veli Ödemeler + `ParentPaymentLine.dueDate/declarationStatus`.
- ÇK1: Çocuklarım + `ParentFeatures.cs`.

Bu plan yalnız ana sayfanın overview gövdesine ve `StudySummary.subjectBreakdown`'a dokunur. Paylaşılan dosyalarda (`parent_contracts.dart`, `parent_models.dart`, ARB, `parent_home_page.dart`) yalnız hedefli Edit yapılır.

- [x] **T1 — Ders dağılımı alanı:**
  - Önce test: `parent_money_mapping_test` yanına mapper testi yazılır. `study.subjectBreakdown` → `StudySummary.subjectBreakdown` (`SubjectMinutes`); JSON'da alan yoksa boş liste.
  - Sonra kod: `parent_contracts.dart` + `parent_models.dart`.
- [x] **T2 — Saf görünüm mantığı:** `parent_home_overview_logic.dart`, önce birim testleri yazılır.
  - Ödeme özeti: açık / geciken / bildirilen sayıları, en acil satır, gecikme günü (yerel tarih).
  - Ders dağılımı: ilk 3 + "Diğer".
  - Son deneme farkı: yalnız aynı başlıklı önceki deneme varsa.
- [x] **T3 — ARB:** tr/en `parentHome_*` anahtarları + `flutter gen-l10n`.
- [x] **T4 — Görünüm:** `parent_home_overview.dart` (`ParentHomeOverview`).
  - Kartlar: çocuk kartı, yaklaşan dersler, ödeme kartı, öğretmen notu.
  - `parent_home_page.dart`'ta yalnız `_DashboardBody` çağrısı bu widget ile değişir; eski `_DashboardBody` silinir.
  - Şerit: `ChildAvatarSelector` (a7), 2+ çocukta.
- [x] **T5 — Testler:**
  - Widget testleri:
    - 1 çocukta şerit yok, 2 ve 6 çocukta var; seçim dashboard'u yeniden ister.
    - Gecikmiş satır ve Ödedim; ödeme yokken metin.
    - Paylaşım kapalı; ders yok.
  - `parent_home_routes_test`'teki 'Haftalık çalışma' işaretleri yeni başlıkla değişir.
- [x] **T6 — Mock:** `_mockDashboard`'a ders dağılımı, yaklaşan ders, not ve ödeme satırları eklenir.
- [x] **T7 — Doğrulama:**
  - `flutter analyze`.
  - `flutter test test/features/parent test/shared/all_pages_layout_test.dart`, ardından tam paket. Başka oturumların kırdığı testler ayrıca bildirilir.
- [x] **T8 — Doküman:**
  - `doc/pages/` veli ana sayfa md'si.
  - `doc/roles/veli.md`.
  - `doc/modules/m09_*.md` mobil eşleme notu.
  - Ana tuvalde "Bu hafta" → "Son 7 gün" ve ders yokken metin düzeltmesi.
  - Hafıza.

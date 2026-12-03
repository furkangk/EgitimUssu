# Veli Ödemeler ÖM1+ÖM2+ÖM5 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** `/parent/payments` bölümünü ÖM1 kartı + ÖM2 ay ay döküm + alttan detay olarak yeniden yazmak; listede öğretmen onayı durumunu göstermek.

**Spec:** `docs/superpowers/specs/2026-12-02-veli-odemeler-om5-design.md`

## Global Constraints
- `main` üzerinde, **commit yok**. Paralel oturumlar (a7 Dersler + ortak seçici, e3 Ana sayfa, 82 Ödevler) aynı dosyalara dokunuyor: her yazmadan önce yeniden oku, yalnız nokta düzenleme.
- `parent_home_page.dart`'ta yalnız `_SectionSummary` ödeme dalı ve `ParentHomePage` kurucusu.
- ARB: yalnız `p22pay_*` ekle (tr + en), sonra `flutter gen-l10n`.
- Renkler `AppColors`; dokunma hedefi ≥ 48 px; 320 px + 1.5 yazı ölçeğinde taşma yok.

## Tasks
- [x] **Task 0:** `ParentPaymentLine.dueDate/declarationStatus` + eşleme; `ParentCubit.load(preferredStudentId)` + `ParentHomePage(initialChildId)` + `/parent/payments?child=` (test `parent_cubit_preferred_child_test.dart`).
- [x] **Task 1 (backend):** `ParentPaymentLine` sona `DeclarationStatus`, `DeclaredOnUtc` (varsayılan null); digest alt sorgusu; panel testi beyan alanını taşır.
- [x] **Task 2 (mobil mantık):** `declaredOn` eşleme; `parent_payment_logic.dart` — durum türü, gün farkı, ay gruplama, özet (paymentSummaries'ten), adım durumları, tutar biçimi. Birim testleri önce.
- [x] **Task 3 (mobil görünüm):** `ParentPaymentsView`, `ParentPaymentDetailSheet` + `showParentPaymentDetail`; `_SectionSummary` ödeme dalı; `p22pay_*` metinleri. Widget testleri: kart/haplar/aylar, detay açılır, bildirim kalan tutarı gönderir ve paneli yeniler, çakışmada yeniler, boş durum, 320 px taşma yok.
- [x] **Task 4:** `parent_home_routes_test.dart` ödeme beklentileri; hedefli test paketleri + `flutter analyze` (yalnız değişen dosyalar).
- [x] **Task 5 (doküman):** `doc/pages/parent.md`, `doc/modules/m09_parents.md`, `doc/modules/m07_payments.md` (digest alanı), `doc/roles/veli.md`; tarih bump.

## Sonuç (2026-12-03)
- Backend: `RealMobilePaymentReconciliationTests` 4/4 (gerçek Postgres), `tests/Unit` 1368/1368.
- Mobil: `test/features/parent` 127/127, `test/features/payments` + `test/l10n` + `test/core/routing` 130/130; `flutter analyze` (parent + routing) temiz.
- Ek: `ParentCubit.reloadDashboard()` (sessiz tazeleme) — bildirimden sonra panel yükleme göstermeden yenilenir.

## Review Focus
1. Bugün son günü olan kayıt "Yaklaştı / son gün bugün"; dün olan "Gecikti / 1 gün geçti" (saat dilimi: takvim günü).
2. Beyan bekleyen kayıtta "Ödedim" yok, gecikmiş sayılmaz.
3. Toplam 20+ kayıtta kart tutarı satır toplamı değil, sunucu özeti.
4. Çakışmada sayfa kapanmaz, hata görünür, panel yenilenir.

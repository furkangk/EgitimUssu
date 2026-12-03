# Plan — Veli Dersler VD1 + ortak çocuk seçici S2

Spec: [`../specs/2026-12-02-veli-dersler-vd1-design.md`](../specs/2026-12-02-veli-dersler-vd1-design.md)

## Görevler

- [x] **1. Avatar** (TDD)
  - `child_avatar.dart`: `ChildAvatar`, `childAvatarColors`, `childInitial`.
  - Test: `test/features/parent/child_avatar_test.dart`.
- [x] **2. Seçici** (TDD)
  - `child_avatar_selector.dart`.
  - Test: `child_avatar_selector_test.dart` (tek çocuk, sıra/renk, dokunma, semantik, 6 çocukta kaydırma).
- [x] **3. Model** (TDD)
  - `ChildUpcomingLesson`, `ChildLastLesson`, `ChildTeacherNote` ve ChildDashboard alanları; `ParentMappers` eşlemesi.
  - Test: `parent_lessons_mapping_test.dart`.
- [x] **4. Saf mantık** (TDD)
  - `lessons/parent_lessons_logic.dart`: geri sayım, süre, gün ilişkisi, ders rengi.
  - Test: `parent_lessons_logic_test.dart`.
- [x] **5. Gövde ve sayfa**
  - `lessons/parent_lessons_view.dart`, `pages/parent_lessons_page.dart`, ARB `parentLessons_*` (tr/en) + `flutter gen-l10n`.
  - Test: `parent_lessons_view_test.dart`.
- [x] **6. Bağlama**
  - `app_router` `/parent/lessons` → `ParentLessonsPage(initialChildId: ?child)`.
  - `ParentHomeSection.lessons` silindi; `_ChildSelector` → `ChildAvatarSelector`.
  - `parent_home_routes_test` güncellendi.
- [x] **7. Tuval**
  - Ana tuval: `VeliCocukSecici.dc.html` ("Ortak bileşenler") + `ParentLessons.dc.html` (VD1) + notlar `n_velisecici`, `n_veli_dersler`.
  - Öneri tuvali: VD1/S2 "(SEÇİLDİ)".
- [x] **8. Doküman**
  - `doc/pages/parent.md`, `00_pages_index.md`, `roles/veli.md`, `modules/m09_parents.md`, `architecture/widgets.md`.

## Doğrulama
- Yeni ve değişen veli testleri yeşil.
- `dart analyze lib` temiz.
- Tam paket sonucu oturum sonunda raporlanır.

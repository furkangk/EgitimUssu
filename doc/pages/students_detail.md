---
title: "Öğrenci Detayı Ekranı"
summary: "Öğrenci profili + sekmeli görünüm (Genel/Dersler/Performans/Ödemeler); demo veriye düşebilen kısmi gerçek bağlantı"
tags: [sayfa, students, ogretmen]
status: "🔴"
authority: code
code_refs:
  - mobile/lib/features/students/presentation/pages/student_detail_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-17
---

# Öğrenci Detayı (`/students/:studentId`)

> **Feature:** `students` · **Dosya:** `mobile/lib/features/students/presentation/pages/student_detail_page.dart`
> **State:** Stateful (tab seçimi) + `StudentDetailCubit`/`StudentDetailState` · **Veri:** ⚠️ Demo'ya düşebilen gerçek bağlantı · **Güncelleme:** 2026-11-17

## Amaç
Bir öğrencinin profili + sekmeli görünüm: Genel / Dersler / Performans / Ödemeler.

## Veri / API
- ⚠️ Demo veri. Gerçek bağlantı: `GET /api/students/profiles/{studentId}` + ders/ödeme endpoint'leri.

## Ana bileşenler
- Avatarlı profil başlığı, tab switcher, sekme içerikleri (ders listesi, performans metrikleri, ödeme listesi).
- **Genel sekmesi (2026-09-04, P06/M03-1/M03-2):** `_SubjectTargetsCard` artık düzenlenebilir (branş ekle/sil) ve altına `_ParentLinkCard` (veli bağla) geldi.

## Branş ekle/sil (M03-2)
1. "Branş ekle" → alt sayfa (ders + hedef seviye) → `StudentDetailCubit.addSubject` → `POST /api/students/profiles/{id}/subjects`.
2. Satırdaki **×** → `removeSubject` → `DELETE .../subjects/{subjectId}`. Silme **sunucudaki branş kimliğiyle** çalışır; kimliği olmayan (eski gövdeden gelen) satırda silme düğmesi görünmez.
3. Aynı branş ikinci kez eklenirse sunucu `students.duplicate_subject` (409) döner; hata SnackBar ile gösterilir (sessiz yutma yok).

## Veli bağlama (M03-1)
1. "Veli bağla" → alt sayfa → `StudentDetailCubit.linkParent` → `POST /api/students/profiles/{id}/link-parent`.
2. Bağ **onay bekler** (`Pending`); ekran "Veli bağlama talebi oluşturuldu; onay bekliyor." mesajı verir ve profil hemen değişmez.
3. ⚠️ **Bilinen sınır:** Identity'de e-postayla kullanıcı arama ucu olmadığı için veli **kullanıcı kimliğiyle** giriliyor. Arama ucu gelince alan e-posta aramasına dönmeli.

## Aksiyonlar
- **Yeni Ders** (Genel sekmesi) ve **Yeni ders** (Dersler sekmesi başlığı): ortak `LessonFormSheet`'i **modal** açar — bu öğrenci tek elemanlı `students` listesi olarak verildiği için form öğrenciyi otomatik seçer (`_openLessonForm`). Sheet kendi `SchedulingCubit`'ini sağlar; başarılı kayıtta kapanır ve öğrenci detayı (`StudentDetailCubit.load`) tazelenir. (Önceden bu butonlar yalnızca `/scheduling`'e gidiyordu.)
- **Ödeme Ekle:** `/payments` ekranına gider.

## İlgili
- Tasarım: [`../architecture/mobile_flutter.md`](../architecture/mobile_flutter.md) §13.5 · Modül: [`../modules/m03_students.md`](../modules/m03_students.md) (M03)

## Para gösterimi ve yerelleştirme (P18 T4)

Genel ve Ödemeler sekmesindeki metrikler PaymentRecord int kuruşlarını para birimine göre ayrı toplar; örneğin TRY ve USD iki ayrı etiketle gösterilir. Ödeme kartı kendi ISO para birimi ve iki ondalıkla biçimlenir. Önceki tümünü TRY diye gösteren toplam kaldırıldı. Bu sayfanın bütün kullanıcı metinleri tr/en `finance_*` ARB anahtarlarından gelir; branş/veli formundaki eski ASCII yazımlar da aynı geçişte düzeltildi. Diğer öğrenci sayfaları bu kapsamda taşınmadı. P20 T1 ile `StudentDetailCubit` başarı mesajları `studentDetail_*` anlam anahtarları taşır; sayfa güncelleme, branş ekleme/silme ve bekleyen veli talebini aktif tr/en ARB’den gösterir. Sunucudan gelen API hata metni korunur.

*Güncelleme: 2026-11-17 — P18 T4 mobil para ve idempotency.*

## 16 Kasım 2026 — Hızlı işlemler

Yeni Ders / Ödeme Ekle / Mesaj Gönder profil kartının hemen altına, sekmelerin üstüne taşındı; her sekmede erişilebilir. Yeni Ders mevcut öğrenci seçili formu, Ödeme Ekle mevcut finans ekranını, Mesaj Gönder gerçek sohbet açma işlemini kullanır. Normal ekranda ikon üstte/metin altta üç sütun; dar ekranda veya büyük yazıda alt alta. Ödeme kaydı yoksa tutar alanı boş bırakılmak yerine `—` gösterir; varsayılan para birimi uydurulmaz.

Güncelleme: 2026-11-16

## 16 Kasım 2026 — Ekran onarımı

Özet metrikleri `AdaptiveCardGrid` ile doğal yükseklikte dizilir. Para tutarı ve para birimi üç noktayla kesilmez; dar ekran/büyük yazıda sütun sayısı azalır.

Detay sekmeleri büyük yazıda yatay kayar; etiketler kesilmez.

## P21 T1 — Yaşayan bağ

Detay cubit'i öğretmenin arşivliler dahil bağ listesindeki özeti de okur. Öğrenci bu listede yoksa veya bağ arşivliyse Veli bağla girişi gösterilmez. Profilin `isActive` durumu ile öğretmen bağının `isArchived` durumu birbirinin yerine kullanılmaz.

Güncelleme: 2026-11-16

### P21 T5 — Ücret ve öğretmen bağı

Ders ücreti kartı anlaşılmış tutar/para birimini gösterir; form `1.500,25` gibi Türkçe sayı girişini kuruşa çevirip idempotent PUT gönderir. Başarıdan sonra bağ özeti yeniden okunur. Menüde Bağı arşivle/Arşivden çıkar teyitlidir ve profilin aktif/pasif seçeneğinden ayrıdır. Arşivli bağ etiketi görünür; yeni ders, ödeme ve veli daveti kapalı, geçmiş kayıtlar erişilebilirdir. İşlemler tek uçuşlu; hata durumunda form kapanmaz.

*Güncelleme: 2026-11-26 — Özel `_TopBar` ve geri düğmesi kalktı; "⋯" menüsü başlıktaki `RoleHeaderAction` oldu (`rolehdr_more`).*

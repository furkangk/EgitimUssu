---
title: "Ödev Listeleri — Öğretmen ve Öğrenci"
summary: "Öğretmen ödev listesi (cursor ile sonsuz kaydırma, durum filtresi, puanlama) ve öğrenci ÖD2 listesi (son güne göre gruplar) + ÖDD1 tam sayfa ödev (ödev kartı, 3 adımlı durum kartı ve içinde işlemler, katlı Teslimlerin)"
tags: [sayfa, assignments, odev, ogretmen, ogrenci]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/assignments/presentation/pages/assignments_page.dart
  - mobile/lib/features/assignments/presentation/pages/student_assignments_page.dart
  - mobile/lib/features/assignments/presentation/pages/student_assignment_detail_page.dart
  - mobile/lib/features/assignments/presentation/student/assignment_logic.dart
  - mobile/lib/features/assignments/presentation/student/assignment_detail_widgets.dart
  - mobile/lib/features/assignments/presentation/cubit/assignments_list_cubit.dart
  - mobile/lib/features/assignments/data/repositories/assignment_repository_impl.dart
updated: 2026-12-02
---

# Ödev listeleri (`/assignments`, `/student/assignments`, `/student/assignments/:assignmentId`)

Öğretmen kendi ödevlerini görür, yüklenen kayıtlar arasında Tümü/Bekleyen/Devam/Tamamlanan filtresi uygular ve onaylanmış ödeve0–100puan ile geri bildirim kaydeder. Özet sayıları yüklenen kayıtların durumudur; ekran bu kapsamı belirtir. Öğrenci tarafı **ÖD2 (2026-11-29)** ile yeniden tasarlandı (aşağıdaki bölüm). Backend yetkisi zorunludur; profilId/UserId ayrımı (#267) P21'de çözülmeyi bekler.

## Veri ve devam yükleme (P19 Task 7)

> ÖD2 (2026-11-29) itibarıyla bu bölüm **yalnız öğretmen listesi** içindir; öğrenci listesi tüm sayfaları baştan okur ve sonsuz kaydırma kullanmaz.

`GET /api/assignments?teacherUserId=&studentId=&after=&limit=50` → `items/nextCursor`. Azalan sıra `(CreatedOnUtc,Id)`. Aşağı kaydırma devam sayfasını ekler, kısa ilk sayfa görünümü doldurur, son cursor null ise durur. Devam hatası listeyi/cursor'u korur ve tekrar denenir. İlk yükleme hatası tam hata görünümüdür. Yenileme ve başarılı yazma sonrası yeniden yükleme cursor'u sıfırlar; önceki isteğin gecikmiş yanıtı atılır. Kapanan cubit emit yapmaz. Öğretmen genel paneli tüm sayfaları okuyarak bekleyen toplamını korur.

İki ekranın sabit metinleri tr/en ARB'dedir. Öğretmen son tarihleri locale ile biçimlenir. Öğretmen listesinde ortak [PagedListBoundary](../architecture/widgets.md#cursor-sayfası-sınırı-p19-task-7) istek eşiği/yükleme/tekrar düğmesini birleştirir.

## Öğrenci — ÖD2 (2026-11-29)

**Liste (`/student/assignments`, `StudentAssignmentsPage`):** `RoleScaffold` başlığı; sayfa başlığı satırı ve FAB yok. Tüm ödevler `listByStudent` ile yüklenir (cursor'lar sonuna kadar okunur; gruplar istemcide). Gruplar: **Gecikti** (kırmızı başlık) · **Bu hafta** (bugün … bu Pazar) · **Sonra** · **Tarihsiz** · **Öğretmende** (`InProgress`/`Completed`, son teslime göre); boş grup görünmez; yapılacaklar (`Pending`, `ReturnedForRevision`) son güne göre artan. En altta katlanır **Biten ödevler** (`Approved`, `Cancelled`, sayı hapı). Satır: 44×48 tarih karosu (gecikti dolu kırmızı · bugün/yarın açık kırmızı · diğer yapılacak açık mavi · öğretmende/biten gri · tarihsiz takvim ikonu), başlık, "Öğretmen adı · branş", haplar (Düzeltme istendi · Dosyasız · Onaylandı · N puan · Geç teslim · İptal edildi), sağda göreli metin ("1 gün geçti", Bugün, Yarın, gün adı, "6 gün var"; öğretmende son teslim günü). Satır → tam sayfa detay (`extra` ile ödev taşınır); dönünce liste sessizce yenilenir. Öğretmen adı `GET /api/students/profiles/{id}/teachers`, branş öğretmen profilinin `subject` alanı (ödevde ders alanı yok); hatalar sessiz → "Öğretmenin". Boş: "Henüz ödevin yok" kartı.

**Detay (`/student/assignments/:assignmentId`, `StudentAssignmentDetailPage`) — ÖDD1 "Durum yolu" (2026-12-02):** Tam sayfa push; uygulama içi geri yok (sistem geri); **alt sabit çubuk yok**, tek `ListView`.
1. **Ödev kartı:** ders hapı (öğretmen branşı; yoksa hap yok) · öğretmen adı ("Öğretmenin" yedeği) · sağda 44px mesaj düğmesi (her durumda; `openConversationAndGo`, öğretmen rolü), başlık, açıklama (boşsa "Öğretmenin açıklama yazmadı."), "Verildi: …" (`createdOnUtc`).
2. **Durum kartı:** 3 adımlı yol **Teslim et** (düzeltmede **Düzeltme**) → **Öğretmen bakıyor** → **Onaylandı** (iptalde yol yok). Şimdiki adımın rengi: düzeltme turuncu, son güne ≤1 gün kalan/gecikmiş bekleyen kırmızı, diğer bekleyen lacivert, öğretmende mavi; onaylıda üç adım yeşil tik. Altında durum satırı (Düzeltme istendi / Son tarih yok / N gün gecikti / Bugün · Yarın son gün / Son gün … · N gün var / **Öğretmen bakıyor** + "Teslim: {damga}. {öğretmen} değerlendirince sonucu burada görürsün." ya da "Dosya eklemeden bitirdin: …" / Onaylandı + 60px puan karosu / İptal edildi). Düzeltme ve onayda öğretmen notu (baş harf avatarı + "{öğretmen} düzeltme istedi" / "{öğretmen} onayladı" + alıntı). İşlemler kartın içinde ve backend geçiş tablosuna uyar: Pending = **Çözüm yükle** + **Bitirdim** (alttan onay, geri alınamaz → `POST /{id}/complete`); Returned = Yeni çözüm yükle (dosyasız tamamlama yok); InProgress = Yeni dosya gönder; Completed = **Dosya ekle**; Approved/Cancelled = işlem yok. Yükleme: sistem dosya seçici → işlemlerin yerine dosya paneli (ad, boyut, "en çok 10 MB"; 10 MB üstünde kırmızı uyarı + Teslim et kapalı; son gün geçtiyse geç teslim uyarısı) → Teslim et (`POST /{id}/submission`).
3. **Teslimlerin** (sürüm varsa, `effectiveVersions`): varsayılan katlı başlık + sayı hapı; açılınca en yeni teslim üstte — "N." karosu, dosya adı (+ boyut) ya da "Dosya eklemeden bitirdin", damga + Geç teslim hapı, dosyalıysa aç düğmesi (`GET /{id}/attachment?version=N`). Son olmayan sürümün geri bildirimi satırın altında "Düzeltme istedi: …" (son sürümün notu durum kartında).

Derin bağlantıda (Ç7 zaman çizelgesi, ders detayı Ödevler satırı) ödev listeden kimlikle bulunur; yoksa "Ödev bulunamadı".

**Kaldırılanlar:** (ÖDD1) ÖD2 detayındaki tarih karosu + durum bandı, "Ödev"/"Teslim geçmişi" kart etiketleri, zaman çizelgesi uç olayları (Sıra sende / Öğretmen bakıyor), alt sabit çubuk ve geniş "Öğretmenine yaz"; (ÖD2) her kartta Çözüm yükle + Tamamla çifti, "Devam" etiketi, `attachmentUrl`'den türetilen "Çözüm yüklendi" satırı, sonsuz kaydırma (öğrenci listesi). Öğretmen eki gösterilmez (ödevde ayrı alan yok; teslim aynı alanın üzerine yazar).

Saf mantık `presentation/student/assignment_logic.dart` (birim testli: gruplar, göreli gün, durum, adım yolu `assignmentSteps`, öğretmen notu `teacherNote`, sürüm notu `versionFeedback`, izinli işlemler); liste widget'ları `presentation/student/assignment_widgets.dart`, detay parçaları `presentation/student/assignment_detail_widgets.dart` (adım yolu, durum satırı, öğretmen notu, Teslimlerin, dosya paneli, 52px düğme), öğretmen çözümleyici `assignment_teachers.dart`. Metinler `myAssignments_*` ARB anahtarları.

## İlgili

[Modül sözleşmesi](../modules/m06_assignments.md) · [Ders sonrası takip formu](assignment_follow_up.md) · [UX kuralları](../architecture/ux_rules.md)

*Güncelleme: 2026-11-17 — P19 Task 7.*

## 16 Kasım 2026 — Ekran onarımı

Ödev satırındaki son teslim etiketi mevcut yatay alanı aşmadan sarılır. 320 dp / 1,5× yazı ve uzun başlıkla doğrulandı.


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğrenci ders kaynakları seri kimliğiyle değil gerçek ders oturumu kimliğiyle listelenir. Liste ve dosya indirme aynı profil/öğretmen/oturum yetkisine tabidir; yabancı öğretmenin genel kaynağı görünmez. Kaynak metinleri ve hataları Türkçe/İngilizce yerelleştirilmiştir.

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

*Güncelleme: 2026-11-29 — ÖD2: öğrenci ödev listesi son güne göre gruplu + tam sayfa ödev detayı.*

*Güncelleme: 2026-12-02 — ÖDD1: öğrenci ödev detayı ödev kartı + 3 adımlı durum kartı (işlemler içinde) + katlı Teslimlerin; alt çubuk kalktı.*

---
title: "Veli Ana Sayfası ve Bildirim Özetleri"
summary: "Onaylı çocuk seçicili veli paneli, mesaj/bildirim girişleri ve ödev/ödeme/ders özet rotaları"
tags: [sayfa, veli, parents]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/parent/presentation/pages/parent_home_page.dart
  - mobile/lib/features/parent/presentation/cubit/parent_cubit.dart
  - mobile/lib/core/routing/route_access.dart
  - mobile/lib/core/push/push_route_mapping.dart
updated: 2026-11-26
---

# Veli ana sayfası ve özetleri

`ParentHomePage` mevcut `ParentRepository` ve `ParentCubit` ile veli profilini, çocuk bağlarını ve seçili çocuğun gerçek dashboard'unu yükler. Oturum yoksa giriş gerekliliği; onaylı çocuk yoksa çocuk bağlama girişi gösterilir. Çocuk seçici yalnız onaylı bağları sunar. Yenileme seçili çocuğu korur.

| Rota | Görünüm |
|------|---------|
| `/parent` | Haftalık çalışma, seri, ders/ödev sayıları, ödeme özeti ve gelişim detayına giriş |
| `/parent/assignments` | Seçili çocuğun toplam/tamamlanan/açık ödev sayıları |
| `/parent/payments` | Seçili çocuğun beklenen/tahsil edilen/kalan tutarı ve sunucunun para birimi |
| `/parent/lessons` | Seçili çocuğun tamamlanan/planlanan ders sayıları |

Özet rotaları `ParentHomeSection` ile aynı panelin bölümünü gösterir; ödeme bölümü canlı özet ve son 20 kayıt üzerinden beyan akışını içerir; ödev/ders bölümleri özet düzeyindedir. Mevcut bildirim hedefleri çocuk kimliği taşımadığından ilk onaylı çocuk seçilir; veli seçiciden diğer çocuğa geçebilir. Yeni liste ve işlem akışları P21 kapsamındadır.

Veli ekranları `RoleScaffold` (lacivert rol başlığı) kullanır; eski `ParentHeader` kaldırıldı. Sayfa adı görünür başlık olarak yazılmaz (yalnız ekran okuyucu için `semanticTitle`). Başlıkta ad + “Veli” hapı, sağda “Mesajlar” (`RoleHeader` kendisi ekler) ve zil bulunur; itilen veli sayfalarında AppBar/geri düğmesi yoktur, sistem geri çalışır. Başlıktaki “Mesajlar” `/messages`, zil `/notifications` rotasına gider. Alt menüdeki `/parent/notifications` eski veli bildirim **tercihleri** ekranıdır. Ortak ayarlar/hesap/üyelik rotaları veliye açıktır; profil ekranı mesajlar, gelen kutusu, tercihler, gizlilik, oturumlar ve üyelik girişlerini sunar. Özetlerde Ana Sayfa sekmesi seçili değildir; dokunulduğunda `/parent` açılır. Ana ekranın sabit metinleri tr/en ARB'dedir.

Router rol sınırı sağlar; çocuğun sahipliği, onaylı bağ ve gizlilik sunucu tarafından denetlenir. Ders, ödev veya ödeme yazma yetkisi eklenmez. Gerçek FCM cihaz denemesi Q8/P25'e bağlıdır; burada platform bağımsız bildirim dokunma akışı test edilir.

İlgili: [M09](../modules/m09_parents.md), [veli rolü](../roles/veli.md), [rota matrisi](../architecture/mobile_flutter.md#6-yönlendirme--go_router), [bildirim merkezi](notifications.md).

Güncelleme: 2026-11-26 — RoleScaffold geçişi.
Güncelleme: 2026-11-28 — çocuk detayında Deneme sonuçları kartı ve paylaşılmıyor durumları.

## 16 Kasım 2026 — Ekran onarımı

Ana sayfa metrikleri doğal yükseklik ve uyarlanan sütunlarla çizilir. Profilde değer alanı sarılır. ParentCard içinde Material katmanı sağlanarak seçim kontrollerinin çizim hatası giderilir. Kodla bağlanma kartı çocuk listesinin üstünde yer alır.


## Çocuk detayı: paylaşım durumları ve Deneme sonuçları

`parent_child_detail_page` kartları şu sırayla dizer: Bireysel çalışma, Haftalık çalışma, Ders bazlı net, **Deneme
sonuçları**, ders/ödev/ödeme kartları. Dashboard yanıtı `tests: {isShared, items[]}` taşır (`ChildDashboard.tests`,
`ChildTests` / `ChildTestItem{title, net, takenOnUtc}`; en çok 5, en yeni önce).
- Çalışma paylaşılmıyorsa Bireysel çalışma + Haftalık çalışma yerine tek `NotSharedCard` ("Bireysel çalışma" —
  "{ad} çalışma süresini seninle paylaşmıyor."); "0 dk" gibi uydurma değer gösterilmez.
- Deneme paylaşılmıyorsa Ders bazlı net + Deneme sonuçları yerine tek `NotSharedCard` ("Deneme sonuçları" —
  "{ad} deneme sonuçlarını seninle paylaşmıyor.").
- Paylaşılıyorsa "Deneme sonuçları" kartı sağ başlıkta "Son 5" ile en çok 5 satır gösterir (başlık, tarih "24 Kas Salı",
  net "78,5 net" — Türkçe ondalık virgül); boşsa "Henüz deneme sonucu yok.".
- Ad yoksa "Öğrenci" yedeği kullanılır. Tüm metinler tr/en ARB'dedir (`share_*`).

## P21 Task 3 — Veli katılımı ve panel

Çocuklar ekranındaki sekiz karakter kod kartı gerçek claim API’sini kullanır; başarılı kod doğrudan Approved bağ oluşturur. Bekleyen bağlar panel açmaz, ret/iptal geçmişi ayrı gösterilir. Çocuk/kullanıcı değişimindeki eski yanıtlar uygulanmaz; 403 erişim kapalı, ağ/500 tekrar deneme durumudur. Çalışma `isShared=false` olduğunda neden varsaymadan “Çalışma verisi görüntülenemiyor” yazılır. Ekranların ve ortak veli bileşenlerinin metinleri tr/en ARB’dedir.

Güncelleme: 2026-11-16

### P21 T5 — Ödeme beyanı

Ödeme özeti tüm kayıtların canlı, para birimi bazında toplamıdır. Altındaki en son 20 kaydın her biri kendi ISO para birimi ve kalan bakiyesiyle gösterilir. Ödedim formu seçilen kaydı kullanır; serbest para birimi değişikliği veya para transferi yapmaz. Açılışta kalıcı Declared/Confirmed/Rejected durumu okunur. Bekleyen/onaylı beyan tekrar gönderilemez; ret sonrası yeniden beyan mümkündür. Başarılı yazmadan sonra panel seçili çocuğu koruyarak yenilenir. 409 yeniden okuma yapar ve hatayı görünür tutar.


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Veli profilinden Hesap bilgileri /account-info açılır. Gerçek hesap/silme/iptal/cihaz oturumu akışı diğer rollerle ortaktır. Öğrencinin çalışma paylaşımı ayar ve geçerli rıza yokken kapalıdır; ders/ödev/ödeme verileri bu çalışma rızasından bağımsız mevcut yetkiyle okunur.

Güncelleme: 2026-11-17


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.

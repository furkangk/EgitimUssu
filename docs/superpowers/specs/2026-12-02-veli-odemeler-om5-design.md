# Veli Ödemeler ÖM1+ÖM2+ÖM5 — Tasarım

**Tarih:** 2026-12-02 · **Durum:** Onaylandı (kullanıcı: "öm 5" → "kodla")
**Tasarım kaynağı:** ana tuval `ParentPayments.dc.html` (4dFcjB7EX2iWbf3JywELCG, sürüm 1796214774-5731); öneri tuvali sayfa `veliodeme` (ÖM1 `OdemeBorc`, ÖM2 `OdemeDetay`, ÖM5 `OdemeSecSerit`).

## Sorun
Kullanıcı `/parent/payments` ekranını hiç beğenmedi: düz "TRY / Beklenen / Tahsil edilen / Kalan" satırları, "Son 20 ödeme kaydı" altında yalnız açıklama + tutar kartları, her kartta "Ödedim"/"Beyan durumu". Son gün, gecikme ve onay durumu görünmüyor.

Koddan bulgu: sunucu satırda `dueDateUtc` + `status` gönderiyor, mobil okumuyor. Beyan durumu yalnız beyan penceresi açılınca kayıt kayıt okunuyor.

## Karar
1D başlık + S2 alt menü korunur. Çocuk seçici ortak `ChildAvatarSelector` (egitimussu-a7; bu işin kapsamı dışında).

- **Ödenecek kartı (ÖM1)**: lacivert kart; "Ödenecek" + büyük tutar (ana para birimi: TRY varsa TRY) ya da "Hepsi ödendi"; haplar "{n} gecikmiş ödeme" (amber) ve "{tutar} öğretmen onayında"; beyaz ilerleme çubuğu "Ödenen X / toplam Y"; diğer para birimleri "Ayrıca ödenecek". **Toplamlar sunucunun `paymentSummaries`'inden** (tüm kayıtlar); haplar görünen satırlardan.
- **Ay ay döküm (ÖM2)**: son güne göre yeniden eskiye ay başlıkları; satır: tarih karosu (gün + ay kısaltması), açıklama, durum hapı + alt satır, tutar, ok. Haplar: Gecikti · Yaklaştı (bugün/yarın) · Bekliyor · Onayda · Onaylanmadı · Ödendi · İptal (üstü çizili).
- **Detay (alttan sayfa)**: çocuk adı, açıklama, "Son gün {tarih}", Kalan/Ödendi/İptal edildi tutarı; kısmi ödemede Tutar/Ödenen; 3 adım "Ödeme bekleniyor → Öğretmene bildirildi / Onaylanmadı → Öğretmen onayladı"; durum başlığı + açıklama; ödenebilirse not alanı + "Ödedim, öğretmene bildir" / "Yeniden bildir" + "Uygulama para çekmez; bu yalnızca bir bildirimdir." **Tutar alanı yok**: sunucu yalnız kalan tutarın tamamını kabul eder, kalan tutar gönderilir. Başarıda bildirim + panel yenilenir; çakışmada (başkası bildirdi / tutar değişti) panel yenilenir ve hata gösterilir.
- Beyan kayıt düzeyindedir (kayıt başına tek bekleyen beyan); metin "bildirdin" değil **"bildirildi"**.
- 20 satır geldiğinde altta "Son 20 kayıt gösteriliyor; toplamlar tüm kayıtları kapsar."
- `?child=<studentId>`: Ana sayfadan aynı çocukla gelinir.

## Backend
Shared `ParentPaymentLine` sona `string? DeclarationStatus = null, DateTime? DeclaredOnUtc = null`. Payments `StudentPaymentDigestDirectory` her kayıt için en son beyanı (oluşturulma tarihine göre) alt sorguyla okur; enum `ToString()` bellekte. Migration yok. Parents tarafı kaydı olduğu gibi geçirir.

## Mobil
- `ParentPaymentLine.dueDate` (yerel), `declarationStatus`, `declaredOn`, `isAwaitingApproval`; `canDeclare` beyan beklerken false.
- Saf mantık `parent/presentation/payments/parent_payment_logic.dart` (`now` enjekte, gün farkı takvim günüyle).
- Görünüm `parent_payments_view.dart`, detay `parent_payment_detail_sheet.dart` + `showParentPaymentDetail(context, line:, childName:)` (Ana sayfa da kullanır).
- Metinler `p22pay_*` (tr/en). Eski `ParentPaymentSection` (çocuk detayı) değişmez.

## Kapsam dışı
Ödeme tarihi, öğretmen adı/branşı, 20 satır sınırını kaldırmak, seçicide çocuk başına borç.

---
title: "Veli Ana Sayfası ve Bildirim Özetleri"
summary: "Onaylı çocuk seçicili veli paneli, mesaj/bildirim girişleri, Ödevler VÖ1 ve ödeme/ders rotaları"
tags: [sayfa, veli, parents]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/parent/presentation/pages/parent_home_page.dart
  - mobile/lib/features/parent/presentation/pages/parent_assignments_page.dart
  - mobile/lib/features/parent/presentation/assignments/parent_assignments_view.dart
  - mobile/lib/features/parent/presentation/pages/parent_children_page.dart
  - mobile/lib/features/parent/presentation/pages/parent_add_child_page.dart
  - mobile/lib/features/parent/presentation/children/children_widgets.dart
  - mobile/lib/features/parent/presentation/cubit/parent_cubit.dart
  - mobile/lib/core/routing/route_access.dart
  - mobile/lib/core/push/push_route_mapping.dart
updated: 2026-12-03
---

# Veli ana sayfası ve özetleri

`ParentHomePage` mevcut `ParentRepository` ve `ParentCubit` ile veli profilini, çocuk bağlarını ve seçili çocuğun gerçek dashboard'unu yükler. Oturum yoksa giriş gerekliliği; onaylı çocuk yoksa çocuk bağlama girişi gösterilir. Çocuk seçici yalnız onaylı bağları sunar. Yenileme seçili çocuğu korur.

| Rota | Görünüm |
|------|---------|
| `/parent` | VA2 (2026-12-02): çocuk kartı (son 7 gün çalışma + seri, sıradaki ders / açık ödev / son deneme, derslere göre dakika), yaklaşan dersler, ödeme kartı (Ödedim), öğretmen notu |
| `/parent/assignments` | VÖ1 (2026-12-03): ayrı `ParentAssignmentsPage` — özet çubuğu, son güne göre gruplar, yerinde ayrıntı, katlı Onaylananlar (aşağıda) |
| `/parent/payments` | ÖM1+ÖM2+ÖM5 (2026-12-03): lacivert "Ödenecek" kartı, ay ay ödeme dökümü, alttan ödeme detayı ve "Ödedim, öğretmene bildir" (aşağıda) |
| `/parent/lessons` | VD1 (2026-12-02): ayrı `ParentLessonsPage` — sıradaki ders kartı, sonraki dersler, son ders, öğretmen notları (aşağıda) |

Ödeme rotası `ParentHomeSection` ile aynı panelin bölümünü gösterir (ödev rotası 2026-12-03'ten beri ayrı sayfa, `ParentHomeSection.assignments` kaldırıldı); ödeme bölümü canlı özet ve son 20 kayıt üzerinden beyan akışını içerir. `/parent/lessons` 2026-12-02'den beri ayrı sayfadır (`ParentHomeSection.lessons` kaldırıldı). `?child=<studentId>` verilirse o çocuk seçili açılır (onaylı değilse yok sayılır); bildirim hedefleri çocuk kimliği taşımadığından onlarda ilk onaylı çocuk seçilir. Veli ortak seçiciden (`ChildAvatarSelector`) diğer çocuğa geçebilir. Yeni liste ve işlem akışları P21 kapsamındadır.

Veli ekranları `RoleScaffold` (lacivert rol başlığı) kullanır; eski `ParentHeader` kaldırıldı. Sayfa adı görünür başlık olarak yazılmaz (yalnız ekran okuyucu için `semanticTitle`). Başlıkta ad + “Veli” hapı, sağda “Mesajlar” (`RoleHeader` kendisi ekler) ve zil bulunur; itilen veli sayfalarında AppBar/geri düğmesi yoktur, sistem geri çalışır. Başlıktaki “Mesajlar” `/messages`, zil `/notifications` rotasına gider. Alt menüdeki `/parent/notifications` eski veli bildirim **tercihleri** ekranıdır. Ortak ayarlar/hesap/üyelik rotaları veliye açıktır; profil ekranı mesajlar, gelen kutusu, tercihler, gizlilik, oturumlar ve üyelik girişlerini sunar. Özetlerde Ana Sayfa sekmesi seçili değildir; dokunulduğunda `/parent` açılır. Ana ekranın sabit metinleri tr/en ARB'dedir.

Router rol sınırı sağlar; çocuğun sahipliği, onaylı bağ ve gizlilik sunucu tarafından denetlenir. Ders, ödev veya ödeme yazma yetkisi eklenmez. Gerçek FCM cihaz denemesi Q8/P25'e bağlıdır; burada platform bağımsız bildirim dokunma akışı test edilir.

İlgili: [M09](../modules/m09_parents.md), [veli rolü](../roles/veli.md), [rota matrisi](../architecture/mobile_flutter.md#6-yönlendirme--go_router), [bildirim merkezi](notifications.md).

Güncelleme: 2026-11-26 — RoleScaffold geçişi.
Güncelleme: 2026-11-28 — çocuk detayında Deneme sonuçları kartı ve paylaşılmıyor durumları.
Güncelleme: 2026-12-02 — Çocuklarım ÇK1 (aşağıda) ve tam sayfa "Çocuk ekle" (`/parent/children/add`).
Güncelleme: 2026-12-02 — Ana sayfa VA2 + S1 avatar şeridi (aşağıda).
Güncelleme: 2026-12-03 — Ödevler VÖ1: `/parent/assignments` ayrı sayfa (aşağıda).

## Ana sayfa (VA2 + S1) — `/parent`

Tasarım: ana tuval `ParentHome.dc.html`; spec `docs/superpowers/specs/2026-12-02-veli-ana-sayfa-va2-design.md`.
Kod: `widgets/parent_home_overview.dart` (`ParentHomeOverview`) + saf mantık `widgets/parent_home_overview_logic.dart`.

- **Çocuk seçici:** ortak `ChildAvatarSelector`; yalnız 2 ve üstü onaylı çocukta görünür, çocuk çoksa yana kayar.
- **Çocuk kartı:**
  - Üst satır: avatar (`ChildAvatar`, 52 px), ad, çalışma satırı ve seri hapı. Çalışma satırı duruma göre "Son 7 günde X çalıştı" / "Son 7 günde çalışma yok" / "{ad} çalışma süresini paylaşmıyor".
  - Üç hücre:
    - **Sıradaki ders:** saat; altında "Bugün/Yarın/Cmt 28 Kas · ders". Ders yoksa "Yok / Plan yok".
    - **Açık ödev:** sayı; altında "N tamamlandı" ya da "Ödev yok".
    - **Son deneme:** net. Altında net farkı yalnız aynı başlıklı önceki deneme varsa, yoksa tarih. Paylaşılmıyorsa "Gizli / Paylaşmıyor"; deneme yoksa "— / Deneme yok".
  - Derslere göre dakika çubuğu (`study.subjectBreakdown`): en çok 4 dilim, fazlası "Diğer".
  - "Detaylı gelişim" → `/parent/child-detail`.
- **Yaklaşan dersler:** yatay kartlar, ilki lacivert. "Tümü" → `/parent/lessons?child=<id>`. Ders yoksa "Planlanmış ders yok. Öğretmen ders planladığında burada görünür."
- **Ödemeler:**
  - Durum hapı: "N gecikmiş · N bekliyor · N bildirildi" ya da "Hepsi ödendi".
  - Para birimi başına bir blok: kalan, toplam, ödenen çubuğu.
  - En acil satır ve **Ödedim** (Ödemeler sekmesiyle ortak `showParentPaymentDetail`: tutar alanı yok, kalan tutar bildirilir, başarıda panel yüklemesiz yenilenir): önce en eski geciken, yoksa son günü en yakın bekleyen. Beyanı onay bekleyen satır seçilmez. Gecikme, sunucunun `Overdue` durumundan ya da son günün yerel bugünden önce olmasından çıkar.
  - "Tüm ödemeler" → `/parent/payments?child=<id>`.
- **Öğretmen notu:** `teacherNotes` listesinin en yenisi.

Eski KPI ızgarası ve Pzt–Paz çubuk grafiği ana sayfadan kalktı. `weeklyBreakdownMinutes` gerçek veride hiç dolmuyordu; çubuk grafik çocuk detayında duruyor. "Bu hafta" yerine "Son 7 gün" yazılır, çünkü çalışma özeti son 7 günü toplar.

## Dersler (VD1) — `/parent/lessons`

Tasarım: ana tuval `ParentLessons.dc.html` + ortak bileşen `VeliCocukSecici.dc.html`; öneri tuvali `#page-velidersler` (VD1 + S2 seçildi).
Kod: `pages/parent_lessons_page.dart` (`ParentLessonsPage`), gövde `lessons/parent_lessons_view.dart` (`ParentLessonsView`), saf mantık `lessons/parent_lessons_logic.dart`.

- **Açılış:** ders hatırlatma bildirimi (`/scheduling` → `/parent/lessons`) ve Ana sayfa "Yaklaşan dersler › Tümü" (`/parent/lessons?child=<id>`). Alt menüde seçili sekme yok.
- **Çocuk seçici:** ortak `ChildAvatarSelector` (S2); yalnız 2 ve üstü onaylı çocukta.
- **Sıradaki ders kartı:** "SIRADAKİ DERS" + geri sayım hapı ("40 dk sonra", "3 saat sonra", "Yarın", "4 gün sonra", ders başladıysa "Şu an sürüyor"); tarih karosu (gün + kısa gün adı, renk ders adına göre 4 renkten biri); ders adı; "Bugün, Perşembe 26 Kasım"; saat aralığı ve süre ("1 saat 30 dk").
- **Sonraki dersler:** sunucunun döndürdüğü kalan dersler (en çok 4; sunucu toplam 5 döner): tarih karosu, ders adı, "Cumartesi 28 Kasım · 10:00 – 11:00".
- **Son ders:** `lastLesson` varsa konu + "Son ders · Salı, 24 Kasım" + "Bugüne kadar N ders tamamlandı".
- **Öğretmen notları:** veliye açık notlar (içerik + tarih).
- **Boş durum:** yaklaşan ders yoksa "Planlanmış ders yok · Öğretmen ders planladığında sıradaki ders burada görünür."; son ders ve notlar varsa altında yine görünür.
- Eski "Planlanan ders" sayısı kaldırıldı: `plannedLessonCount` birikimli bir sayaçtır, yaklaşan ders sayısı değildir.
- Veri: `ChildDashboard.upcomingLessons` / `lastLesson` / `teacherNotes` (sunucu zaten gönderiyordu; mobil 2026-12-02'de okumaya başladı). Backend değişmedi. Öğretmen adı ve ders konusu yaklaşan derslerde yok.

Güncelleme: 2026-12-03 — Dersler VD1 + ortak çocuk seçici S2 (karar 2026-12-02); büyük yazı boyutunda saat satırı ve başlıklar sarar.

## Ödevler (VÖ1) — `/parent/assignments`

Tasarım: ana tuval `ParentAssignments.dc.html` + ortak bileşen `VeliCocukSecici.dc.html`; öneri tuvali `#page-veliodevler` (VÖ1 seçildi, spec `docs/superpowers/specs/2026-12-02-veli-odevler-vo1-design.md`).
Kod: `pages/parent_assignments_page.dart` (`ParentAssignmentsPage`), gövde `assignments/parent_assignments_view.dart` (`ParentAssignmentsView`), saf mantık `assignments/parent_assignments_logic.dart`, model `domain/child_assignment_item.dart` (+ `data/models/child_assignment_item_mapper.dart`).

- **Açılış:** ödev bildirimi (`/parent/assignments`) ve çocuk detayındaki ödev bağlantısı (`/parent/assignments?child=<id>`). Alt menüde seçili sekme yok. Kabuk `ParentLessonsPage` ile aynıdır (yükleniyor / hata + "Tekrar dene" / onaylı çocuk yoksa "Çocuk bağla" / erişim bitti).
- **Çocuk seçici:** ortak `ChildAvatarSelector`; yalnız 2 ve üstü onaylı çocukta. Çocuk değişince açık satır ve katlı bölüm sıfırlanır.
- **Özet kartı:** "Elif'in 9 ödevi" (iyelik eki ünlü uyumuyla; ad yoksa "9 ödev"), 10 px dilimli çubuk — gecikti kırmızı, yapacak lacivert, öğretmende mavi, onaylandı yeşil; genişlik sayıyla orantılı, sıfır olan dilim çizilmez — ve sayı + etiket açıklaması (ekran okuyucu "1 gecikti" diye tek parça okur). Gecikti/yapacak: teslim edilmemiş ve düzeltme istenen ödevler son gün geçmişse gecikti, değilse yapacak.
- **Gruplar** (boş grup gizli): Gecikti (kırmızı başlık) · Bu hafta (0–3 gün) · Sonra · Tarihsiz · Öğretmende (teslim etti ya da dosyasız bitirdi). Tarihli gruplar son güne göre artan, Tarihsiz verilişe göre, Öğretmende teslime göre en yeni üstte.
- **Satır:** tarih karosu (gün + ay kısaltması; tarihsizde takvim simgesi; gecikti dolu kırmızı, 0–1 gün açık kırmızı, sonra açık mavi, öğretmende/onaylıda gri), başlık, "Öğretmen · Ders" (profil yoksa satır yok), haplar (Düzeltme istendi, Dosyasız, Onaylandı, puan, Geç teslim), sağda göreli gün ("1 gün geçti", "Bugün", "Yarın", hafta günü, "6 gün var"; öğretmendekilerde teslim günü). Kart 330 px'ten darsa ya da yazı büyükse göreli gün başlığın altına iner.
- **Yerinde ayrıntı:** satıra dokununca altında açılır, aynı anda tek satır açık. Durum bandı ("Yarın son gün · 27 Kasım Cuma, gün sonuna kadar. Elif henüz teslim etmedi.", "N gün gecikti", "Düzeltme istendi · Elif yeni çözümünü … gün sonuna kadar yükleyecek.", "Teslim etti · öğretmen bakıyor · 25 Kasım 22:40 · dosyayla", "Bitirdi · öğretmen bakıyor · … · dosya eklemeden", "Onaylandı · 85 puan · Ayşe Kaya · 20 Kasım"), açıklama, "Verildi … · Son gün … · Teslim …" satırı, düzeltme istenen ve onaylanan ödevde "Öğretmenin notu · Ayşe Kaya" kutusu.
- **Onaylananlar:** ayrı kart, varsayılan katlı, sayı rozeti; son 30 gün. Satırlar soluk başlıklı, göreli gün yok.
- **Boş durum:** "Elif'in henüz ödevi yok · Öğretmeni ödev verdiğinde burada görünür."
- **Erişilebilirlik:** satır ve Onaylananlar başlığı düğme + açık/kapalı durumu bildirir, en az 44 px; grup başlıkları başlık olarak okunur; 320 px + 1.3 yazı ölçeğinde taşma yok (widget testi).
- Veri: `ChildDashboard.assignmentItems` (dashboard `assignmentItems`, en çok 60; açık + son 30 gün onaylı; iptal hiç). Salt okunur: dosya, teslim sürümü ve işlem yok. Onay/geri gönderme anı saklanmadığı için tuvaldeki "Düzeltme istendi · {tarih}" tarihi çizilmez; onaylı bandın tarihi puanlama tarihidir (puanlanmadıysa yalnız öğretmen adı). 30 gün ölçütü `puanlama ?? onay ?? teslim ?? tamamlanma ?? oluşturma` anıdır: onay anı 2026-12-03'ten beri saklanır (`ApprovedOnUtc`, karar 5A), puansız onaylanan eski teslimli ödev de onaydan sonra 30 gün görünür. Bu tarihten önce onaylanmış kayıtlarda onay anı yoktur, eski ölçüt geçerlidir. Mobil onay tarihini henüz göstermez (yanıtta alan yok). Yükleme hatasında "Tekrar dene" `?child=` ile gelen çocuğu korur (`ParentCubit` bağlantı tercihini hatırlar; Dersler, Ödemeler ve Ana sayfa için de geçerli).

Güncelleme: 2026-12-03 — Ödevler VÖ1 (spec onayı 2026-12-03).
Güncelleme: 2026-12-03 — VÖ1 inceleme düzeltmeleri: tekrar denemede `?child=` korunur; İngilizcede "N days late", "1 point", "Saturday, November 28".

## Ödemeler (ÖM1 + ÖM2 + ÖM5) — `/parent/payments`

Tasarım: ana tuval `ParentPayments.dc.html`; öneri tuvali `#page-veliodeme` (ÖM1 kartı + ÖM2 döküm + ÖM5 seçici). Spec `docs/superpowers/specs/2026-12-02-veli-odemeler-om5-design.md`.
Kod: `payments/parent_payments_view.dart` (`ParentPaymentsView`), detay `payments/parent_payment_detail_sheet.dart` (`showParentPaymentDetail`), saf mantık `payments/parent_payment_logic.dart`.

- **Açılış:** alt menüde seçili sekme yok; Ana sayfa "Tüm ödemeler" → `/parent/payments?child=<id>` (aynı çocuk seçili açılır).
- **Çocuk seçici:** ortak `ChildAvatarSelector`; yalnız 2 ve üstü onaylı çocukta.
- **Ödenecek kartı (lacivert):**
  - Ana para biriminin (TRY varsa TRY) kalanı büyük yazılır; kalan yoksa "Hepsi ödendi".
  - Haplar: "N gecikmiş ödeme" (amber) ve "X öğretmen onayında".
  - Ödenen çubuğu: "Ödenen X / toplam Y" (hepsi ödendiyse "Toplam X ödendi").
  - Diğer para birimlerinin kalanı: "Ayrıca ödenecek".
  - Tutarlar sunucunun tüm kayıtları kapsayan `paymentSummaries`'inden gelir; haplar görünen satırlardan sayılır.
- **Ay ay döküm:**
  - Son güne göre yeniden eskiye ay başlıkları; son günü olmayan kayıtlar en sonda.
  - Satır: tarih karosu, açıklama, durum hapı + kısa açıklama, tutar, ok.
  - Durumlar:
    - **Gecikti:** "N gün geçti"; sunucu `Overdue` ya da son gün yerel bugünden önce.
    - **Yaklaştı:** son gün bugün ya da yarın.
    - **Bekliyor:** "N gün var".
    - **Onayda:** "dün bildirildi" (beyan bekliyor).
    - **Onaylanmadı:** "yeniden bildirebilirsin".
    - **Ödendi** ve **İptal** (iptal tutarının üstü çizili).
  - Kısmi ödemede açıklamanın başında "X ödendi ·".
  - Sunucu en çok 20 satır gönderir; 20 satır gelince altta "Son 20 kayıt gösteriliyor; toplamlar tüm kayıtları kapsar."
- **Ödeme detayı (alttan sayfa):**
  - Üst bölüm: çocuk adı, açıklama, "Son gün {tarih}", Kalan / Ödendi / İptal edildi tutarı; kısmi ödemede Tutar ve Ödenen.
  - 3 adım: "Ödeme bekleniyor → Öğretmene bildirildi / Onaylanmadı → Öğretmen onayladı" (iptalde yol yok). Altında durum başlığı ve açıklaması.
  - Ödenebilir kayıtta isteğe bağlı not, "Ödedim, öğretmene bildir" (ret sonrası "Yeniden bildir") ve "Uygulama para çekmez; bu yalnızca bir bildirimdir."
  - Tutar alanı yok: sunucu yalnız kalan tutarın tamamını kabul eder, kalan tutar gönderilir.
  - Başarıda sayfa kapanır, "Öğretmene bildirildi. Onaylayınca ödendi sayılır." bildirimi çıkar ve panel yükleme göstermeden yenilenir (`ParentCubit.reloadDashboard`).
  - 409/400/422'de sayfa açık kalır, sunucunun hata metni görünür, düğme kalkar ve panel yenilenir.
- **Beyan:** kayıt düzeyindedir (kayıt başına tek bekleyen beyan); hangi veli verdiyse görünür, bu yüzden metin "bildirildi"dir.
- **Boş durum:** "{ad} için henüz ödeme kaydı yok · Öğretmen ders ücretini eklediğinde ödemeler burada görünür."
- **Veri:** `ParentPaymentLine.dueDate` (yerel), `declarationStatus`, `declaredOn`; `canDeclare` beyan beklerken `false`. Backend panel satırına son beyanı ekledi (`DeclarationStatus`, `DeclaredOnUtc`; bkz. m07/m09).
- **Eski ekran:** "Son 20 ödeme kaydı" kartı ve `DeclarePaidSheet` bu bölümden kalktı. Ana sayfa ödeme kartının "Ödedim"i de aynı detayı açar (`showParentPaymentDetail`). Çocuk detayı ÇD1 ile ödeme bölümü oradan da kalktı (2026-12-03); `ParentPaymentSection` sınıfı yalnız `parent_home_page.dart`'ın erişilemeyen bir dalında atıflı.

Güncelleme: 2026-12-03 — Ödemeler ÖM1 + ÖM2 + ÖM5.

## Çocuklarım (ÇK1) — `/parent/children`

Tasarım: ana tuval `ParentChildren.dc.html` (ÇK1). Sayfa başlığı/açıklama satırı yok; 1D başlık + S2 alt menü ("Çocuklar").
- **Onaylı çocuk kartı** (`ChildSummaryCard`): ortak `ChildAvatar` (48 px harf, renk = onaylı çocuklar listesindeki sıra) · ad ·
  "Son ders 28 Kasım" / "Henüz ders yok" · ok. Altında üç sayı: **Son 7 gün** ("4 sa 5 dk"), **Açık ödev** (>0 ise
  `warningText`), **Biten ders**. `progress.isStudyShared=false` ise ilk sütun "Paylaşmıyor" / "Çalışma bilgisi". İlişki
  ("Anne") ve "Onaylı" hapı yok. Dokununca `/parent/child-detail` (extra `studentId`).
- **Bekleyen** (`PendingChildCard`): kesikli amber halkalı avatar, "Onay bekliyor" hapı, "{ad} onaylayınca çalışmasını,
  derslerini ve ödevlerini burada görürsün.", "{tarih} tarihinde istendi". Dokunulmaz.
- **Çocuk ekle** satırı (`AddChildRow`) → tam sayfa `/parent/children/add` (`ParentAddChildPage` + `ParentClaimCubit`): başlık,
  açıklama, `InviteCodeField`, "Çocuğun kodu kendi uygulamasındaki Velilerim bölümünden oluşturabilir.", "Kodla bağlan".
  Başarıda "Çocuğunla bağlantın kuruldu." + `pop(true)` → liste yenilenir; hata sayfada kalır.
- **Boş durum** (onaylı/bekleyen çocuk yok): `EmptyAddChildCard` kod formunu sayfada açar ("Çocuğunu ekle");
  `ParentCubit.claimInvite` kullanır.
- **Geçmiş bağlantılar** (Rejected/Revoked): kapalı gelen çerçeveli satır + sayı; açılınca gri avatarlı satırlar
  "Erişim kaldırıldı" / "Talep reddedildi". Tarih yok (yanıtta kaldırılma tarihi yok).
- Yenilemede (aşağı çekme ya da "Çocuk ekle"den dönüş) son yüklenen kartlar yerinde kalır, ilerleme çubuğu listenin
  üstündeki sabit yuvada görünür; açık geçmiş kapanmaz.
- "Son 7 gün" süresi liste ucundan gelir (`GET /api/parents/{id}/children` → `progress.weeklyStudyMinutes` +
  `isStudyShared`); önceden hep 0 gösteriyordu ([M09](../modules/m09_parents.md) §3.1).

## 16 Kasım 2026 — Ekran onarımı

Ana sayfa metrikleri doğal yükseklik ve uyarlanan sütunlarla çizilir. Profilde değer alanı sarılır. ParentCard içinde Material katmanı sağlanarak seçim kontrollerinin çizim hatası giderilir. Kodla bağlanma kartı çocuk listesinin üstünde yer alıyordu (2026-12-02 ÇK1 ile kalktı: kod formu yalnız boş durumda ya da "Çocuk ekle" sayfasında).


## Çocuk detayı (ÇD1 · Gelişim) — `/parent/child-detail`

Tasarım: ana tuval `ParentChildDetail.dc.html` (ÇD1, karar 2026-12-03; öneriler öneri tuvalinde `#page-velicocukdetay`).
Giriş: ana sayfa "Detaylı gelişim" ve Çocuklarım kartı (`extra` = `studentId`); itilen sayfa, alt menü yok. Sayfa yalnız
**gelişime** odaklanır; ders/ödev/ödeme ayrıntısı kendi sekmelerindedir. Kod: `parent/presentation/child_detail/`
(`child_detail_logic.dart` saf mantık, `child_detail_view.dart` görünüm), `pages/parent_child_detail_page.dart` (Cubit'ler).

1. **Kimlik:** `ChildAvatar` 48 px (renk = onaylı çocuklar listesindeki sıra) · ad · "Detaylı gelişim" · sağda 44 px
   "Mesaj" hapı (`TeacherConversationPicker(compact: true)`, erişilebilirlik etiketi "Öğretmene mesaj"). Düğme her
   zaman görünür; öğretmen yoksa açılan pencere "Mesajlaşabileceğiniz öğretmen bulunamadı." der.
2. **Çalışma kartı:** seri > 0 ise "N gün seri" hapı; büyük süre = panonun `study.weeklyStudyMinutes` + "son 7 gün".
   - Kıyas: "Önceki haftaların ortalamasından X fazla/az" (fark 5 dk'dan azsa "…ortalamasıyla aynı"). Ortalama
     **biten** haftalardan, **ilk çalışmalı haftadan** itibaren (aradaki boş hafta 0); biten çalışmalı hafta yoksa satır yok.
   - "Hafta hafta · çubuğa dokun": AN3 `weeklyBuckets` ile son 8 ISO haftası (boş hafta 0). Dokunma alanı sütunun
     tamamıdır (aradaki boşluk ve alttaki tarih dahil; 8 hafta yan yana olduğundan 360 px'te ~37 px genişlik, ~134 px
     yükseklik); ekran okuyucuda her sütun "{9 Kas haftası}, {süre}" adlı, seçilebilir bir düğmedir. Seçili çubuk lacivert,
     içinde bulunulan hafta açık teal + çerçeve, diğerleri teal. Altındaki satır: "{9 Kas} haftası · süre · N oturum · N deneme"
     (içinde bulunulan hafta "Bu hafta (sürüyor)"); deneme paylaşılmıyorsa "· N deneme" yazılmaz.
   - "Son 7 gün derslere göre": panonun `subjectBreakdown`'ı, en çok 4 dilim (`subjectSlices`) + gösterge.
   - Rapor yüklenirken süre görünür, hafta alanında gösterge döner; rapor hatasında "Haftalık veriler yüklenemedi." +
     "Tekrar dene". "Son 7 günde çalışma yok · Henüz çalışma kaydı yok…" yalnız rapor yüklendiğinde ve son 7 gün ile
     8 haftanın hepsi 0 iken görünür (panonun `hasData` alanı yalnız son 7 günü kapsar).
3. **Derslere göre başarı** ("önceki aya göre"): rapor `averageNet × 100` = **net oranı** (ham net değil). Her ders için
   son üç takvim ayı içindeki en yeni ay; değişim hapı aynı dersin bir önceki ayının oranına göre puan farkıdır
   (mobil hesaplar; yanıttaki `delta` hâkimiyet farkıdır, kullanılmaz; fark 0 ise hap yok). Alt satır "Kasım · 4 deneme".
   Sıra: bu ay sonucu olanlar önce, sonra yüzde büyükten küçüğe. Renk: ≥75 yeşil, ≥50 mavi, ≥25 turuncu, altı kırmızı.
   Son üç ayda denemesi olmayan ders görünmez. Çalışma paylaşılmıyor ama deneme paylaşılıyorsa rapor durumu bu kartta
   görünür: yüklenirken gösterge, hatada "Başarı bilgisi yüklenemedi." + "Tekrar dene" (2026-12-03 düzeltme).
4. **Deneme sonuçları** ("Son N"): panonun `tests.items`'ı (en çok 5, yeniden eskiye) · başlık · "24 Kas Salı" · "78,5 net";
   aynı başlıklı (büyük/küçük harf yok sayılır) daha eski deneme varsa "+4,5 net · öncekine göre" (yeşil/kırmızı).
5. **Başarı ve denemeler** (yer tutucu): 3 ve 4 hiç yoksa tek kart — deneme kapalıysa "{ad} deneme sonuçlarını seninle
   paylaşmıyor.", açık ama veri yoksa "Henüz deneme sonucu yok. {ad} deneme girdikçe burada görünür." (rapor yüklenirken yok).
6. **Dersler, ödevler ve ödemeler:** üç satır (64 px), `context.push` ile sekmeyi aynı çocuk seçili açar:
   - Dersler → `/parent/lessons?child=` · "Sıradaki: Bugün 17:00 · Matematik" (Bugün/Yarın/"Cmt 28 Kas"; bitmemiş en erken ders) / "Planlanmış ders yok".
   - Ödevler → `/parent/assignments?child=` (rota artık `child` parametresini geçirir) · "2 açık · 7 tamamlandı"
     (açık varsa turuncu) / "Açık ödev yok · 4 tamamlandı" / "Ödev yok".
   - Ödemeler → `/parent/payments?child=` · `parentPaymentOverview` ile "1 gecikmiş · 1.500 ₺ kalan" (kırmızı) /
     "1.500 ₺ kalan" / "Hepsi ödendi" / "Ödeme kaydı yok". Kalan tüm para birimlerinden toplanır ("1.500 ₺ + 50 USD
     kalan"); "Hepsi ödendi" yalnız hiçbir birimde kalan ve gecikme yokken yazılır.

- **Çalışma paylaşılmıyorsa** Çalışma kartında yalnız "{ad} çalışma süresini seninle paylaşmıyor." (göz kapalı); "0 dk"
  gibi uydurma değer gösterilmez. İki tür de kapalıysa rapor hiç istenmez.
- **Veri:** pano (`GET /parents/{id}/children/{studentId}/dashboard`) + rapor uçları (`StudentReportCubit.load(from: analysisFrom(now))`, AN3 ile aynı; onaylı bağ + gizlilik kapılı).
- **Kalkanlar:** Pzt–Paz çubuğu (`ParentWeeklyBars`, veri hiç dolmuyordu; silindi), `WeeklyStudyBarChart` /
  `SubjectNetChart` kullanımı (öğretmen ekranlarında sürer), "Planlanan ders" sayacı, ders/ödev sayaç kartları, ödeme bölümü.
- Pano yükleme, erişim kapalı (403), hata ve boş durumları önceki gibidir. Metinler tr/en ARB'de (`childDetail_*`, `share_*`).

Güncelleme: 2026-12-03 — Çocuk detayı ÇD1 Gelişim.
Güncelleme: 2026-12-03 — ÇD1 inceleme düzeltmeleri: ekran okuyucuda Mesaj ve hafta sütunlarının dokunma eylemi, sütunun tamamı dokunma alanı, çalışma gizliyken başarı kartında yükleniyor/hata, ödeme satırında diğer para birimleri, İngilizce tekil/çoğul.

## P21 Task 3 — Veli katılımı ve panel

Çocuklar ekranındaki sekiz karakter kod formu (ÇK1'den beri boş durumda ya da `/parent/children/add`'da) gerçek claim API’sini kullanır; başarılı kod doğrudan Approved bağ oluşturur. Bekleyen bağlar panel açmaz, ret/iptal geçmişi ayrı gösterilir. Çocuk/kullanıcı değişimindeki eski yanıtlar uygulanmaz; 403 erişim kapalı, ağ/500 tekrar deneme durumudur. Çalışma `isShared=false` olduğunda neden varsaymadan “Çalışma verisi görüntülenemiyor” yazılır. Ekranların ve ortak veli bileşenlerinin metinleri tr/en ARB’dedir.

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

Güncelleme: 2026-12-03 — Veli Ödevler: onaylıların 30 gün penceresi artık onay anına göre (`ApprovedOnUtc`); puansız onay bilinen sınırı kapandı.

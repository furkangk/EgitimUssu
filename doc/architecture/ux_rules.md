---
title: "UX Kuralları"
summary: "Tüm ekranlarda geçerli UX kararları, etkileşim ilkeleri ve navigasyon kuralları; rol bazlı öncelikler"
tags: [mimari, ux, navigasyon]
authority: derived
updated: 2026-12-03
---

# 📐 UX Kuralları — EğitimÜssü

> **Kapsam:** Tüm ekranlarda geçerli UX kararları, etkileşim ilkeleri ve navigasyon kuralları.
> Token değerleri → [`design_system.md`](design_system.md). Widget kataloğu → [`widgets.md`](widgets.md).
>
> **Güncelleme:** 2026-12-03

---

### Oluşum iptali (P17 T5)

Tekrarlı derste iptal önce kapsam seçimi (varsayılan yalnız bu ders), ardından neden ve ücretsiz iptal seçimiyle onaylanır. Başarılı Scheduling yanıtı yalnız kapsam içindeki satırların durumuna uygulanır; serinin çapa zamanı diğer haftalara kopyalanmaz. Hata başarıya çevrilmez. Ders detayından dönüşte kaynak liste her zaman yenilenir (detay pop sonucu taşımaz). Yeni iptal metinleri tr/en ARB’dedir.


## 1. Rol Bazlı UX İlkeleri

Her rol için öncelik farklıdır — ekran tasarımı bunu yansıtır:

| Rol | Öncelik | Ekran tonu |
|-----|---------|-----------|
| **Öğretmen** | Operasyon hızı — bugünkü ders, ödev, ödeme | Yoğun bilgi, aksiyona odaklı |
| **Öğrenci** | Motivasyon — streak, ilerleme, görev listesi | Enerjik, teşvik edici |
| **Veli** | Sade özet — çocuğun durumu, yaklaşan dersler | Minimal, sade, güven verici |

---

## 2. Navigasyon Kuralları

- **Bottom Navigation:** Maksimum 5 sekme. Aktif sekme `primary (#082B4F)` (dolu ikon + üstte çizgi, arka plan hapı yok), pasif `navInactive`; ayrıntı §Alt menü (S2).
- **Stack derinliği:** 3 seviyeyi geçme — Ana → Liste → Detay.
- **Başlık ve geri:** Giriş/kayıt dışındaki her ekran `RoleScaffold` ile ortak lacivert rol başlığını (1D) çizer; itilen (alt) ekranlarda da `AppBar` yoktur. **Uygulama içi geri düğmesi yoktur** — geri dönüş yalnız sistem geri tuşu/hareketiyle olur. Sayfa adı görünür metin değil `semanticTitle`'dır (ekran okuyucu); AppBar eylemleri başlıktaki en fazla 2 `RoleHeaderAction`'a, `TabBar` gibi `bottom` öğeleri gövdenin üstüne taşınır. Program kabuğundaki alt sayfalar (`/payment-declarations`, `/lesson-requests`) başlığı kabuktan alır. **Sistem geri asla engellenmez:** başlıklı ekranlarda `PopScope(canPop: false)`/`WillPopScope` kullanılmaz — iOS'ta `canPop: false` kenardan kaydırmayı kapatır ve geri düğmesi olmadığından kullanıcı ekranda kalır. Ekrandan çağırana bilgi taşımak gerekiyorsa pop sonucu yerine çağıran `await context.push(...)` sonrasında kendini yeniler (örn. Ders Detayı → dersler listesi/pano/takvim, Kronometre → Çalışma ana sayfası, öğretmen ayrıntısı/"Öğretmen ekle" → Öğretmenlerim, veli "Çocuk ekle" `/parent/children/add` → Çocuklarım). İşlem sürerken de geri engellenmez: öğrencinin kodla katılımı artık tam sayfa formdur (`/student/teacher/join`), kaydederken geri gidilirse sonuç yok sayılır ve liste yine yenilenir. Başlıktaki zil (`/notifications`), veli Mesajlar (`/messages`) ve öğretmen avatarı (`/teacher-profile`) hedef ekran zaten açıksa aynı sayfanın ikinci kopyasını itmez. **İki ekran birbirine bağlıysa döngü kurulmaz:** Üyelik → "Plus'a geç" `/membership/paywall?from=membership` iter; vitrindeki "Üyeliğini yönet" / "Arkadaşını getir" bu durumda `pop` ile geri döner, başka yerden (kilit kartı) açılmışsa `/membership`'i iter. Durum çubuğu: `RoleScaffold` lacivert başlıkta açık ikon verir; uygulama kökü (`MaterialApp.builder`) koyu ikonu varsayılan yapar, böylece başlıksız açık zeminli ekranlarda (giriş/karşılama/kayıt, tam ekran formlar) ikonlar görünür kalır.
- **Modal / Bottom Sheet:** Yıkıcı işlemler (silme, iptal) modal'da onaylanır. Sheet üst köşe radius: 24.
- **Tab geçişi:** Sekme değişiminde scroll pozisyonu sıfırlanmaz.
- **Deep link:** Kayıtlı rota, rol izin tablosuna göre açılır. Yetkisiz alan rolün ana ekranına döner; bilinmeyen adres “Sayfa bulunamadı” ve ana sayfa düğmesi gösterir.
- **Ortak ekranlar (P20 T2):** Mesajlar, bildirim merkezi, kayıtlı ayarlar/hesap ve üyelik rotaları veli dahil tüm oturumlu rollere açıktır. Veli ana sayfasında mesaj ve zil girişleri bulunur.
- **Bildirim hedefi:** OS push ve in-app kart aynı rol eşleyicisini kullanır; bilinmeyen/yetkisiz hedef bildirim merkezine düşer. Veli ödeme/ödev/ders hedefleri mevcut onaylı çocuk seçicili özet ekranlarıdır; yeni işlem yetkisi vermez.

---

## 3. Form & Girdi Kuralları

- Her form alanının üstünde `AppFieldLabel` (zorunlu alanlar `*` işaretli).
- Validasyon **submit anında** çalışır, yazarken değil (klavyeyi gizleme).
- Hata mesajı alanın altında, `accentRed (#FF5A5F)` rengiyle, `caption (12px)` boyutunda.
- Başarılı submit → `SnackBar` (yeşil) veya bir sonraki sayfaya yönlendirme; asla iki uyarı birden.
- Başarı bildirimi yalnız gerçek kayıt tamamlandıktan sonra gösterilir. Kayıt hatasında girilen metin korunur; “Tekrar dene” formu yeniden yüklemek yerine aynı kaydı tekrar gönderir (ders notu formu, 2026-10-16).
- Uzun formlar → bölümlere ayrılır (`SectionHeader` ile), tek sayfada kaydırılır.
- Dropdown seçenekleri alan genişliğine sığmalı; uzun adlar ve büyük yazı ölçeği için sabit seçenek yüksekliği kullanılmaz (`AppDropdownField`).
- Tarih/saat → her zaman `AppDateTimeField` (native picker); kullanıcı elle yazmaz.
- **Kendiliğinden kaydeden tam ekran yazma sayfası (Notlarım N2, 2026-11-28):** Serbest metin yazılan sayfada (öğrenci notu) Kaydet düğmesi yoktur. Geçerli taslak son değişiklikten 900 ms sonra kendiliğinden kaydedilir; aynı anda tek istek uçar, değişmeyen taslak istek göndermez. Durum satırı "Kaydediliyor…" / "Kaydedildi · {zaman}" / "Kaydedilemedi: {neden}" + "Tekrar dene" gösterir; sunucu yanıtı yazılan alana geri yazılmaz (imleç kaymaz). Sayfa tam ekran açılır (`fullscreenDialog`), × ya da sistem geriyle kapanır — **sistem geri engellenmez** (`PopScope` yok). Bu yüzden kaydın sahibi sayfayı açan ekrandır: kapanışta bekleyen kaydı o tamamlar; açan ekran da kapanırsa (geri, `go`) bekleyen ya da uçuştaki kaydı ve ardından yazılanı yine gönderir. Kayıt hatasında "Son değişiklikler kaydedilemedi." uyarısı **ele alınana kadar ekranda kalır** ve taslak o süre korunur: "Tekrar dene" aynı taslağı yeniden gönderir (yine başarısızsa uyarı yeniden çıkar); uyarıyı kaydırarak kapatmak kaydedilmemiş değişikliği bırakır. Not yeniden açılırsa önce bekleyen kayıt tamamlanır, hâlâ başarısızsa sayfa kaydedilmemiş taslakla açılır; açan ekran kapanınca uyarı da kalkar. Hiç geçerli olmadan kapanan yeni taslak için neden kaydedilmediği söylenir; dokunulmadan kapanan sayfa istek göndermez. Silme yalnız onay sheet'inden yapılır.

---

### Finans girdisi (P18 T4)

Türkçe para alanlarında nokta binlik, virgül ondalık ayracıdır. `1.500` her zaman 1.500,00'dır; belirsiz/bozuk gruplama ve ikiden çok ondalık reddedilir. Düzenleme formu tahsil edilen tutarı ve para birimini kilitler; yeni tahsilat listedeki ayrı eylemden girilir. Sonuç sunucu yanıtıyla gösterilir. Finans özeti ve grafiklerde tek para birimi seçilir, farklı para birimleri toplanmaz. Aynı mutasyon sürerken ikinci dokunma engellenir; belirsiz ağ sonucunun tekrarında aynı işlem anahtarı ve gövdesi korunur (uygulama belleği süresince).

## 4. Yükleme & Durum Yönetimi

Her veri yükleyen ekran 3 durumu yönetir:

```
Loading  →  LoadingStateView  (spinner + mesaj)
Error    →  ErrorStateView    (mesaj + "Tekrar Dene" butonu)
Empty    →  EmptyStateView    (ikon + başlık + açıklama)
```

- **Loading süresi > 300 ms** ise skeleton veya spinner göster; anlık değişimde gösterme.
- Hata mesajı teknik değil, kullanıcı dostu: "Bağlantı kurulamadı, tekrar deneyin."
- Ortak hata kartında "Tekrar dene" mesajın altında gösterilir; dar ekranlarda mesaj ile düğme birbirini sıkıştırmaz. Boş durum, kısa görünüm alanında içeriğini kaydırarak erişilebilir tutar.
- **Optimistik güncelleme:** Liste silme/ekleme işlemlerinde önce UI güncellenir, API başarısız olursa geri alınır.
- Pull-to-refresh: Tüm liste ekranlarında desteklenir.

---

## 5. Geribildirim & Bildirim Kuralları

| Durum | Bileşen | Renk |
|-------|---------|------|
| Başarı | `SnackBar` (alt) | `accentGreen` |
| Uyarı | `SnackBar` (alt) | `accentOrange` |
| Hata | `SnackBar` (alt) veya `ErrorStateView` | `accentRed` |
| Yıkıcı işlem onayı | `AlertDialog` | Onay butonu `accentRed` |
| Bilgi | `SnackBar` (alt) | `primary` |

- `SnackBar` süresi: 3 saniye. Aksiyonlu SnackBar: 5 saniye.
- Aynı anda birden fazla SnackBar gösterilmez.
- `AlertDialog` başlığı kısa (≤6 kelime), içerik açıklayıcı, iptal butonu daima solda.

---

## 6. Liste & Kart Kuralları

- Liste öğesi yüksekliği: minimum **56px** (dokunma hedefi).
- Swipe-to-delete: Yalnızca geri alınabilir işlemlerde. Kırmızı arka plan + çöp kutusu ikonu.
- Sayfalama: Sonsuz scroll (infinite scroll); "Daha fazla yükle" butonu kullanılmaz.
- Boş liste → `EmptyStateView` (rol ve bağlama özel başlık/açıklama).
- Kart tıklanabiliyorsa `InkWell` veya `GestureDetector` ile `splashColor: primaryLight`.

---

## 7. Tipik Ekran Yapısı

```
Scaffold(
  backgroundColor: 0xFFF7F9FC,      // background
  body: SafeArea(
    child: Column(
      children: [
        AppHeader(title: '...'),    // Üst bar
        Expanded(
          child: RefreshIndicator(
            child: ListView(         // veya CustomScrollView
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                SectionHeader(...),
                ...kartlar (gap: 12)
              ],
            ),
          ),
        ),
      ],
    ),
  ),
  bottomNavigationBar: AppBottomNav(...),
)
```

---

## 8. Metin Dili ve Yazım (D-19 / D-20)

Kullanıcıya görünen her metin **eksiksiz Türkçe** yazılır. Bu bir tercih değil, marka kuralıdır:
Türkçe karaktersiz yazım ("Cikis yap", "Odeme hatirlatmalari") ürünün özensiz görünmesine yol açar.

| Kural | Nasıl |
|-------|-------|
| **Türkçe karakterler eksiksiz** | `ç ğ ı İ ö ş ü` — kısaltma yok. `Çıkış`, `Ödeme`, `Öğrenci`, `Ayarları` |
| **Uygulama adı** | Görünen metin **EğitimÜssü**. `EgitimUssu` yalnız dosya/klasör/kod tanımlayıcısıdır (kök `CLAUDE.md`) |
| **Metinler ARB'de** | `AppLocalizations.of(context).<ekran>_<eleman>` — bkz. [`mobile_flutter.md` §10.1](mobile_flutter.md) |
| **Hizmet ≠ pazarlama dili** | Ders hatırlatması bilgilendirir, kampanya duyurusu izin ister; ikisi aynı tonu paylaşmaz |

> **Bu kural otomatik denetlenir.** `mobile/test/l10n/localization_test.dart` hem ARB değerlerini hem
> **tüm `lib/**` kaynak dosyalarını** tarar; bozuk yazım bulursa test kırılır. Yani düzeltilen bir metin
> geri gelemez. Kontrol listesi kesin hataları içerir ("Devam", "Kaydet" gibi zaten doğru yazımlar hariç)
> ve kelime **başı** sınırıyla eşleşir — "rozet" içindeki "ozet" yanlış alarm üretmez.

---

*UX Kuralları | Güncelleme: 2026-11-29 (§3 yazma sayfası: kayıt uyarısı ele alınana kadar kalır, kaydırma taslağı bırakır, açan ekran kapanırken bekleyen kayıt gönderilir) · 2026-11-28 (§3 kendiliğinden kaydeden tam ekran yazma sayfası) · 2026-11-27 (sistem geri asla engellenmez; başlık düğmeleri aynı ekranı tekrar itmez; kök durum çubuğu koyu) · 2026-11-17 (hata sonrası kayıt tekrarında form verisini koruma) · 2026-09-05 (P13 Task 6 / D-19+D-20: §8 metin dili ve yazım kuralı — eksiksiz Türkçe, ARB'den metin, otomatik denetim) · 2026-06-27*

*Güncelleme: 2026-11-16 — P18 T4 mobil para ve idempotency.*

### Cursor ile liste devamı (P19 Task 7)

Ödev ve bildirim merkezinde ilk sayfa 50 kayıttır (çalışma geçmişi 2026-11-28'den beri ay bazında tam yüklenir, sonsuz kaydırmaz); aşağı kaydırınca devam eder. Notlarım (`/study/notes`) 2026-11-28'den (N2) beri sayfalamaz: mobil tüm notları bir kerede yükler ve son düzenlemeye göre gruplar (backend `/notes` ucu hâlâ cursor ile sayfalar; mobil sayfaları sırayla okur). Kısa ilk sayfa görünümü doldurur. Devam hatası yüklenmiş satırları silmez, yeniden deneme aynı cursor'u kullanır; hata varken otomatik tekrar döngüsü kurulmaz. Yenileme/filtre değişimi cursor'u ve istek neslini sıfırlar; gecikmiş eski sonuç atılır. Öğretmen ödev özet/filtre sayıları yalnız yüklenen kayıtlar içindir ve bu kapsam etiketle görünürdür. Genel öğretmen panelinin toplamı ise bütün sayfalardan gelir.

*Güncelleme: 2026-11-28 — çalışma geçmişi ay bazında yüklenir (G3) · 2026-11-16 — P19 Task 7.*

## P20 T1 — gerçek veri ve kullanılabilir eylem

Gerçek kaynağı olmayan kullanıcı sayısı, puan, hedef ve konu hâkimiyeti gösterilmez. Başlangıç/yükleme hatası örnek profil üretmez. Öğrenci ana sayfasında ödev okuma hatası gerçek hata ve tekrar deneme sunar; başarılı boş sonuç ayrı boş durumdur. Çalışmayan profil/veli/gizlilik/abonelik yer tutucuları ve satın alma/gelecek Premium vaatleri gizlidir. Test/katalog kayıtlarına ders adı eşleşmesiyle oluşum ilişkisi atfedilmez; genel gerçek erişimler korunur. Statik geliştirme önizlemelerinin rotaları yalnız debug derlemesinde bulunur.

## Önbellekteki veri ve çıkış (P20 T3)

Bağlantı kurulamadığında son kaydedilen veri kullanılıyorsa uygulama kökünde `StaleDataBanner` görünür; kayıt tarihi/saati yerel biçimde, metin tr/en ARB'den gelir. Uyarı liste/detay/form tüketicilerinin tamamını kapsar; en eski kullanılan kaydın zamanı gösterilir. İlgili sorgular başarıyla tazelenince veya çıkışta kapanır; yalnız ekran değiştirmek eski veri bilgisini gizlemez. HTTP 403/500, iptal veya sertifika hatası önbellek başarısı gibi gösterilmez. Çıkış/hesap değişimi bildirim rozetini, üyelik/premium kararını ve kişisel önbelleği temizler.

*Güncelleme: 2026-11-16 — P20 Task 3.*

## P20 Task 4 — Ön plan tazeleme

Ön plan push yalnız ilgili veriyi tazeler, kullanıcıyı başka ekrana götürmez. Görünür sohbet 10sn aralıkla ve push geldiğinde güncellenir; mevcut geçmiş/taslaklar korunur, tazeleme ekranı yükleme görünümüne döndürmez. Ekran üstüne başka rota açılması veya uygulamanın arka plana geçmesi poll’u durdurur. Dönüşte anında tazelenir; çıkışta önceki oturum verisi yeniden gösterilmez.

Güncelleme: 2026-11-16


### P20 Task 5 — Yaşam döngüsü ve gönderim süresi

Ekran kapandıktan sonra tamamlanan işlemler o ekranın durumunu güncellemez. PDF indirmesi sürerken rapordan çıkıldıysa uygulama sonradan dosya görüntüleyiciyi açmaz. Oturum geri yükleme bir istisnayla sonuçlandığında yükleniyor ekranında kalınmaz; giriş durumuna geçilir. Dosya/form gönderiminde her deneme en fazla 120 saniye gönderim süresi kullanır; bu toplam işlem süresi değildir (bağlantı, yanıt ve izinli tekrarlar ayrıdır).

Güncelleme: 2026-11-16

## 16 Kasım 2026 — Taslak incelemesi düzeltmeleri

Öğretmen menüsü Ana sayfa / Program / Öğrenciler / Finans / Diğer'dir. Program'da Takvim ve Dersler, kendi durumlarını koruyarak değişir; yeniden görünürken veri tazelenir. `/scheduling` ve `/lesson-sessions?create=1` bağlantıları korunur. Ders oluşturma bağlantısı verinin yüklenmesini bekler ve formu sağlayıcı kapsamı içinden açar.

Öğrenci detayının üç hızlı eylemi sekmelerin üstündedir. Dar alanda/büyük yazıda düğmeler dikey dizilir ve tam etiketleri okunur. Diğer'de mevcut Ödevler ekranına doğrudan giriş vardır. Font uygulamaya gömülüdür; internet veya sistem fontuna bağlı görünüm yoktur.

Güncelleme: 2026-11-16

## 16 Kasım 2026 — Ekran onarımı

Finansal metrikler para birimi dahil gösterilir; üç noktayla bilgi kaybı yapılmaz. Eksik ders/not payload’ı örnek içerik üretmez. Kaydedilemeyen takipte mevcut ödevler ve neden gösterilir; yüklenmemiş yerel dosya paylaşıldı sayılmaz.

## P21 T1 — Davet ve profil oluşturma

Davet, mevcut öğrenciyi seçtikten sonra gerçek API koduyla oluşturulur. Kodun süresi gösterilir; paylaşımın kapanması teslim edildi anlamına gelmez. İptal ayrı teyit ister; arşivleme ile karıştırılmaz. Kodla katılım başarısızsa form sayfası açık kalır (öğrenci tarafı 2026-11-28'den beri tam sayfa). İlk öğretmen formu yalnız alanın gerçek not-found yanıtında açılır; ağ/500 cevabı kullanıcıyı yeni profil oluşturmaya yönlendirmez.

Güncelleme: 2026-11-16

## P21 Task 2 — Veli erişimi ve kendi profil formu

Veli bağı onay/ret/kaldır eylemleri açık teyit ister. Kod paylaşımı bağ kurma yetkisini verir; ekranda bunun açıklaması ve yenilemenin eski kodu iptal ettiği bilgisi vardır. Geçmiş bağlar gizlenmez, durumları çevrilir. Form mevcut sunucu değerlerini yükler; yazma hatası başarı sayılmaz ve ekranı kapatmaz. Öğrenci üyelik girişi gerçek üyelik ekranına gider; yükleme hatasında sabit Premium/Free rozeti yoktur.

Güncelleme: 2026-11-16


## P21 Task 3 — Veli katılımı ve panel

Veli çocuk bağlama satır içi sekiz karakter kod kartıdır. Pending ayrı, Rejected/Revoked geçmiştedir; yalnız Approved panel açar. Çalışma görünmüyorsa neden uydurulmaz. Profilde bildirim tercihleri ve gelen kutusu ayrı etiket/rotalardır. tr/en ekran metinleri ve dar görünüm testleri uygulanır.

Güncelleme: 2026-11-16


## P21 Task 4 — Öğretmen takvim işlemleri

Tatil formu liste/oluştur/sil içerir; silme teyitlidir. Tüm gün bitişi hariçtir ve etikette açıklanır. Oluşum ertelemesinde kapsam seçimi zorunludur; tatil aşımı ayrıca teyit edilir. Çakışma ve ağ hataları görünür kalır. Toplantı dokunmayla açılır; kopyala düğmesi veya uzun basmayla kopyalanır.

Güncelleme: 2026-11-17

### P21 T5 — Mutabakat ve arşiv

Ödedim yalnız beyan açar; öğretmen teyidi olmadan tahsilat gösterilmez. Tutar ve ISO para birimi seçilen kayda bağlıdır. Bekleyen/onaylı durum sunucudan okunur, okuma hatasında gönderim kapanır; 409 başarıya çevrilmez. Para özetleri farklı birimleri birleştirmez ve son 20 kayıt sınırı görünürdür. Arşiv/geri alma teyitlidir; profil aktifliği ayrı tutulur, arşivli bağda yeni ders/ödeme/veli daveti sunulmaz.


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğrenci öğretmen dersini doğrudan iptal etmez: gerekçeli erteleme veya iptal talebi gönderir, Pending/Accepted/Rejected görünür. Pending varken aynı oluşuma yeni işlem kapalıdır. Eski seri linkinde oluşum bulunamazsa Takvimden seç yönlendirmesi gösterilir. Öğretmen kabulde türü görür; iptal ücret seçimi varsayılan kapalıdır ve teyit ister.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Hesap silme açık teyit ister; sunucunun talep ve planlanan tarihleri yerel saatte gösterilir. Tekrar talep bekleme süresini sıfırlamaz; bekleyen talep iptal edilebilir. Kayıtta amaç kutuları kapalıdır; aydınlatma onay kutusu değildir. Taslak metin okunabilir sayfada sürümüyle açılır. Paylaşım başarısızsa kayıt başarısı geri alınmış gibi gösterilmez; Gizlilik ekranında ayrı hata ve yeniden deneme vardır.

Güncelleme: 2026-11-17


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.


## P21 T9 — Üç rol kapanış doğrulaması

Güncelleme: 2026-11-17

Gerçek PostgreSQL/Redis HTTP senaryosu: öğretmen profili → öğrenci daveti/kodla claim ve kanonik profil → öğrencinin koduyla veli doğrudan Approved → seçili tekrar oluşumundan tamamlanan ders/tek ücret → veli Ödedim → öğretmen onayı/tek tahsilat (tekrar onay 409). Ayrı senaryoda öğretmenin kayıtlı veli bağı Pending gelir; öğrenci onay/ret/iptal eder, iptal sonrası panel ve yeni mesaj 403 olur, sohbet geçmişi okunur. Davet kodu ve bağ kimlikleri API yanıtından alınır. T6 testleri kaynak erişimi, orijinal oluşum ve öğretmen onaylı erteleme/iptali kapsar.

Mobil gerçek router/cubit ağacında üç rolün davet, Velim, takvim, ödeme, talep, sohbet ve hesap girişleri; çıkışta önbellek/bildirim temizliği doğrulandı. Kayıt ekranından girişe geçiş seçilen öğrenci/veli rolünü korur. Bu fake testleri gerçek cihaz kanıtı değildir. Hukuk/yayın onayı P27, fiziksel cihaz/FCM ve mağaza işleri P25, IAP P28 açıktır. İsteğe bağlı paylaşım olmadan kayıt açılır; öğrenci dersi doğrudan iptal edemez.


## Alt menü — seçili sekme kuralı (S2)

Güncelleme: 2026-11-26

Üç rolün alt menüsü ortak `S2NavBar`'dır: düz beyaz çubuk, üstte 1px çizgi, tüm etiketler görünür (11px). Seçili sekme dolu ikon + `primary` + 700 ağırlık + üstte 28×2px çizgi ile belirtilir; diğerleri çizgi ikon + `navInactive` + 500. Hap, gölge, yüzen buton yoktur. Seçili sekmeye dokunmak hiçbir şey yapmaz; diğerleri `context.go` ile gider. Sekme setleri sabittir (öğretmen 5, öğrenci 4, veli 4).

Güncelleme: 2026-11-26 — itilen ekranlarda başlık/geri kuralı (Task 3).

Güncelleme: 2026-11-27 — Bottom Navigation maddesi S2'ye hizalandı.

Güncelleme: 2026-11-27 — Son inceleme düzeltmeleri: sistem geri engellenmez (Ders Detayı `PopScope` kaldırıldı, çağıranlar dönüşte yenilenir), başlık düğmeleri aynı ekranı ikinci kez itmez, kök durum çubuğu stili koyu.

## Performans sekmesi (PF1-B)

Güncelleme: 2026-11-29

- **Tek soru, başlıksız bölümler:** ekran "hangi derste nasılım?" sorusuna cevap verir; sayfa ve bölüm başlığı yoktur. Dönem düğmesi (Bu hafta / Bu ay) yalnız çalışma süresini ve genel özeti değiştirir; net grafikleri dönemden bağımsızdır.
- **Ders kartları:** aynı anda tek kart açık kalır. Açılan kartın başlığı ekranın üstünde kalırsa görünür yere kaydırılır; zaten görünüyorsa ekran oynamaz.
- **Netler karıştırılmaz:** farklı testlerin (konu testi, branş denemesi, genel deneme) neti tek ortalamada birleştirilmez. Ortak ölçü **net oranı**dır (her testin net / soru oranının ortalaması); net grafiği her zaman tek bir seriyi (ders + tür + konu) çizer.
- **Dönüşte sessiz tazeleme:** alt ekrandan dönünce ve aşağı çekince sayfa yükleme görünümüne dönmeden yenilenir; hata olursa eldeki veri kalır ve mesaj snackbar'da gösterilir. Dönüşte seri / sonuç seçimi sıfırlanır ki yeni girilen sonuç görünsün.
- **Eylemsiz ekran olmaz:** dönemde gösterilecek ders kartı yoksa "Çalışmaya başla" ve "Test sonucu gir" özetin altında sunulur.
- **Ücretsiz üyelikte 30 gün:** liste son 30 günle sınırlı olduğu için "hiç test girmedin" denmez; "son 30 günde test yok" denir ve 30 gün notu + Plus bağlantısı gösterilir. Not yalnız üyelik gerçekten yüklenmiş ve ücretsizse çıkar.
- **Dar ekran / büyük yazı:** ders adı ile süre iki satıra iner, iki eylem alt alta dizilir, grafik 44px aralıkla sığan en yeni sonuçları çizer (360 genişlikten itibaren altı sonucun tamamı).

Güncelleme: 2026-12-02 — Çocuklarım ÇK1: veli "Çocuk ekle" tam sayfa itilen rota (`/parent/children/add`); dönüşte Çocuklarım koşulsuz yenilenir.
Güncelleme: 2026-11-28 — Öğretmenlerim Ö1: kodla katıl diyaloğundaki `canPop: !saving` istisnası kalktı; öğretmen ayrıntısı ve "Öğretmen ekle" tam sayfa itilen rotalar, dönüşte liste yenilenir.

Güncelleme: 2026-11-28 — §3: kendiliğinden kaydeden tam ekran yazma sayfası (Notlarım N2).

Güncelleme: 2026-11-28 — Cursor listesi maddesi: Notlarım artık sayfalamıyor (N2).

Güncelleme: 2026-11-29 — §3 yazma sayfası: "Son değişiklikler kaydedilemedi." uyarısı ele alınana kadar kalır; kaydırma taslağı bırakır; liste kapanırken bekleyen kayıt gönderilir.

## Öğrenci Ödevlerim (ÖD2, 2026-11-29)

- Liste son güne göre gruplanır; geçmiş son gün kırmızı başlık/karo ile, "Bu hafta" bugünden Pazar'a kadar. Biten ödevler katlanır bölümdedir (varsayılan kapalı).
- Ödeve dokununca **tam sayfa** detay açılır (push); uygulama içi geri düğmesi yoktur, sistem geri / iOS kaydırma kullanılır. Detaydan dönünce liste sessizce yenilenir.
- İşlemler backend geçiş tablosuna göre gösterilir: düzeltme istenen ödevde dosyasız tamamlama düğmesi **yoktur**; teslim edilmiş ödevde yükle/tamamla çifti yoktur, yalnız "Yeni dosya gönder" (dosyasız bitirilmişse "Dosya ekle").
- **ÖDD1 (2026-12-02):** detayda alt sabit çubuk yoktur; işlemler 3 adımlı durum kartının içindedir (durumun hemen altında). Mesaj düğmesi ödev kartındadır ve her durumda görünür. Teslim geçmişi ("Teslimlerin") varsayılan katlıdır; son sürümün öğretmen notu durum kartında, eski sürümlerin notu geçmiş satırında gösterilir (aynı not iki yerde tekrarlanmaz).
- Geri alınamayan dosyasız "Bitirdim" K6 tarzı alttan onay ister ([Vazgeç] lacivert / [Bitirdim] çerçeveli).
- Dosya seçildikten sonra hemen gönderilmez: işlemlerin yerinde ad + boyut görünür, 10 MB üstünde Teslim et kapalıdır, son gün geçtiyse geç teslim uyarısı çıkar; gönderim "Teslim et" ile yapılır.

Güncelleme: 2026-12-02 — ÖDD1 detay kuralları (önceki: 2026-11-29)

## Veli Ödevler (VÖ1, 2026-12-03)

- Ödev ayrıntısı **yerinde** açılır (tam sayfa değil): satıra dokununca altında açılır, aynı anda tek satır açık; ikinci dokunuş kapatır. Veli yalnız okur, işlem düğmesi yoktur.
- Gruplar: Gecikti · Bu hafta (0–3 gün) · Sonra · Tarihsiz · Öğretmende; onaylananlar ayrı katlı kartta (varsayılan kapalı, son 30 gün). Bu "Bu hafta" tanımı öğrenci ÖD2'den (bugünden Pazar'a) bilerek farklıdır.
- Göreli gün etiketi (sağdaki "Yarın", "6 gün var") dar kartta (< 330 px) veya büyük yazı ölçeğinde (> 1.15) başlığın altına iner; başlık tek kelimelik sütuna sıkışmaz.
- Çocuk değiştirilince açık satır ve katlı bölüm sıfırlanır.

## Derslerim — kart eylemi ve ekle düğmesi (2026-11-28)

- Kart eylemleri (Başla/Düzenle/Sil) alttan seçenek sayfası veya açılır menü yerine **kartın içinde yerinde** açılır.
- Listeyi örten yüzen "ekle" düğmesi yerine, listenin altında **satır içi tam genişlik** ekle düğmesi kullanılır (Derslerim).
- Ders formu: taze formda boş ders adı hatası ("Ders adını yaz.") kullanıcı o alanı değiştirmeden kırmızı gösterilmez; Kaydet yine pasif kalır. Diğer doğrulama hataları hemen görünür.
- Ders formu: kayıt sürerken × düğmesi pasiftir ama **sistem geri engellenmez** (`PopScope` yok; yanıt `mounted` denetimiyle karşılanır).
- Görünüm modu (Takvim/Liste) "Bugün" ile değişmez.

Güncelleme: 2026-11-28

## Onaylı rıza anahtarı deseni

Bir kişiye (veli/öğretmen) veri açan anahtar, o kişinin iki anahtarı da kapalıyken açılıyorsa doğrudan değişmez: alttan onay sayfası çıkar (başlık, ne açılacağı, "Açık rıza metnini oku", Vazgeç / Onaylıyorum). Yalnız Onaylıyorum değişikliği uygular; Vazgeç hiçbir şey değiştirmez. Kişinin zaten açık anahtarı varsa ikinci anahtar ve her kapatma onaysız, hemen kaydedilir. Sonuç koyu bildirimle söylenir ("Paylaşım açıldı", "Paylaşım güncellendi", son anahtar kapanınca "… paylaşım kapandı"). Saf mantık `toggleSharing`, ortak bileşen `StudySharingCard`.

Anahtarlar **iyimser değildir**: dokunuş PUT'u başlatır, anahtar kayıt ve yeniden yükleme bittikten sonra döner; bildirim yalnız başarılı kayıttan sonra gösterilir, hata kırmızı bildirimdir. Bilinçli karardır: rıza taşıyan bir anahtar sunucudaki gerçeği göstermelidir. Kayıt sürerken kart yok edilirse (sayfadan çıkış) sonuç sessizce yok sayılır.

Güncelleme: 2026-11-28

## Yerinde düzenleme kartı (Hedefler)

Kısa bir değer (hedef süre, hedef net) ayrı form sayfasında değil, kartın kendisinde düzenlenir: kalem kartı açar, kartın kalemi ve ilerleme satırı gizlenir, altında −/+ adımlayıcı (sınırda düğme pasif; değer elle yazılmaz), ipucu ve iki sütun Vazgeç / Kaydet görünür. Sayfada aynı anda tek düzenleyici açıktır; başka bir kalem açık olanı kaydetmeden kapatır, Vazgeç hiçbir şey değiştirmez. Kaydet sürerken düğmeler pasiftir. Başarı koyu bildirimle (tasarım onaylı `textPrimary` zemin, ortalı metin) söylenir ve kart kapanır; hata kırmızı bildirimle söylenir, düzenleyici ve taslak açık kalır. Kayıt isteği düzenlenmeyen alanları kayıtlı değerleriyle aynen gönderir.

Güncelleme: 2026-11-28

Güncelleme: 2026-12-02 — §2: birbirine bağlı iki ekranda döngü kurulmaz (Üyelik ↔ Plus'a geç, `?from=membership` → pop).

Güncelleme: 2026-12-03 — Veli Ödevler VÖ1: yerinde açılan salt okunur ayrıntı, gruplar, dar ekranda göreli gün yerleşimi.

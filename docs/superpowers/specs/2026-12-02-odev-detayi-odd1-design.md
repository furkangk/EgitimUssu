# Öğrenci ödev detayı — ÖDD1 "Durum yolu" (tasarım)

**Tarih:** 2026-12-02 · **Durum:** Onaylandı ("ÖDD1 beğendim, ana tuvale ve koda uygula")
**Tasarım kaynağı:** öneri tuvali `odevdetay` sayfası, `OdevDetayAdim` çerçevesi; ana tuval `StudentAssignments.dc.html` (tam sayfa ödev bölümü) + `StudentAssignmentDetail.dc.html`.
**Önceki sürüm:** ÖD2 detayı (`docs/superpowers/specs/2026-11-29-odevlerim-od2-design.md`). Liste ekranı değişmez.

## 1. Amaç

Ödev detayında "ne istendi" ile "sıra kimde, şimdi ne yapmalıyım" ayrı iki kartta okunsun; işlemler alt sabit çubuktan çıkıp durum kartının içine girsin; teslim geçmişi varsayılan olarak katlı dursun.

## 2. Ekran yapısı (yukarıdan aşağı)

`RoleScaffold` (1D başlık), uygulama içi geri yok (sistem geri). Tek `ListView`, alt sabit çubuk **yok**.

1. **Ödev kartı** (`AssignmentBox`, padding 16):
   - Satır: ders hapı (öğretmen branşı; yoksa hap yok) · öğretmen adı (yoksa "Öğretmenin") · sağda 44×44 mesaj düğmesi (`assignment-message`, etiket "{öğretmen} ile mesajlaş"). Mesaj düğmesi her durumda görünür.
   - Başlık 20/800 (başlık semantiği), açıklama 15/23 (boşsa "Öğretmenin açıklama yazmadı." gri), "Verildi: 20 Kasım" (`createdOnUtc` varsa).
2. **Durum kartı** (`AssignmentBox`, padding 16):
   - **Adım yolu** (İptal'de yok): 3 yuvarlak (28px) + aralarında çizgi + altında etiketler. Etiketler: 1. "Teslim et" (düzeltmede "Düzeltme") · 2. "Öğretmen bakıyor" · 3. "Onaylandı".
     - Yapılacak: [şimdi, sırada, sırada]; Öğretmende (`InProgress`/`Completed`): [bitti, şimdi, sırada]; Onaylandı: [bitti, bitti, bitti].
     - "Şimdi" rengi: düzeltme → `warningText`; bekleyen ve son güne ≤1 gün (gecikmiş dahil) → `errorText`; diğer bekleyen → `primary`; öğretmende → `infoText`. Bitti: `primaryLight` zemin + `primary` tik (onaylıda `successSurface` + `successText`). Sırada: beyaz, `dashedBorder` halka, `navInactive` rakam.
     - Ekran okuyucu: liste "Ödevin adımları"; her adım "{etiket}, {tamamlandı|şu an burada|sırada}".
   - Ayraç, sonra **durum satırı** (canlı bölge): başlık 18/800 renkli + alt metin 13.5 `textBody`; onaylı ve puanlıysa sağda 60×60 puan karosu ("85" / "puan").

     | Durum | Başlık (renk) | Alt metin |
     |---|---|---|
     | Düzeltme | Düzeltme istendi (warningText) | "{28 Kasım Cumartesi} gün sonuna kadar yeni çözümünü yükle." / "Yeni çözümünü yükle." |
     | Tarihsiz | Son tarih yok (primary) | Öğretmenin bu ödeve son gün belirlemedi. |
     | Gecikti | N gün gecikti (errorText) | Son gün: {gün}. Hâlâ teslim edebilirsin. |
     | Bugün / Yarın | Bugün son gün / Yarın son gün (errorText) | Gün sonuna kadar teslim et. / {gün}, gün sonuna kadar. |
     | Sonra | Son gün {28 Kasım} (primary) | {Cumartesi}, gün sonuna kadar · N gün var |
     | InProgress | Öğretmen bakıyor (infoText) | **Yeni:** "Teslim: {24 Kas 21:10}. {öğretmen} değerlendirince sonucu burada görürsün." |
     | Completed | Öğretmen bakıyor (infoText) | **Yeni:** "Dosya eklemeden bitirdin: {damga}. İstersen yine dosya ekleyebilirsin." |
     | Approved | Onaylandı (successText) | "{öğretmen} · {gradedOnUtc damgası}" (puan yoksa yalnız öğretmen) |
     | Cancelled | İptal edildi (textBody) | Öğretmenin bu ödevi iptal etti. |

   - **Öğretmenin notu** (yalnız düzeltme ve onayda, metin varsa): 32px beyaz avatar (ad baş harfleri, ad yoksa kişi ikonu) + "{öğretmen} düzeltme istedi" / "{öğretmen} onayladı" + alıntı. Zemin `warningSurfaceStrong` / `successSurface`. Düzeltmede metin `teacherFeedback`, yoksa son sürümün geri bildirimi.
   - **İşlemler** (backend geçiş tablosu, ÖD2 ile aynı kurallar):
     - Pending: [Çözüm yükle (dolu, geniş)] [Bitirdim (çerçeveli)] — Bitirdim alttan onay ister.
     - ReturnedForRevision: [Yeni çözüm yükle] (dosyasız bitirme yok).
     - InProgress: [Yeni dosya gönder] (çerçeveli); Completed: aynı düğme "**Dosya ekle**".
     - Approved / Cancelled: işlem yok (mesaj düğmesi ödev kartında).
   - Dosya seçilince işlemlerin yerine **dosya paneli** aynı kartta: ad, "{boyut} · en çok 10 MB", 10 MB üstü kırmızı uyarı (Teslim et kapalı) ya da geç teslim uyarısı, [Vazgeç] [Teslim et].
3. **Teslimlerin** (sürüm varsa; `effectiveVersions`): katlı başlık satırı (56px, "Teslimlerin" + sayı hapı + ok, `assignment-history`). Açılınca en yeni önce satırlar: 36px "N." karosu, dosya adı (+ " · boyut"), yoksa "Dosya eklemeden bitirdin"; alt satırda damga + "Geç teslim" hapı; dosya varsa 44px aç/indir düğmesi. **Son olmayan** sürümün geri bildirimi satırın altında "Düzeltme istedi: …" alıntısıyla (son sürümün notu zaten durum kartında).

## 3. Kalkanlar

ÖD2'deki tarih karosu + durum bandı, "Ödev" ve "Teslim geçmişi" kart etiketleri, zaman çizelgesi ("Sıra sende", "Öğretmen bakıyor" uç olayları), alt sabit çubuk ve geniş "Öğretmenine yaz" düğmesi. `timelineEvents` mantığı silinir; boşa çıkan ARB anahtarları silinir.

## 4. Veri ve maliyet

Yalnız mobil. Backend ve modeller değişmez; ÖD2'nin eklediği alanlar (`teacherUserId`, `submissionVersions`, `gradedOnUtc` …) yeterli. Düzeltme isteğinin zamanı backend'de yok (gösterilmez); onay zamanı yalnız puanlandıysa var.

## 5. Bilinen ödünleşim

İşlemler kaydırılan içeriğin içinde: açıklaması çok uzun ödevde küçük ekranda "Çözüm yükle" ilk ekranın altında kalabilir (kullanıcı ÖDD1'i bu hâliyle seçti).

Not (gözden geçirme): öğrenciye onay/düzeltme bildirimi gönderen işleyici yok (yalnız son gün yaklaştı / kaçırıldı), bu yüzden metin bildirim vaat etmez.

*Güncelleme: 2026-12-02*

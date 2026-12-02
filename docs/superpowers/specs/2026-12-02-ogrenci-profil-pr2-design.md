# Öğrenci · Profil PR2 — tasarım

**Tarih:** 2026-12-02 · **Durum:** Onaylandı ("pr2 güzel koda ve tuvale uygula")
**Tuval:** öneri tuvali `profil` sayfası (PR2 · `ProfilKisiler`), ana tuval `StudentProfile.dc.html`.
**Rota:** `/student/profile` (değişmez, alt menüde Profil sekmesi). Giriş: alt menü ve 1D başlıktaki avatar.

## Neden

Mevcut ekran 1D başlıktaki ad/sınıfı tekrar eden bir kart, altı istatistik karosu ve on satırlık düz bir "Ayarlar" listesi.
İstatistikler yanıltıcı: "Toplam net" farklı türdeki testlerin netini topluyor; toplam süre ve deneme sayısı Ücretsiz
üyelikte son 30 güne kırpılan listelerden hesaplanıyor. "Hedef ekle" satırı hedef eklemiyor, Hedefler ekranını açıyor
(Çalışma'daki Hedeflerim kısayoluyla aynı). Bekleyen veli talebi profilde görünmüyor.

## Ekran

1D başlık (`RoleScaffold`), S2 alt menü (Profil seçili), uygulama içi geri yok, sayfa başlığı ve bölüm başlıkları yok.
Aşağı çekince yenilenir.

1. **Hedef kartı** (beyaz kart, köşe 16, yumuşak gölge):
   - Üst satır: 56px hedef sınav karosu (lacivert zemin, beyaz kısa ad: LGS/TYT/AYT/YDS/Okul/Diğer; seçilmemişse
     `tabBackground` zemin + "?"), yanında küçük etiket ("Hedefin" ya da "Hedef sınavın seçilmedi") ve hedef metni
     (16/800). Hedef metni boşsa: sınav da yoksa "Hedef sınavını ve hedefini ekle", sınav varsa "Hedefini ekle".
     Sağda 44px kalem düğmesi → `/student/profile/edit`; dönünce sayfa yenilenir.
   - Üç sütun: **Serin** (alev ikonu + "{n} gün"), **En uzun seri** ("{n} gün"), **Çalıştığın gün** ("{n}").
     Kaynak yalnız `getStreak` (ömür boyu değerler, üyelikle kırpılmaz).
   - Rozet satırı: amber ikon + "{kazanılan} / {toplam} rozet kazandın" + amber ilerleme çubuğu + ok →
     `/study/achievements?studentId=`.
2. **Kişiler kartı:**
   - Yatay kaydırılan kişi şeridi: önce öğretmenler (ad sırasıyla), sonra onaylı veliler, en sonda bekleyen veli talepleri;
     şeridin sonunda kesikli "+ Ekle". Her kişi: 52px avatar, kısa ad ("Ayşe K."), altında küçük satır
     (öğretmende branş, branş yoksa "Öğretmen"; velide "Velin"; bekleyende amber "Onay bekliyor").
     - Öğretmen → tam sayfa öğretmen ayrıntısı (`/student/teacher/:id?studentId=`, `extra` = `MyTeacher`).
     - Onaylı veli → `/student/parents`.
     - Bekleyen veli (amber halka + amber nokta) → alttan sayfa: "{ad} velin olmak istiyor", açıklama ("Onaylarsan
       derslerini ve ödevlerini görür; çalışma süren ve deneme sonuçların Gizlilik'teki seçimlerine göre paylaşılır. …"),
       [Reddet] [Onayla]. Onay/ret `ParentRepository.approveLink/rejectLink`; sonra bağlar yeniden okunur ve bildirim:
       "{ad} artık velin." / "Veli talebi reddedildi.". Hata mesajı bildirim olarak çıkar.
     - "+ Ekle" → alttan sayfa "Kimi eklemek istiyorsun?": **Öğretmen ekle** (→ `/student/teacher/join`),
       **Veli davet et** (→ `/student/parents`, davet kodu orada üretilir). Dönünce sayfa yenilenir.
   - Hiç öğretmen ve veli yoksa şerit yerine: "Öğretmenin ve velin burada görünür." + iki kesikli düğme
     (Öğretmen ekle / Veli davet et).
   - Alt satır **Mesajlar** → `/messages`; okunmamış varsa lacivert "{n} yeni" hapı.
3. **Ayar karoları** (2×2, beyaz, köşe 16, en az 84px): Üyeliğim (alt satır: Premium'da "Plus üyesin", Ücretsiz'de
   "Ücretsiz · Plus'a geç", üyelik bilinmiyorsa "Haklarını gör") → `/membership`; Bildirimler ("Ders, ödev, özet") →
   `/settings/notifications`; Gizlilik ("Kim neyi görür") → `/settings/privacy`; Hesap ("E-posta ve şifre") →
   `/account-info`.
4. **Çıkış yap** satırı (kırmızı) → K6 tarzı alttan onay: "Çıkış yapılsın mı?" · "Yeniden girmek için e-posta adresin ve
   şifren gerekir." · [Vazgeç] lacivert / [Çıkış yap] kırmızı çerçeveli.

Kalkanlar: profil kahraman kartı, 6 istatistik karosu, "Rozetler / Ayarlar" bölüm başlıkları, Velim/Öğretmenlerim/
Mesajlar/Hedef ekle satırları (kişiler kartına ve Çalışma kısayoluna taşındı).

## Veri

Backend değişmez. Paralel yükleme:
- Zorunlu (hata → tam sayfa hata görünümü): `StudentRepository.getByUser`, `StudyRepository.getStreak`,
  `StudyRepository.getAchievements`.
- En iyi çaba (hata → o parça gizlenir, sayfa açılır): öğretmenler `loadMyTeachers` (Ö1 ile aynı), veli bağları
  `ParentRepository.listStudentLinks` (yalnız Approved + Pending), okunmamış toplamı
  `MessagingRepository.conversations(skip: 0, take: 50)` → `unreadCount` toplamı. Öğretmen ya da veli okunamadıysa
  kişi ve boş durum gösterilmez (yanlış "kimse yok" demesin), şeritte yalnız "+ Ekle" kalır; Mesajlar satırı her zaman var.
- Öğretmen ayrıntısından ve öğretmen katılımından dönüşte öğrenci kimliği oturumdan yeniden çözülür (katılım profilleri
  birleştirebilir; Ö1 listesiyle aynı kural).
- Üyelik `MembershipCubit` durumundan (sağlayıcı yoksa ya da yüklenmediyse "Haklarını gör").
- `listSessions` / `listTests` artık çağrılmaz.

## Kararlarım

- Kişi şeridi sırası: öğretmenler → onaylı veliler → bekleyen talepler (en sonda ama amber halkayla göze çarpar).
- Veli talebi onay/reddi sayfada yapılır; geri çekme (revoke) yalnız Velilerim ekranında kalır.
- Kalem düğmesi mevcut "Profili düzenle" formunu açar; form bu işte değişmez.
- Hedef sınav kısa adları: None → "?", School → "Okul", Other → "Diğer", diğerleri olduğu gibi.
- Yeni dosyalar `features/study/presentation/profile/` altında (sayfaya özel; ortak widget değil).

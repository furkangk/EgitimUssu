# Rol başlığı (1D), alt menü (S2), Çalışma (Ç7) ve Kronometre (K6) — Tasarım

> Tarih: 2026-11-26 · Kaynak: claude.ai Design tuvalleri (kullanıcı görerek onayladı)
> - Ana ekran tuvali: https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG (`OgrenciBaslik/OgretmenBaslik/VeliBaslik`, `OgrenciMenu/OgretmenMenu/VeliMenu`, `StudentHome`, `StudyTimer`)
> - Öneri tuvali: https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5 (Ç7 = `CalismaHaftaAkis`, K6 = `KronoOyna3`, oynatılabilir)
> Program dışı iş (Olgunlaştırma P15–P29 kapsamında değil). Dal: `feat/p22-siniflar` (kullanıcı kararı).

## 0. Kapsam

Üç rolün (öğretmen, öğrenci, veli) **oturum açılmış tüm ekranları**: yeni üst başlık (1D) + yeni alt menü (S2). Öğrenci **Çalışma** sekmesi gövdesi (Ç7) ve **Kronometre** ekranı (K6). Giriş/kayıt/şifre ekranlarına dokunulmaz (oturum yok). Admin ekranları kapsam dışı. Backend değişikliği yok (haftalık gün gün veri `GET /api/study/students/{id}/weekly-summary` → `perDay` ile zaten var).

## 1. Rol başlığı (1D)

Lacivert panel, tüm ekranların en üstünde (status bar alanı dahil panel rengi).

| Öğe | Değer |
|---|---|
| Zemin | `#082B4F`, alt köşeler 28px, içerik yüksekliği 100px (+ üst güvenli alan) |
| İç boşluk | sol 20, üst 18, sağ 16, alt 22; öğeler arası 14 (veli 10) |
| Avatar | 60px daire, 3px beyaz halka; foto varsa foto, yoksa siluet (zemin `#DCE6F2`, figür `#8FA6C1`). Dokununca rolün profil ekranı |
| Ad | 19px / 800 / beyaz, tek satır, taşarsa `…` |
| Haplar | ad altında 8px; yükseklik 24, yatay iç boşluk 10, tam yuvarlak, zemin `#163E66`, yazı `#DCE6F2` 12/600, aralık 6, satır kaydırır |
| Eylem düğmeleri | 44×44, köşe 14, zemin `#163E66`, beyaz 20px çizgi ikon |
| Bildirim zili | her zaman en sağda; okunmamış > 0 ise sağ üstte amber rozet (zemin `#FFB84D`, yazı `#2A1A00` 10/800, 2px `#082B4F` kenar, `99+` sınırı); dokununca `/notifications` |

Haplar: **Öğretmen** = [branş (TeacherProfile.subject), "Öğretmen"] · **Öğrenci** = ["{n}. sınıf" (StudentProfile.gradeLevel), "Öğrenci"] · **Veli** = ["Veli", "{n} çocuk"]. Veri yüklenemezse yalnız rol hapı.
Veli başlığında zilden önce **Mesajlar** düğmesi (`/messages`) — veli alt menüsünde mesaj yok.

**Alt (itilen) ekranlar:** başlık sekme ekranlarıyla birebir aynıdır; eski "geri + sayfa adı" satırı (AppBar) kaldırılır. **Uygulama içi geri düğmesi yoktur** (kullanıcı kararı, 2026-11-26): geri dönüş telefonun kendi geri tuşu / hareketiyle yapılır (Android geri tuşu, iOS kenardan kaydırma). Sayfa adı görünür metin olarak gösterilmez; ekran okuyucuya `Semantics(header)` ile verilir. Eski AppBar eylemleri başlıktaki eylem düğmelerine taşınır (zilden önce, en fazla 2; fazlası gövdeye).

## 2. Alt menü (S2)

Düz beyaz çubuk, üstte 1px `#ECEFF3`; iç boşluk üst 10, yan 8, alt 22 (+ alt güvenli alan); tüm etiketler görünür 11px. **Seçili** sekme: dolu ikon + `#082B4F` + 700 ağırlık + üstte 28×2px lacivert çizgi. **Diğerleri:** çizgi ikon + `#6B7686` + 500. Gölge, hap, yüzen buton yok. İkon 23px. Sekme setleri değişmez:
- Öğretmen: Ana sayfa · Program · Öğrenciler · Finans · Diğer
- Öğrenci: Çalışma · Derslerim · Performans · Profil
- Veli: Ana Sayfa · Çocuklar · Bildirim · Profil

## 3. Öğrenci Çalışma sekmesi (Ç7)

Başlık (1D) → gövde (16px kenar, bölümler arası 20) → alt menü. **Bölüm başlığı yok** ("Hızlı erişim", "Yaklaşan …" kalkar).
1. **Hafta kartı** (beyaz, köşe 16, 1px `#E5E7EB`, yumuşak gölge, iç boşluk 14/16, öğeler arası 12):
   - Üst satır: "Bu hafta **{toplam}**" (13px, toplam 700 koyu; `3 sa 20 dk` biçimi) + sağda amber seri hapı ("{n} gün seri": zemin `#FFF3E0`, yazı `#9A5B00`, alev ikonu `#FFA726`).
   - 7 sütun çubuk (Pzt…Paz; 36px alan, çubuk 16px genişlik, köşe 4): geçmiş günler teal `#20A4A9`, bugün `#082B4F` + gün etiketi kalın lacivert, gelecek ve 0 dk günler 4px gri `#E5E7EB`. Yükseklik = gün dakikası / haftanın en yüksek dakikası × 36.
   - Bugün satırı: "Bugün" + teal ilerleme çubuğu (iz `#E3F5F5`) + "{bugün} / {hedef} dk". Hedef yoksa çubuk yerine yalnız "{bugün} dk".
   - Kartın en altında tam genişlik 52px lacivert **Çalışmaya başla** (oynat ikonu) → Kronometre.
2. **Kısayollar** (kartsız, 4 sütun): 52px beyaz kutu (köşe 16, kenarlık, gölge) içinde renkli ikon + altında 12/600 etiket: Derslerim (lacivert), Ödevlerim (mor `#6B3FD8`), Hedeflerim (yeşil `#127A5B`), Performans (`#9A5B00`). Rotalar bugünküyle aynı.
3. **Zaman çizelgesi** (başlıksız): yaklaşan dersler + ödevler tek listede zamana göre sıralı. Solda 52px sütun (saat 14/700 + gün: "Bugün" / "Yarın" (`#9A5B00`) / "29 Kas"), ortada nokta + dikey çizgi (ders noktası lacivert, ödev mor, süresiz boş gri halka), sağda kart: tür hapı ("Ders" `#EAF2FB`/lacivert, "Ödev" `#F1EBFE`/`#6B3FD8`) + başlık 15/600 + alt satır 12px. Süresiz ödevler en sonda ("—" / "Süresiz"). Ödev yükleme hatası ve boş durum metinleri korunur.

## 4. Kronometre (K6)

Alt ekran: başlık (1D), alt menü yok, geri düğmesi yok (sistem geri). Üstte alt çizgili iki sekme: **Kronometre** · **Kayıtlarım** (beyaz şerit, seçili 800 lacivert + 3px alt çizgi).

**Kronometre sekmesi (hazırlık):**
- "Kaldığın yerden devam et" bandı (`#EAF2FB`, kenar `#D7E7F8`): son seansın ders · konusu; dokununca doğrudan başlatır. Son seans yoksa gizli.
- Gri segment (zemin `#F3F5F8`): **Programdan · Serbest · Elle gir**.
  - Programdan: yaklaşan 3 program dersi seçilebilir kart (solda saat/gün kutusu; seçili kart 2px lacivert kenar + dolu onay; alt satır öğretmen dersi için "Özel ders · {öğretmen}", kendi planı için "Kendi planın") + altında "{ders} konuları" çipleri (çoklu seçim; seçili: teal kenar, `#E3F5F5`, `#13706F`, onay ikonu).
  - Serbest: tek bilgi kartı ("Ders ve konu seçmeden başla. Süre genel çalışmana eklenir.").
  - Elle gir: Ders + Konu (isteğe bağlı) alanları.
- Hedef süre kartı: − / "{n} dk" / + (5'er dk, 5–180, varsayılan 45).
- 52px lacivert **Çalışmayı başlat**.

**Kayıtlarım sekmesi:** kesik kenarlı "Unuttuğun bir çalışmayı ekle" düğmesi → yerinde form (Ders, Tarih, Süre −/+; Vazgeç / Ekle) → manuel seans; altında son kayıtlar listesi (ders · konu, "{gün} · Kronometre|Elle eklendi", süre) ve "Tüm geçmişi gör" → `/study/history`.

**Çalışırken:** beyaz kart: üstte durum hapı ("Çalışıyor · {ders}", yeşil) + sağ üstte 44px gri **×** (iptal); 248px **60 çentikli kadran** (her 5. çentik 18px, diğerleri 12px; dolu çentik sayısı = hedefe oran × 60; çalışırken teal, molada turuncu `#FFA726`, boş `#E5E7EB`); ortada süre 44/800 (1 saatten kısa `MM:SS`), "hedef {n} dk", kalan süre (teal) ya da molada "Mola MM:SS" (`#9A5B00`). Altta yuvarlak 64px **Mola ver** (`#EAF2FB`) ve **Bitir** (`#127A5B`, beyaz). Molada yalnız 76px lacivert **Devam et** (6px `#FFF3E0` hale). Kartın altında Toplam süre ve Mola ("{n} kez · MM:SS") satırları.
**İptal:** × → alttan onay: "Seans iptal edilsin mi?" / "{n} dk'lık çalışma kaydedilmeyecek. Bunu geri alamazsın." / [Çalışmaya dön] (lacivert, birincil) [İptal et] (kırmızı çerçeveli). Onaysız silme yok.
**Özet (Bitir sonrası):** yeşil onay dairesi + "Çalışma kaydedildi" + ders; satırlar Net çalışma, Toplam süre, Mola, Hedef (%/Ulaşıldı); **Kayıtlarıma git** → özeti kapatır, Kayıtlarım sekmesini açar.

## 5. Ortak kurallar

EğitimÜssü Tasarım Sistemi token'ları (köşe yalnız 12/16/20/24/tam yuvarlak; tek gölge `AppShadows.soft`), Inter, Türkçe karakterler tam, tüm metinler tr/en ARB'de. Dokunma hedefi ≥ 44px. Sayılar `tabularFigures`. Emoji yok, degrade yok.

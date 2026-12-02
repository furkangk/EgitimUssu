# Öğrenci Performans sekmesi (PF1-B) — Tasarım

> Tarih: 2026-11-28 · Kaynak: claude.ai Design tuvalleri (kullanıcı görerek onayladı: "PF1-B beğendim ana tuvale ve koda uygula")
> - Ana ekran tuvali: https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG (`StudentPerformance`, oynatılabilir)
> - Öneri tuvali: https://claude.ai/artifact/F2ESh7b59ns2QMrzhc59q5 (`PerfDersB`; PF2 / PF3 seçilmedi)
> Program dışı iş (Olgunlaştırma P15–P29 kapsamında değil). Dal: `feat/ogrenci-performans-pf1b` (main'den), worktree `.claude/worktrees/performans-pf1b`. **Commit yok** (kullanıcı sonda karar verir).

## 0. Kapsam

Yalnız öğrencinin **Performans** sekmesi (`/student/performance`, `student_tests_page.dart`). Mobil; backend değişmez.

**Kapsam dışı:** Konu gelişimi (`/student/progress`) ve Çalışma analizi ekranlarının yeni çizimleri (öneri tuvalinde, onay bekliyor); Deneme gir ekranı (`TestEntryPage` iki ayrı dalda yeniden yazılıyor, dokunulmaz); öğretmen/veli ekranları.

## 1. Neden

Mevcut ekran 9 başlıklı tek uzun kaydırma: başka ekranlarda zaten olan veriyi tekrar ediyor (hafta çubukları Çalışma'da, haftalık/aylık süre Çalışma geçmişi'nde, hedef net Hedefler'de), "Ort. net" konu testini, branş denemesini ve genel denemeyi tek ortalamada karıştırıyor, "Test istatistikleri" başlığının altında çalışma süresi var. Yeni ekran tek soruya cevap verir: **hangi derste nasılım?**

## 2. Ekran yapısı

`RoleScaffold` (1D başlık) → gövde (16px kenar, bölümler arası 16) → `StudentBottomNav` (Performans seçili). Sayfa başlığı ve bölüm başlığı **yok**.

| # | Bölüm | Değer |
|---|---|---|
| 1 | Dönem düğmesi | iki parçalı: **Bu hafta** · **Bu ay**; iz `#EEF1F5`, köşe 12, iç boşluk 4; parça yüksekliği 44, köşe 9; seçili beyaz + `0 1px 3px rgba(8,43,79,.12)` + lacivert 14/700, diğeri `#4B5563` 14/600 |
| 2 | Genel özet kartı | beyaz, `#E5E7EB` kenar, köşe 16, iç boşluk 14/16/16; iki sütun: **Çalışma süresi** (12/600 gri etiket, 22/800 değer, 12/500 gri "20 gün · 24 çalışma") ve **Çözülen soru** (değer + "Net oranı %61"); altında 8px doğru / yanlış / boş çubuğu (`#127A5B` · `#E5484D` · `#CBD2DC`, 2px aralık) ve 12/600 `#4B5563` "115 doğru · 42 yanlış · 18 boş" |
| 3 | Ders kartları | süreye göre sıralı; beyaz, kenar, köşe 16; kapalı satır: 44px kısaltma karosu (`#EAF2FB`, lacivert 14/800, dersin ilk iki harfi) · ad 15/600 + süre 14/700 · 8px teal çubuk (en uzun derse oranla, sağ ucu 4px yuvarlak) · "9 çalışma · son test 26 net" 12/500 gri + fark hapı · ok |
| 4 | Açık kart | (a) test türü çipleri (44px hap; tek seri varsa yalnız adı), (b) net çizgi grafiği, (c) seçili sonuç satırı + fark hapı + D/Y/B çubuğu ve metni, (d) "Konulara göre süre · {dönem}" satırları (ad, süre, 6px teal çubuk), (e) **Çalış** ve **Test sonucu gir** (48px, kenarlı, lacivert 14/700) |
| 5 | Çalışılmayan dersler | 13/500 `#4B5563` tek satır, düz yazı: "Bu hafta çalışmadığın dersler: Edebiyat, Biyoloji" (ay seçiliyken "Bu ay …") |
| 6 | Bağlantı satırları | tek beyaz kart, iki 60px satır: **Konu gelişimi** (→ `/student/progress`) ve **Çalışma geçmişi** (→ `/study/history`) |

**Grafik:** tek seri, çizgi 2px `#3D8BFF`; nokta 10px (seçili 12px lacivert + halka), dokunma alanı 44px; yatay kılavuzlar `#ECEFF3` (0, yarı, soru sayısı); en fazla **son 6 sonuç**; ilk ve son noktanın tarihi altta, seçili noktanın değeri üstünde. Hedef net çizgisi 1px `#6B7280` + "Hedef 30" etiketi.

**Fark hapı:** artış `#E8F8F4` / `#127A5B`, düşüş `#FFEBEE` / `#B3261E`, aynı `#F3F5F8` / `#4B5563`; 24px, 12/700.

## 3. Veri ve hesaplar

Sayfa üç çağrı yapar: `listTests`, `listSessions`, `getGoals` (bugünkü `getWeeklySummary` ve `getStreak` çağrıları kalkar). Üyelik uygulama kökündeki `MembershipCubit`'ten okunur.

- **Dönem:** Bu hafta = yerel Pazartesi 00:00'dan bugüne; Bu ay = ayın 1'inden bugüne. Seansın günü `endedAtUtc ?? startedAtUtc` (yerel); yalnız `Completed` seanslar.
- **Genel özet** (dönem içi): süre = Σ `effectiveMinutes`; gün = çalışılan farklı gün; çalışma = seans sayısı; soru = Σ `totalQuestions`; doğru / yanlış / boş toplamları; **net oranı** = testlerin `net / totalQuestions` oranlarının ortalaması (0–100'e kırpılır; soru sayısı 0 olan test sayılmaz).
- **Ders kartı:** süre, çalışma sayısı ve konu süreleri döneme göre; **net serileri dönemden bağımsızdır** (eldeki tüm sonuçlar).
- **Seri:** aynı ders + aynı tür + aynı konu. Ad: konu varsa "{konu} · {tür}", yoksa "{tür}". Tür adları: `General` Genel deneme · `Branch` Branş denemesi · `Subject` Ders denemesi · `Topic` Konu testi · bilinmeyen değer "Test".
- **Son test / fark:** dersin en yeni sonucu ve aynı serideki bir önceki sonuca göre net farkı.
- **Görünen dersler:** dönemde süresi olan **ya da** herhangi bir test sonucu olan dersler; süreye, sonra ada göre sıralı. Dönemde süresi ve hiç testi olmayan dersler 5. satırda adıyla anılır.

## 4. Davranış

- İlk açılışta en üstteki ders kartı açıktır; aynı anda tek kart açık kalır. Dönem değişince açık kart korunur (o ders hâlâ listedeyse). Üstteki açık kart kapanınca dokunulan kartın başlığı ekranın üstünde kalırsa görünür yere kaydırılır.
- Çip → o dersin grafiği seçilen seriye geçer; nokta → seçili sonuç satırı o sonucu gösterir (varsayılan: son sonuç).
- **Çalış** → `/study/timer?studentId&subject`; **Test sonucu gir** → `/study/test?studentId&subject`. Alt ekrandan dönünce sayfa yeniden yüklenir ve seri / sonuç seçimi sıfırlanır (yeni girilen sonuç görünsün). Seçim sonucun kimliğiyle tutulur, sırasıyla değil.
- Aşağı çekince yenilenir. Yükleme ve hata durumları bugünkü `LoadingStateView` / `ErrorStateView`.

## 5. Durumlar

| Durum | Görünüm |
|---|---|
| Hiç seans ve test yok | tek kart: "Henüz gösterecek bir şey yok" + **Çalışmaya başla** (lacivert 52px) + **Test sonucu gir** (kesikli 52px) |
| Dönemde test yok | özet kartında soru "0", altında "Bu dönemde test sonucu yok"; D/Y/B çubuğu çizilmez |
| Dönemde ders yok (ama veri var) | özet kartının altında **Çalışmaya başla** + **Test sonucu gir**; eylemler normalde kartların içinde olduğu için ekran eylemsiz kalmaz |
| Dersin testi yok | açık kartta "Bu dersten henüz test sonucu girmedin."; ücretsiz üyelikte "Son 30 günde bu dersten test sonucu yok." + 30 gün notu, kapalı satırda "… · son 30 günde test yok" |
| Seride tek sonuç | grafik yok; sonuç satırı + "Gelişimi görmek için aynı testten bir sonuç daha gir." |
| Ücretsiz üyelik | sonuç satırının altında 12/500 gri "Ücretsiz üyelikte son 30 günün sonuçları görünür. **Plus'a geç**" (→ `/membership/paywall`); yalnız üyelik yüklendiyse. Aynı not boş durum kartında da çıkar (30 günden eski verisi olan öğrenciye "hiç veri yok" denmesin) |
| Hedef net var | çizgi yalnız şu koşullarda: serinin konusu yok ve türü konu testi değil, hedefin dersi boş ya da serinin dersi, hedef ≤ serinin soru sayısı |

## 6. Yaklaşımlar

1. **Sayfayı yerinde yeniden yazmak, hesabı saf bir dosyaya almak (seçilen).** Sınıf adı ve dosya yolu korunur (rota, `localization_test`, `no_demo_surfaces_test` bunları içe aktarır); hesaplar `performance/performance_logic.dart` içinde saat dışarıdan verilerek test edilir.
2. Cubit + ayrı durum sınıfı. Sayfa tek yükleme + yerel seçim durumundan ibaret; bugünkü sayfa da `StatefulWidget`. Fazladan katman kazandırmıyor.
3. Hazır grafik paketi. Tek seri, en fazla 6 nokta ve dokunma hedefi gereği için `CustomPaint` yeterli; yeni bağımlılık eklenmez.

## 7. Benim kararlarım (kullanıcı ayrıca söylemedi)

1. Net oranı testlerin oranlarının ortalamasıdır (sunucudaki `AverageNet` ile aynı aile), toplam net / toplam soru değil.
2. Grafik son 6 sonucu gösterir; daha eskisi Çalışma geçmişi'ndedir. Tarih yalnız ilk ve son noktada yazılır (büyük yazıda üst üste binmesin). 360 genişlikten itibaren altı nokta da çizilir; daha dar alanda ya da büyük yazıda 44px aralıkla sığan en yeni sonuçlar.
3. Testi olan ders, dönemde süresi olmasa da listede kalır.
4. "Çalışmadığın dersler" satırı iki dönemde de çıkar (tuvalde yalnız haftada vardı).
5. Net ondalığı Türkçede virgülle yazılır ("22,5").
6. `subject` parametresi Deneme gir rotasına şimdiden gönderilir; main'deki `TestEntryPage` bunu henüz okumaz (Ders detayı D2b / Deneme gir T1 dalları birleşince ders seçili açılır).
7. Sayfanın eski bölümlerine ait 43 `study_*` ARB anahtarı ve `performance/personal_records.dart` kaldırılır (başka dalda kullanılmıyorsa).

## 8. Kalkanlar

Sayfa başlığı ve alt başlığı · dörtlü istatistik karoları (Deneme / Ort. net / En iyi net / Hedefe kalan) · degrade "Test / Deneme gir" bandı · Hedef net takibi kartı (Hedefler ekranında var) · Net gelişim grafiğindeki Hafta / Ay geçişi · "Test istatistikleri" ve "Deneme istatistikleri" listeleri · Haftalık / Aylık analiz çubukları (Çalışma ve Çalışma geçmişi'nde var) · Kişisel rekorlar · "Analiz & Gelişim" başlığı.

## 9. Bilinen sınırlar

- Ücretsiz üyelikte liste uçları son 30 günü döndürür. "Bu ay" çoğu gün bunun içindedir; 31 çeken ayın son gününde ayın ilk gününün bir kısmı sunucudan gelmez.
- Genel deneme bölümleri ayrı test satırı olarak kayıtlıdır; her bölüm kendi dersinin kartında ayrı seri olur (bölümleri tek deneme olarak gruplamak ayrı iş).
- Hedef netin "kalan net" gösterimi bu ekrandan kalkar; hedef çizgi olarak grafikte, değer olarak Hedefler ekranında durur.

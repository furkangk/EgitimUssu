---
title: "Öğrenci Rolü"
summary: "Öğretmenden bağımsız bireysel çalışma (kronometre/test/hedef/streak) + öğretmenle eşleşince ödev/ders akışı"
tags: [rol, ogrenci, bireysel-calisma]
status: "🟢"
authority: derived
updated: 2026-12-02
---

# 🎓 Öğrenci Rolü — Detaylı Tasarım Dokümanı

> **Öncelik: 2️⃣** · **Faz 2 — Öğrenci Bireysel Çalışma** · **Durum: 🟢 Bireysel çalışma uçtan uca (M08: kronometre/test/hedef/streak/rozet + mobil `study` feature + self-register)**
>
> **Amaç:** Öğrenci, **öğretmene ihtiyaç duymadan** kendi ders programını, çalışmasını, hedeflerini ve gelişimini
> takip edebilsin; öğretmenle eşleşirse ders/ödev akışı da buraya bağlansın.
>
> İlgili: [`00_roller_genel_bakis.md`](00_roller_genel_bakis.md) · [`ogretmen.md`](ogretmen.md) · [`veli.md`](veli.md) · [`../modules/00_genel_bakis.md`](../modules/00_genel_bakis.md)
> **Güncelleme:** 2026-11-29


**Ödev teslimi (P19 T3, backend):** İlk atamada dosyasız tamamlama veya dosya teslimi yapılır. Dosyalı/dosyasız teslim öğretmence onaylanabilir veya revizyona dönebilir; revizyon için yeni dosya gerekir. Onaydan sonra dosya değişmez. Her teslimin dosyası ve değerlendirmesi ayrı sürümde korunur, geç teslim yerel gün sonuna göre işaretlenir. API sürüm geçmişi ve yetkili indirme sunar; öğrenci mobilinde (ÖD2 2026-11-29, ÖDD1 2026-12-02) ödev detayı katlı "Teslimlerin" bölümünde teslim geçmişini, geç teslimi ve sürüm dosyasını gösterir. Öğrenci profilId/UserId erişim düzeltmesi P21'e devredildi (ILERLEME #267), tarayıcı düzeltmesi P19 T4'tedir.

**Ders hatırlatması (P17 T6):** Gelecek 7 günün her aktif oluşumu için öğretmen, bağlı öğrenci hesabı ve ders tercihi açık onaylı velilere ayrı push planlanır. Genel push/ders tercihi gönderimde uygulanır; veli onayı yeniden denetlenir. İptal/silme eski hatırlatmayı kapatır, erteleme saati/metni yeniler. Başlayan ders veya 30 dakikadan fazla gecikmiş uyarı gönderilmez. Gerçek cihaz FCM doğrulaması Q8/P25 T5'tedir.

---

> **P17 Task 3 (2026-11-15):** Ders oturumlarını `GET /api/lesson-sessions` ve `/{id}` üzerinden kendi öğrenci **profil** kimlikleriyle okuyabilir; kullanıcı kimliği ile profil kimliği karıştırılmaz. API görünürlüğü hazırdır; mevcut mobil rol akışlarını tamamlama P21 kapsamındadır.

## 1. Tasarım İlkesi
Öğrenci platforma **öğretmenden bağımsız** girer ve tek başına değer bulur — bu, platformun **büyüme motorlarından biridir** (bireysel çalışma takibi). Bağımsız öğrenci havuzu, ileride eşleştirmeye (M12) hazır kitleyi oluşturur. Öğrenci sistemi kullanmak için öğretmene ihtiyaç duymaz; öğretmenle eşleşirse ek özellikler (ödev, ders notu/kaynak) açılır.

---

## 2. Kullanıcı Tipi ve Giriş (İki Senaryo)

| Senaryo | `StudentOrigin` | `UserId` | `CreatedByTeacherUserId` |
|---------|-----------------|----------|--------------------------|
| Öğrenci kendi kaydoldu | `SelfRegistered` | set | null |
| Öğretmen ekledi (manuel) | `TeacherManaged` | null (başta) | set |

**S-01.2 Davet kodu ile devralma (claim) + profil birleştirme (Ö-C):** Öğretmen bir manuel öğrenciyi davet ettiğinde sistem 8 karakterli, 7 gün geçerli bir **davet kodu** üretir (P15 / N-20). Öğrenci hesabıyla giriş yapıp bu kodu girer (`POST /api/students/links/claim`), böylece öğretmenin oluşturduğu profili **kendi hesabına devralır**. Öğrencinin zaten kendi kaydettiği bir profili (`SelfRegistered`) varsa iki profil **birleşir**: kanonik profil öğrencinin self-profil'i olur; manuel profile bağlı tüm veriler (ders programı, ödev, ders notu, ödeme, ders seansı, çalışma kayıtları) kanonik profile taşınır — böylece **veri bölünmesi biter** (B-01/AKIŞ 3) ve veli paneli tek bir öğrenciden beslenir. Birleştirme **her zaman öğrencinin onayıyla** (kod girişi) gerçekleşir. **P15 T3 (N-22, N-28):** daveti link kimliğiyle kabul/ret etmek de **kodu** ister (kod yoksa `400`), yalnız bekleyen davette ve — hedefli davette — yalnız davet edilen öğrenci tarafından; başka bir hesaba ait profil devralınamaz. Birleşmede öğretmenin bağı (anlaşılan ücretiyle), bekleyen veli davetleri, veli bağları, veli paneli özeti ve gelişim verisi de kanonik profile geçer — öğretmen öğrenciye ders/ödeme yazmaya, veli paneli dolu görünmeye devam eder. Detay: [`../modules/m03_students.md`](../modules/m03_students.md) §4 (kural 17–19), §5.

---

## 3. Yetenek Haritası

| Yetenek | Modül | PRD | Durum |
|---------|-------|-----|-------|
| Kayıt/giriş (Student) | [`m01_identity`](../modules/m01_identity.md) | M01 | 🟢 |
| Öğrenci profili | [`m03_students`](../modules/m03_students.md) | M03 | 🟢/🟡 |
| **Kendi ders programı / Takvim** (kişisel dersler + öğretmenin özel dersi salt-okunur/öncelikli, tek/tekrarlı, çakışma reddi) | [`m04_scheduling`](../modules/m04_scheduling.md) | M04 | 🟢 (2026-07-08 — `StudentCalendarPage` + `StudyScheduleEntry`) |
| **Ders erteleme talebi** (S-04.5 — öğretmen dersinin ertelenmesini neden + alternatif tarihle **talep** eder; dersi kendisi değiştirmez, öğretmen kabul/red eder) | [`m04_scheduling`](../modules/m04_scheduling.md) | M04 | 🟢 (backend Ö-F, 2026-07-18 — `LessonChangeRequest` + `POST /students/{id}/lesson-requests`; **P17 T1 (2026-11-15):** tekrarlı derste talep **hangi haftanın** dersi için açıldığını taşır (`occurrenceStartAtUtc` zorunlu) ve öğretmen kabul edince **yalnız o hafta** taşınır — eskiden bütün seri kayıyordu; mobil ⚠️ P21 T6) |
| **Ders/konu kataloğu** (ders + tekrar kullanılabilir konu listesi; kronometre/deneme/takvim/gelişim temeli) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 (2026-07-09 — `StudentSubjectCatalog`/`StudentTopicCatalog` + `SubjectCatalogPage`) |
| **Çalışma kronometresi** (odak süresi) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 |
| **Deneme/test** (D-Y-boş, net, artış/azalış analizi) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 (2026-11-28 Deneme gir T1: Konu testi/Branş denemesi katalogdan ders-konu çipleriyle, −/+ sayaçlar, Boş kendiliğinden, canlı net; kayıttan sonra özet + aynı ders/konudaki önceki kayıtla karşılaştırma) |
| **Çok dersli deneme** (tam deneme oturumu; dersler toplanıp toplam net) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 (2026-07-19 — `MockExam`, `POST /students/{id}/mock-exams`; 2026-11-28 mobil **Genel deneme**: aranabilir sınav listesi — LGS, İOKBS, TYT, AYT, YDT, MSÜ, ALES, DGS, YDS, e-YDS, YÖKDİL, KPSS, TUS — ya da dersleri ve ceza kuralını öğrencinin belirlediği **Diğer**; özet + aynı sınavın önceki denemesiyle karşılaştırma, `GET /students/{id}/mock-exams`) |
| **Hedef sınav** (LGS/TYT/AYT/…; net ceza bölenini belirler) | [`m03_students`](../modules/m03_students.md) | M03 | 🟢 (2026-07-19 — `StudentProfile.TargetExam`, S-03.9) |
| **Hedefler** (deneme net hedefi, günlük hedef) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 |
| **Seri (streak) + başarımlar** | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 |
| **Konu eksikleri + konu gelişimi + konu hedefleri** | [`m10_progress_tracking`](../modules/m10_progress_tracking.md) | M10 | 🟢 (2026-09-04, P08 — konu hâkimiyeti/eksik-güçlü + hedef + `ProgressOverviewPage` **+ dönemsel snapshot çizgi grafiği** + M14 çalışma/performans analizine köprü) → [`../pages/progress_overview.md`](../pages/progress_overview.md) |
| Ödev **yükleme** + tamamlama + puan/geri bildirim görme (öğretmene bağlıysa) | [`m06_assignments`](../modules/m06_assignments.md) | M06 | 🟢 (2026-11-29 **ÖD2** — son güne göre gruplu liste + tam sayfa ödev: dosya seç → Teslim et, dosyasız "Bitirdim" onaylı ve yalnız bekleyen ödevde, düzeltmede yalnız yeni çözüm, teslim geçmişi + geç teslim + puan/geri bildirim; 2026-12-02 **ÖDD1** ödev detayı: 3 adımlı durum kartı, işlemler kartta, katlı Teslimlerin; 2026-09-04 P06/M06-3 "teslime 24 saat kaldı"/"teslim edilmedi" bildirimi) |
| Ders notu + **kaynak** görüntüleme (öğretmen notu) | [`m06_assignments`](../modules/m06_assignments.md) | M06 | 🟢 (öğrenci görünümü ⚠️) |
| **Kendi ders notunu ekleme** (öğretmen notundan ayrı) | [`m08_study`](../modules/m08_study.md) | M08 | 🟢 (2026-07-09 — `StudyNote` + `StudyNotesPage`; 2026-11-28 — N2 defter: gruplu liste + arama, yazdıkça kendiliğinden kaydeden tam ekran not sayfası, onaylı silme) |
| Öğretmenle mesajlaşma | [`m16_messaging`](../modules/m16_messaging.md) | M16 | 🟡 (P10: `/student/profile` → "Mesajlar" ve Profil şeridinden açılan tam sayfa öğretmen ayrıntısında "Mesaj gönder") |
| İlan verme (aradığı ders) + öğretmen puanlama | [`m12_matching`](../modules/m12_matching.md) / [`m13_reviews`](../modules/m13_reviews.md) | M12/M13 | 🔴 |
| Profil/bildirim/üyelik | [`m15_settings`](../modules/m15_settings.md) / [`m17_membership`](../modules/m17_membership.md) | M15/M17 | 🟡/🔴 |

---

## 4. Altın Akış (Golden Path)

```
Kayıt (Student, öğretmensiz) → kendi ders programını oluştur
  → Çalışma odası: konu seç → kronometre başlat/mola/bitir → seans özeti
    → Deneme gir (D/Y/boş → net) → konu bazlı artış/azalış analizi
      → Günlük hedef + seri (streak) + başarımlar
        → Konu eksiklerini gör → konu gelişim hedefleri
          → (öğretmenle eşleşirse) özel ders otomatik programda + ödev yükle + not/kaynak gör
```

---

## 5. Rol-Özel İş Kuralları

1. **Öğretmensiz tam işlevsellik:** Bireysel çalışma (kronometre, test, hedef, seri, konu gelişimi) öğretmen gerektirmez.
2. **Özel ders otomatik program + çakışma önceliği** (promp): Öğretmenle eşleşilen ders **otomatik** öğrencinin programına eklenir. Öğrencinin kendi planı ile özel ders **çakışırsa öncelik özel derstedir** ve öğrenci **uyarılır** (M04/M08).
3. **Mola net süreye eklenmez:** Kronometrede mola süresi toplam **net** çalışma süresine dahil edilmez (M08).
4. **Net hesabı:** Test girişinde öğrenci Soru/Doğru/Yanlış girer, **Boş kendiliğinden** `Soru − Doğru − Yanlış` olur (Doğru + Yanlış > Soru kaydedilemez); net = `Doğru − Yanlış/ceza`. Konu testi/Branş denemesinde ceza böleni hedef sınava göre türetilir (`ExamPenalty`): **LGS → 3**, **TYT/AYT ve diğerleri → 4**, **okul/YDS → yanlış götürmez** (M08/M03 `TargetExam`). Genel denemede bölen seçilen sınavdan gelir (LGS/İOKBS 3, YDS/e-YDS/YÖKDİL götürmez, diğerleri 4); **Diğer**'de öğrenci seçer (Götürmez/3/4). Mobil bölen her zaman açık gönderir (götürmez = `2147483647`; 2026-11-28).
5. **Ödev yükleme + son tarih (🟢 kodda, 2026-09-04):** Öğretmene bağlıysa öğrenci ödevini **yükler**. `AssignmentDueScanner` teslime **24 saat** kala öğrenciye hatırlatma bildirimi üretir; son teslim geçtiği hâlde teslim edilmemişse öğrenciye **ve** onaylı Premium velisine ("kaçırılan ödev" tercihi açıksa) bildirim gider (M06-3 + M11 + M09-3).
6. **Gizlilik:** Öğrenci bireysel çalışma verisini veli/öğretmenle paylaşıp paylaşmayacağını seçer (M15 `ShareStudyDataWith*`). **P15 T4 / N-27:** öğretmenin davetiyle (kod) hesabına bağlanan öğrencinin seçimi de veli panelinde uygulanır — eskiden Parents bu öğrencinin hesabını hiç öğrenmediği için "Gizli" yok sayılıyordu; hesap henüz bilinmiyorsa veri **gösterilmez** (fail-closed).
6a. **Veli bağı üzerinde söz (P15 T4 / N-26, N-27):** Davetle bağlanan öğrenci de veli talebini onaylayabilir/reddedebilir (eskiden yalnız Admin onaylayabiliyordu). Öğrenci bir veli bağını iptal ettiğinde ya da reddettiğinde o veli profiline **anında** erişemez; reddedilmiş bağ sonradan onaylanamaz (veli yeni talep açar).
7. **Gamification amacı:** Seri ve başarımlar, öğrenciyi çalışmaya teşvik ve sistemde tutma içindir.
8. **Streak eşiği (anlamlı seri):** Bir gün seriye ancak günlük hedefin ayarlanabilir bir yüzdesi (`StreakThresholdPercent`, varsayılan **%60**; günlük hedef yoksa sabit **20 dk**) tamamlanınca sayılır — kısa bir seans seriyi ilerletmez. Streak gün sınırı **04:00**'tir; gece geç çalışan öğrenci dünkü serisini korur (M08).

### 5.1 Yetki Sınırları — Öğrenci Neyi Yapamaz

Arşivlenen fonksiyonel dokümandan taşındı (18 yaş altı veli-onayı maddeleri ertelendiği için çıkarıldı):

| # | Öğrenci ŞUNU YAPAMAZ | Neden |
|---|---|---|
| 1 | Öğretmenin dersini ekleyemez/değiştiremez/iptal edemez — yalnızca **erteleme talebi** gönderir | M04 öğretmene ait (kendi kişisel derslerini yönetebilir) |
| 2 | Ders oturumu/tamamlama kaydını değiştiremez | M05 öğretmene ait |
| 3 | Kendine ödev veremez / ödevi silemez — yükler ve tamamlar | M06 öğretmene ait |
| 4 | Öğretmenin **özel (Private)** notunu göremez | Not görünürlük kontrolü (M06) |
| 5 | Öğretmenin gelirini / diğer öğrencilerini göremez | Rol izolasyonu |
| 6 | Ders almadığı öğretmene yorum/puan yapamaz | M13 |
| 7 | Öğretmenin değerlendirme/gelişim notunu değiştiremez | M10 |
| 8 | Platform üzerinden ödeme yapamaz | M07 (yalnız kayıt) |
| 9 | Başka öğrencinin verisini göremez | Rol izolasyonu |
| 10 | Rolünü değiştiremez | Identity |

---

## 6. Mobil Ekranlar

**Mevcut ✅** (`mobile/lib/features/study/`):
- **Sekmeler (StudentBottomNav, 4 — 4-sekme IA, 2026-08-19, Task 1: Keşfet kaldırıldı):** `student-home` (**Çalış** — Ç7, 2026-11-26: tek hafta kartı [bu hafta toplamı + gün seri hapı + 7 gün çubuğu + bugün/hedef ilerlemesi + kart içi "Çalışmaya başla"] + başlıksız 4 kısayol [Derslerim/Ödevlerim/Hedeflerim/Performansım] + başlıksız yaklaşan ders/ödev zaman çizelgesi), `student/performance` (**Performans** — PF1-B, 2026-11-29: `student_tests_page.dart` — Bu hafta / Bu ay dönem düğmesi + genel özet kartı [çalışma süresi, çözülen soru, net oranı, doğru/yanlış/boş] + süreye göre sıralı ders kartları [açılınca net çizgi grafiği, seçili sonucun dağılımı, konulara göre süre, Çalış / Test sonucu gir] + Konu gelişimi (→ `/student/progress`) ve Çalışma geçmişi (→ `/study/history`) bağlantıları), `student/lessons` (**Derslerim** — Task 1'de rota/nav taşındı; **D3-A, 2026-11-28**: `student_calendar_page.dart` — birleşik ders programı: öğretmen dersleri salt-okunur/öncelikli + öğrencinin kendi oluşturduğu dersler; Tümü/Kendi/Öğretmen filtresi + Takvim/Liste düğmesi; `‹ ay › Bugün` satırı (Bugün modu korur); Takvim: noktalı kompakt ay ızgarası (`LessonsMonthGrid`, "Yalnız bu haftayı göster") + seçili günün zaman çizelgesi kartları (`LessonTimelineCard`) + tam genişlik "<Gün>'e ders ekle"; Liste: gün gün, içinde bulunulan ayda bugünden en az iki hafta; öğretmen kartı → Ders Detayı, kendi kartı yerinde açılır (Başla · Düzenle · Sil); ekle/düzenle **ders formu v2** (`StudyEntryFormSheet`: Tek sefer / Her hafta + bitiş tarihi), öğretmen dersiyle çakışma yalnız bilgi; **sonunda başlıksız 2 karo**: Dersler ve konular (→`/study/catalog`), Ödevlerim (→`/student/assignments`) — Öğretmenlerim Profil'e, Notlarım (→`/study/notes`) Ders Detayı'na taşındı), `student/profile` (**Profil** — ayrı sekme; Profil PR2 (2026-12-02): `RoleScaffold` 1D başlık, sayfa/bölüm başlığı yok; **hedef kartı** (hedef sınav karosu + hedef metni + kalem→`/student/profile/edit`; Serin / En uzun seri / Çalıştığın gün — yalnız `getStreak`; rozet çubuğu→`/study/achievements`) · **kişiler kartı** (öğretmen + onaylı veli + bekleyen veli talebi yatay şeridi; öğretmen→tam sayfa ayrıntı, veli→`/student/parents`, bekleyen talep→alttan Onayla/Reddet; "+ Ekle"→Öğretmen ekle `/student/teacher/join` / Veli davet et `/student/parents`; Mesajlar satırı + okunmamış hapı) · **2×2 ayar karoları** (Üyeliğim `/membership` · Bildirimler · Gizlilik · Hesap `/account-info`) · Çıkış yap (alttan onay). 6'lı istatistik karoları ve "Hedef ekle" satırı kaldırıldı). Eski rotalar geri-uyum redirect'i: `student/tests`→`student/performance`, `student/calendar`→`student/lessons`, `student/studies`→`student-home` (Task 3, sayfa silindi), `student/more`→`student/profile` (Task 6, sayfa silindi), `student/discover`→`student/lessons` (Task 1, Keşfet sekmesi kaldırıldı, sayfa silindi).
- **Sekme dışı push sayfalar:** `study/timer` (**Kronometre** — Çalışma sekmesindeki "Çalışmaya başla" girişinden açılır), `student/lessons/:id` (**Ders Detayı** — Derslerim'deki **öğretmen** ders kartına dokununca açılır, salt görüntüle; kendi ders kartı yerinde açılır (Başla · Düzenle · Sil) ve Ders Detayı'na gitmez — Task 5, D3-A 2026-11-28. **2026-11-28 D2b:** özet kartta online derse **Katıl** (geri sayımlı), yüz yüze derse **Haritada aç**, öğretmene **Mesaj**, ⋯ ile erteleme/iptal talebi; kart içinde bu derse özel kısayollar **Çalış · Not ekle · Testler · Konular** (kronometre/not/test formu ders dolu açılır); altta Ödevler · Notlarım · Kaynaklar sekmeleri).
- **Diğer hub'ı kaldırıldı (Task 6, 2026-07-21):** eski `student/more` hub'ı (Rozetler, Öğretmenlerim, Hedefler, Hedef & paylaşım, Hesap, Çıkış) tamamen dağıtıldı ve silindi; rota `student/profile`'a redirect eder.
- **Profil'den açılan (Task 8, 2026-08-19; PR2 2026-12-02'den beri liste profilden bağlanmıyor — öğretmenler Profil'in kişi şeridinde, satır → tam sayfa ayrıntı):** `student/teacher` (Öğretmenlerim — Ö1, 2026-11-28: öğretmen–öğrenci bağından beslenen kişi satırları; satır → tam sayfa öğretmen ayrıntısı, gövdedeki "Öğretmen ekle" → tam sayfa davet kodu formu; dersler Derslerim'de). **Çalış'ın kısayollarından açılan:** `student/goals-overview` (**Hedefler**, H1 2026-11-28: günlük/haftalık/net kartlarında ilerleme + kalemle yerinde düzenleme — aynı anda tek kart; net hedefi Plus, ücretsiz üyede kilit + "Plus'a geç"; altında "Kimler görebilir?" veli/öğretmen × çalışma/deneme paylaşım anahtarları).
- **Alt (detay) ekranlar:** `study/timer` (kronometre: Kronometre sekmesi — programdan/serbest/elle hazırlık, "kaldığın yerden devam et", hedef süre; başlat/mola/devam/bitir + 60 çentikli hedef kadranı ve canlı sayaç; × ile iptal yalnız onaydan sonra; Bitir → özet → "Kayıtlarıma git" · Kayıtlarım sekmesi — son kayıtlar + unutulan çalışmayı geçmişe ekleme, K6 2026-11-26), `study/test` (Deneme gir T1, 2026-11-28: Konu testi · Branş denemesi · Genel deneme; katalogdan ders/konu, −/+ sayaçlar, Boş kendiliğinden, canlı net; Genel'de aranabilir sınav listesi + Diğer; kayıttan sonra özet + önceki kayıtla karşılaştırma, "Yeni sonuç gir"/"Tamam"), `study/goals` (eski hedef & paylaşım formu kaldırıldı, 2026-11-28 — `student/goals-overview`'a yönlenir), `study/history` (G3, 2026-11-28: Çalışmalar — ay ısı takvimi, seçili günün kayıtlarını düzenleme/silme ve o güne elle ekleme; Testler — önceki sonuca göre net farkı, sonucu düzenleme/silme), `study/achievements` (R2, 2026-11-28: seçili rozet paneli — kalan ve Çalışmaya başla / Deneme gir — + Tümü/Kazanılan/Yoldaki vitrini; giriş Profil). Auth ekranları ortak.

> **Rol bazlı navigasyon ✅:** `app_router.dart` redirect'i öğrenciyi (`Student`, öğretmen değil) `/student-home`'a yönlendirir; öğretmene özel ekranlara düşerse geri alır. Profili olmayan öğrenci ilk girişte `SelfRegistered` olarak otomatik oluşturulur.

> **Alt navigasyon (StudentBottomNav) 🟢:** Öğrenci arayüzü öğretmen/veli tasarım diliyle uyumlu (AppBar yerine `RoleScaffold`/`RoleHeader`, `AppShadows.soft` + `skyBorder` kartlar). Nav **4 sekme** (ux §4, 2026-08-19 4-sekme IA — Task 1: eski 5-sekme IA'daki **Keşfet** sekmesi kaldırıldı): **🏠 Çalışma · 📚 Derslerim · 📊 Performans · 👤 Profil**. Tümü gerçek API verisiyle çalışır 🟢. Sekme dışı push sayfalar: **⏱️ Kronometre** (`/study/timer`, Çalışma sekmesindeki "Çalışmaya başla" girişinden açılır) ve **📖 Ders Detayı** (`/student/lessons/:id`, Derslerim'deki ders kartından açılır). **Derslerim** (`/student/lessons`, eski `/student/calendar`) birleşik ders programıdır: `GET /api/scheduling/students/{id}/calendar` ile öğretmen dersleri (salt-okunur) + öğrencinin kendi `StudyScheduleEntry` girdileri, tekrarlar backend'de genişletilmiş olarak; kendi dersini ekler/düzenler/siler, öğretmen dersinin saatine çakışan ders eklenemez (`scheduling.teacher_conflict`). **Diğer** hub'ı kaldırıldı (Task 6, 2026-07-21); eski girdileri (Rozetler/Hedefler → Çalış, Dersler & Konular/Ödevlerim → Derslerim, Notlarım → önce Derslerim, bugün Ders Detayı, Gelişimim → Performans, Velim/Gizlilik/Bildirim/Abonelik/Hesap/Çıkış → Profil'in Ayarlar menüsü) diğer sekmelere dağıtıldı; **Öğretmenlerim** Task 6'da Derslerim'in Ders araçları bölümünden kaldırılıp geçici olarak hiçbir sekmeden bağlanmıyordu, **Task 8 (2026-08-19) Profil'in Ayarlar menüsüne** eklendi (`/student/teacher`, artık orphan değil). Ayrıca Task 8'de Profil menüsüne **Hedef ekle** (→`/study/goals`) eklendi, eski ayrı "Gizlilik"+"Ayarlar & Güvenlik" **"Gizlilik ve Güvenlik"** altında birleşti, pasif "Abonelik" **"Aboneliğim"** oldu (Faz 5 demo). **Öğretmenlerim** (2026-12-02 Profil PR2'den beri profilde ayrı satır yok; öğretmenler Profil'in kişi şeridinde, öğretmene dokununca tam sayfa ayrıntı; **eski liste sayfası `/student/teacher` 2026-12-03'te silindi** — aşağıdaki liste anlatımı Ö1 tarihçesidir, bugün aynı veri Profil şeridinde, "Öğretmen ekle" şeridin "+ Ekle"sinde) 🟢 — **Ö1 (2026-11-28):** liste **öğretmen–öğrenci bağından** beslenir (`GET /api/students/profiles/{studentId}/teachers`, yalnız profil sahibi/onaylı veli/Admin; yaşayan bağlar) — davetle bağlanıp **henüz dersi olmayan öğretmen de görünür**, bağı arşivlenen eski öğretmen görünmez; her öğretmenin profili `GET /api/teachers/profiles/{userId}` ile paralel çekilir (profil 404 → satır bağdaki adla, "Profil henüz hazır değil"). Tek beyaz kartta kişi satırları (avatar, ad + doğrulama rozeti, "Branş · Ders biçimi", sağda mesaj düğmesi); satıra dokununca **tam sayfa öğretmen ayrıntısı** (`/student/teacher/:teacherUserId`: Deneyim/Eğitim/Saatlik, Konum, Ders biçimi, biyografi, "Mesaj gönder"); kartın altındaki **"Öğretmen ekle"** satırı **tam sayfa davet kodu formunu** (`/student/teacher/join`) açar. Geri yalnız sistem geri tuşu/hareketi; dönüşte liste yenilenir. Dersler bu ekranda listelenmez (Derslerim ekranındadır). Ana sayfada **Yaklaşan Ders** kartı güvenli öğrenci-kapsamlı ders ucunu (`GET /api/scheduling/students/{id}/lessons`; sahiplik `IStudentDirectory` ile doğrulanır) kullanır. Ortak sekme bileşenleri `study/presentation/widgets/study_tab_widgets.dart` (StudyCard, StudyStatTile, StudySectionHeader, StudySessionTile, StudyComingSoonCard); studentId çözümü `study/presentation/student_scope.dart`.

**Planlanan ⚠️:** `my-lessons` (eşleşmiş ders geçmişi + ödev yükleme). ~~Öğretmenle mesajlaşma (M16, P10)~~ ✅ **P10 Task 4** — öğrenci öğretmenine yazabilir, sohbeti engelleyebilir; yeni mesajda bildirim gelir. **P15 T5 / K-28:** öğretmenin bağı biterse (arşiv/kopma) sohbet salt-okunur kalır — geçmiş görünür, yeni mesaj gönderilemez (`403 messaging.relationship_ended`); öğretmen arşivden çıkarırsa yazışma kendiliğinden açılır. Öğretmenin açtığı profil öğrencinin kendi profiline birleşirse sohbet kaybolmaz, kanonik profile taşınır.
~~`progress` (M10 gelişim analizi)~~ ✅ P08 Task 5 — `/student/progress` snapshot çizgi grafiğiyle,
`/student/reports` haftalık çalışma çubuk grafiği + ders bazlı net + PDF gelişim raporu. **2026-12-02 AN3:** Çalışma analizi
tek grafik (Süre / Çalışma / Test · 8 hafta / 6 ay; sütuna dokununca ortalamaya göre fark), derslerde önceki aya göre net
oranı ve tek satır PDF olarak yenilendi — ayrıntı [`teacher_reports.md`](../pages/teacher_reports.md) §2.

---

## 7. Bireysel vs Eşleşmiş Kullanım
- **Bireysel (Faz 2):** Kronometre, test, hedef, seri, konu gelişimi — öğretmensiz.
- **Eşleşmiş:** Özel ders programa eklenir; ödev yükleme; ders notu/kaynak görüntüleme; öğretmenle mesajlaşma; ders sonrası öğretmen puanlama (M13).

## 8. Üyelik Etkisi (Free/Premium)
Premium öğrenci: reklamsız, geçmiş çalışma kayıtları, haftalık/aylık analiz, hedef belirleme, seri/motivasyon, öğretmenle detaylı veri paylaşımı. Free: temel kronometre/test + reklam + limit (PRD §9.2, [`../modules/m17_membership.md`](../modules/m17_membership.md)).

> **Yeni (P09 Task 3, 2026-09-04 — backend, mobil arayüz yok):** Kullanıcı **ilk ay ücretsiz** denemesini
> `POST /api/membership/subscriptions/start-trial` ile başlatır (**kullanıcı başına bir kez** — iptal, hakkı geri vermez),
> `POST /api/membership/subscriptions/cancel` ile iptal eder (**erişim dönem sonuna kadar sürer**), referans kodunu
> `GET /api/membership/referral-code` ile alır ve `POST /api/membership/referral/redeem` ile kullanır — davet edene **ve**
> gelene **1 ay premium** yazılır (ödül mevcut dönemi ezmez, uzatır). Fiyat listesi hâlâ hipotez (**Q2**); paywall ekranı Task 6'da geldi.

> **Yeni (P09 Task 6, 2026-09-04 — mobil arayüz geldi):** `Diğer → Üyelik` → **Üyelik** ekranı (`/membership`)
> mevcut planı, dönem sonunu, iptali ve referans kodunu gösterir; **Paywall** (`/membership/paywall`)
> rol bazlı Free/Premium karşılaştırmasını, plan kartlarını ve ücretsiz denemeyi taşır. Premium'a özel
> alanlar ortak `PremiumLock` ile kilitlenir ve kilit kartı paywall'a götürür.
> **2026-12-02 — "Plus'a geç" (PL1):** kullanıcıya görünen ad artık **Plus** (sunucu seviyesi `Premium`). Vitrin bu rol için
> yalnız bugün kapılı hakları (tüm çalışma/deneme geçmişi, hedef net takibi ve PDF gelişim raporu) ve tek "30 gün ücretsiz dene" düğmesini gösterir; aylık/yıllık fiyat yan yana,
> yıllık kazanç katalogdan hesaplanır. Karşılaştırma tablosu ve plan kartları kalktı — [`../pages/paywall.md`](../pages/paywall.md).
> ⚠️ **Satın alma düğmesi pasiftir** — ödeme entegrasyonu P09 Task 4 (Q1 bloke).

> **Kapanış (P09 Task 7, 2026-09-04 — kısmi):** Deneme → premium → dönem sonu → Free zinciri gerçek
> Postgres'te uçtan uca doğrulandı (`GET /api/membership/me` her adımda doğru seviyeyi dönüyor) ve
> ücretsiz deneme **kullanıcı başına bir kez** kuralı dönem kapansa bile korunuyor.
> ⚠️ Öğrencinin bugün premium olmasının tek yolu **deneme veya referans ödülüdür** — **satın alma yok**
> (Task 4 / Q1). **Reklamsızlık da uygulanmıyor**: reklam altyapısı hiç yok (Task 5 / Q3).


**Kodda uygulanan kapılar (Ö-D):** Üyelik seviyesi `MembershipTier` (Free/Premium) tek kaynaktan gelir: Study modülü kapılarını **`IEntitlementDirectory`**'den okur (P09 Task 2; `IMembershipDirectory` geçici köprüye indi). **Karar: Free geniş** (streak tam + son 30 gün geçmiş), **Premium yalnız derinlik**. Bugün zorlanan farklar: geçmiş/net-trend Free'de **son 30 güne** kısılı (Premium sınırsız); **hedef net/puan takibi** (`TargetNet`/`TargetScore`) Premium'a özel → Free'de `study.premium_required` (HTTP 402). Aylık analiz / konu zayıflık / streak dondurma kapı mekanizması hazır, endpoint'leri gelince bağlanacak. Ayrıntı: [`../modules/m08_study.md`](../modules/m08_study.md) §4.7.

## 9. Kabul Kriterleri (Faz 2)
- [x] Öğretmensiz kayıt (`SelfRegistered`) — mobil ilk girişte otomatik profil.
- [x] Çalışma kronometresi (konu seç, başlat/durdur/bitir, mola) + seans geçmişi + haftalık özet.
- [x] **Sayaç güvenilirliği (Ö-E, API):** offline/arka planda birikmiş net süre istemci-otoriter kabul edilir (`clientEffectiveMinutes`, şişirmeye karşı `elapsed+2` tavanı); çökme sonrası takılı seans `recover` ile kurtarılır; `active-session` sorgusu 6 saatten uzun süredir çalışan seansı `isStale` ile işaretler (B-02/AKIŞ 4). *Not: asıl arka plan/offline mantığı mobil tarafta ayrı iştir.*
- [x] Test girişi + net + konu bazlı takip (net-trend).
- [x] **Çok dersli deneme** (`MockExam`): dersler tek oturumda girilir, toplam net türetilir.
- [x] **Hedef sınav** (`TargetExam`) net ceza bölenini belirler (LGS/3, TYT-AYT/4, okul yanlış götürmez).
- [x] Tamamlanmış seans/test **düzenle-sil** (net + konu rollup tutarlı kalır; streak zinciri v1'de geri sarılmaz).
- [x] Hedef + seri + başarım sistemi (seri, ayarlanabilir günlük-hedef eşiği + 04:00 gün sınırı ile — anlamlı streak).
- [x] Konu eksik/gelişim/hedef (M10 🟢 — P08: hâkimiyet + hedef + snapshot serisi + mobil grafikler).
- [x] Öğretmene bağlıysa ödev yükleme + ders notu/kaynak görüntüleme + ödev puanı/geri bildirimi (M06 öğrenci görünümü; P04 + P06/M06-4).
- [ ] Özel ders çakışmasında öncelik + uyarı (M04 entegrasyonu ⚠️).

## 10. İlişkili Dokümanlar
- Öğretmen tarafı → [`ogretmen.md`](ogretmen.md) · Veli (öğrenci verisini tüketir) → [`veli.md`](veli.md)
- Teknik → [`../modules/m08_study.md`](../modules/m08_study.md), [`m10_progress_tracking`](../modules/m10_progress_tracking.md), [`m03_students`](../modules/m03_students.md), [`m06_assignments`](../modules/m06_assignments.md), [`m04_scheduling`](../modules/m04_scheduling.md)

---

*Öğrenci Rolü — Detaylı Tasarım | Güncelleme: 2026-12-02 (Plus'a geç PL1: ad "Plus", öğrenci vitrininde 3 kapılı hak) · 2026-12-02 (Profil PR2: hedef kartı, öğretmen/veli şeridi + profilde veli talebi onayı, 2×2 ayar karoları; istatistik karoları ve Hedef ekle satırı kalktı) · 2026-11-29 (Performans sekmesi PF1-B: genel özet + ders kartları) · 2026-11-28 (Deneme gir T1: sınav listesi + Diğer ile her öğrenciye uyan genel deneme, Boş kendiliğinden, kayıt sonrası özet ve önceki kayıtla karşılaştırma) · 2026-11-28 (Derslerim D3-A + ders formu v2) · 2026-11-26 (K6: kronometrede Kronometre/Kayıtlarım sekmeleri; unutulan çalışma Kayıtlarım'dan da eklenebilir; seans iptali onay ister, özetten Kayıtlarım'a geçilir) · 2026-11-17 (P17 T3: oluşum anahtarlı ders oturumu, öğrenci/veli okuması ve çift katılım koruması) · 2026-11-15 (P17 Task 1 / N-01: erteleme talebi tek haftayı adlandırır, kabul yalnız onu taşır) · 2026-11-14 (**P15 Task 5 / N-46, K-28**: öğretmenle bağ bitince sohbet salt-okunur, geçmiş görünür; birleşmede sohbet kanonik profile taşınır) · 2026-11-14 (**P15 Task 4 / N-26, N-27**: madde 6 — davetle bağlanan öğrencinin gizlilik seçimi veli panelinde uygulanır, fail-closed; yeni madde 6a — davetle bağlanan öğrenci veli talebini onaylayabilir, iptal/ret veli erişimini anında keser) · 2026-11-14 (**P15 Task 3 / N-22, N-28**: S-01.2 — link kabul/ret de davet kodu ister, hedefli davet yalnız hedefine; birleşme öğretmen bağını, veli tarafını ve gelişim verisini de taşır). Önceki not — 2026-09-05 (**doküman düzeltmesi**: §14.3 kapı kaynağı `IEntitlementDirectory` olarak düzeltildi (P09 Task 2); streak/rozetin **Free** olduğu PRD §9.2'ye de yansıtıldı — `../denetim/2026-09-05_rakip_paritesi_analizi.md` §3. Önceki not — 2026-09-04 (**P10 Task 4 / M16-1 + D-08**: öğrenci öğretmeniyle uygulama içinde mesajlaşıyor — `/student/profile` → "Mesajlar" gelen kutusu ve `/student/teacher` kartında "Mesaj gönder"; sohbeti engelleyebilir, yeni mesajda bildirim alır. Önceki not — **P09 Task 7 — kısmi kapanış**: deneme → premium → dönem sonu → Free zinciri gerçek Postgres'te doğrulandı, deneme kullanıcı başına bir kez; satın alma (Q1) ve reklam (Q3) hâlâ yok. Önceki not — P09 Task 6 / D-10+D-15: üyelik ekranı (`/membership`) ve paywall (`/membership/paywall`) **mobilde**; ücretsiz deneme ve referans akışları arayüzden çalışıyor, satın alma pasif (Task 4/Q1). Önceki not — 2026-09-04 (P09 Task 3 / M17-3: ücretsiz deneme (kullanıcı başına bir kez), abonelik iptali (erişim dönem sonuna kadar) ve referans kampanyası (iki tarafa 1 ay) **backend'de** — mobil arayüz Task 6'da. Önceki not — P08 kapanış / Task 5+6: `/student/progress` dönemsel snapshot çizgi grafiğiyle genişledi ve `/student/reports` (haftalık çalışma + ders bazlı net + PDF gelişim raporu) eklendi; M10 🟢. Önceki not — P06/M06-3 + M06-4: ödev kartında **puan rozeti + öğretmen geri bildirimi**; son teslime 24 saat kala ve teslim edilmemiş ödevde bildirim) · 2026-08-19 (doküman temizliği: §5.1 "Neyi Yapamaz" yetki sınırları matrisi arşivlenen fonksiyonel dokümandan taşındı — 18 yaş altı maddeleri ertelendiği için hariç · Kapanış: §6 Mobil Ekranlar kalan "5-sekme"/"Keşfet" referansları 4-sekme gerçeğine göre düzeltildi — Nav 4 sekme (Çalışma/Derslerim/Performans/Profil), Keşfet yok, Kronometre "Çalışmaya Başla"dan / Ders Detayı ders kartından push ile açılır · Task 8: Profil sekmesi — premium/free ayrımlı hero (altın kenarlık+"Premium" rozeti vs. sade+"Yükselt" ipucu, demo), Düzenle→demo, Ayarlar menüsüne **Öğretmenlerim** (Task 6'da orphan kalmıştı, artık `/student/teacher`'a bağlı) ve **Hedef ekle** (→`/study/goals`) eklendi, ayrı "Gizlilik"+"Ayarlar & Güvenlik" **"Gizlilik ve Güvenlik"** altında birleşti, pasif "Abonelik" **"Aboneliğim"** oldu · 5-sekme IA yeniden yapılandırması TAMAMLANDI — Task 6: Profil sekmesi AppBar → sayfa içi `AppPageHeader`; **Ayarlar menüsü** eklendi (Velim/Gizlilik/Bildirim/Abonelik/Ayarlar & Güvenlik) + Çıkış yap (bottom-sheet); eski Diğer hub'ı (`student_more_page.dart`) silindi, `/student/more`→`/student/profile` redirect · Task 4: Derslerim sekmesi başlığı "Derslerim" oldu + liste sonunda **Ders araçları** bölümü (Dersler & Konular/Ödevlerim/Öğretmenlerim/Notlarım kısayolları, `_LessonToolTile`) eklendi · Task 3: Performans sekmesi genişledi — eski Testler içeriğine Çalışmalarım'ın haftalık analiz + ders→konu kırılımı widget'ları taşındı + Analiz & Gelişim girişleri (Detaylı analiz/Gelişimim) eklendi; `student/studies` sayfası silindi, rota `/student-home`'a redirect · Task 1: `StudentBottomNav`/`StudentNavTab` → Çalış/Performans/Derslerim/Keşfet/Profil; `student/tests`→`student/performance`, `student/calendar`→`student/lessons` redirect; Keşfet Faz 4 yer tutucu; Profil artık ayrı sekme; Diğer sekme olmaktan çıktı (henüz push ile erişilebilir) · Ç-06: öğretmensiz "programla → çalış → analiz" döngüsü uçtan uca — kendi ders birleşik `LessonSchedule` (nullable teacher); kronometre/takvim katalog seçici; "Bugünün planı" kartı → sayaç `lessonId` ile başlar; takvimde ✓ çalışıldı / ○ atlandı rozeti · Ö-F: ders erteleme talebi — öğrenci `LessonChangeRequest` ile talep eder, öğretmen kabul (mevcut Reschedule)/red — backend; mobil bekliyor · Ö-C: S-01.2 davet kodu ile profili devralma (claim) + tam profil birleştirme (merge) → modüller-arası veri taşıma · Ö-B: çok dersli deneme `MockExam` + hedef sınav `TargetExam` → sınav tipine göre net böleni `ExamPenalty` · Ö-A streak eşiği: `StreakThresholdPercent` + 04:00 gün sınırı — anlamlı seri) · 2026-07-09 (Öğretmenlerim ekranı: bağlı öğretmen(ler) bilgi kartı `GET /api/teachers/profiles/{userId}` ile eklendi; ux §4 IA: 5 sekme — Ana Sayfa/Çalışmalarım/Testler/**Takvim**/Diğer; Hedefler+Öğretmenlerim+Profil Diğer hub'ında; **Takvim** = birleşik ders programı, öğrenci kişisel `StudyScheduleEntry` CRUD + tekrar + öğretmen çakışma reddi; Dersler gerçek — güvenli öğrenci-kapsamlı scheduling endpoint'i `IStudentDirectory` ile))*

*Güncelleme: 2026-11-28 — Ders Detayı D2b: özet kart (Katıl/Haritada aç, Mesaj, ⋯ talep) + derse özel kısayollar (Testler = ders dolu "Konu testi" formu) + sekmeler.*

*Güncelleme: 2026-11-26 — Ç7: Çalışma sekmesi gövdesi yeniden tasarlandı.*

*Güncelleme: 2026-11-16 — P17 T6: oluşum/alıcı anahtarlı hatırlatma, kayan 7 gün, kaynak uzlaştırması ve süre/tercih kapıları.*

*Güncelleme: 2026-11-16 — P19 Task 3: ödev durum/sürüm kuralları ve mobil/erişim devirleri.*

## P20 T1 — gerçek verili mobil görünüm

Çalışma panosu yalnız gerçek seri/çalışma değerlerini gösterir; haftalık demo ödev/ders sayısı yoktur. Performansta (PF1-B, 2026-11-29) net hedefi yalnız kaydedilmişse ve serinin soru sayısını aşmıyorsa net grafiğinde çizgi olarak görünür; ayrı hedef takibi kartı, tahmini hedef ve sabit konu puanları yoktur. Farklı testlerin neti tek ortalamada birleştirilmez; ortak ölçü net oranıdır. Profilde (PR2, 2026-12-02) öğretmenler ve veliler tek şeritte, mesajlar, profil düzenleme, veli talebi onayı, üyelik/bildirim/gizlilik/hesap ve çıkış gerçek ekranlara bağlıdır; seri sayıları ömür boyu `getStreak` değeridir, üyelikle kırpılan listelerden "toplam" istatistik gösterilmez. Aylık/üniversite hedef vaatleri ve sahte ders-test/konu ilişkilendirmeleri gösterilmez.

### Öğrenci ders detayı erişimi — 2026-11-16

Güncelleme: 2026-11-16. `GET /api/scheduling/lessons/{id}` öğretmen/Admin okumasına ek olarak Student rolündeki gerçek profil sahibine açıktır. Sahiplik `IStudentDirectory.GetOwnerUserIdAsync(lesson.StudentId)` ile doğrulanır; kullanıcı ve profil kimlikleri eşit varsayılmaz. Öğretmenin planladığı ders ve öğrencinin kendi çalışma dersi aynı detay yolundan açılır. Diğer öğrenciler, veli ve yabancı öğretmen bu uçtan okuyamaz. Bu okuma izni öğretmen iptal/silme/güncelleme yetkilerini değiştirmez.

## P21 T1 — Öğretmenle bağ kurma

Öğretmenlerim → Öğretmen ekle (tam sayfa form, `/student/teacher/join`; 2026-11-28 öncesi başlıktaki "Kodla katıl" diyaloğu): öğretmenin paylaştığı 8 karakterli kodu girer. Kod süresi ve rol/sahiplik sunucuda doğrulanır; mevcut self-profil varsa kanonik profil korunarak birleşir. Başarısız/limitli denemede hata görünür ve form sayfası açık kalır; başarıda "Öğretmen bağlantın kuruldu." bildirimi ile listeye dönülür, kimlik yeniden sorgulanır ve yeni öğretmen listede görünür (ders planlanmamış olsa da).

Güncelleme: 2026-11-16

## P21 Task 2 — Veli ve profil yönetimi

Öğrenci Velim ekranında bekleyen talepleri onaylayabilir/reddedebilir, onaylı velinin erişimini kaldırabilir. Öğretmen bağı olmadan kendisi için süreli tek kullanımlık veli kodu üretip paylaşabilir; kodu kullanan veli doğrudan onaylı bağ kurar. Geçmiş bağlar durumuyla görünür, isim Parents profilinden gelir.

Profilimi düzenle gerçek profil verisini günceller; öğretmenin notunu/branşlarını/aktiflik durumunu değiştirmez. Bildirim, gizlilik ve üyelik girişleri gerçek ekranlara bağlıdır. Hesap silme Task 7'de tamamlanır.

Güncelleme: 2026-11-16


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğretmen dersinde seçilen oluşuma gerekçeli erteleme veya iptal talebi açar ve durumunu izler; öğretmen onayı olmadan ders değişmez. Kaynakları kendi profil ve gerçek oturum kapsamında okur. Seri bağlantısında oluşum belirlenmemişse takvimden seçim gerekir.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Kayıt iki isteğe bağlı çalışma paylaşımı kutusu kapalıyken tamamlanır. Profil → Hesap bilgileri gerçek hesap/silme/iptal/oturum yollarını açar. Gizlilikte öğretmen ve veli rızası ayrı geri alınır; işlem ders/ödev/ödeme yetkilerini değiştirmez.

Güncelleme: 2026-11-17


## P21 T9 — Üç rol kapanış doğrulaması

Güncelleme: 2026-11-17

Gerçek PostgreSQL/Redis HTTP senaryosu: öğretmen profili → öğrenci daveti/kodla claim ve kanonik profil → öğrencinin koduyla veli doğrudan Approved → seçili tekrar oluşumundan tamamlanan ders/tek ücret → veli Ödedim → öğretmen onayı/tek tahsilat (tekrar onay 409). Ayrı senaryoda öğretmenin kayıtlı veli bağı Pending gelir; öğrenci onay/ret/iptal eder, iptal sonrası panel ve yeni mesaj 403 olur, sohbet geçmişi okunur. Davet kodu ve bağ kimlikleri API yanıtından alınır. T6 testleri kaynak erişimi, orijinal oluşum ve öğretmen onaylı erteleme/iptali kapsar.

Mobil gerçek router/cubit ağacında üç rolün davet, Velim, takvim, ödeme, talep, sohbet ve hesap girişleri; çıkışta önbellek/bildirim temizliği doğrulandı. Kayıt ekranından girişe geçiş seçilen öğrenci/veli rolünü korur. Bu fake testleri gerçek cihaz kanıtı değildir. Hukuk/yayın onayı P27, fiziksel cihaz/FCM ve mağaza işleri P25, IAP P28 açıktır. İsteğe bağlı paylaşım olmadan kayıt açılır; öğrenci dersi doğrudan iptal edemez.

Güncelleme: 2026-11-27 — `AppPageHeader` anıları `RoleScaffold`/`RoleHeader`'a düzeltildi.

Güncelleme: 2026-11-28 — Rozetler R2: öğrenci kilitli rozette ne kadar kaldığını görür ve doğrudan kronometreye / deneme girişine geçer.

Güncelleme: 2026-11-28 — Öğretmenlerim Ö1: liste bağdan beslenir; satır → tam sayfa öğretmen ayrıntısı, "Öğretmen ekle" → tam sayfa davet kodu formu (diyalog kaldırıldı).

Güncelleme: 2026-11-28 — Çalışma geçmişi G3: öğrenci geçmiş seans ve test sonuçlarını düzenleyip silebilir; takvimden geçmiş güne çalışma ekleyebilir.

## Notlarım N2 — kendi ders notları (2026-11-28)

Öğrenci kendi ders notlarını **Ders Detayı**'ndan açar: "Not" kısayolu ya da "Branş notlarım" bölümündeki "Tüm notlarım" (`/study/notes`). Akış:

1. **Liste:** notlar son düzenlemeye göre **Bugün / Bu hafta / Daha önce** gruplarında görünür; her satırda ders karosu (dersin ilk iki harfi), başlık, "konu · ilk satır" ve zaman bulunur. Üstteki arama başlık, not, ders ve konu içinde Türkçe karakter farkı gözetmeden süzer. Hiç not yoksa "Henüz not yok" kutusu ve tam genişlikte **Yeni not** düğmesi görünür.
2. **Yazma:** Yeni not ya da bir satır tam ekran not sayfasını açar. Öğrenci dersi hap/çiplerden seçer, konu, başlık ve notu yazar. Başlık ve not doluyken yazmayı bıraktıktan kısa süre sonra not **kendiliğinden kaydedilir**; durum satırı "Kaydediliyor…" / "Kaydedildi · bugün 15:40" gösterir. Kaydet düğmesi yoktur.
3. **Kapatma:** × ya da sistem geri listeye döner; bekleyen kayıt yine tamamlanır ve not listede en üste (Bugün) çıkar. Kayıt başarısızsa "Son değişiklikler kaydedilemedi." uyarısı öğrenci ele alana kadar ekranda kalır: **Tekrar dene** taslağı yeniden gönderir, uyarıyı kaydırıp kapatmak kaydedilmemiş değişikliği bırakır. Yalnız başlık ya da yalnız not yazılmış yeni not kaydedilmez ve bu söylenir. Hiç değiştirilmeden kapatılan not yerinden oynamaz.
4. **Silme:** not sayfasındaki çöp, "Not silinsin mi?" onayı ister; onaydan sonra not silinir, listeden çıkar ve "Not silindi" gösterilir.
5. **Dersten yeni not:** ders detayı `?subject=…&new=1` ile gelirse yeni not sayfası doğrudan o dersle açılır (bu parametreleri D2b dalındaki ders detayı gönderir).

Notlar yalnız öğrencinindir; öğretmenin ders notundan (M06) ayrıdır. Backend değişmedi (`/api/study/students/{id}/notes`, `/api/study/notes/{noteId}`).

Güncelleme: 2026-11-28

Güncelleme: 2026-11-29 — Notlarım: kayıt uyarısı ele alınana kadar kalır.

Güncelleme: 2026-11-29 — ÖD2 Ödevlerim.

*Güncelleme: 2026-11-28 — Hedefler (H1): öğrenci günlük/haftalık/net hedefini kart üzerinde yerinde düzenler (tek düzenleyici, sınırlı −/+ adımlar, seri ipucu gerçek eşikle); net hedefi Premium'dur, ücretsiz üyede kayıtlı net hedefi diğer hedefler kaydedilirken korunur. Aynı sayfada "Kimler görebilir?" kartıyla veli ve öğretmen için çalışma süresi / deneme sonuçları paylaşımını ayrı ayrı açıp kapatır (Gizlilik ile aynı). Eski `/study/goals` formu kalktı.*

Güncelleme: 2026-12-02 — ÖDD1 ödev detayı.

Güncelleme: 2026-12-02 — Çalışma analizi AN3.

Güncelleme: 2026-12-03 — Eski `/student/teacher` listesi silindi (öğretmenler Profil şeridinde). Çalışma verisi sahipliği: ilk erişim yalnız öğrenci profilinin hesabına açık (bağlı öğretmen, veli ya da başka hesap çalışma verisini sahiplenemez). Ücretsiz üyede haftalık özet de son 30 güne kırpılır.

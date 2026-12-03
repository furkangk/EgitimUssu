---
title: "Öğrenci Deneyimi (Student UX)"
summary: "Öğrenci ekranlarının UX/UI vizyonu — günlük kullanım, hız, motivasyon ve bilgi hiyerarşisi tasarım ilkeleri"
tags: [rol, ogrenci, ux, tasarim]
status: "🟡"
authority: derived
updated: 2026-12-02
---

# 🎓 Öğrenci Deneyimi (Student UX) — EğitimÜssü

> **Öncelik: 2️⃣** · **Faz 2 — Öğrenci Bireysel Çalışma** · **Durum: 🟡 Vizyon / tasarım hedefi (kısmen uygulandı)**
>
> **Amaç:** Öğrencinin uygulamayı yalnızca öğretmeni olduğu zaman değil, **her gün kendi isteğiyle** açmasını sağlayacak
> bir deneyim oluşturmak. Bu doküman öğrenci tarafı ekranların UX/UI hedefini tarif eder; kodda var olan ekranlar için
> teknik detay → [`ogrenci.md`](ogrenci.md), ekran envanteri → [`../pages/00_pages_index.md`](../pages/00_pages_index.md).
>
> İlgili: [`00_roller_genel_bakis.md`](00_roller_genel_bakis.md) · [`ogrenci.md`](ogrenci.md) · [`../architecture/design_system.md`](../architecture/design_system.md) · [`../architecture/ux_rules.md`](../architecture/ux_rules.md)
> **Güncelleme:** 2026-11-28

---

## 1. Tasarım Felsefesi

Bu uygulama yalnızca ders yönetim sistemi değildir.

Öğrencinin;

- çalışmasını,
- motivasyonunu,
- hedeflerini,
- gelişimini

tek bir yerden takip edebileceği **kişisel eğitim asistanıdır**.

Tüm ekranlar aşağıdaki soruya cevap vermelidir:

> "Bu ekran öğrencinin bugün çalışmasına yardımcı oluyor mu?"

Eğer cevap **hayır**sa ekran yeniden tasarlanmalıdır.

---

## 2. Tasarım İlkeleri

### Günlük kullanım

Her ekran öğrenciyi tekrar uygulamaya getirmelidir. Öğrenci uygulamayı;

- sabah
- ders öncesi
- ders sonrası
- akşam

olmak üzere günde birden fazla kez açmalıdır.

### Hız

Öğrenci istediği işlemi **maksimum 3 dokunuş** ile yapabilmelidir. Örneğin:

```
Ana Sayfa
   ↓
Çalışmaya Başla
   ↓
Sayaç
```

### Motivasyon

Her ekranda öğrencinin ilerlediğini hissettiren bir öğe bulunmalıdır:

- ilerleme çubuğu
- streak
- rozet
- başarı
- grafik
- hedef

### Pozitif dil

| | Örnek |
|---|---|
| ❌ Yanlış | "Bugün çalışmadın." |
| ✅ Doğru | "Bugün 30 dakika daha çalışırsan hedefini tamamlayacaksın." |

---

## 3. Bilgi Hiyerarşisi

Her ekranda önem sırası:

1. **Bugün**
2. **Yapılması gerekenler**
3. **İlerleme**
4. **Geçmiş**

Geçmiş bilgiler hiçbir zaman ilk odakta olmamalıdır.

---

## 4. Öğrenci Navigasyonu

Bottom Navigation kullanılacaktır — **maksimum 4 sekme**:

```
🏠 Çalışma   ·   📚 Derslerim   ·   📊 Performans   ·   👤 Profil
```

> **Not (kod gerçeği, 2026-08-19 — Task 1, 4-sekme IA'ya indirgeme TAMAMLANDI):** `StudentBottomNav`
> (`StudentNavTab`) **4 sekme** ile uygulandı: **Çalışma** (`/student-home`) · **Derslerim** (`/student/lessons`)
> · **Performans** (`/student/performance`) · **Profil** (`/student/profile`). **Keşfet sekmesi kaldırıldı**
> (`student_discover_page.dart` silindi); `/student/discover` rotası artık `/student/lessons`'a redirect'lenir —
> keşif/arama işlevi Faz 4'te farklı bir giriş noktasıyla ele alınacak.
> Eski rotalar geri-uyum için redirect'lenir: `/student/tests`→`/student/performance`, `/student/calendar`→`/student/lessons`,
> `/student/studies`→`/student-home` (Task 3, sayfa silindi), `/student/more`→`/student/profile` (Task 6, sayfa silindi).
> **Derslerim** sayfası (`student_calendar_page.dart`) 2026-11-28'de **D3-A** düzenine geçti (§9a); sonunda
> **Ders araçları** bölümü (Dersler ve konular · Ödevlerim) yer alır. Eski **Diğer** hub'ı (`student_more_page.dart`) **kaldırıldı** (Task 6,
> 2026-07-21): tüm girdileri diğer sekmelere dağıtıldı — Rozetler/Hedefler → Çalış kısayolları (Task 2), Öğretmenlerim/
> Dersler & Konular/Ödevlerim/Notlarım → Derslerim "Ders araçları" (Task 4), Gelişimim → Performans (Task 3),
> Velim/Gizlilik/Bildirim/Abonelik/Ayarlar & Güvenlik/Çıkış → Profil'in yeni **Ayarlar menüsü** (Task 6). **Profil**
> artık ayrı sekme (`/student/profile`), `RoleScaffold` (lacivert rol başlığı) kullanır (AppBar yok).
> Sekme içerikleri (mevcut kod):
> - **Performans** (`/student/performance`) 🟢: **PF1-B (2026-11-29)** — tek soru: "hangi derste nasılım?". Üstte
>   **Bu hafta / Bu ay** dönem düğmesi ve **genel özet** kartı (çalışma süresi · gün · çalışma sayısı; çözülen soru ·
>   net oranı; doğru / yanlış / boş çubuğu). Altında süreye göre sıralı **ders kartları**: kapalıyken süre + son test
>   neti + önceki sonuca göre fark; açılınca test türü çipleri, net çizgi grafiği (son 6 sonuç, varsa hedef net
>   çizgisi), seçili sonucun doğru / yanlış / boş dağılımı, konulara göre süre ve **Çalış** / **Test sonucu gir**.
>   En altta **Konu gelişimi** (→ `/student/progress`) ve **Çalışma geçmişi** (→ `/study/history`). Hesap
>   `listTests` + `listSessions` + `getGoals` üzerinden istemcide yapılır (`performance/performance_logic.dart`).
>   Eski ekrandaki istatistik karoları, "Test / Deneme gir" bandı, Hedef net takibi kartı, Haftalık/Aylık analiz
>   çubukları ve Kişisel rekorlar kaldırıldı (hafta çubukları Çalışma'da, haftalık/aylık süre Çalışma geçmişi'nde,
>   hedef net Hedefler'de zaten var).
> - **Derslerim** (eski Takvim) 🟢: öğrencinin birleşik ders programı — öğretmenin planladığı dersler (salt-okunur, "Öğretmen"
>   rozeti, öncelikli) + öğrencinin kendi oluşturduğu dersler (renkli, düzenle/sil). Kompakt noktalı ay takvimi → seçili gün
>   zaman çizelgesi. Gün listesinin altındaki "Ders ekle" ile tek/haftalık kişisel ders eklenir; öğretmen dersinin saatine kendi dersi
>   eklenemez (çakışma reddi). Bkz. m04 §2.3.
> - **Öğretmenlerim** (Profil → Ayarlar menüsünden açılır) 🟡: **yalnızca bağlı öğretmen(ler)i** gösterir. **Öğretmen(ler)im 🟢** gerçek — bağlı öğretmen(ler)
>   güvenli öğrenci-kapsamlı derslerin (`GET /scheduling/students/{id}/lessons`, sahiplik `IStudentDirectory` ile doğrulanır, IDOR koruması)
>   `teacherUserId` kümesinden türetilir, profilleri `GET /api/teachers/profiles/{userId}` ile getirilip bilgi kartı olarak gösterilir
>   (avatar hero + ad/doğrulama + branş/konum/format meta + deneyim/eğitim/ücret istatistik bloğu + "Hakkında"; öğrenci ekranlarıyla tutarlı, birden fazla öğretmen desteklenir). Dersler bu ekranda listelenmez (Derslerim'de).
>   Ödevler/Ders Notları/Mesajlar hâlâ "yakında" (backend yok). (§10: yalnızca öğretmen bağlıysa gösterme — hiç öğretmen yoksa boş durum gösterilir.)
> - **Profil** (ayrı sekme, `/student/profile`) 🟢 — Profil PR2 (2026-12-02): `RoleScaffold` 1D başlık, sayfa/bölüm başlığı yok; **hedef kartı** (hedef sınav karosu + hedef metni + kalem→`/student/profile/edit`; Serin / En uzun seri / Çalıştığın gün — yalnız `getStreak`; rozet çubuğu→`/study/achievements`) · **kişiler kartı** (öğretmen + onaylı veli + bekleyen veli talebi yatay şeridi; öğretmen→tam sayfa ayrıntı, veli→`/student/parents`, bekleyen talep→alttan Onayla/Reddet; "+ Ekle"→Öğretmen ekle `/student/teacher/join` / Veli davet et `/student/parents`; Mesajlar satırı + okunmamış hapı) · **2×2 ayar karoları** (Üyeliğim `/membership` · Bildirimler · Gizlilik · Hesap `/account-info`) · Çıkış yap (alttan onay). 6'lı istatistik karoları ve "Hedef ekle" satırı kaldırıldı.

---

## 5. Ana Sayfa

Bu uygulamanın **en önemli ekranıdır**. Öğrenci uygulamayı açtığında aşağıdaki soruların cevabını anında görebilmelidir:

- Bugün ne kadar çalıştım?
- Bugünkü hedefim ne?
- Son test sonucum ne?
- Yaklaşan ders var mı?
- Devam etmem gereken çalışma hangisi?

### İçerik Sırası

**Karşılama**

```
Merhaba Furkan 👋
```

**Streak Kartı**

```
🔥 8 gündür çalışıyorsun
```

**Günlük Hedef**

```
██████░░░░
3 / 5 Saat
```

**Devam Et** — En son çalışılan konu, tek dokunuşla devam.

**Yaklaşan Ders** — Saat · Branş · Öğretmen

**Haftalık Grafik** — 7 günlük çalışma süresi (Bar Chart)

**Günlük Görevler** — Checkbox:

- [ ] Matematik
- [ ] Paragraf
- [ ] Fizik

> **Not (kod gerçeği, 2026-07-07, güncelleme 2026-07-21 Task 2):** `student_home_page.dart` bilgi hiyerarşisine (§3)
> göre yeniden düzenlendi: **büyük sayaç/başlat kartı en üstte** (0 tık — "Çalışmaya Başla", `/study/timer`'a doğrudan
> açar) → selamlama + **pozitif/güne özel motivasyon alt başlığı** ("Bugün 45dk daha çalışırsan hedefini
> tamamlayacaksın") → **Bugünkü çalışma + Günlük seri** (tek premium hero bloğu) → **Bugünün planı** (Ç-06
> occurrence'ları) → **ikincil kısayollar** (Hedefler · Rozetler · Manuel Ekle — Deneme Gir/Geçmiş artık Performans
> sekmesine ait, Task 3) → **İlerlemen** (bu hafta + rekor seri) → **Geçmiş** (son deneme + son çalışmalar).
> Henüz uygulanmadı: **Haftalık Grafik** (dashboard gün-bazlı veri döndürmüyor; `WeeklySummary.perDay` var ama panoya
> bağlı değil), **Günlük Görevler** (checkbox — veri yok). **Yaklaşan Ders** artık uygulandı (öğrenci-kapsamlı ders
> endpoint'i eklendi, `_UpcomingLessonCard`).

---

## 6. Çalışmaya Başla

Bu ekran uygulamanın **yıldız özelliğidir**. Forest + Pomodoro mantığı kullanılacaktır.

### Başlangıç

- Alanlar: **Ders · Konu · Süre**
- Buton: **Başlat**

### Sayaç

- Ortada büyük timer
- Altında: **Duraklat · Bitir**

### Seans Sonu

Gösterilecekler:

- Toplam süre
- Çalışılan konu
- Günlük toplam
- Kişisel not

---

## 7. Çalışmalarım (kaldırıldı — Task 3, 2026-07-21)

Bu, ayrı bir sekme olarak tasarlanmıştı; kod gerçeğinde `/student/studies` (`student_studies_page.dart`) idi.
Sayaç/başlat/istatistik (seri/hafta/toplam gün) kısmı Task 2'de `/student-home`'a taşınmıştı; kalan analiz
içeriği (haftalık grafik + ders bazlı dağılım) Task 3'te **Performans** sekmesine taşındı ve kaynak sayfa
silindi (`/student/studies` artık `/student-home`'a redirect'lenir). Bkz. §8 ve §4 notu.

Gösterilecek bilgiler (artık Performans'ta):

- Günlük çalışma
- Haftalık çalışma
- Aylık çalışma
- Ders bazlı dağılım

Grafikler: **Pie Chart · Bar Chart · Timeline**

---

## 8. Testler (artık Performans sekmesi — Task 3, 2026-07-21)

Test *eklemek* yerine **analiz** ekranı oluşturulacaktır. Kod gerçeğinde bu ekran `/student/performance`
(`student_tests_page.dart`) — **PF1-B (2026-11-29)** ile ders ders kuruludur: genel özet kartı + ders kartları
(net grafiği, doğru / yanlış / boş dağılımı, konulara göre süre). Aşağıdaki kart ve konu bazlı başarı taslağı
ilk vizyondur; güncel içerik için §4 notuna bakın. Farklı testlerin neti tek ortalamada karıştırılmaz: ortak ölçü
**net oranı**dır (her testin net / soru oranının ortalaması).

Kart:

```
35 Doğru
 4 Yanlış
 1 Boş
34 Net
```

Altında konu bazlı başarı:

```
Problemler   ████████
Fonksiyonlar ████
Geometri     ██
```

Trend: `↑ +5 Net` / `↓ -2 Net`

---

## 9. Hedefler

Gösterilecekler:

- Günlük hedef
- Haftalık hedef
- Aylık hedef
- Üniversite hedefi

Her hedef **Progress Bar** ile gösterilecektir.

> **Not (kod gerçeği, 2026-07-21 — Task 6):** "Hedefler" artık alt menüde ayrı sekme değil; **Çalış** sekmesinin
> ikincil kısayollarından açılır (`/student/goals-overview`, pushed; eski Diğer hub'ı kaldırıldı). Yerini
> alt menüde **Derslerim** sekmesi aldı (§9a).
>
> **Kod gerçeği (2026-11-28 — H1):** Hedefler sayfası `RoleScaffold` 1D başlığıyla açılır (alt menü ve uygulama içi
> geri yok). Gösterilenler: **Günlük**, **Haftalık** ve **Deneme neti** hedefi — her biri ilerleme çubuğu, kısa
> açıklama ("Bugün 15 dk kaldı", "Son deneme 26 net · 4 net kaldı") ve oranla. Aylık ve üniversite hedefi backend'i
> olmadığı için gösterilmez. Kalem kartı **yerinde** açar (−/+ adımlayıcı, ipucu, Vazgeç / Kaydet; aynı anda tek kart);
> ayrı form sayfası yoktur, eski `/study/goals` buraya yönlenir. Günlük ipucu motivasyonu somutlaştırır: "Günün
> seriye sayılması için en az 36 dk çalışman gerekir." Net hedefi Plus'a özeldir; ücretsiz üyede kilit hapı ve
> "Plus'a geç" görünür. Altta "Kimler görebilir?" kartıyla veli ve öğretmen paylaşımı aynı sayfadan yönetilir.
> Ayrıntı: [`../pages/study_student.md`](../pages/study_student.md).

---

## 9a. Derslerim (2026-07-08; D3-A yeniden tasarımı — 2026-11-28)

Öğrencinin **kişisel eğitim asistanı** vizyonunun (§1) merkez parçası: öğrenci bir öğretmeni olmasa bile kendi
çalışma programını kurar ve her gün buradan yönetir.

- **Birleşik görünüm:** Öğretmenin planladığı özel dersler + öğrencinin kendi oluşturduğu dersler bir arada; Tümü/Kendi/Öğretmen filtre çipleri.
- **Öncelik:** Öğretmen dersleri salt-okunur; öğrenci o slota kendi dersini ekleyemez (yalnız bilgi kutusu + sunucu reddi).
- **Düzen:** Filtre çipleri + sağda Takvim/Liste ikon düğmesi → Takvim'de kompakt ay (günde en çok 3 renkli nokta; "Yalnız bu haftayı göster / Tüm ayı göster" daraltması) → seçili günün zaman çizelgesi kartları (solda saat, nokta + çizgi, sağda beyaz kart; sol şerit yok) → gün listesinin altında tam genişlik **"<Gün>'e ders ekle"** (yüzen düğme yok) → Ders araçları (Dersler ve konular · Ödevlerim). Ay satırı (‹ ay › Bugün) iki modda da vardır; Bugün modu değiştirmez. Liste modu gün gün gider: içinde bulunulan ayda bugünden en az iki hafta (ay sonunda kısalmaz), diğer aylarda ayın tamamı.
- **Etkileşim:** Öğretmen dersine dokununca Ders Detayı; **kendi dersine dokununca kart yerinde açılır** — Başla (Kronometre) · Düzenle · çöp (alttan "Ders silinsin mi?" onayı). Açılır menü/seçenek sayfası yok.
- **Kendi programı (form v2):** Ders (katalog çipleri veya "Yeni ders") + Konu · Zaman (Tek sefer / Her hafta; gün düğmeleri, başlangıç/bitiş tarihi, başlangıç/bitiş saati, otomatik süre) · Hatırlatma · Not. Hazır süre çipi yok; tarih/saat serbest seçilir. Doğrulama hataları kırmızı satırla gösterilir ve Kaydet pasifleşir; boş ders adı hatası ise öğrenci adı değiştirmeden kırmızı gösterilmez (taze formda süre satırı kalır). Formun ifade edemediği mevcut tekrarlar (aylık, her N hafta/gün, sayıyla biten, bitişsiz haftalık) dokunulmadıkça aynen korunur.
- **Kronometre bağlantısı (§6):** Kronometre ders seçicisi takvimden beslenir; ders seçmeden başlatınca **serbest çalışma** kaydedilir.
- **Ders araçları:** Dersler ve konular (→`/study/catalog`) ve Ödevlerim (→`/student/assignments`; ÖD2 2026-11-29: son güne göre gruplu liste, satır → `/student/assignments/:id` tam sayfa ödev); Öğretmenlerim Profil'e, Notlarım Ders Detayı'na taşındı (Task 6).

Teknik: `GET /scheduling/students/{id}/calendar` (tekrarlar backend'de genişletilir) — bkz. [`../modules/m04_scheduling.md`](../modules/m04_scheduling.md) §2.3.

---

## 10. Öğretmenlerim

Bu sekme **yalnızca öğretmen bağlıysa** görünmelidir. Öğretmen(ler) öğretmen–öğrenci **bağından** gelir
(`GET /api/students/profiles/{studentId}/teachers`; 2026-11-28 Ö1 — dersi olmayan bağlı öğretmen de görünür);
hiç öğretmen yoksa boş durum + "Öğretmen ekle" satırı gösterilir.

İçerik yalnızca bağlı öğretmen(ler)in bilgi kartıdır; dersler bu ekranda değil **Derslerim** ekranında listelenir
(Derslerim'den Ders Detayı üzerinden ulaşılır — §9a).

- **Öğretmen satırları 🟢 (Ö1, 2026-11-28)** — tek beyaz kartta kişi satırları (avatar, ad + doğrulama rozeti, "Branş · Ders biçimi", sağda mesaj düğmesi); satıra dokununca **tam sayfa öğretmen ayrıntısı** (Deneyim/Eğitim/Saatlik, Konum, Ders biçimi, biyografi, "Mesaj gönder"; `GET /api/teachers/profiles/{userId}`). Altta **"Öğretmen ekle"** → tam sayfa davet kodu formu. Geri yalnız sistem geri. Ayrıntı: [`../pages/study_student.md`](../pages/study_student.md).
- Ders notu (yakında)
- Verilen ödev + teslim tarihi (yakında)
- Mesajlar 🟢 (satırdaki mesaj düğmesi / ayrıntıdaki "Mesaj gönder")

---

## 11. Profil

**İstatistik odaklı** olacaktır. Kartlar:

- Toplam çalışma
- Toplam test
- Toplam net
- En çok çalışılan ders
- Seri gün
- Rozetler

> **Not (kod gerçeği, 2026-07-21 — Task 6):** İstatistik kartlarına ek olarak sayfanın altında **Ayarlar menüsü**
> var: Velim (→`/student/parents`) · Gizlilik (→`/settings/privacy`; paylaşım anahtarları Hedefler'dekiyle aynı) · Bildirim ayarları
> (pasif, yakında) · Abonelik (pasif, Faz 5) · Ayarlar & Güvenlik (→`/account-info`) + **Çıkış yap** (bottom-sheet
> onayı, `AuthCubit.logout()`). Sayfa artık `RoleScaffold` ile ortak rol başlığını kullanır (AppBar yok — bottom nav'ın
> kök sekmesi). Eski **Diğer** hub'ı (`/student/more`) kaldırıldı; rota `/student/profile`'a redirect eder.

---

## 12. Oyunlaştırma

Öğrenci motive edilmelidir. Kullanılacak sistemler:

### Rozet

- İlk çalışma
- İlk 10 saat
- 100 saat
- 500 saat

### Streak

Günlük seri: **7 · 30 · 100 gün**

### Kişisel Rekor

- En uzun çalışma
- En yüksek net
- En iyi hafta

---

## 13. AI Koç (Premium)

AI öğrencinin verilerini analiz eder. Örnek:

> "Problemlerde son iki haftadır düşüş var. Yarın **45 dakika problem**, **30 dakika paragraf** öneriyorum."

AI **hiçbir zaman yargılayıcı** konuşmamalıdır.

---

## 14. UX Kuralları

- ✔ Büyük dokunma alanları
- ✔ Tek elle kullanım
- ✔ Az metin
- ✔ Çok görsel
- ✔ Renk yerine ikon desteği
- ✔ Her sayfada CTA
- ✔ Boş ekranlar motive edici olmalı
- ✔ Animasyonlar kısa
- ✔ Gereksiz popup kullanılmamalı

---

## 15. Tasarım Hissi

Arayüz aşağıdaki uygulamalardan ilham almalıdır:

- Duolingo
- Forest
- Notion Calendar
- Todoist
- Habitica
- TickTick

**Hedef:** Minimal · Modern · Premium · Sade · Motivasyon veren · Hızlı · Profesyonel

---

## 16. AI Tasarım Kuralları

AI yeni ekran tasarlarken aşağıdaki kurallara uymalıdır:

- Önce UX düşün, sonra UI tasarla.
- Gereksiz bileşen ekleme.
- Her ekranda tek ana amaç olsun.
- Kullanıcı dikkatini dağıtma.
- Mobil öncelikli tasarla.
- Material 3 prensiplerine uy.
- Component tabanlı düşün, reusable widget kullan.
- Responsive tasarla.
- Dark Mode destekle.
- Accessibility kurallarına uy.
- Premium hissiyat oluştur.

---

*Öğrenci Deneyimi (Student UX) — Vizyon & Tasarım Hedefi | Güncelleme: 2026-11-28*

Güncelleme: 2026-11-29 — Performans sekmesi PF1-B'ye göre yeniden anlatıldı (§4 notu, §8). · 2026-11-27 — `AppPageHeader` anıları `RoleScaffold`'a düzeltildi.

Güncelleme: 2026-11-28 — §10 Öğretmenlerim Ö1'e göre düzeltildi (bağdan beslenen satırlar, tam sayfa ayrıntı ve "Öğretmen ekle").

Güncelleme: 2026-11-29 — Ödevlerim ÖD2 (liste + tam sayfa ödev).

Güncelleme: 2026-11-28 — Derslerim D3-A düzeni ve ders formu v2 (§9a).

Güncelleme: 2026-11-28 — §9 Hedefler kod gerçeği (H1 yerinde düzenleme, Premium net kilidi, paylaşım kartı); Profil menüsü bağlantıları güncel rotalara düzeltildi.

Güncelleme: 2026-12-02 — Profil PR2: hedef kartı + öğretmen/veli şeridi (bekleyen veli talebi profilde onaylanır) + 2×2 ayar karoları; istatistik karoları ve Hedef ekle satırı kaldırıldı.

Güncelleme: 2026-12-02 — Hedefler net kilidi metni "Plus" (ürün adı Premium → Plus).

# Deneme gir T1 — tasarım (2026-11-28)

**Kaynak tasarım:** öneri tuvali `https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#page-denemegir` (T1 `DenemeSayac`, revize 2) ·
ana tuval `https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG#artboard-TestEntry` (aynı içerik). Kullanıcı onayı: "şuan çok güzel oldu, ana tuvale ve koda uygula".

**Dal / worktree:** `feat/deneme-gir-t1` · `.claude/worktrees/deneme-gir-t1` (main `1e4ac8c`'den). Commit atılmaz, kullanıcı karar verir.

## 1. Amaç

`/study/test` (TestEntryPage) ekranını T1'e çevirmek: tek sayfa, tür segmenti, katalogdan ders/konu, −/+ sayaçlı sonuç, kendiliğinden Boş,
canlı net, **her öğrenciye uyan Genel deneme** (aranabilir sınav listesi + "Diğer" ile serbest bölümler), kayıttan sonra özet ekranı.

## 2. Ekran

Kabuk `RoleScaffold` (1D öğrenci başlığı). Sayfa içi başlık **yok** ("Deneme gir" yazısı kaldırıldı), alt menü yok, uygulama içi geri yok;
sistem geri hiçbir durumda engellenmez. Gövde kaydırılır, altta sabit **durum satırı + Kaydet**.

### 2.1 Tür segmenti
Üç sekme: **Konu testi** · **Branş denemesi** · **Genel deneme**.
- `initialType` eşlemesi: `Topic` → Konu testi; `Branch` ve `Subject` → Branş denemesi; `General` → Genel deneme; null/bilinmeyen → **Konu testi**.
- Bugünkü "Ders denemesi" seçeneği kalkar (Branş denemesine katılır).

### 2.2 Konu testi / Branş denemesi
- **Ders** kartı: öğrencinin kataloğundaki aktif dersler çip olarak (`listSubjects`, seçili = lacivert dolu). `initialSubject` katalogda yoksa
  listenin başına seçili bir çip olarak eklenir (kataloğa yazılmaz). Sonda kesikli **"Yeni ders"** çipi: dokununca yerinde ad alanı + "Ekle"
  açılır → `createSubject` → yeni ders seçilir. Katalog boşsa yalnız "Yeni ders" görünür.
- **Konu · isteğe bağlı** (yalnız Konu testi): seçili katalog dersinin aktif konuları (`orderIndex` sırası). Dokununca seçilir, tekrar dokununca
  kalkar. Kesikli **"Yeni konu"** → ad alanı + "Ekle" → `addTopic` → seçilir. Ders katalogda değilse "Yeni konu" görünmez.
- **Deneme adı · isteğe bağlı** (yalnız Branş denemesi), yer tutucu `Örn. Matematik Branş 4`.
- **Sonuç** kartı: **Soru sayısı / Doğru / Yanlış** satırları; her birinde 44 px `−`, 64 px sayı kutusu (yalnız rakam, en fazla 3 hane, yazılabilir), 44 px `+`.
  `−` 0'ın altına, `+` 999'un üstüne çıkmaz. **Boş** satırı "Kendiliğinden hesaplanır" = max(0, Soru − Doğru − Yanlış); taşmada `—`.
  Altında D/Y/B oranlı yatay çubuk (yeşil `#127A5B`, kırmızı `#E5484D`, gri `#CBD2DC`) ve **Net** + kural satırı + 32 px net.
  Doğru + Yanlış > Soru iken Doğru/Yanlış kutularının kenarı kırmızı.

### 2.3 Genel deneme
- **Sınav** kartı: seçme alanı (60 px, sınav adı + alt satır `N bölüm · Q soru`; Diğer'de `N ders · Q soru` ya da bölüm yoksa
  `Dersleri ve soru sayılarını sen belirle`) + aşağı ok. Dokununca **yerinde açılır** (alt sayfa / menü yok): "Sınav ara" alanı + en fazla
  392 px yüksekliğinde kaydırılan gruplu liste. Satır: ad + `N soru` + seçiliyse onay işareti ve `#EAF2FB` zemin. En altta "Listede yoksa" grubu
  ve **Diğer** satırı ("Dersleri ve soru sayılarını sen belirlersin") her zaman görünür. Arama sonuçsuzsa: `“{arama}” listede yok. Diğer'i seçip dersleri kendin ekleyebilirsin.`
  Seçince liste kapanır, arama temizlenir.
- **Diğer** seçiliyken: "Kaç yanlış 1 doğruyu götürür?" segmenti **Götürmez · 3 yanlış · 4 yanlış**.
- **Deneme adı · isteğe bağlı**; yer tutucu `Örn. {kısa ad} Deneme 5`, Diğer'de `Örn. Okul denemesi 2`.
- **Bölümler** kartı: her bölüm satırı = ad + bölüm neti, altında 4 sütun **Soru / Doğru / Yanlış / Boş** (Boş salt okunur). Hazır sınavda
  soru sayıları değiştirilebilir ama bölüm eklenip çıkarılamaz. Diğer'de her satırın sağında 44 px `×` ("{ad} dersini çıkar").
- Diğer'de ders ekleme yerinde açılır: bölüm yokken başlık "Denemedeki dersleri ekle" + ipucu "Denemendeki dersleri seç ya da adını yaz; her birinin
  soru sayısını sen girersin." ve açık kalır; bölüm varken kesikli "Ders ekle" düğmesi → başlık "Başka ders ekle" + **Bitti**. Çipler: katalog
  dersleri (eklenmiş olanlar hariç, büyük/küçük harf ve Türkçe harf duyarsız karşılaştırma) + kesikli "Yeni ders" → ad alanı + "Ekle"
  (boş ya da var olan ad eklenmez; Diğer'de yazılan ad kataloğa **yazılmaz**). Eklenen bölümün soru sayısı boş başlar.
- Altta **Toplam net** + `{toplam soru} soru · {kural}`.

### 2.4 Ayrıntılar
**Çözdüğün gün** (tarih seçici, en geç bugün, varsayılan bugün) ve **Süre (dk)** (isteğe bağlı). **Genel denemede Süre gizlenir**
(backend `CreateMockExamCommand` süre almıyor; ana tuvaldeki TestEntry de buna göre güncellenir).

### 2.5 Durum satırı ve Kaydet (öncelik sırasıyla ilk eşleşen)
Konu/Branş:
1. ders yok → `Dersi seç.`
2. Soru 0 → `Soru sayısını gir.`
3. Doğru+Yanlış > Soru → `Doğru ve yanlış toplamı soru sayısını geçemez.` (kırmızı)
4. tarih ileri → `İleri bir tarih seçilemez.` (kırmızı)
5. geçerli → `{Q} soru · {D} doğru · {Y} yanlış · {B} boş` (gri)

Genel:
1. bölüm yok → `Denemedeki en az bir dersi ekle.`
2. taşan bölüm → `{ad}: doğru ve yanlış toplamı soru sayısını geçemez.` (kırmızı)
3. soru sayısı 0 olan bölüm → `{ad} için soru sayısını gir.`
4. hiçbir bölümde doğru/yanlış yok → `Bölüm sonuçlarını gir.`
5. tarih ileri → `İleri bir tarih seçilemez.` (kırmızı)
6. geçerli → `Toplam {Q} soru · {net} net`

Geçersizken Kaydet gri ve pasif; kayıt sürerken yükleniyor.

## 3. Net ve yanlış kuralı

`net = Doğru − Yanlış / bölen`; bölen null ise `net = Doğru`. Kural metni: bölen varsa `{bölen} yanlış 1 doğruyu götürür`, yoksa `Yanlışlar neti düşürmez`.
Sayı biçimi: en çok 2 ondalık, Türkçe virgül, sondaki sıfırlar atılır, eksi `−` (örn. `76,5`, `10,67`, `63`).

- **Konu/Branş böleni** profilin `targetExam`'ından (backend `ExamPenalty` ile aynı): `LGS` → 3; `School`, `YDS` → yok; diğerleri (`None`, `TYT`, `AYT`, `Other`) → 4.
- **Hazır sınav böleni** katalogdan (§4). **Diğer** segmentin seçimi; varsayılan profilden (LGS → 3, School/YDS → Götürmez, diğer → 4).
- **Backend'e gönderim:** bölen her zaman açık gönderilir; "götürmez" = `2147483647` (backend'in "yanlış götürmez" için sakladığı `int.MaxValue`;
  handler `PenaltyDivisor > 0` değerini aynen kullanır). `ExamPenalty` ve `recordTest` imzası değişmez.

## 4. Sınav kataloğu (mobilde sabit, `exam_catalog.dart`)

`code` backend'e `ExamType` olarak gider (görünen ad değil). Arama: ad + kısa ad + anahtar kelimeler + grup, Türkçe harfler katlanarak (ı/İ→i, ş→s, ğ→g, ü→u, ö→o, ç→c).

| Grup | code | Ad | Kısa | Anahtar | Bölen | Bölümler (soru) |
|---|---|---|---|---|---|---|
| Ortaokul | LGS | LGS | LGS | liseye gecis | 3 | Türkçe 20, Matematik 20, Fen Bilimleri 20, İnkılap Tarihi 10, Din Kültürü 10, Yabancı Dil 10 |
| Ortaokul | IOKBS | Bursluluk (İOKBS) | Bursluluk | iokbs burs | 3 | Türkçe 20, Matematik 20, Fen Bilimleri 20, Sosyal Bilgiler 20 |
| Üniversiteye giriş | TYT | TYT | TYT | yks | 4 | Türkçe 40, Sosyal Bilimler 20, Temel Matematik 40, Fen Bilimleri 20 |
| Üniversiteye giriş | AYT-SAY | AYT · Sayısal | AYT | yks | 4 | Matematik 40, Fizik 14, Kimya 13, Biyoloji 13 |
| Üniversiteye giriş | AYT-EA | AYT · Eşit ağırlık | AYT | yks ea | 4 | Matematik 40, Edebiyat 24, Tarih-1 10, Coğrafya-1 6 |
| Üniversiteye giriş | AYT-SOZ | AYT · Sözel | AYT | yks | 4 | Edebiyat 24, Tarih-1 10, Coğrafya-1 6, Tarih-2 11, Coğrafya-2 11, Felsefe grubu 12, Din Kültürü 6 |
| Üniversiteye giriş | YDT | YDT · Yabancı dil | YDT | yks ayt dil | 4 | Yabancı Dil 80 |
| Üniversiteye giriş | MSU | MSÜ | MSÜ | askeri harp | 4 | TYT bölümleri |
| Lisansüstü ve geçiş | ALES | ALES | ALES | yuksek lisans | 4 | Sayısal 50, Sözel 50 |
| Lisansüstü ve geçiş | DGS | DGS | DGS | dikey gecis | 4 | Sayısal 50, Sözel 50 |
| Yabancı dil | YDS | YDS | YDS | yabanci dil ingilizce | yok | Yabancı Dil 80 |
| Yabancı dil | EYDS | e-YDS | e-YDS | eyds yabanci dil ingilizce | yok | Yabancı Dil 80 |
| Yabancı dil | YOKDIL | YÖKDİL | YÖKDİL | yabanci dil ingilizce | yok | Yabancı Dil 80 |
| Kamu personeli (KPSS) | KPSS-L | KPSS Lisans · GY-GK | KPSS | genel yetenek genel kultur | 4 | Türkçe 30, Matematik 30, Tarih 27, Coğrafya 18, Vatandaşlık 9, Güncel Bilgiler 6 |
| Kamu personeli (KPSS) | KPSS-O | KPSS Önlisans | KPSS | on lisans | 4 | KPSS bölümleri |
| Kamu personeli (KPSS) | KPSS-M | KPSS Ortaöğretim | KPSS | lise | 4 | KPSS bölümleri |
| Tıpta uzmanlık | TUS | TUS | TUS | tip | 4 | Temel Tıp Bilimleri 100, Klinik Tıp Bilimleri 100 |
| — | OTHER | Diğer | — | — | segment | öğrenci belirler |

**İlk seçili sınav** profilden: `LGS` → LGS; `TYT`, `AYT` → TYT; `YDS` → YDS; diğer (`None`, `School`, `Other`) → Diğer.
AGS ve DUS güncel dağılımları doğrulanamadığı için yok (Diğer ile girilir). Katalog ileride backend'e taşınabilir; bu iş kapsamında değil.

## 5. Kayıt

- **Konu/Branş:** `recordTest(testType: 'Topic' | 'Branch', subject, topic (Konu'da), testName (Branş'ta), totalQuestions = Soru,
  correct, wrong, blank = Boş, penaltyDivisor (§3), durationMinutes (>0 ise), takenOnUtc)`.
- **Genel:** yeni `createMockExam(studentId, examType: code, takenOnUtc, sections)` → `POST /api/study/students/{id}/mock-exams`;
  her bölüm `{subject: ad, testName: deneme adı?, totalQuestions, correct, wrong, blank, penaltyDivisor}`. Diğer'de `examType = 'OTHER'`.
- **takenOnUtc:** seçili gün bugünse `DateTime.now()`, değilse o günün yerel 12:00'si → UTC.
- Hata: `ApiException.message` durum satırında kırmızı + SnackBar; form korunur.

## 6. Özet ekranı (kayıttan sonra; bugünkü snack + geri dönüşün yerine)

Yeşil onay dairesi, başlık **Test kaydedildi** (Konu) / **Deneme kaydedildi** (Branş, Genel), alt satır
(Konu: `ders · konu · Konu testi`; Branş: `ders · ad · Branş denemesi`; Genel: `sınav adı · ad · Genel deneme`, Diğer: `ad ya da "Diğer sınav" · Genel deneme`),
44 px net + "net". **Karşılaştırma hapı** (yalnız önceki kayıt bulunursa): `+1,75 net · önceki 12,5` (artış/eşit: `successSurface` + `successText`),
`−2 net · önceki 15` (düşüş: `#F3F5F8` + `textSecondary`). Satırlar: Konu/Branş → Doğru, Yanlış, Boş, Tarih (`Bugün`/`Dün`/`28 Kasım`), Süre (`50 dk` ya da `—`);
Genel → her bölüm `{net} net` + Tarih. Düğmeler: **Yeni sonuç gir** (form sıfırlanır; tür, ders, sınav, Diğer bölüm adları/soru sayıları ve ceza korunur,
doğru/yanlış boşalır) · **Tamam** (`pop(true)`). Sistem geri normal çalışır (çağıranlar sonuca bakmadan yeniden yükler).

**Önceki kayıt:**
- Konu: aynı ders + aynı konu (konu yoksa konusuz) + `testType == 'Topic'`; Branş: aynı ders + `testType == 'Branch'`; yeni kaydın id'si hariç, en yeni.
  Kaynak: `GET /students/{id}/test-results?subject=&topic=&limit=20` (TakenOnUtc'ye göre azalan).
- Genel (hazır sınav): yeni uç `GET /students/{id}/mock-exams?examType={code}&limit=5`, yeni kaydın id'si hariç en yeni. **Diğer'de karşılaştırma yok.**
- Arama hatası → hap gösterilmez (sessiz).

## 7. Yüklenme

Açılışta paralel: katalog (`listSubjects`) ve profil (`StudentRepository.getByUser(oturum userId)` → `targetExam`). Profil hatası → `None` varsayılır.
Katalog hatası → `ErrorStateView` + Tekrar dene. Yüklenirken ortada `CircularProgressIndicator`.

## 8. Backend

Yeni uç: `GET /api/study/students/{studentId}/mock-exams?examType=&limit=` → `[{id, examType, takenOnUtc, totalNet}]`, `TakenOnUtc` azalan;
`limit` varsayılan 20, 1–100 arası kırpılır; `examType` verilirse büyük/küçük harf duyarsız eşitlik. Free üyelikte test listesiyle aynı 30 gün
kırpması (`MembershipGate.ClampFrom`). `IStudentScopedRequest` (öğrenci kendi, bağlı veli/öğretmen kuralları mevcut uçlarla aynı).

## 9. Bilinen yan etki (kapsam dışı, kullanıcıya bildirilir)

Genel deneme bölümleri `TestType.Subject` satırı olarak kaydedilir; mevcut test listesi, net trendi ve panodaki "son test" bunları ayrı satır olarak
gösterir ("Temel Matematik", "Sayısal" gibi adlar ders gibi görünür). Gruplama ayrı bir iştir.

## 10. Birleşme notu

`feat/ogrenci-ders-detay-d2b` de `test_entry_page.dart`'a `initialSubject`/`initialType` + `kTestTypeTopic` ekliyor. Bu dal aynı kamu yüzünü
(`TestEntryPage({studentId, initialSubject, initialType})`, `const kTestTypeTopic = 'Topic'`) ve router'daki aynı iki satırı taşır;
çakışmada `test_entry_page.dart` için **bu dalın sürümü** alınır.

D2b dalında ayrıca izlenmeyen (untracked) `mobile/test/features/study/test_entry_prefill_test.dart` vardır; ESKİ formu doğrular (ilk TextField = 'Matematik', 'Genel deneme' metni yok, bilinmeyen tür → Genel). İki daldan ikincisi birleşirken bu test silinir (ön doldurmayı bu dalın `test_entry_page_test` dosyası kapsar) ve `doc/pages/study_student.md` içindeki `/study/test` satırı bu dalın metniyle çözülür.

## 11. Dokümanlar

`doc/modules/m08_study.md` (yeni uç), `doc/modules/00_genel_bakis.md` (uç envanteri), `doc/pages/study_student.md` (Deneme gir bölümü),
`doc/pages/00_pages_index.md` (satır güncelleme gerekiyorsa), `doc/roles/ogrenci.md` (deneme girişi yeteneği). Her birinin "Güncelleme" tarihi 2026-11-28.

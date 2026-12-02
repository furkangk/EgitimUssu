# Öğrenci "Hedefler ve paylaşım" — H1 ekranı + gerçekten çalışan dört paylaşım anahtarı (tasarım)

**Tarih:** 2026-11-28 · **Durum:** Kullanıcı onayladı (2026-11-28; gözden geçirme yapıldı) · **Dal:** `feat/hedefler-h1` (worktree
`.claude/worktrees/hedefler-h1`, `main`'den) · **Tasarım kaynağı:** öneri tuvali
`https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#page-hedefler` → `HedefKart.dc.html` (H1). Ana tuval
(`https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG`) koddan önce güncellenecek (bkz. §7).

## 1. Neden
- Öğrencinin hedefleri bugün iki ekrana bölünmüş: `/student/goals-overview` (Hedeflerim özeti) ve `/study/goals`
  (üç `TextField`'lı form + dört paylaşım anahtarı). Kullanıcı üç öneriden **H1**'i seçti: tek sayfa, kartlar,
  yerinde düzenleme.
- Formdaki dört paylaşım anahtarı (Velin/Öğretmenlerin × Çalışma süren/Deneme sonuçların) **hiçbir şeyi
  değiştirmiyor**: M08 `StudyStudent.Share*With*` yalnız yeni kayıtlara `IsSharedWith*` damgası basıyor, hiçbir okuyucu
  bu damgaya bakmıyor. Velinin/öğretmenin ne gördüğünü yalnız Gizlilik'teki iki anahtar (M15 `UserSetting`
  `ShareStudyDataWithParent/Teacher`, KVKK açık rızasıyla AND'lenir) belirliyor; çalışma/deneme ayrımı yok.
- Kullanıcı kararı: **dört anahtar gerçekten çalışsın.**

## 2. Kullanıcı kararları
1. **Ekran = H1.** Hedeflerim ile form tek sayfada birleşir.
2. **Dört anahtar gerçek:** Velin × {Çalışma süren, Deneme sonuçların}, Öğretmenlerin × {Çalışma süren, Deneme sonuçların}.
3. **"A · Tek yer":** Hedefler sayfasındaki anahtar rızayı da verir. Bir kişinin (Velin / Öğretmenlerin) iki anahtarı
   da kapalıyken birini açmak kısa bir onay ister ve rızayı kaydeder; o kişinin iki anahtarı da kapanınca rıza geri
   çekilir. Gizlilik'te **aynı dört anahtar** görünür; iki ekran aynı ayarı okur/yazar.
4. **Yol 1 · Tek kaynak Settings (M15):** dört bayrak `UserSetting`'te tutulur; rıza bugünkü gibi Identity'de kişi
   bazında. M08'deki etkisiz bayraklar ve damgalar kaldırılır. Bugün paylaşanların deneme paylaşımı da açık başlar.
5. **Veli panelinde "Deneme sonuçları" bölümü** eklenir (bugün yok).
6. **"Paylaşım düzeyi" (Standart / Sınırlı / Gizli) kaldırılır.** Kimin neyi göreceğini yalnız dört anahtar belirler
   (düzey, anahtarlar açıkken veriyi gizleyip "açtım ama görünmüyor"a yol açıyordu).

## 3. Hedefler / hedef olmayanlar / anti-hedefler
**Hedefler:** H1 ekranının kodlanması · dört anahtarın veli paneli, raporlar ve gelişim ekranında gerçekten uygulanması
· Gizlilik ile tam tutarlılık · "Paylaşım düzeyi"nin kaldırılması · kapatılan paylaşımın oluşmuş PDF'lere de uygulanması
· veli panelinde deneme bölümü · seri eşiği sıfırlanma hatasının giderilmesi.

**Hedef olmayanlar:** öğretmen bazında ayrı paylaşım (tüm öğretmenler tek anahtar) · KVKK metin içeriğinin
değişmesi (`ConsentDocuments.Version = "v0-taslak"` aynen) · H2'deki "Seri için en az" ayarı (H1'de yok) · deneme
girme ekranı (T1–T3 ayrı iş) · veli için deneme detay/geçmiş sayfası.

**Anti-hedefler (çalışsa bile başarısızlık sayılır):**
- "Açtım ama görünmüyor": anahtar açık görünürken veri karşı tarafa gitmiyor.
- İki ekranda (Hedefler, Gizlilik) aynı anda farklı durum.
- Rıza kaydı olmadan veri paylaşılması.
- Göç sonrası bugün paylaşım açık olan bir öğrencinin velisinin/öğretmeninin gördüğü verinin azalması veya artması.
  *Bilinen tek istisna:* "Sınırlı" düzeyindeki öğrencide veli seri ve ders dağılımını da görmeye başlar (düzey
  kalktığı için; karar 6). Sahada kullanıcı olmadığından kimseyi etkilemez.

## 4. Mevcut durum (koddan doğrulandı)
| Konu | Yer |
|---|---|
| Etkisiz anahtarlar (mobil) | `mobile/lib/features/study/presentation/pages/study_goals_page.dart` → `StudyRepository.getSharing/updateSharing` |
| Etkisiz anahtarlar (M08) | `StudyDomainModel.cs` `StudyStudent.Share*With*` (≈830–857); damga: `StudySession`/`TestResult` `IsSharedWith*` (≈83, 461); yazanlar `StudySessionFeatures.cs:226,279`, `StudyTestFeatures.cs:103`, `StudyMockExamFeatures.cs:106`; uç `GET/PUT /study/students/{id}/sharing` (`StudyModule.cs:61-62`), `StudyProgressFeatures.cs:30,221,246`; DTO alanları `StudyPolicies.cs:273,278` |
| Gerçek ayar | `Settings/Domain/SettingsDomainModel.cs` `UserSetting.ShareStudyDataWith*` + `SetStudySharing`; uç `PUT /settings/users/{id}/study-sharing` (`SettingsModule.cs:34`, istek `SetStudySharingRequest(ShareWithTeacher, ShareWithParent, ConsentVersion)`); `SetStudySharingCommandHandler` (`SettingsFeatures.cs`) rızayı `IUserConsentDirectory.RecordStudyAsync(teacher, parent, version)` ile kaydeder |
| Rıza | `Identity/Infrastructure/UserConsentDirectory.cs`: kişi bazında `study_teacher` / `study_parent` amaçları, her çağrıda iki satır (granted/withdrawn) |
| Okuma sözleşmesi | `Shared/Contracts/StudentPrivacyContract.cs` `StudentPrivacy(ShareStudyDataWithParent, ShareStudyDataWithTeacher, Level)`; uygulayan `Settings/Infrastructure/StudentPrivacyDirectory.cs` (kayıt yoksa kapalı; bayrak AND rıza) |
| Okuyucular | Veli paneli `Parents/Application/ParentFeatures.cs` `GetChildDashboardQueryHandler` (≈604–650: haftalık süre, seri, ders dağılımı — yalnız çalışma) · Raporlar `Reporting/Application/ReportingPolicies.cs` `StudentReportPrivacyGate` → `ReportingAnalyticsFeatures.cs:217` (haftalık: StudyMinutes, SessionCount, TestCount), `:264` (aylık performans), `StudentReportFeatures.cs:347` (PDF) · Gelişim `ProgressTracking/Application/ProgressTrackingFeatures.cs` `ProgressPrivacyFilter` + `SharedProgressOverviewHandler` (konu hâkimiyeti: çalışma dk + test neti + ders katılımı karışık) |
| Gizlilik ekranı | `mobile/lib/features/settings/presentation/pages/privacy_settings_page.dart` (iki `SwitchListTile`), `SettingsCubit.setStudySharing`, `SettingsRepository.setStudySharing` |
| Kayıtta rıza | `mobile/lib/features/auth/presentation/cubit/auth_cubit.dart` ≈139: kayıt sırasında `setStudySharing(teacher, parent, version)` |
| Hedef modeli | `mobile/lib/features/study/domain/study_contracts.dart` `StudyGoal` (eşik alanı yok); repo PUT'u `streakThresholdPercent` göndermiyor → API varsayılanı 60 (`StudyModule.cs:165,293`) → `UpdateGoals` eşiği ezer (`StudyProgressFeatures.cs:124`) |
| Rotalar | `app_router.dart`: `/student/goals-overview` → `StudentGoalsOverviewPage`, `/study/goals?studentId=` → `StudyGoalsPage`; `route_access.dart:36` |

## 5. Yaklaşımlar (değerlendirilen)
1. **Seçilen — Settings tek kaynak.** `UserSetting`'e iki deneme bayrağı; rıza kişi bazında kalır; okuyucular veri
   türüne göre bayrak seçer. Bedel: Settings'e iki sütun + göç. Tek sahip, okuyucular zaten bu sözleşmeyi okuyor.
2. **M08'de tut.** Alanlar ve uç hazır; ama rıza Settings/Identity'de kalır → iki sahip, her değişiklikte iki modül
   birlikte güncellenmeli; yarım kalırsa "açtım ama görünmüyor" geri gelir. Reddedildi (karar 3'e ters).
3. **Kayıt damgasına göre süz.** Kapatınca geçmiş görünmeye devam eder; rızanın geri çekilmesiyle çelişir. Reddedildi.

## 6. Tasarım
### 6.1 Arka taraf
**a) Settings (M15) alanları.** `UserSetting`:
`ShareStudyDataWithTeacher`, `ShareStudyDataWithParent` (anlam: **çalışma verisi**; ad korunur) +
yeni `ShareTestsWithTeacher`, `ShareTestsWithParent` (**deneme verisi**). `SetStudySharing(studyTeacher, testsTeacher,
studyParent, testsParent, now)`. EF göçü: iki `bool` sütun, `NOT NULL DEFAULT false`; aynı göçte veri kopyası
`share_tests_with_* = share_study_data_with_*` (bugün tek bayrak her şeyi kapsıyor → görünürlük değişmez).
**Düzeyin kaldırılması (karar 6):** aynı göçte, kopyadan **sonra**: `privacy_level = Hidden` → dört bayrak `false`;
`Limited` → iki deneme bayrağı `false` (Sınırlı zaten deneme ayrıntısını gizliyordu); ardından `privacy_level` sütunu
düşer. `PrivacyLevel` enum'u, `UserSetting.PrivacyLevel`, `UpdatePreferences`'taki parametre ve
`PUT /settings/users/{id}` isteği/yanıtındaki `PrivacyLevel` alanı kaldırılır.

**b) Uç.** `PUT /settings/users/{id}/study-sharing` isteği:
`(bool ShareWithTeacher, bool ShareWithParent, bool ShareTestsWithTeacher, bool ShareTestsWithParent, string? ConsentVersion)`.
- `ShareWith*` = çalışma bayrakları, `ShareTestsWith*` = deneme bayrakları; **dördü de zorunlu** (sahada eski
  istemci yok; iki bayraklı bir çağrının deneme bayraklarını sessizce ezmesi önlenir).
- Rıza: `RecordStudyAsync(teacher: studyT || testsT, parent: studyP || testsP, version)`. Bir kişinin iki bayrağı da
  `false` → o amaç `withdrawn`.
- Yanıt `StudySharingResponse` ve `GET /settings/users/{id}` yanıtı dört bayrağı da rızayla AND'lenmiş döner.
- Yetki: bugünkü `SettingsAuthorizer` (yalnız kendi kaydı) aynen.

**c) Sözleşme.** `StudentPrivacy(ShareStudyDataWithParent, ShareStudyDataWithTeacher, ShareTestsWithParent,
ShareTestsWithTeacher)`; `Level` alanı ve `StudyPrivacyLevel` enum'u kaldırılır. `StudentPrivacyDirectory` dördünü de
ilgili rızayla AND'ler. Okuyuculardaki Limited dalları (Parents `isLimited`, Reporting `ReportVisibility.Limited`,
`ProgressPrivacyFilter` Limited) kalkar: her veri türü ya tam görünür ya gizli. "Öğrencinin kullanıcısı yoksa paylaşım açık" (Reporting/ProgressTracking) ve "çözülemezse gizli" (Parents)
kuralları aynen.

**d) Okuyucu eşlemesi.**
| Okuyucu | Çalışma bayrağı | Deneme bayrağı |
|---|---|---|
| Veli paneli `study` bölümü (haftalık dk, seri, ders dağılımı) | ✔ | — |
| Veli paneli **yeni** `tests` bölümü | — | ✔ |
| Rapor haftalık satır: `StudyMinutes`, `SessionCount` | ✔ | — |
| Rapor haftalık satır: `TestCount` | — | ✔ (kapalıysa 0) |
| Rapor aylık performans (`:264`) | — | ✔ (kapalıysa boş liste) |
| PDF rapor: çalışma süresi | ✔ | — |
| PDF rapor: ders bazında performans | — | ✔ |
| PDF rapor: ders sayısı, ödev tamamlama | en az biri açıksa gösterilir | |
| Gelişim özeti (konu hâkimiyeti, zayıf/güçlü konular) | — | ✔ |
- `StudentReportPrivacyGate.ResolveAsync` iki ayrı görünürlük döner (`Study`, `Tests`), her biri Full ya da Hidden
  (Limited kalkar). PDF: ikisi de Hidden → bugünkü `ReportNotShared`; biri Hidden → o bölüm
  PDF'te "Paylaşılmıyor" yazar (bölüm silinmez).
- `ProgressPrivacyFilter.Apply` audience için **deneme** bayrağını kullanır.
- **"Paylaşılmıyor" ile "veri yok" ayrılır:** haftalık çalışma (`study-analysis`), aylık performans ve gelişim özeti
  yanıtları tür bazında `IsStudyShared` / `IsTestsShared` taşır (biçim kurucunun). Çalışma gizliyse haftalık satırlar
  `0 dk` olarak değil "paylaşılmıyor" olarak işaretlenir; istemci "0 dk çalıştı" çizmez (bkz. §6.2g).
- **PDF indirme anında yeniden denetim:** rapor kaydı hangi bölümleri (çalışma / deneme) içerdiğini saklar;
  `GET /api/reporting/reports/{id}/file` indirenin rolüne göre **güncel** görünürlüğü kontrol eder. İçerdiği bir bölüm
  artık o kişiye gizliyse indirme reddedilir ("Bu rapor artık paylaşılmıyor"). Gerekçe: §8.1 (kapatınca geçmiş de gizlenir).

**e) Veli paneli deneme bölümü.** Yeni sözleşme `IStudyTestDigestDirectory.GetRecentAsync(studentId, take: 5)`
(Study modülü uygular) → `StudyTestDigestItem(Title, Net, TakenOnUtc)`, en yeni önce. Genel deneme (`MockExam`) tek
satır olur: başlık `ExamType` (ör. "TYT"), net `TotalNet`; ona bağlı ders satırları (`TestResult.MockExamId != null`)
ayrıca listelenmez. Tekil test: başlık "{Subject} · {tür etiketi}" (`TestType`: Branch "Branş denemesi", General "Genel
deneme", Subject "Ders denemesi", Topic "Konu testi"). `ChildDashboardResponse`'a
`Tests(bool IsShared, IReadOnlyCollection<…> Items)` eklenir; paylaşım kapalıysa sözleşme hiç çağrılmaz, `IsShared=false`,
boş liste (bugünkü `study` deseni).

**f) M08 temizliği.** *(Sürümleme: `doc/architecture/api_versioning.md` uç/alan kaldırmayı ve anlam
değişikliğini kırıcı sayıp v2 + 90 gün ister; ancak sahada istemci yok — "Canlı üretim servisi yok, önce proje
tamamlanacak" (ILERLEME.md, kullanıcı 2026-11-13). Bu yüzden doğrudan kaldırılır; api_versioning.md'ye bu istisna
bir satırla not edilir.)* Kaldırılır: `StudyStudent.Share*With*`, `UpdateStudySharing` komutu/işleyicisi/doğrulayıcısı,
`GET/PUT /study/students/{id}/sharing`, `StudySession`/`TestResult` `IsSharedWith*` alanları ve yazıldıkları yerler,
DTO'lardaki `IsSharedWith*` alanları. EF göçü sütunları düşürür (veri anlamsız damga; kayıp yok).

**g) Seri eşiği hatası ve Premium net.** `UpdateGoalsRequest.StreakThresholdPercent` (`StudyModule.cs:293`, bugün `int = 60`) ve `UpdateStudyGoalsCommand` → `int?`; `null` ise mevcut eşik korunur
(handler `goal.StreakThresholdPercent`'i geçirir; hedef yoksa 60). Mobil alanı göndermez.
Premium kapısı (402) yalnız `TargetNet` **değişiyorsa** çalışır: Premium'u bitmiş ve kayıtlı net hedefi olan
öğrenci günlük/haftalık hedefini kaydederken kayıtlı değeri aynen gönderir, 402 almaz ve hedefi silinmez.

### 6.2 Mobil
**a) Hedefler sayfası (H1).** Kaynak: `HedefKart.dc.html`. 1D başlık; alt menü ve uygulama içi geri yok.
- Tek rota: `/student/goals-overview` H1'i gösterir; `/study/goals` buraya yönlenir (eski derin bağlantılar).
  Ç7'deki "Hedeflerim" kısayolu ve `route_access` uyumlu kalır. `StudyGoalsPage` silinir.
- Kartlar: **Günlük** (−/+ adım 5 dk, 10–480), **Haftalık** ("Haftalık hedef koy" anahtarı + −/+ adım 30 dk,
  60–3000), **Deneme neti** ("Net hedefi koy" anahtarı + −/+ adım 1, 1–120). Her kartta 40px ikon karosu, başlık,
  değer, 44px kalem; ilerleme çubuğu (teal `#20A4A9` / `#E3F5F5`) + açıklama + oran.
  - Günlük: bugünkü etkin dk / günlük hedef. Haftalık: bu haftanın dk / haftalık hedef. Net: son deneme neti /
    hedef ("Son deneme 26 net · 4 net kaldı" / "Son denemede hedefe ulaştın"). Veri bugünkü
    `StudentGoalsOverviewPage`'in kaynaklarından gelir: `StudyRepository.getDashboard` — net için bugünkü gibi
    `dashboard.lastTest.net` (son kayıt, ders/tür süzmesi yok; bilinen sınır, değiştirilmez).
- Kalem → kart **yerinde** açılır: −/+ stepper + ipucu + `Vazgeç` / `Kaydet`. Aynı anda tek kart açık.
  `Kaydet` tüm hedefi PUT eder (diğer kartların kayıtlı değerleriyle). Başarıda koyu toast.
- Ücretsiz üyelikte Net kartı: kilit hapı + açıklama + "Premium'a geç" (üyelik sayfası). Sunucu 402'si korunur.
- **"Kimler görebilir?" kartı** (§6.2b paylaşılan bileşen): Velin satırı (avatar + ad; birden çok veli varsa
  "2 velin"; yoksa "Henüz bağlı velin yok") ve Öğretmenlerin satırı (üst üste avatarlar + "N öğretmen"; yoksa
  "Henüz öğretmenin yok"); her birinin altında "Çalışma süren" ve "Deneme sonuçların" anahtarları. Kişi yoksa da
  anahtarlar çalışır (rıza ileride bağlanacak kişi için geçerli). Kaynaklar: velinler `StudentParentsPage`'in
  kullandığı repo; öğretmenler `MessagingRepository.listStudentTeachers`.

**b) Paylaşım bileşeni + onay (Hedefler ve Gizlilik ortak).** `StudySharingCard` + küçük bir cubit
(`SettingsRepository` üzerinden dört bayrağı okur/yazar).
- Bir kişinin iki anahtarı da kapalıyken birini açmak → alttan **onay** (K6 iptal onayı kalıbı): başlık "Velin
  çalışma verilerini görebilecek" / "Öğretmenlerin …"; kısa açıklama (neyin paylaşılacağı); ikincil düğme "Açık rıza
  metnini oku" (`showLegalText(context, sharing: true)`); `[Onaylıyorum]` lacivert, `[Vazgeç]` çerçeveli.
- Kişinin anahtarlarından biri zaten açıkken ikincisini açmak veya herhangi birini kapatmak → onaysız, anında kayıt.
- İyimser arayüz; hata → eski duruma döner + snack. Kayıt sürerken anahtarlar pasif.
- Toast: "Paylaşım güncellendi". Kişinin son anahtarı kapanınca: "Velinle paylaşım kapandı".
- PUT her zaman dört bayrağı ve `consentDocumentVersion`'ı gönderir.
- Rıza metni (`mobile/assets/legal/kvkk_acik_riza_metni.md`) zaten "çalışma süresi, konu ilerlemesi, deneme
  sonuçları, çalışma serisi"ni kapsıyor; anahtarlar bu kapsamı **daraltır**. Bu yüzden metin ve
  `ConsentDocuments.Version` değişmez (mevcut rızalar geçerli kalır) ve kişinin ikinci anahtarı yeni onay istemez.

**c) Gizlilik ekranı.** İki `SwitchListTile` yerine aynı `StudySharingCard`. "Paylaşım düzeyi" bölümü (Standart /
Sınırlı / Gizli) ve ilgili ARB anahtarları kaldırılır. Rıza/aydınlatma metni düğmeleri ve oturum politikası bölümü aynen.
Mobil `UserSettings`/`PrivacyLevel` modelinden düzey alanı çıkar.

**d) Kayıt akışı.** `auth_cubit` dört bayrağı açıkça gönderir: kullanıcının verdiği velin/öğretmen rızası iki veri
türüne de uygulanır (bugünkü kapsamla aynı).

**e) Veli çocuk detayı.** `parent_child_detail_page.dart`'a "Deneme sonuçları" kartı (çalışma kartının altında):
en çok 5 satır — başlık, tarih, net. `IsShared=false` → "{Ad} deneme sonuçlarını paylaşmıyor."; boş →
"Henüz deneme sonucu yok."

**f) Temizlik.** `StudySharing` modeli, `StudyRepository.getSharing/updateSharing`, `study_goals_page.dart` ve
yalnız ona ait ARB anahtarları silinir. `StudyGoal` modeli `streakThresholdPercent`'i **yalnız okur** (düzenleme
ipucu "Günün seriye sayılması için en az X dk" gerçek eşikle hesaplanır); PUT'ta gönderilmez (6.1g).

**g) "Paylaşılmıyor" durumları.** Öğretmen rapor ekranı (`StudentReportCubit` / rapor sayfası) ve veli çocuk
detayındaki gelişim bölümü (`_ChildProgressSection`), §6.1d'deki tür bayraklarıyla gizli türü "Paylaşılmıyor" diye
gösterir; boş veriyle ("Henüz veri yok") karıştırmaz.

## 7. Tasarım tuvali (koddan önce, kullanıcı görerek onaylar)
Ana tuvalde (`4dFcjB7EX2iWbf3JywELCG`): `StudentGoalsOverview` ← H1 (oynatılabilir, onay sayfası dahil);
`StudyGoals` çerçevesi kaldırılır ("H1'e birleşti" notu); Gizlilik ekranı dört anahtarlı ve düzey bölümü olmadan;
veli çocuk detayında "Deneme sonuçları" kartı; öğretmen rapor ekranı ve veli gelişim bölümünde "Paylaşılmıyor"
durumları. Bunlar **yeni görünümlerdir** — kullanıcı beğenmeden kodlanmaz.

## 8. Benim kararlarım (kontrol edilmeli)
1. Anahtar kapatılınca geçmiş veri de hemen gizlenir (okuma anında süzme).
2. Gelişim özeti (konu hâkimiyeti) **deneme** bayrağına bağlı — zayıf/güçlü konular deneme performansını ele verir.
3. PDF'te ders sayısı ve ödev tamamlama, iki bayraktan biri açıksa görünür.
4. Veli deneme bölümü son 5 kayıt; genel deneme tek satır.
5. Kayıtta verilen rıza iki veri türünü de açar.
6. Bağlı veli/öğretmen yokken de anahtarlar ayarlanabilir.
7. `ShareStudyDataWith*` adları korunur (anlamı "çalışma"); yeni alanlar `ShareTestsWith*`.
8. Seri eşiği hatası backend'de giderilir (`null` = koru), mobil göndermez; mobil eşiği yalnız ipucu için okur.
9. M08 paylaşım uçları ve `IsSharedWith*` alanları sürüm geçişi olmadan kaldırılır (sahada istemci yok).
10. Rapor/gelişim yanıtları tür bazında "paylaşılıyor mu" bayrağı taşır; ekranlar "Paylaşılmıyor" gösterir.
11. Oluşmuş PDF, indirme anında güncel paylaşıma göre yeniden denetlenir.
12. Ücretsiz üyelikte değişmeyen kayıtlı net hedefi 402'ye takılmaz ve silinmez.

## 9. Kurucuya bırakılanlar
Bileşen/dosya bölümlemesi, cubit yapısı, ARB anahtar adları, göç adları, test dosyası düzeni, PDF'te "Paylaşılmıyor"
yazısının yerleşimi.

## 10. Test
- **Backend:** göç eşlemesi (tests = study; Hidden → dördü kapalı; Limited → deneme kapalı); `StudentPrivacyDirectory` dört bayrak × rıza; `SetStudySharing` rıza türetme (biri açık → granted,
  ikisi kapalı → withdrawn) ve `null` deneme bayrağı; göç veri kopyası; veli paneli `tests` (açık/kapalı/genel deneme
  birleşimi); rapor haftalık `TestCount` ve performansın deneme kapalıyken boşalması; PDF kısmi; gelişim özeti deneme
  kapalıyken boş; hedef kaydında eşiğin korunması.
- **Backend (ek):** PDF indirmede yeniden denetim (bölüm artık gizli → ret; açık → izin); ücretsiz üyede değişmeyen
  `TargetNet` 402 almaz, değişen alır; tür bazlı "paylaşılıyor mu" bayrakları (haftalık, performans, gelişim); Limited
  dallarının kalkması (eski Limited testleri silinir/yeniden yazılır); M08 paylaşım uçlarının 404 vermesi.
- **Mobil:** H1 stepper sınırları ve Kaydet yükü; Premium kilidi; paylaşım kartı (onay yalnız kişi kapalı→açık
  geçişinde, kapatma onaysız, hata geri alma); Gizlilik dört anahtar; veli deneme kartı (paylaşılmıyor/boş/dolu);
  `/study/goals` yönlendirmesi.

## 11. Doküman
`doc/modules/m08_study.md`, `m15_settings.md`, `m09_parents.md`, `m14_reporting.md`, `m10_progress_tracking.md`,
`00_genel_bakis.md` (uç envanteri: M08 sharing uçları kalkar), `veri_modeli.md`; `doc/pages/study_student.md`,
`00_pages_index.md`, veli ve ayarlar sayfa md'leri; `doc/roles/ogrenci.md`, `ogrenci_ux.md`, `veli.md`, `ogretmen.md`;
`doc/architecture/ux_rules.md` (onaylı rıza anahtarı deseni), `doc/architecture/kvkk.md` (paylaşım düzeyi kalktı),
`doc/architecture/api_versioning.md` (istisna notu), `doc/modules/m17_membership.md` (402 kuralı),
`doc/pages/teacher_reports.md`, `doc/pages/progress_overview.md`.

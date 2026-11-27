# P22 — Sınıflar (M19 Classrooms) — Backend

> **Task 0 ayrıntılandırması — 2026-11-17.** Kod tabanı `0731d2e`, başlangıç HEAD'i `3e2f54a`. `feat/p22-siniflar` dalı tamamlanmış P21 HEAD'inden açıldı; merge/push yapılmadı. Mevcut kod, API, EF, olay tüketicileri ve test sahteleri okunmuştur. **Yeni** yollar ve sözleşmeler uygulama önerisidir; mevcutmuş gibi çağrılmaz. Task 0 yalnız bu plan ve ayrı ilerleme commit'idir; Task 1 aynı oturumda başlamaz.

**Goal:** Okul öğretmeni sınıf açar; öğrenciler kodla ve gerektiğinde ayrı veli onayıyla katılır; toplu ödev, tek yönlü duyuru ve sınıf panosu çalışır. Finans yalnız özel ders bağında; bireysel çalışma paylaşımı sınıf için kapalı başlar.

**Spec:** [Olgunlaştırma master](../specs/2026-11-13-olgunlastirma-master-design.md) §1–4, K-13…K-18/K-24, §7; [önceki master](../specs/2026-09-02-saglamlastirma-master-design.md) §1/2/4. Kaynak: `doc/denetim/2026-11-13_kapsamli_proje_incelemesi.md` §2 okul vizyonu.
**Dal:** `feat/p22-siniflar`. **Ön koşul:** P15, P16, P19 ve P21 tamam. **Görev sayısı:** Task 0 dahil 10.

## Global Constraints

- Kod görevlerinde **derlenen davranışsız imza → gerçek RED → minimum uygulama → GREEN**. Her yeni okuma/yazma için sahip/yanlış rol/yabancı öğretmen, bekleyen/ayrılmış/çıkarılmış üye ve arşivli sınıf senaryoları. Persistence, fan-out, yarış ve göç gerçek PostgreSQL ile kanıtlanır.
- Görev başlamadan `Files:` yeniden doğrulanır; tüm arayüz uygulamaları, constructor çağrıları (`new(...)` dahil), DI ve fixture'lar taranır. Eksik dosya önce plan ve ILERLEME Öğrenilenler'e eklenir. Kapsam dışı onarım yapılmaz.
- `ClassroomName`, `JoinCode`, `AcademicYear` baştan value object; kritik aggregate'lar `IVersioned`. Gün/yaş/hafta kararları `ILocalCalendar`, anlar `IClock`, kimlikler `IIdGenerator`. Doğum tarihi takvim tarihidir; UTC anın `.Date`'iyle yaş türetilmez.
- Tek `Teacher` rolü; `TeachingContext` yalnız arayüz varsayılanı. `ITeacherStudentAccess`: **Private > Class > None**. Class değeri belirli sınıf kaynağına tek başına yetki vermez; sınıf kimliği+sahiplik+etkin üyelik ayrıca doğrulanır. `IStudentDirectory.IsLinkedTeacherOfStudentAsync` Private anlamını korur.
- Sınıf üyeliği `TeacherStudentLink` üretmez; öğretmen okul akışından öğrenci profili açamaz/kişisel veri değiştiremez. `StudentId` kanonik profil kimliğidir; JWT UserId ile karıştırılmaz. Sınıf DTO'ları tam `StudentProfileResponse` kullanmaz.
- M19 dört katman, `classrooms` şeması, outbox/inbox, factory, DI, anonimleştirici ve profil birleşme tüketicisiyle kurulur. Başka modülün DbContext'i okunmaz; dar `Shared/Contracts` okuyucuları kullanılır. Eski outbox olaylarının payload'larına alan eklenmez.
- DB koruması: kod unique, `(ClassroomId, StudentId)` unique; son kontenjan ve son aktif sınıf yarışı aynı kilitli transaction'da. Sabit kilit sırası, yeniden denenebilir iş birimi; unique/concurrency hataları tanımlı 409.
- Projeksiyon izin kaynağı değildir. Üyelik/veli bağı/paylaşım geri alma **okuma ve bildirim teslimi anında** yaşayan kaynaktan doğrulanır; outbox beklerken erişim kapanır. Toplu okuyucular N+1 üretmez; Students erişimi→Classrooms→Students erişimi DI döngüsü kurulmaz.
- **C-Doc** (ilgili görevin Files kapsamı): bu plan, `doc/modules/{m19_classrooms,00_genel_bakis}.md`; şema değişirse `doc/modules/veri_modeli.md`; mimari değişirse `doc/architecture/backend.md`; kişisel veri değişirse `doc/architecture/kvkk.md`, `doc/legal/kvkk_veri_envanteri.md`. Yeni belge/durum için `doc/INDEX.md`. İlgili rol/modüller aşağıda ayrıca listelenir. Dokunulan belgelerde güncel tarih/frontmatter. Kapanan denetim maddesi varsa `✅ (P22 Tn)`; uygulanmayan özellik tamamlandı sayılmaz. ILERLEME ayrı commit.
- **C-Migration**: belirtilen modülün `Infrastructure/Migrations/<timestamp>_<Ad>.cs`, `.Designer.cs`, `<Modul>DbContextModelSnapshot.cs`. Factory üretiminde `scripts/add-migration-all.sh` ve `EGITIMUSSU_POSTGRES` tasarım zamanı ayarı izlenir. Önce veri dönüşümü, sonra unique; ayrı DB'de önceki şema→Up→Down→Up kanıtı ve veri kaybı denetimi.
- **C-Verify**: başlangıç `dotnet test EgitimUssu.slnx --nologo`; kapanış `dotnet tool restore`, `dotnet build EgitimUssu.slnx --configuration Release -warnaserror --no-incremental`, `bash scripts/test-with-docker.sh`, `bash doc/_tools/kb_healthcheck.sh`, `git diff --check`. Tam log+exit kaydı; başarısız/atlanan sıfır olmadan kapanış yok. Migration varsa **build sonrası** drift/Down betikleri ve ayrı DB kanıtı. Mobil kaynaklar P23'te; bu planda Flutter değişmez, koşulmadıysa açık yazılır.
- Yalnız görev dosyalarını tek tek stage et, staged stat kontrol et; tek görev commit'i+ayrı `docs(ilerleme)`. AGENTS §4.3 dosyaları dışarıda. **Kullanıcı 2026-11-17:** `doc/_tools/__pycache__/md2doc.cpython-314.pyc` dosyasına dokunma, commit dışında tut. Merge/push ayrı açık talimat gerektirir.
- Yoklama, not defteri/karne, kurum/e-Okul, ücretli özel grup dersi, birebir sınıf mesajı kapsam dışı. Q10/P27 hukuk onayı burada kapanmaz; P25/P28 ertelemeleri sürer.

## Koddan çıkan farklar ve kullanıcı kararları

| Bulgu / karar | Görev sahibi ve sınır |
|---|---|
| Classrooms yok; mimari test modül dizisi sabit. Hafif planda sınıf CRUD/kod yenileme uçlarının sahibi eksik. | T2: dört proje+host/solution/test kayıtları ve yönetim uçları. Migration betikleri factory keşfettiğinden M19 için betik değişikliği gerekmez. |
| DOB ve öğrenci self PATCH mevcut; IStudentDirectory kanonik katılım profili/yaş sunmuyor. | T3: mevcut self PATCH; eksik DOB için `classrooms.birth_date_required`. Yeni dar okuyucu kanonik profili seçer; `GetStudentIdsForUserAsync(...).First()` kullanılmaz. |
| Approved veli bağı ayrı sınıf onayı değildir. | T3: üyeliğe özgü onay, onaylayan veli/bağ kimliği, belge sürümü/zaman. |
| **Kullanıcı 2026-11-17:** küçüğün onaylayan veli bağı kaldırılınca yeni onay beklesin. | T3: etkin erişim anında kapanır, üyelik PendingParentConsent'e uzlaştırılır. Eski onay geçmişi silinmez; aynı veliyle yeni bağ eski onayı diriltmez. |
| TeacherStudentAccess yalnız Private; eski rapor kapıları çalışma/testi birlikte filtreliyor. | T4: Class kaynak sözleşmesi ve dar okuma. Genel PDF/özel ödev/finans/kaynak/sohbet kapıları genişlemez. |
| P21 T7 study_teacher rızası mevcut özel öğretmen paylaşımını yönetiyor. | T4: sınıf çalışma paylaşımı ayrı amaç/sürüm; eski true veya özel öğretmen rızası sınıf rızası değildir. K-15 test/ödev görünürlüğü ayrı, hukuk metin onayı P27'de. |
| Assignment.Cancel yalnız Pending; update API yok. Attachment alanları öğrenci teslimine ait. | T5: GroupAssignment, ayrı materyal/sürüm tabloları, grup revizyonu uygulama yolu. Tekil Cancel davranışı korunur. |
| **Kullanıcı 2026-11-17:** toplu güncelleme/iptal bütün kopyalara yayılsın; eski sürümler saklansın. | T5: teslim edilmiş/notlanmış dahil; önceki yönerge/tarih/ekler/durum/teslim/not geçmişi korunur. |
| Mevcut DueDateUtc yerel gün sonu; hafif plandaki DueAtUtc kesin saat izlenimi veriyor. | T5 mevcut gün sonu semantiği; dakika hassasiyetli yeni özellik yok. Tarih değişince uyarı/gecikme/projeksiyon uzlaştırılır. |
| **Kullanıcı 2026-11-17:** duyuru yalnız Premium velilere gitsin. | T6: Approved+Premium+yeni sınıf tercihi+genel bildirim kapısı. Öğrencide Premium aranmaz; T3 onay talebi kritik işlem bildirimidir ve Premium'a bağlanmaz. |
| M08'de deneme/test TestResult; MockExam çok dersli kapsayıcı. Reporting aylık oranı ham net değil. | T4/T7: sınıf dersinin TestResult'ları (MockExam bileşeni dahil) bir kez; MockExam.TotalNet kullanılmaz. Ders adı string, alias/otomatik branş eşlemesi kapsam dışı. |
| Özel öğrenci sayacı Rejected dışını sayar (arşivli/disconnected dahil). | T8 Class sayaca eklenmez; özel bağ limit politikasını sessizce değiştirmez. |
| Öğretmenlerim listesi Private sohbet aday listesi olarak da kullanılıyor. | T4 ayrı Class/`canMessage=false` listesi; P23 kaynakları bağlam bilgisiyle birleştirir. |

### Açık karar kapıları

- **Q-Risk (T7):** son 28 günde aynı ders/tür/soru sayısı/ceza katsayılı son iki neti karşılaştırma önerisi kullanıcıya sunuldu. MockExam bileşenlerinde ExamType da aynı olmalı; veri azsa uyarı yok. Yanıt gelmeden formül kesinleşmez; T7 imzadan önce karar kaydı gerekir.
- **T3 yaşam döngüsü:** veli reddi, ayrılıp yeniden katılma, öğretmenin çıkardığı öğrencinin aynı kodla yeniden girmesi ve pending kontenjan rezervasyonu mevcut planda tanımsız. T3 başında somut öneri kullanıcıyla karara bağlanır; Pending/Active/Left/Removed sessizce eşlenmez. T0/T1/T2'yi bloke etmez.
- **T5/T6 geçmiş:** ayrılmış/çıkarılmış/arşivli sınıfta kişinin kendi eski teslimi ve eski duyuru akışını görebilmesi ilgili görev imzadan önce kararlaştırılır. Saklama ile okuma yetkisi ayrıdır; etkin sınıf/başka öğrenci verisinde varsayılan-deny korunur.
- **Q10:** yaş eşiği varsayılan18/config; teknik testler hukuk/yayın onayı yerine geçmez.

## Test sahteleri envanteri

Dar yeni sözleşmeler tercih edilir. Geniş arayüz değişirse aşağıdaki yollar ilgili görevin Files kapsamıdır; her görevde uygulamalar/constructor'lar `rg` ile yeniden taranır.

- **F-StudentDirectory:** `tests/Integration/LessonSessionListAuthorizationTests.cs`; `tests/Unit/{SelfLessonPolicyTests,MessagingSupport,LessonResourceTests,LessonSessionCompletedPaymentHandlerTests,AccountDeletionTests,AssignmentStudentOwnershipTests,StudentReportPdfGeneratorTests,LessonReminderPlannerTests,ProgressAccessTests}.cs`; `tests/Unit/TestDoubles/FakeStudentDirectory.cs`.
- **F-ParentAccess:** `tests/Integration/LessonSessionListAuthorizationTests.cs`; `tests/Unit/{MessagingSupport,StudentReportPdfGeneratorTests,ProgressAccessTests,StudentParentLinkTests}.cs`; `tests/Unit/TestDoubles/FakeParentAccessDirectory.cs`.
- **F-StudentRepos:** `tests/Unit/{TeacherStudentLinkTests,InviteCodeHardeningTests,TeacherStudentLinkTransitionTests,ListStudentsByTeacherTests,StudentClaimTests,StudentFreeLimitTests}.cs`; IStudentProfileRepository için ayrıca Unit kökünde `{StudentProfileRequestCacheTests,StudentProfileOwnershipTests,StudentParentLinkTests,ParentAccessRevocationTests,StudentProfileSubjectsTests}.cs`.
- **F-Assignment:** `tests/Unit/{AssignmentSubmissionStorageTests,AssignmentTeacherAuthorizerTests,AssignmentStudentOwnershipTests}.cs`; kaynak arayüzü değişirse `tests/Unit/LessonResourceTests.cs`. Constructor etkileri dahildir.
- **F-ParentNotification:** `tests/Unit/{ParentNotificationTests,ParentWeeklySummaryTests,PaymentOverdueNotificationHandlerTests,LessonReminderPlannerTests,NotificationLocalTimeTextTests}.cs`; `tests/Integration/RealP19ClosureRaceTests.cs`. Tercih DTO'su varsayılanlı alanla genişleyebilir, yeni davranış testte açık seçilir.
- **F-Privacy/Reporting:** `tests/Unit/{ChildDashboardEnrichmentTests,ProgressAccessTests,ParentAccessRevocationTests,StudentPrivacyFilterTests,StudentReportPdfGeneratorTests}.cs`; genel push tercihi değişirse `tests/Unit/NotificationPreferenceGateTests.cs`. Yeni sınıf reader'ları eski IReportingProjectionReader/IStudyStatisticsReader imzasını değiştirmez.
- **F-Access:** `tests/Unit/TeacherStudentAccessTests.cs` doğrudan constructor çağırır; T4 yeni sınıf reader sahtesi gerekir.

## Task 0: Planı ayrıntılandır

**Files:** Yalnız bu plan; ayrı kayıt `docs/superpowers/ILERLEME.md`. Diğer kaynaklar salt okunur.
**Interfaces:** Üretim imzası değişmez; T1–T9 için mevcut/yeni yollar, sözleşmeler, kararlar ve bağımlılıklar tanımlanır.
**Steps:**
- [x] **Step 1:** Students/Parents/Assignments/Study/Reporting/Notifications/Membership/Teachers ve testlerini oku; eksik uç/izin/profil birleşme/sürüm/materyal/host etkilerini bul.
- [x] **Step 2:** Files/Interfaces/Steps, TDD/kabul/göç/doküman/commit adımlarını yaz; kullanıcı kararları ve açık uygulama kapılarını kaydet.
- [ ] **Step 3:** Bağımsız inceleme, C-Verify backend/Docker ve doc-health; yalnız planı stage et, staged stat; `git commit -m "docs(plan): P22 ayrintilandirildi"`.
- [ ] **Step 4:** ILERLEME'yi P22 1/10, sıradaki T1, yeni dal ve gerçek doğrulamayla ayrı docs(ilerleme) commit'inde güncelle; dur.

**Kabul:** T1–T9 dosya/sözleşme/yetki/test/doküman/commit sahipleri belirli; açık kararlar kesinleşmiş sayılmıyor. Kod/mobil/migration değişmediğinden davranış TDD/Flutter/göç testi üretilmez.

## Task 1: Ürün dokümanları — okul öğretmeni ve görünürlük

**Files:** `doc/ozel_ders_platformu_PRD.md`, `doc/roles/{00_roller_genel_bakis,ogretmen,ogrenci,veli}.md`, yeni `doc/modules/m19_classrooms.md`, `doc/modules/00_genel_bakis.md`, `doc/INDEX.md`, `doc/denetim/2026-11-13_kapsamli_proje_incelemesi.md`, bu plan.
**Interfaces:** Kod/HTTP değişmez. PRD §1–2 üç süreç/okul öğretmeni; §6 M19; §9 ücretsiz okul öğretmeni/Private limiti; §10.4 sınıf ve ücretli özel grup ayrımı. K-15: sınıf ödevi/test açık, bireysel çalışma opt-in, iletişim/özel plan/finans/sohbet kapalı. Tek hesap, rol bağlamları ve veliye tüm öğretmenlerin görünümü P23 devri.
**Steps:**
- [ ] **Step 1:** PRD/rol/modül tablolarını koda karşı kontrol et; M19 planlanan, var olmayan uçlar çalışan envantere yazılmaz.
- [ ] **Step 2:** K-13…18, 17 Kasım kararları ve açık kapıları işle; context yetki vermediğini, veli Premium duyuru ve tüm kopyalarda sürüm politikasını yaz.
- [ ] **Step 3:** M19'u `doc/00_kb_konvansiyon.md` şablonunda oluştur; ürün hedefi/kod durumu ayrımı, INDEX bağlantıları, tarih. Doc-health RED0; okul özelliklerini erken ✅ yapma.
- [ ] **Step 4:** C-Verify/staged stat; `git commit -m "docs(product): okul ogretmeni ve sinif vizyonunu PRDye isle"`; ayrı ilerleme.

**Kabul:** Okul öğretmeni personası, ücretsiz sınıf sınırı ve görünürlük matrisi PRD'de; M19 kodlanmış gösterilmez.

## Task 2: Modül, domain ve sınıf yönetimi

**Files:**
- Yeni `src/Modules/Classrooms/{Domain,Application,Infrastructure,API}/EgitimUssu.Modules.Classrooms.<katman>.csproj`; Domain/Application `AssemblyReference.cs`; `Domain/{Classroom,ClassroomMembership,ClassroomValueObjects,ClassroomEvents}.cs`; `Application/{ClassroomFeatures,ClassroomPolicies,ClassroomOptions}.cs`; `Infrastructure/{ClassroomsDbContext,ClassroomsDesignTimeDbContextFactory,DependencyInjection,ClassroomRepository,ClassroomWriteLock,ClassroomsPersonalDataAnonymizer,ClassroomsStudentMergedHandler}.cs`; `API/ClassroomsModule.cs`; C-Migration(Classrooms, InitialCreate).
- Mevcut `EgitimUssu.slnx`, `src/API.Host/{EgitimUssu.API.Host.csproj,ModuleAssemblies.cs,appsettings.json}`, `tests/Architecture/ProjectArchitectureTests.cs`, `tests/Unit/EgitimUssu.Tests.Unit.csproj`, `tests/Integration/AuthorizationCoverageTests.cs`.
- Yeni `tests/Unit/{ClassroomDomainTests,ClassroomValueObjectTests}.cs`, `tests/Integration/{RealClassroomManagementTests,RealClassroomMigrationTests}.cs`; mevcut `tests/Integration/RealStudentMergeIntegrationTests.cs`; C-Doc + `doc/roles/ogretmen.md`.

**Interfaces:**
- `Classroom {Id, OwnerTeacherUserId, Name, Subject, GradeLevel?, SchoolName?, AcademicYear, JoinCode, JoinCodeRotatedOnUtc, Status Active|Archived, CreatedOnUtc, Version}`; Update/RotateJoinCode/Archive. Kod SecureCode/CSPRNG 8 karakter; öğretmen yenileyene kadar, davet gibi 7 gün değil.
- `ClassroomMembership {Id, ClassroomId, StudentId, Status PendingParentConsent|Active|Left|Removed, JoinedOnUtc, ShareStudyWithClassTeachers=false, Version}`. T3/T4 onay/paylaşım kayıtları genişletir; T2 üyelik public join açmadan persistence modeli.
- Yeni `POST /api/classrooms`, `GET /api/classrooms/mine`, `GET/PUT /api/classrooms/{id}`, `POST .../{id}/archive`, `POST .../{id}/rotate-code`. Owner gövdeden değil oturumdan; kod yalnız sahibi öğretmene. Her command/query authorizer+validator+DI ile.
- Yeni IClassroomRepository/IClassroomWriteLock; options MaxActivePerTeacher=15, MaxMembers=60, RequireParentConsentUnderAge=18; geçersiz config fail-fast. Limit+insert aynı öğretmen transaction kilidi, code unique çakışması sınırlı retry. Arşiv yeni join/yazmayı kapatır; tekrar arşiv aynı olayı çoğaltmaz.
- Yeni olaylar kimlik/revizyon taşır; modül kendi kaynağından uzlaşır. Öğretmen silinince erişim kapanır; profil merge unique üyeliği çakıştırmaz, kanonik kazanır fakat eski onay geçmişi kaybolmaz ve paylaşım izinleri OR'lanmaz.

**Steps:**
- [ ] **Step 1 — İmza:** Proje/host/DI/factory, davranışsız domain/HTTP, test referansları; derle.
- [ ] **Step 2 — RED:** VO geçersizleri, sahip/rol, kod rotasyonu, arşiv/yazma reddi, 15/16 ve paralel son sınıf; gerçek HTTP modül yükleme; kodun yabancı DTO/log'a sızmaması.
- [ ] **Step 3 — GREEN:** Domain/CRUD/EF/kilit/hata eşlemesi (400/403/404/409), InitialCreate, unique/indeks; merge/anonimleştirme.
- [ ] **Step 4:** Ayrı DB Up/Down/Up; modül outbox/inbox, merge ve anonimleştirme kanıtı, yetki/mimari coverage.
- [ ] **Step 5:** C-Verify/C-Doc; `git commit -m "feat(classrooms): modul domain ve sinif yonetimini ekle"`; ayrı ilerleme.

**Kabul:** Öğretmen yalnız kendi sınıfını açar/düzenler/arşivler/kod yeniler; yarışta 16. aktif sınıf yok; M19 gerçekleşen yetenekleriyle 🟡.

## Task 3: Kodla katılım ve ayrı veli onayı

**Files:**
- T2 Classrooms `Domain/{ClassroomMembership,ClassroomEvents}.cs`, `Application/{ClassroomFeatures,ClassroomPolicies}.cs`, `Infrastructure/{ClassroomsDbContext,ClassroomRepository,DependencyInjection,ClassroomsStudentMergedHandler,ClassroomsPersonalDataAnonymizer}.cs`, `API/ClassroomsModule.cs`.
- Yeni Classrooms `Domain/ClassroomConsentRecord.cs`, `Application/{ClassroomMembershipFeatures,ClassroomMembershipPolicies}.cs`, `Infrastructure/{ClassroomMembershipRepository,ClassroomParentLinkEndedHandler}.cs`; C-Migration(Classrooms, ClassroomConsent).
- Yeni `src/Shared/Contracts/{ClassroomStudentContract,ClassroomMembershipContract,ClassroomParentConsentContract,ClassroomConsentNotificationContract}.cs`; Students yeni `Infrastructure/ClassroomStudentDirectory.cs`, mevcut `Infrastructure/DependencyInjection.cs`; Parents yeni `Infrastructure/ClassroomParentConsentDirectory.cs`, mevcut DI. Mevcut Students `Application/StudentSelfProfileFeatures.cs`, `API/StudentsModule.cs` yalnız DOB doğrulaması gerekiyorsa; F-StudentRepos.
- Notifications yeni `Infrastructure/ClassroomConsentNotificationHandler.cs`, mevcut `Domain/NotificationsDomainModel.cs`, `Infrastructure/{DependencyInjection,NotificationDispatching}.cs`.
- Yeni `tests/Unit/ClassroomMembershipTests.cs`, `tests/Integration/{RealClassroomJoinTests,RealClassroomConsentTests}.cs`; mevcut `tests/Integration/{RealParentAccessRevocationTests,RealStudentMergeIntegrationTests}.cs`. C-Doc + `doc/modules/{m03_students,m09_parents,m11_notifications}.md`, `doc/roles/{ogrenci,veli}.md`.

**Interfaces:**
- `POST /api/classrooms/join {code}` yalnız Student; kanonik aktif kendi profili. DOB yok/geçersiz→400 birth_date_required/invalid_birth_date ve mevcut self PATCH; öğretmen/veli adına profil yazma yok. Yanlış/eski kod404; mevcut IInviteClaimAttemptLimiter 10 başarısız/saat429; yanlış rol/kendi kodu reddi.
- Yeni `GET /api/classrooms/my-memberships`, `GET .../{id}/members` sahibi öğretmen; `POST .../{id}/leave`, `POST .../{id}/members/{membershipId}/remove`. Pending DTO kimlik/durum+**yalnız ad**; DOB/iletişim/sınıf düzeyi/ödev/test/çalışma yok. Active ad+sınıf düzeyi.
- Yeni `GET /api/classrooms/parent-consents`, `POST /api/classrooms/memberships/{id}/consent {approve, documentVersion}` yalnız yaşayan Approved veli. Kayıt üyelik+veli+bağ kimliği/revizyonu+belge sürümü+zaman; tekrar istek ikinci aktivasyon üretmez, karşıt eşzamanlı karar409.
- Yaş calendar.Today ile: küçük Pending, reşit Active. Approved velilere onay bildirimi; veli yoksa needsParentLink durumu P21 Velim akışına devredilir. Kullanıcı kararı: küçükte onaylayan bağ biter bitmez erişim kapanır, outbox kalıcı Pending'e uzlaştırır. Aynı veliyle yeni bağ eski onayı geçerli yapmaz.
- IClassroomStudentDirectory kanonik profil/DOB/toplu ad/sınıf düzeyi okur; Students kendi DB'sinden, ITeacherStudentAccess çağırmadan. IClassroomParentConsentDirectory etkin **bağ kimliği** ve toplu doğrulama sunar; mevcut IParentAccessDirectory yalnız mevcut genel kontroller için korunur. Snapshot yaş bilgisi DOB değişince yetişkinlik kapısını atlatamaz; yeni join/consent/erişim yaşam döngüsünde kaynak doğrulanır.
- MaxMembers: pending rezervasyonu/ret/yeniden katılım açık kararına göre; onay/join/leave/remove aynı sınıf kilidi. Hukuki metin taslak/sürüm açık, Q10 kapanmaz.

**Steps:**
- [ ] **Step 1:** Yaşam döngüsü açık kararını kullanıcıyla kapat, Files/Interfaces/ILERLEME'ye yaz; veli bağı iptali 17 Kasım kararı bağlayıcı.
- [ ] **Step 2 — İmza:** Dar sözleşme/DTO/authorizer/validator/olay/bildirim/DI/sahteler; derle.
- [ ] **Step 3 — RED:** Yanlış kod/429/rol, DOB yok/17–18 doğum günü TR sınırı, 60/61 ve paralel son üye; tekrar join, yabancı/revoked veli; pending yalnız ad; onay/ret yarışı; outbox dururken veli bağı iptali ve yeni bağ.
- [ ] **Step 4 — GREEN:** Kaynak sahipliği/ayrı onay/idempotent join/çıkış/çıkarma; kanonik merge/hesap silme; doğru alıcıya onay bildirimi. Takvim sabitlenir, IClock/JWT bozulmaz.
- [ ] **Step 5:** Ayrı DB göç, C-Verify/C-Doc; `git commit -m "feat(classrooms): kodla katilim ve veli onayini ekle"`.

**Kabul:** 17 yaşında sınıfa özgü veli onayı olmadan Active yok; yenilenen eski kod geçersiz; pending yalnız ad; onaylayan veli bağı iptali outbox'tan bağımsız erişim keser.

## Task 4: Class kapsamı ve görünürlük matrisi

**Files:**
- Yeni `src/Shared/Contracts/{ClassroomAccessContract,ClassroomStudyContract,ClassroomStudyConsentContract}.cs`; Classrooms yeni `Application/{ClassroomPrivacyFeatures,ClassroomPrivacyPolicies,ClassroomStudentReadFeatures}.cs`, `Infrastructure/{ClassroomAccessDirectory,ClassroomPrivacyRepository}.cs`; T2/T3 domain/API/DbContext/DI/anonimleştirme/merge; C-Migration(Classrooms, ClassroomStudyConsent).
- Mevcut `src/Shared/Contracts/TeacherStudentAccessContract.cs`, Students `Infrastructure/{TeacherStudentAccess,StudentDirectory,DependencyInjection}.cs`; Study yeni `Infrastructure/ClassroomStudyStatisticsReader.cs`, mevcut DI.
- `src/Shared/Contracts/UserConsentContract.cs` yalnız ayrı amaç/sürüm sabiti gerekirse, eski imzalar korunur; `doc/legal/kvkk_acik_riza_metni.md` taslak amaç.
- Yeni `tests/Unit/ClassroomVisibilityTests.cs`, `tests/Integration/RealClassroomVisibilityTests.cs`; mevcut `tests/Unit/TeacherStudentAccessTests.cs`, `tests/Integration/RealCrossTenantAccessTests.cs`; F-Access. C-Doc + `doc/modules/{m03_students,m08_study,m10_progress_tracking,m14_reporting,m15_settings}.md`, `doc/roles/{ogretmen,ogrenci,veli}.md`.

**Interfaces:**
- IClassroomAccessDirectory etkin sınıf/üyelik/öğretmen kapsamı+toplu izin maskesi. Private mevcut kuralla önce; yoksa Class; tüm sınıf bağları bitince None. Öğretmenin farklı sınıfları belirli classroomId ile ayrılır.
- Yeni `PUT /api/classrooms/{id}/study-sharing {enabled, documentVersion}` yalnız kendi Active üyeliği; default false, ayrı amaç/sürüm/onay/geri alma zamanı. Özel study_teacher rızası veya Settings bayrağı açılmaz. Okumada etkin amaç+üyelik+paylaşım birlikte aranır.
- Yeni `GET /api/classrooms/{id}/members/{studentId}/test-results` ve `/study-summary`. TestResult sınıf Subject'inin kırpılmış tam adıyla eşleşir; tüm TestType'lar ve MockExam bileşenleri bir kez. Serbest Topic/TestName, iletişim/full profile yok. Sınıf ödevleri T5, pano T7; genel Private kapılar aynen.
- IClassroomStudyStatisticsReader Study'nin toplu öğrenci/ders/pencere okuyucusu: Id/TakenOnUtc/TestType/Net/TotalQuestions/PenaltyDivisor/MockExamId/ExamType; çalışma özeti tamamlanmış seans süre ve bitişi. Profil→Study kaynağı mevcut sahiplik yoluyla doğrulanır, UserId=StudentId varsayılmaz.
- Yeni `GET /api/classrooms/my-teachers` ve Approved çocuk sahibi veli için `GET /api/classrooms/children/{studentId}/teachers`: Class ilişkisi, sınıf/öğretmen adı, canMessage=false. Mevcut Private sohbet aday listesi değişmez; P23 birleştirir.

**Steps:**
- [ ] **Step 1 — İmza:** Dar dizin/DTO/amaç/endpoint/DI/sahteler; tüm constructor çağrıları; derle.
- [ ] **Step 2 — RED:** K-15 okuma+yazma matrisi, Private+Class önceliği; yalnız Class ile özel ödev/profil/finans/plan/mesaj/PDF reddi; başka sınıf/pending/removed/arşiv; paylaşım aç/kapa, outbox beklerken iptal.
- [ ] **Step 3 — GREEN:** Fallback/izin maskesi/rıza geçmişi/dar yüzeyler; genel Study ownership authorizer'ı Class'a açılmaz, sınıf öğretmeni test/çalışma yazamaz.
- [ ] **Step 4:** Gerçek SQL/toplu sorgu, göç ve Private regresyonları; C-Verify/C-Doc; `git commit -m "feat(access): sinif erisim kapsami ve gizlilik matrisini uygula"`.

**Kabul:** Aktif sınıf öğretmeni ders testlerini görebilir, çalışma yalnız ayrı paylaşım açıksa; Private akışları genişlemez.

## Task 5: Toplu ödev, bütün kopyalara revizyon ve geçmiş

**Files:**
- Assignments yeni `Domain/{GroupAssignment,GroupAssignmentRevision,GroupAssignmentMaterial,AssignmentRevision}.cs`, `Application/{GroupAssignmentFeatures,GroupAssignmentPolicies}.cs`, `Infrastructure/{GroupAssignmentRepository,GroupAssignmentFanOutHandler,ClassAssignmentStatusReader}.cs`.
- Mevcut `src/Modules/Assignments/Domain/AssignmentsDomainModel.cs`, `Application/{AssignmentFeatures,AssignmentPolicies,AssignmentStudentFeatures,AssignmentTeacherFeatures}.cs`, `API/AssignmentsModule.cs`, `Infrastructure/{AssignmentsDbContext,AssignmentRepository,DependencyInjection,AssignmentsStudentMergedHandler,AssignmentsPersonalDataAnonymizer,AssignmentDueScanner}.cs`; C-Migration(Assignments, GroupAssignments).
- Yeni `src/Shared/Contracts/{ClassroomAssignmentContract,ClassAssignmentStatusContract}.cs`, Classrooms `Infrastructure/ClassroomAssignmentDirectory.cs`+DI. Mevcut Parents `Infrastructure/ParentReadModelProjections.cs`, Reporting `Infrastructure/TeacherDashboardProjectionHandlers.cs` ve DI'ları; Notifications `Infrastructure/ParentEventNotificationHandler.cs` yeni olay etkisi gerekirse.
- Yeni `tests/Unit/GroupAssignmentTests.cs`, `tests/Integration/{RealGroupAssignmentTests,RealGroupAssignmentRevisionTests}.cs`; mevcut `tests/Unit/{AssignmentStateMachineTests,AssignmentTests,AssignmentGradeTests,AssignmentSubmissionStorageTests,AssignmentStudentOwnershipTests,AssignmentTeacherAuthorizerTests,TeacherDashboardProjectionTests,ParentNotificationTests}.cs`, `tests/Integration/{RealAssignmentSubmissionTests,RealAssignmentDueScannerTests,RealStudentMergeIntegrationTests,RealP19ClosureRaceTests,RealKeysetPaginationTests}.cs`; F-Assignment. C-Doc + `doc/modules/{m06_assignments,m09_parents,m11_notifications,m14_reporting}.md`, `doc/roles/{ogretmen,ogrenci}.md`.

**Interfaces:**
- GroupAssignment: Id/ClassroomId/TeacherUserId/Revision/Title/Description/DueDateUtc/Status/Materials. `Assignment.GroupAssignmentId?` eskilerde null; filtreli unique (GroupAssignmentId, StudentId). Değişmez grup revizyonunda yönerge/tarih/materyal; öğrenci kopyasında uygulanan revizyon+eski durum/değerlendirme/teslim ilişkileri.
- Yeni `POST/GET /api/assignments/classrooms/{classroomId}/group-assignments`; `GET/PUT /api/assignments/group-assignments/{id}`; `POST .../{id}/cancel`; `GET .../{id}/summary` ve `/revisions`; grup materyali upload/download. Öğrenci kendi kopya geçmişini `GET /api/assignments/{id}/revisions` ile alır; mevcut detay handler'ına gerçek `GET /api/assignments/{id}` rotası. Yanıt uygulanmış/bekleyen revizyonu ayırır, asenkron yayılım bitmiş gösterilmez.
- Yeni IGroupAssignmentRepository ve Classrooms kaynaklı IClassroomAssignmentDirectory. Oluşturma alıcı kümesi kalıcı snapshot, yalnız Active; includeLateJoiners=false (v1 true kabul edilmez). Gecikmeli fan-out yeni katılan eklemez; artık yetkisiz kişiye yeni erişim/bildirim açılmaz.
- Yeni GroupAssignmentCreated/Updated/Cancelled olayları; mevcut Assignment payload'ları değişmez. Tekrarda 30 üye→tam30 kopya. Monoton revizyon; gecikmiş create/update iptali diriltmez. Yeniden denenebilir fan-out; grup/çocuk/inbox yerel transaction atomikliği.
- **Kullanıcı kararı:** update tüm kopyaların geçerli yönerge/tarih/materyaline uygulanır; teslim/not silinmez, hangi revizyona ait olduğu görünür. Toplu cancel tüm kopyaların geçerli durumunu Cancelled yapar; eski onay/puan/geri bildirim/teslim geçmişte korunur. Yeni ApplyGroupRevision davranışı mevcut tekil Pending-only Cancel'dan ayrıdır. Teslim/not/update yarışında sürüm+retry, veri kaybı yok.
- Öğretmen materyali teslim Attachment alanına yazılmaz. Eski revizyon materyali silinmez; öğrenci silinince ortak öğretmen dosyası korunur, öğretmen/retention temizliği bütün revizyon referanslarını ele alır. Her indirme kaynağa göre yetkili, public URL ile özel dosya açılmaz.
- IClassAssignmentStatusReader: Cancelled paydadan hariç; Pending/Returned açık; InProgress/Approved teslimli. Tarih mevcut yerel gün sonu; uyarı/gecikme bayrakları update sonrası uzlaşır. Parents/Reporting panoları grup iptal/update olaylarında kaynaktan yenilenir.
- Merge: kanonik kopya tek kalır, diğer kopyanın teslim/not/revizyon geçmişi ilişkilendirilerek korunur; unique çatışması ve izin genişlemesi yok.

**Steps:**
- [ ] **Step 1:** Ayrılma/arşiv sonrası kendi geçmişine erişim kararını kapat; tüm kopyalara yayma+geçmiş koruma kararı bağlayıcı; Files/Interfaces taraması.
- [ ] **Step 2 — İmza:** Group/revision/material/domain, dar sözleşmeler, HTTP/DI/EF/fake; derle.
- [ ] **Step 3 — RED:** 30 aktif+pending/pasif, duplicate/ters sıra/geç katılım; teslim edilmiş/notlanmış tüm kopyalarda update/cancel ve değişmez geçmiş; yarıda retry; teslim/not/update yarışı; materyal/başka sınıf erişimi; merge/anonimleştirme.
- [ ] **Step 4 — GREEN:** Snapshot, versioned fan-out, materyal ve durum/uyarı/projeksiyon uzlaştırması; mevcut tekil davranış regresyonları.
- [ ] **Step 5:** Gerçek30 kopya+iki revizyon+teslim/not+iptal zinciri, ayrı DB göç, C-Verify/C-Doc; `git commit -m "feat(assignments): surumlu toplu sinif odevlerini ekle"`.

**Kabul:** Tek ödev30 kopya; update/cancel hepsine yayılır, eski teslim/not/materyal sürümü kaybolmaz; geç katılan otomatik alıcı olmaz.

## Task 6: Tek yönlü duyuru ve Premium veli bildirimi

**Files:**
- Classrooms yeni `Domain/ClassAnnouncement.cs`, `Application/{ClassAnnouncementFeatures,ClassAnnouncementPolicies}.cs`, `Infrastructure/ClassAnnouncementRepository.cs`; mevcut API/DI/DbContext/anonimleştirici/merge; C-Migration(Classrooms, ClassAnnouncements).
- Yeni `src/Shared/Contracts/ClassAnnouncementContract.cs`, Notifications `Infrastructure/ClassAnnouncementNotificationHandler.cs`; mevcut `Domain/NotificationsDomainModel.cs`, `Infrastructure/{DependencyInjection,NotificationDispatching,NotificationsPersonalDataAnonymizer,NotificationsStudentMergedHandler}.cs`.
- Mevcut `src/Shared/Contracts/ParentNotificationContract.cs`, Parents `Domain/ParentsDomainModel.cs`, `Application/ParentFeatures.cs`, `API/ParentsModule.cs`, `Infrastructure/{ParentsDbContext,ParentNotificationDirectory}.cs`; C-Migration(Parents, ClassAnnouncementPreference).
- Yeni `tests/Integration/RealClassAnnouncementTests.cs`, `tests/Unit/ClassAnnouncementTests.cs`; F-ParentNotification, `tests/Unit/NotificationPreferenceGateTests.cs`. C-Doc + `doc/modules/{m09_parents,m11_notifications}.md`, `doc/roles/{ogretmen,ogrenci,veli}.md`.

**Interfaces:**
- ClassAnnouncement: Id/ClassroomId/Title/Body/CreatedOnUtc. `POST/GET /api/classrooms/{id}/announcements`, cursor liste ve tek duyuru GET. POST yalnız sahip; öğrenci/veli yanıt/gönderim ucu yok. Messaging Conversation/Message oluşturulmaz.
- Olay+Classrooms kaynak okuyucusu→UserNotification→mevcut dispatch→push. Öğrencide Active; velide Approved+**Premium** IEntitlementDirectory+NotifyClassAnnouncements(defaultfalse)+genel push tercihi. Enum eski değerleri korunur; tercih JSON okuma/yazma birlikte.
- `(AnnouncementId, RecipientUserId)` kalıcı dedup; aynı veli iki çocuk için tek bildirim. İlk alıcı snapshot'ı; retry yeni katılan eklemez. Teslimde yaşayan üyelik/veli bağı/entitlement/tercih tekrar okunur; bayat olay izin diriltmez.
- Bildirim merkezi+sınıf akışı aynı gerçek kaynak; geçmiş görünürlük kararı Step1. Gereksiz çocuk/kişisel bilgi kopyalanmaz; anonimleştirme/retention kaynak ve bildirim kopyalarını kapsar.

**Steps:**
- [ ] **Step 1:** Geçmiş duyuru görünürlüğü kararını kapat; Premium veli kararı bağlayıcı, Files/Interfaces güncelle.
- [ ] **Step 2 — İmza:** Domain/DTO/olay/tercih/tür/DI/fake; derle.
- [ ] **Step 3 — RED:** Öğretmen→aktif öğrenci, öğrenci yanıt reddi; yabancı/pending/pasif/arşiv; Free/Premium veli, tercih kapalı/revoked, iki çocuk dedup, repeat ve dispatch öncesi izin kaybı.
- [ ] **Step 4 — GREEN:** Yetkili akış+inbox/outbox+push kuyruğu; eski JSON için defaultfalse. T3 onay talebi Premium'a taşınmaz.
- [ ] **Step 5:** Göç, gerçek merkez/dispatch (Logging/spy), C-Verify/C-Doc; `git commit -m "feat(classrooms): tek yonlu duyuru ve veli bildirimini ekle"`. Gerçek FCM cihaz kanıtı Q8/P25'te.

**Kabul:** Aktif öğrenci merkez/akışında duyuru; tercihli Premium veliye bir kez; sınıf birebir sohbet açmaz.

## Task 7: Sınıf panosu, net trendi ve yeniden kurma

**Files:**
- Reporting yeni `Domain/ClassroomDashboardProjection.cs`, `Application/{ClassroomDashboardFeatures,ClassroomDashboardPolicies}.cs`, `Infrastructure/{ClassroomDashboardProjectionHandlers,ClassroomDashboardProjectionReader,ClassroomDashboardProjectionRebuilder}.cs`; mevcut `API/ReportingModule.cs`, `Infrastructure/{ReportingDbContext,DependencyInjection,ReportingStudentMergedHandler,ReportingPersonalDataAnonymizer}.cs`; C-Migration(Reporting, ClassroomDashboard).
- T4'te oluşturulacak `src/Shared/Contracts/{ClassroomAccessContract,ClassroomStudyContract}.cs`, Study `Infrastructure/ClassroomStudyStatisticsReader.cs`; T5 `ClassAssignmentStatusContract.cs` ve kaynak okuyucusu; Classrooms toplu üyelik okuyucusu.
- Yeni `tests/Unit/ClassroomDashboardTests.cs`, `tests/Integration/{RealClassroomDashboardTests,RealClassroomProjectionRebuildTests}.cs`; mevcut `tests/Integration/RealProjectionRebuildTests.cs`; F-Privacy/Reporting yalnız eski imza değişirse. C-Doc + `doc/modules/{m08_study,m14_reporting}.md`, `doc/roles/ogretmen.md`.

**Interfaces:**
- Yeni `GET /api/reporting/classrooms/{classroomId}/dashboard`; sahip öğretmen+yaşayan sınıf/üye maskesi; ayrı IClassroomDashboardProjectionReader, genel PDF reader açılmaz.
- Sınıf+kanonik öğrenci satırı: sınıf ödevi teslim/toplam/geç/eksik/oran (payda0→veri yok), son28 yerel gün sınıf dersi ham TestResult noktaları, yalnız paylaşım açıkken son tamamlanan çalışma seansı bitişi. Başka sınıf/özel ödev paydada yok; 2+eksik yalnız tarihi geçmiş açık sınıf ödevi.
- Pencere Today()-27 gün başlangıcı dahil, yarının başlangıcı hariç; TakenOnUtc/Id sırası; boş güne sıfır yok. Kırpılmış tam Subject eşleşmesi; alias eşleşmezse veri yok. MockExam.TotalNet/aylık oran kullanılmaz; net düşüşü **Q-Risk yanıtına bağlı**.
- Tek pano veri SQL'i+sabit sayıda toplu yaşayan yetki/gizlilik sorgusu, üye başına N+1 yok. Pencere okumada filtrelenir; yeni olay olmasa da gün ilerleyince eski noktalar düşer. Son aktivite maskelenince ondan türetilen çalışma riski de gizlenir.
- Olaylar kaynak uzlaştırması: üyelik/çıkarma/arşiv/paylaşım, grup revizyon/iptal/teslim/onay/geri gönderme, Study ekleme/düzeltme/silme, profil merge. Eski olay yeni durumu ezmez.
- IProjectionRebuilder yalnız sınıf projeksiyonunu kaynaktan kurar; genel event bus replay ikinci bildirim/ödev üretmez. Rıza iptalinde sunum anında kapanır, kalıcı türev temizliği de tamamlanır.

**Steps:**
- [ ] **Step 1:** Q-Risk kararını plan/ILERLEME'ye işle; DTO/formül/test örneklerini davranışsız derlenen imzaya dönüştür.
- [ ] **Step 2 — RED:** İki sınıf/bir öğrenci,28gün TR sınırı,farklı soru/tür,no-data,2eksik; çalışma kapalı/outbox dururken iptal; repeat/ters olay,kaynak edit/delete.
- [ ] **Step 3 — GREEN:** Projection/reader/handlers/rebuilder ve kaynak maskesi; SQL sayımıyla pano tek veri sorgusu+sabit toplu yetki, üye sayısıyla artmıyor.
- [ ] **Step 4:** Sil→rebuild aynı sonuç; bildirim/ödev çoğalmıyor; merge/anonimleştirme/göç; C-Verify/C-Doc; `git commit -m "feat(reporting): sinif panosu ve yeniden kurmayi ekle"`.

**Kabul:** Sınıf kapsamlı gerçek kaynak, anlık gizlilik kapısı, aynı sonuçlu rebuild, seçilen açık net düşüş kuralı.

## Task 8: Özel öğrenci limiti ve TeachingContext

**Files:** Mevcut `src/Modules/Teachers/Domain/TeachersDomainModel.cs`, `Application/{TeacherProfileFeatures,TeacherProfilePolicies}.cs`, `API/TeachersModule.cs`, `Infrastructure/TeachersDbContext.cs`; C-Migration(Teachers, TeachingContext). Students `Application/StudentProfileFeatures.cs`, `Infrastructure/TeacherStudentLinkRepository.cs` yalnız Class dışlama gerekiyorsa; F-StudentRepos. Membership `Application/MembershipFeatures.cs`, `Infrastructure/EntitlementDirectory.cs` okunur, gerekmedikçe değişmez. Yeni `tests/Integration/RealClassroomEntitlementTests.cs`; mevcut `tests/Unit/{TeacherProfileTests,TeacherProfileUpdateMergeTests,StudentFreeLimitTests}.cs`, `tests/Integration/RealMembershipEntitlementTests.cs`. C-Doc + `doc/modules/{m02_teachers,m03_students,m17_membership}.md`, `doc/roles/ogretmen.md`, `doc/ozel_ders_platformu_PRD.md`; mobil devir için `docs/superpowers/plans/2026-11-13-23-siniflar-mobil.md`.

**Interfaces:** TeachingContext School|Private|Both profil create/update/response; eski hesaplarda Private varsayılanı, alanı göndermeyen eski update mevcut değeri korur. Identity rol/JWT yetki alanı değil. School/Both seçerek 15×60 veya Private limit aşılmaz. MaxStudents yalnız TeacherStudentLinks kaynağı; sınıf üyeliği girdisi yok. Mobil kayıt/ilk profil seçimi P23'e açık görev sahibiyle aktarılır, burada uygulanmış denmez.
**Steps:**
- [ ] **Step 1 — İmza:** Enum/DTO/domain/EF, eski JSON uyumu ve etkilenen constructor/testler; derle.
- [ ] **Step 2 — RED:** Free5özel+3sınıfta90üye,6.özel limitli; context yeni yetki/ücret sağlamıyor; eski PUT context'i sıfırlamıyor.
- [ ] **Step 3 — GREEN:** Profil/göç/sayı ayrımı; özel bağ arşiv/disconnected sayım politikasını değiştirme, ayrı borç kaydet.
- [ ] **Step 4:** Göç/C-Verify/C-Doc+P23 devir; `git commit -m "feat(teachers): ogretim baglami ve ozel ogrenci limitini ayir"`.

**Kabul:** Free90sınıf üyesi için yükseltme gerekmez; Private limiti ve sınıf tavanları korunur; context yetki vermez.

## Task 9: Kapanış — gerçek sınıf zinciri

**Files:** Yeni `tests/Integration/RealClassroomScenarioTests.cs`; T2–T8 yeni gerçek testleri ve `tests/Integration/{RealCrossTenantAccessTests,RealStudentMergeIntegrationTests}.cs`; C-Doc + `doc/modules/{m03_students,m06_assignments,m08_study,m09_parents,m11_notifications,m14_reporting,m17_membership}.md`, `doc/roles/{ogretmen,ogrenci,veli}.md`, `doc/ozel_ders_platformu_PRD.md`, `doc/denetim/2026-11-13_kapsamli_proje_incelemesi.md`, P23 planı yalnız kesin sözleşme devri. Üretim onarımı gerekirse önce Files/Öğrenilenler revizyonu; kapsam dışı iş yok.
**Interfaces:** Yeni ürün ucu yok. Gerçek HTTP+Postgres/Redis+outbox/inbox+bildirim kuyruğu; izole hesap/veri/IP ve takvim. Doğrudan DB seed yalnız göç/altyapı fixture'ında; kullanıcı zinciri gerçek API.
**Steps:**
- [ ] **Step 1 — RED:** Öğretmen sınıf→3öğrenci (biri16)→ayrı veli onayı→3kopyalı ödev→2teslim→not→tüm kopyalarda revizyon/iptal+eski geçmiş→pano. Eksik davranış varsa gerçek kırmızı, kapsam revizyonu.
- [ ] **Step 2 — GREEN:** Test açık/çalışma kapalı; paylaşım açınca görünür, iptalde outbox beklemeden kapanır. Veli bağı iptali, iki sınıf+Private karma bağ, kod rotasyonu, yabancı öğretmen/finans/sohbet reddi.
- [ ] **Step 3:** Öğrenci+tercihli Premium veli duyurusu, Free veli yok; geç katılan ödev almaz; rebuild/repeat/ters sıra, merge/hesap silme/materyal-sürüm saklama, limit yarışları önceki testlerle.
- [ ] **Step 4:** C-Verify, tüm migration drift/Down ve ayrı DB kanıtları; P23 için gerçek DTO/hata/rota/yetki devir belgesi. Mobil/FCM/hukuk yapılmış sayılmaz.
- [ ] **Step 5:** Tüm kabuller geçtiyse M19/PRD/rol/denetim durumları; `git commit -m "test(classrooms): okul ogretmeni sinif zincirini dogrula (P22)"`; ayrı ilerleme, sonraki P23Task0. Merge/push açık istekle.

**Kabul:** Üç rol sınıf zinciri gerçek altyapıda;0başarısız/0atlanan; üyelik/gizlilik/sürüm/limit ölçülmüş. Q10/Q8/P23/yayın kendi sahiplerinde açık.

---

Güncelleme: 2026-11-17 — Task 0 koddan ayrıntılandırma; T1–T9 uygulanmadı.

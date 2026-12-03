# Veli Ödevler VÖ1 — tasarım

Tarih: 2026-12-02 · Durum: **onaylandı 2026-12-03 (varsayılanlarla)** · **kodlandı 2026-12-03** (main, commit yok; plan `docs/superpowers/plans/2026-12-03-veli-odevler-vo1.md`) · Ekran: `/parent/assignments` (veli)
Tuval: ana tuval `4dFcjB7EX2iWbf3JywELCG`, Veli sayfası, **ParentAssignments** (VÖ1 + ÖM5 seçici, 2026-12-02 işlendi).
Öneriler: öneri tuvali `1SHpFiQ8AroFQBoxELGGo5`, sayfa **Veli · Ödevler** (VÖ1/VÖ2/VÖ3 + seçici varyantları).

## Neden

Bugün veli Ödevler sekmesinde yalnız üç sayı görüyor (toplam / tamamlanan / açık). Hangi ödevin geciktiğini, hangisinin
öğretmende beklediğini, düzeltme istenip istenmediğini bilmiyor. Kullanıcı VÖ1'i seçti: ödevler tek tek, öğrencinin kendi
Ödevlerim ekranındaki (ÖD2) gibi son güne göre gruplu. Üstte dört veli ekranında ortak ÖM5 çocuk şeridi.

## Hedefler

- Veli, seçili çocuğun ödevlerini tek tek görür: başlık, öğretmen · ders, son gün, durum, puan, geç teslim.
- Üstte tek çubukta durum dağılımı (gecikti / yapacak / öğretmende / onaylandı) ve sayılar.
- Gruplar: **Gecikti**, **Bu hafta** (0–3 gün), **Sonra**, **Tarihsiz**, **Öğretmende**; **Onaylananlar** katlı.
- Satıra dokununca kart yerinde açılır: durum bandı, açıklama, verildiği gün / teslim zamanı, öğretmenin notu.
- Çocuk seçimi ortak `ChildAvatarSelector` (ÖM5) ile; tek çocukta seçici yok.

## Hedef dışı

- Veli ödeve bir şey yapamaz: teslim, mesaj, hatırlatma, dosya indirme yok (salt okunur).
- Süzgeç, arama, sıralama seçeneği yok.
- Ana sayfa, Ödemeler, Dersler ekranları ve onların seçici değişimi bu işin parçası değil (kendi oturumları).

## Varsayılan kararlar (kullanıcı itiraz ederse değişir)

1. **Öğretmenin notu veliye görünür** (`TeacherFeedback`; onay ve düzeltme notu). Not öğrenciye yazılmış dille yazılır;
   veliye açılması yeni bir görünürlük. İstenmezse satırdan çıkarılır, ekran yalnız durumu gösterir.
2. **Teslim dosyası / öğretmen eki veliye açılmaz.** Depolama bağlantısı üretmek ayrı yetki işi.
3. **Ödev için paylaşım anahtarı yok.** Öğrencinin gizlilik ayarları yalnız çalışma ve deneme verisini kapatıyor
   (`StudentPrivacy`); ödev sayıları bugün de koşulsuz geliyor. Satırlar da koşulsuz gelir.
4. **Kapsam:** iptal edilenler hiç gelmez; açık, öğretmende ve düzeltme istenenlerin hepsi gelir; onaylananlar yalnız
   son 30 gün (onay/puan tarihine göre). Üst sınır 60 satır (aşılırsa en eski onaylananlar düşer).

## Yaklaşımlar

| | Yol | Artı | Eksi |
|---|---|---|---|
| **A (seçilen)** | Veli panel yanıtına (`ChildDashboardResponse`) ödev satırları; Assignments yeni salt-okunur sözleşme uygular | Notlar, ödemeler, dersler aynı desenle geliyor; veli-çocuk bağ kontrolü zaten panelde; mobil ek istek atmaz | Panel yanıtı büyür |
| B | Assignments'a veli ucu aç (policy'ye Parent rolü) | Ödev verisi tek yerde | Bağ kontrolü Assignments'a taşınmalı (Parents'a ters bağımlılık); `AssignmentPolicies.cs:120` bilinçli ret |
| C | Yalnız mobil (sayılarla yeni düzen) | Backend yok | Kullanıcı "ödevler tek tek" seçti; sayılar bunu taşımıyor |

## Backend (3 modül)

**Shared.Contracts** — yeni dosya `ParentAssignmentDirectoryContract.cs`:
- `ParentVisibleAssignment(Guid Id, Guid TeacherUserId, string Title, string? Description, DateTime CreatedOnUtc,
  DateTime? DueDateUtc, string Status, DateTime? SubmittedOnUtc, bool IsLate, int? Score, DateTime? GradedOnUtc,
  string? TeacherFeedback)`
- `IParentAssignmentDirectory.GetForParentAsync(Guid studentId, DateTime nowUtc, int take, CancellationToken)`.
  **Öğrenci profil kimliği** beklenir. (Düzeltme 2026-12-03, uygulama sırasında: ilk metin digest sözleşmesindeki
  "kullanıcı kimliği" notuna dayanıyordu; kod ödevi `lessonSession.StudentId` = profil kimliğiyle yazar, uçtan uca
  test bunu doğruladı.)

**Assignments** — `Infrastructure/ParentAssignmentDirectory.cs` (desen: `StudentNotesDirectory`) + DI kaydı. Filtre
yukarıdaki karar 4. `Status` enum adı string olarak döner (`Pending`, `InProgress`, `Completed`, `Approved`,
`ReturnedForRevision`).

**Teachers** — `ITeacherDirectory`'ye toplu okuma: `GetCardsAsync(IReadOnlyCollection<Guid> teacherUserIds)` →
`TeacherCard(Guid UserId, string FullName, string Subject)`. Ödevde ders alanı yok; ders adı öğretmenin ana branşı
(`TeacherProfile.Subject`). Profil yoksa kart dönmez; satırda öğretmen adı / ders boş kalır (uydurma yok).

**Parents** — `ChildDashboardResponse`'a `IReadOnlyCollection<ChildAssignmentItemResponse> AssignmentItems` (yeni
kayıt ayrı dosyada). Dizine öğrencinin **profil** kimliği gider (uygulamada düzeltildi, 2026-12-03: ödev profil kimliğiyle yazılır; hesabı çözülmeyen öğrencinin ödevleri de görünür). Mevcut
`AssignmentSummaryResponse` sayıları kalır (Ana sayfa kullanıyor).

## Mobil

- Model: `ChildAssignmentItem` (+ `ChildAssignmentPhase`: yapacak / öğretmende / düzeltme / onaylandı) yeni dosyada;
  `ChildDashboard.assignmentItems`; eşleme `ParentMappers`'a küçük ek.
- Saf mantık (`parent_assignments_logic.dart`): faz, gruplama (bugüne göre gün farkı, yerel takvim), çubuk sayıları,
  göreli etiket ("2 gün gecikti", "Yarın son gün", "Son gün 3 Ara Cmt"). Birim testli.
- Sayfa: `ParentAssignmentsPage` (yeni dosya), `/parent/assignments` rotası buna bağlanır; `ParentHomeSection.assignments`
  kalkar. Çocuk seçimi `ChildAvatarSelector` (egitimussu-a7'nin yazdığı ortak widget); cubit kullanımı a7'nin
  `ParentLessonsPage` deseniyle aynı (o sayfa henüz yazılmadıysa `ParentHomePage`'in `ParentCubit` kurulumu kopyalanmaz,
  ortak küçük bir sarmalayıcıya çıkarılır).
- Durumlar: yükleniyor / hata + tekrar dene / onaylı çocuk yok (bugünkü bağlama çağrısı) / bu çocuğun ödevi yok.
- l10n: yeni anahtarlar tr + en.

## Testler

- Backend: `ParentAssignmentDirectory` filtre testleri (iptal yok, 30 gün, sınır); panel handler'ı satırları ve
  öğretmen kartını birleştirir; dizine profil kimliği gider (öğrencinin hesabı çözülmese de ödevler görünür).
- Mobil: mantık birim testleri (gruplama sınırları, gecikme, tarihsiz, faz), sayfa widget testleri (1 / 2 / 6 çocuk,
  satır açma, onaylananlar katlama, boş, hata), eşleme testi.
- Güncellenecek mevcut testler: `parent_home_routes_test` ('Ödev özeti' + '5' beklentisi), `FakeParentRepository`,
  `/parent/assignments`'a dokunan rota/yerleşim testleri.

## Dokümanlar

m06 (Assignments), m09 (Parents), Teachers modül md'si, `doc/modules/00_genel_bakis.md`, `doc/roles/veli.md`,
`doc/pages/parent.md` + `00_pages_index.md`; tarihler.

## Paralel çalışma notu

`ParentFeatures.cs`, `parent_contracts.dart`, `parent_models.dart`, `app_router.dart`, `.arb` dosyaları ve
`parent_home_page.dart` aynı gün başka oturumlarca da düzenleniyor (Dersler / Ödemeler / Çocuklarım). Yeni kayıtlar ve
okuyucular yeni dosyalara; ortak dosyalara yalnız taze okumayla küçük düzenleme. Commit yalnız istenirse, yol yol.

## Maliyet

3 backend modülü (Assignments, Teachers, Parents) + Shared sözleşme + 1 yeni mobil sayfa + testler + 6–7 doküman.
Tahmini: birkaç saatlik iş, 5–6 görevlik plan.

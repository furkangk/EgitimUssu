---
title: "M06 — Ödev, Not & Kaynak (Assignments)"
summary: "Ders sonrası not/ödev akışı, öğrenci teslim/tamamlama/onay-geri gönder, 0–100 puanlama, son teslim uyarısı taraması, ders kaynağı (LessonResource) paylaşımı ve ortak IFileStorage depolaması çalışır"
tags: [modul, assignments, odev, not, faz-1]
status: "🟢"
authority: code
code_refs:
  - src/Modules/Assignments/**
updated: 2026-12-03
---

# 📝 Ödev, Not & Kaynak (M06) — Detaylı Tasarım Dokümanı

> **PRD: M06 Not & Ödev** · **Faz: 1 — Öğretmen Çekirdeği (MVP)** · **Durum: 🟢 Backend teslim sürümleri ve durum koruması mevcut; öğrenci mobilinde teslim geçmişi + geç teslim gösteriliyor (ÖD2, 2026-11-29), öğretmen mobilinde henüz yok**
>
> **Amaç:** Ders sonrası **takip** (follow-up): öğretmen tamamlanan derse **ders notu** yazar ve **ödev**
> verir. Hedef, `promp.txt`'teki "Öğretmen derslere not, kaynak ve ödev verebilecek; ödev takibi
> yapabilecek; öğrenci ödevlerini yükleyebilecek; öğrenci öğretmenin paylaştığı not ve kaynakları
> görebilecek" akışını uçtan uca kurmaktır.
>
> İlgili: [`m05_lesson_sessions.md`](m05_lesson_sessions.md) (tamamlama → follow-up) ·
> [`m09_parents.md`](m09_parents.md) (son teslim uyarısı) · [`m11_notifications.md`](m11_notifications.md) ·
> [`../roles/ogretmen.md`](../roles/ogretmen.md) · [`../roles/ogrenci.md`](../roles/ogrenci.md) · [`00_genel_bakis.md`](00_genel_bakis.md)

---

## 1. Mevcut Durum (Koddan Doğrulanmış)

| Katman | Durum | Kanıt |
|--------|-------|-------|
| Domain (`Assignment`, `LessonNote`) | ✅ Mevcut | `src/Modules/Assignments/Domain/AssignmentsDomainModel.cs` |
| Application (follow-up + listeleme) | ✅ Mevcut | `src/Modules/Assignments/Application/AssignmentFeatures.cs` |
| API (follow-up POST/GET + liste + tamamla/teslim/indir/onayla/geri gönder/**puanla**) | ✅ Mevcut (9 endpoint + 4 kaynak ucu) | `src/Modules/Assignments/API/AssignmentsModule.cs` |
| M05 tamamlama tüketimi | ✅ Mevcut | `Assignments/Infrastructure/LessonSessionCompletedIntegrationEventHandler.cs` |
| Öğretmen eki (`AttachmentUrl`) | ✅ Mevcut | `Assignment.AttachmentUrl` (öğretmenin paylaştığı dosya linki) |
| Ödev **tamamlandı** işaretleme | ✅ Endpoint | `Assignment.MarkCompleted()` + `POST /{id}/complete` (öğrenci) |
| Öğrenci **dosya yükleme** (teslim) | ✅ Endpoint | `Assignment.SubmitWork()` + `POST /{id}/submission` (multipart) + yerel depolama |
| Ödev **onay / geri gönder** + geri bildirim | ✅ Endpoint | `Assignment.Approve()`/`ReturnForRevision()` + `POST /{id}/approve`, `POST /{id}/return` (öğretmen) |
| Not **görünürlük** kontrolü | ✅ Mevcut | `LessonNote.Visibility` (`Private`/`Student`/`StudentAndParent`) — B-05 |
| Ders **kaynağı** (`LessonResource`) | 🟢 **Var** (2026-09-03, P04/M06-1) | Dosya veya bağlantı; 4 uç + mobil bölüm |
| Öğrenci teslim sürümleri (`AssignmentSubmissionVersion`) | 🟢 **Var** (P19 T3) | Her teslim ayrı sürüm; dosya, teslim anı, gecikme, puan ve geri bildirim korunur |
| Ödev **puanlama** (0–100) | 🟢 **Var** (2026-09-04, P06/M06-4) | `Assignment.Grade()` + `POST /{id}/grade` (öğretmen) |
| Son teslim uyarısı (öğrenci + veli bildirimi) | 🟢 **Var** (2026-09-04, P06/M06-3) | `AssignmentDueScanner` (saatlik) → `AssignmentDueSoon`/`AssignmentMissed` → M11 tüketicileri |
| Öğrenci görünümü endpoint'leri | 🔴 **Kısmi** | `GET /assignments?studentId=` var; not/kaynak öğrenci görünümü eksik |
| Dosya depolama altyapısı | 🟢 **Var** (P04) | Ortak `IFileStorage` (yerel + S3-uyumlu) |

---

## 2. Domain Modeli

**P18 T1 — eşzamanlılık (K-22):** `Assignment` `IVersioned` uygular; `uint Version { get; private set; }` PostgreSQL’in ürettiği `xmin` (`xid`) sistem kolonuna eşlenir. `ModuleDbContext` tip modele eklenirken concurrency + OnAddOrUpdate konvansiyonunu uygular. Aynı sürümü okuyan iki yazmadan kaybeden `409 shared.concurrency_conflict` alır: “Kayıt siz düzenlerken değişti. Lütfen yenileyip tekrar deneyin.” `AddVersionToken` yalnız model metadatasını kaydeder; yeni kolon/veri göçü yoktur. Outbox hatayı normal backoff ile yeniden teslim eder; yeni scope güncel veriyi yükler, başarısız iş ve inbox aynı transaction’da geri alınır.


### 2.1 🟢 Mevcut (koddan) — `Assignment` (AggregateRoot<Guid>)

`src/Modules/Assignments/Domain/AssignmentsDomainModel.cs`

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | Ödev kimliği |
| `StudentId` | `Guid` | Ödevin verildiği öğrenci |
| `TeacherUserId` | `Guid` | Ödevi veren öğretmen |
| `LessonSessionId` | `Guid?` | İlişkili ders oturumu (opsiyonel) |
| `Title` | `string` | Ödev başlığı |
| `Description` | `string?` | Açıklama |
| `DueDateUtc` | `DateTime?` | Son teslim tarihi |
| `Status` | enum `AssignmentStatus` | `Pending=1`, `InProgress=2`, `Completed=3`, `Cancelled=4`, `Approved=5`, `ReturnedForRevision=6` |
| `AttachmentUrl` | `string?` | Ek bağlantısı; öğrenci teslimi yapıldığında `/api/assignments/{id}/attachment` ile doldurulur |
| `AttachmentStorageKey` | `string?` | P04: teslim dosyasının `IFileStorage` anahtarı, **maks. 512** (public URL değil) |
| `AttachmentFileName` | `string?` | Özgün dosya adı, **maks. 256** |
| `AttachmentContentType` | `string?` | MIME türü, **maks. 128** |
| `AttachmentSizeBytes` | `long?` | Dosya boyutu |
| `CreatedOnUtc` | `DateTime` | Oluşturma |
| `CompletedOnUtc` | `DateTime?` | Dosyasız ilk tamamlanma |
| `SubmittedOnUtc` | `DateTime?` | Son teslimin anı (dosyalı veya dosyasız) |
| `IsLate` | `bool` | Son teslim yerel son teslim gününün son mikro-saniyesinden sonra mı? |
| `SubmissionVersions` | `IReadOnlyCollection<AssignmentSubmissionVersion>` | `(AssignmentId, Number)` anahtarlı teslim geçmişi, otomatik yüklenir |
| `TeacherFeedback` | `string?` | Öğretmenin onay/geri gönder/puanlama geri bildirimi (T-06.7/8, M06-4) |
| `Score` | `int?` | M06-4: öğretmen puanı **0–100**; puanlanmadıysa `null` |
| `GradedOnUtc` | `DateTime?` | M06-4: puanın verildiği an |
| `ApprovedOnUtc` | `DateTime?` | Onaylandığı an (2026-12-03, karar 5A). `Approve()` yazar; Approved son durum olduğundan bir daha değişmez. Göçten önce onaylanmış kayıtlarda `null` (uydurma değer yazılmadı); yanıtlarda yer almaz |
| `DueSoonNotifiedOnUtc` | `DateTime?` | M06-3: "teslime 24 saat kaldı" uyarısının üretildiği an (ödev başına bir kez) |
| `MissedNotifiedOnUtc` | `DateTime?` | M06-3: "teslim edilmedi" uyarısının üretildiği an (ödev başına bir kez) |

**Davranış (P19 T3 / N-44):** Geçiş metotları `Result` döner; reddedilen geçişte alanlar, dosyalar ve olaylar değişmez. HTTP hata kodu `400 assignments.invalid_transition`.

| Mevcut durum | İzinli işlem / sonuç |
|---|---|
| `Pending` | Dosya/bağlantı teslimi → `InProgress`; dosyasız `MarkCompleted` → `Completed`; domain `Cancel` → `Cancelled` |
| `InProgress` veya `Completed` | Onay → `Approved`; geri gönder → `ReturnedForRevision`; yeni dosya → yeni sürüm / `InProgress` |
| `ReturnedForRevision` | Yeni dosya/bağlantı → yeni sürüm / `InProgress`; dosyasız tamamla reddedilir |
| `Approved`, `Cancelled` | Durum geçişi kapalıdır; onaylı ödev yeniden puanlanabilir |

- `MarkCompleted`, `SubmitWork`, `AttachSubmission` `ILocalCalendar` alır. Son teslim günü `ToLocalDate(DueDateUtc)`, sınır `DayRangeUtc(...).EndUtc - 10 tick` (PostgreSQL mikro-saniyesi). `IsLate = SubmittedOnUtc > sınır`; tarihsiz ödev geç sayılmaz.
- Her teslim `assignment_submission_versions` çocuğu ekler. Alanlar: `AssignmentId`, `Number`, `SubmittedOnUtc`, `IsLate`, `AttachmentUrl`, `StorageKey`, `FileName`, `ContentType`, `SizeBytes`, `Score`, `GradedOnUtc`, `TeacherFeedback`. Güncel `Assignment.Attachment*` son sürüme işaret eder; **önceki dosyalar silinmez**.
- Onay/geri gönder geri bildirimi son sürüme yazılır. Revizyon mevcut `Score`/`GradedOnUtc`'yi temizler, tarihî sürüm puanını korur. `Grade` yalnız Approved'da 0–100; yeniden puanlama son sürümün son puanını günceller. Yeni teslim güncel puan/geri bildirimi temizler.
- Yanıtlar `submittedOnUtc`, `isLate`, `submissionVersions` içerir. Her sürümün indirme adresi `/api/assignments/{id}/attachment?version=N`; `version` verilmezse güncel dosya. Depo anahtarları yanıtlanmaz; sürüm de aynı öğrenci/öğretmen/admin yetkisini ister, olmayan/dosyasız sürüm 404.
- Geçersiz durum dosya yazılmadan reddedilir. Kaydetme başarısızsa yalnız yeni blob temizlenir. xmin veya aynı `(AssignmentId, Number)` PK yarışı `409 shared.concurrency_conflict`; başarısız işin sürümü/outbox'ı transaction ile geri alınır.
- Hesap anonimleştirmesi **tüm** sürümlerin dosya/URL/ad/geri bildirimlerini de siler; puan ve teslim geçmişinin iskeleti kalır. İşlem tekrar güvenlidir.
- `MarkDueSoon(now, calendar)` / `MarkMissed(now, calendar)` yalnız `SubmittedOnUtc == null` ve `Pending/ReturnedForRevision` için çalışır. Daha önce teslim edilip revizyona dönmüş ödev, önceki teslimi geç olsa da hiçbir son teslim uyarısı üretmez. İki yöntem teslimle aynı yerel gün sonunu kullanır; yaklaşan uyarı yalnız `now < sınır <= now+24 saat`, kaçırılan yalnız `sınır <= now`. Yeni uyarı olayının `DueDateUtc` değeri gerçek gün sonudur; olay şeması değişmez.

**Göç:** `AssignmentStateAndSubmissions` teslim durumundaki eski satırları sürüm 1'e taşır. Eski modelde teslim güncelleme alanı yoktur: varsa son dayanıklı `AssignmentSubmitted/Completed` outbox olayının teslim zamanı; yoksa `CompletedOnUtc`, sonra `CreatedOnUtc` kullanılır. Son fallback **yaklaşık**tır; tarihî `IsLate` kesinliği buna bağlıdır. Göç gün sonunu mevcut varsayılan `Europe/Istanbul` ile hesaplar; Pending öğretmen ekini teslim saymaz. Returned eski puanı sürüme taşıdıktan sonra aggregate puanını temizler. Down yeni tablo/alanları kaldırır, Assignment'ın güncel dosya/puan alanlarını tutar; eski sürüm geçmişi downgrade ile kaybolur (üretim rollback'inde yedek gerekir). Olay/enum şekilleri değişmedi.

**Profil sahipliği düzeltildi:** Ödev okuma/tamamlama 16 Kasım canlı kontrol onarımında; kaynak liste/indirme P21 T6’da gerçek IStudentDirectory sahipliğiyle doğrulanır.

### 2.2 🟢 Mevcut (koddan) — `LessonNote` (AggregateRoot<Guid>)

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | Not kimliği |
| `LessonSessionId` | `Guid` | İlgili oturum (zorunlu — 1 oturum : 1 not) |
| `TeacherUserId`, `StudentId` | `Guid` | Taraflar |
| `Summary` | `string` | Ders özeti |
| `CoveredTopics` | `string?` | İşlenen konular |
| `Recommendations` | `string?` | Öneriler / sonraki adımlar |
| `Visibility` | enum `LessonNoteVisibility` | Not görünürlüğü: `Private=1`, `Student=2`, `StudentAndParent=3` (B-05) |
| `CreatedOnUtc` | `DateTime` | Oluşturma |

**Davranış:** `Update(summary, coveredTopics?, recommendations?, visibility)` → not içeriğini ve görünürlüğü günceller (event yok).

**Enum'lar (koddan birebir):**
```
AssignmentStatus     : Pending = 1, InProgress = 2, Completed = 3, Cancelled = 4, Approved = 5, ReturnedForRevision = 6
LessonNoteVisibility : Private = 1, Student = 2, StudentAndParent = 3
```

**Domain Event'ler (koddan birebir):**
| Event | Alanlar |
|-------|---------|
| `AssignmentCreatedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, LessonSessionId?, CreatedOnUtc` |
| `AssignmentCompletedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, LessonSessionId?, CompletedOnUtc` |
| `AssignmentSubmittedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, LessonSessionId?, SubmittedOnUtc` |
| `AssignmentApprovedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, OnUtc` |
| `AssignmentReturnedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, OnUtc` |
| `AssignmentGradedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, Score, GradedOnUtc` |
| `AssignmentDueSoonDomainEvent` | `AssignmentId, StudentId, TeacherUserId, Title, DueDateUtc, NotifiedOnUtc` |
| `AssignmentMissedDomainEvent` | `AssignmentId, StudentId, TeacherUserId, Title, DueDateUtc, NotifiedOnUtc` |
| `LessonNoteCreatedDomainEvent` | `LessonNoteId, LessonSessionId, TeacherUserId, StudentId, CreatedOnUtc` |

### 2.3 ⚠️ Önerilen (henüz kodda yok)

#### A) `LessonResource` (ders KAYNAĞI / materyali) — ✅ **kodda (2026-09-03, P04/M06-1)**
Ders notundan **ayrı**; öğretmenin paylaştığı **kalıcı kaynak/materyal** (dosya ya da bağlantı). Öğrenci görür ve takip eder.

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | |
| `TeacherUserId` | `Guid` | Paylaşan öğretmen |
| `StudentId` | `Guid?` | Belirli öğrenciye özel mi yoksa genel mi |
| `LessonSessionId` | `Guid?` | İsteğe bağlı oturum bağı |
| `Title` | `string` | Kaynak adı, **maks. 200**, zorunlu |
| `Description` | `string?` | **maks. 1000** |
| `Kind` | `enum LessonResourceKind` | `File = 1`, `Link = 2` |
| `StorageKey` | `string?` | Dosya kaynağının `IFileStorage` anahtarı, **maks. 512** |
| `FileName` / `ContentType` / `SizeBytes` | `string?` / `string?` / `long?` | Dosya meta verisi (256 / 128) |
| `Url` | `string?` | Bağlantı kaynağının dış adresi, **maks. 1024** |
| `IsActive` | `bool` | Arşivlenince `false` (yumuşak silme) |
| `CreatedOnUtc` / `ArchivedOnUtc` | `DateTime` / `DateTime?` | |

**Fabrikalar / davranış:** `CreateFile(...)` anahtarsız, `CreateLink(...)` URL'siz oluşturulamaz (`ArgumentException`); başlık zorunludur. `Archive(nowUtc)` yumuşak silme yapar — geçmiş derse ait kaynak kaybolmaz.

**Yetki:** Oluşturma/arşivleme yalnız kaynağın öğretmeni (veya Admin). Listeleme/indirme: öğretmen kendi kaynaklarını (`teacherUserId` = kendisi), öğrenci gerçek profilinin sahibi olmalı; genel kaynaklar yalnız yetkili öğretmen bağı/oturum kapsamında görünür (P21 T6). `LessonResourceAuthorizer` — varsayılan-deny.

#### B) `AssignmentSubmissionVersion` (P19 T3 — mevcut çocuk entity)

Teslimler ayrı aggregate yerine Assignment'ın `(AssignmentId, Number)` anahtarlı çocuklarıdır. Dosya, teslim anı, gecikme, puan ve geri bildirim sürümde tutulur; alanlar ve geçiş tablosu §2.1'de. Öğrenci açıklaması (`StudentNote`) ve ayrı `SubmissionStatus` enum'u henüz yoktur.

---

## 3. API Sözleşmesi

> Tüm endpoint'ler `RequireAuthorization("AuthenticatedUser")`; `Result<T>` döner.
> Route prefix: `/api/assignments`. Mobilde not formu ve ödev formu aynı follow-up API’sini kullanır.

### 3.1 ✅ Mevcut Endpoint'ler

| Yetenek | Method + Route | İstek / Yanıt | Notlar |
|---------|----------------|---------------|--------|
| Ders sonrası takip oluştur | `POST /api/assignments/lesson-sessions/{lessonSessionId}/follow-up` | `CreateLessonSessionFollowUpRequest` → `LessonSessionFollowUpResponse` | Oturum **tamamlanmış** olmalı |
| Takip getir | `GET /api/assignments/lesson-sessions/{lessonSessionId}/follow-up` | → `LessonSessionFollowUpResponse` | Not yoksa otomatik **özet** üretir (aşağıda) |
| Ödev listele | `GET /api/assignments?teacherUserId=&studentId=&lessonSessionId=` | → `AssignmentResponse[]` | **K2 (2026-07-01):** Admin dışı çağıranlar için sahiplik filtresi **server tarafında zorlanır**; istemci filtresine güvenilmez (IDOR kapandı). |

**`CreateLessonSessionFollowUpRequest` (koddan):**
`Summary, CoveredTopics?, Recommendations?, Assignments?, Visibility` (varsayılan `Private`) — burada `Assignments` öğesi:
`CreateLessonSessionFollowUpAssignmentRequest { Title, Description?, DueDateUtc?, AttachmentUrl? }`

**`LessonSessionFollowUpResponse` (koddan):** `LessonSessionId, Note: LessonNoteResponse, Assignments: AssignmentResponse[]`
- `LessonNoteResponse`: `Id, LessonSessionId, TeacherUserId, StudentId, Summary, CoveredTopics?, Recommendations?, Visibility (string), CreatedOnUtc`
- `AssignmentResponse`: `Id, StudentId, TeacherUserId, LessonSessionId?, Title, Description?, DueDateUtc?, Status (string), AttachmentUrl?, CreatedOnUtc, CompletedOnUtc?, TeacherFeedback?, Score?, GradedOnUtc?, SubmittedOnUtc?, IsLate, SubmissionVersions[]`

**Hata kodu → HTTP eşlemesi (koddan):**
| Kod | HTTP | Anlam |
|-----|------|-------|
| `assignments.follow_up_exists` | `409` | Not + ödev zaten oluşturulmuş |
| `assignments.lesson_session_not_found` | `404` | Oturum yok |
| `assignments.follow_up_not_found` | `404` | Bu oturum için not/ödev yok |
| `assignments.lesson_session_not_completed` | `400` (varsayılan) | Oturum tamamlanmadan not/ödev oluşturulamaz |
| `assignments.assignment_not_found` | `404` | Ödev yok (onay/geri gönder) |
| `assignments.feedback_required` | `400` (varsayılan) | Geri gönderme için geri bildirim zorunlu |
| `assignments.invalid_transition` | `400` | Geçiş tablosunda izin verilmeyen işlem |
| `assignments.invalid_score` | `400` (varsayılan) | Puan 0–100 aralığında değil |
| `assignments.grade_requires_approval` | `400` (varsayılan) | Yalnız onaylanmış ödev puanlanabilir |
| `shared.forbidden` | `403` | Yetki yok |

### 3.2 ✅ Öğrenci ödev aksiyonları (2026-07-09 eklendi)

| Yetenek | Endpoint | Not |
|---------|----------|-----|
| Ödev tamamla | `POST /api/assignments/{assignmentId}/complete` | `MarkCompleted()`; yalnızca ödevin öğrencisi/admin |
| Ödev çözümü yükle | `POST /api/assignments/{assignmentId}/submission` (multipart `file`) | **P04 (2026-09-03):** ortak `IFileStorage` (`assignments/{assignmentId}/` öneki); doğrulama `FileValidation` (10 MB + uzantı beyaz listesi → `storage.file_too_large` / `storage.unsupported_type` / `storage.empty_file`); yetki+doğrulama **yazmadan önce**; yeni dosya ayrı sürüm olur, eskisi korunur. Teslim ödevi `InProgress` yapar; `AttachmentUrl` = indirme endpoint'i |
| Teslim dosyasını indir | `GET /api/assignments/{assignmentId}/attachment?version=N` | `GetAssignmentAttachmentQuery` (authorizer: ödevin öğrencisi/öğretmeni/Admin) → anahtar çözülür → `IFileStorage.OpenReadAsync` ile akıtılır. **Public URL yok.** Ek yoksa/dosya kayıpsa `assignments.attachment_not_found` (404) |

> Sahiplik `AssignmentStudentActionAuthorizer` ile: tamamlama/teslim yalnızca öğrenci; indirme öğrenci+öğretmen.
> Dosya önce belleğe alınır, komut/yetki başarılıysa diske yazılır (başka öğrencinin dosyasının üzerine
> yazılması engellenir). Maks. 10 MB (FileValidation). **Depolama** yerel disk ile başlar; üretimde nesne depolamaya (S3/Blob) geçilebilir.

### 3.3 ✅ Öğretmen ödev onay / geri gönder (2026-07-18 eklendi — T-06.7/8)

| Yetenek | Endpoint | İstek | Not |
|---------|----------|-------|-----|
| Ödevi onayla | `POST /api/assignments/{assignmentId}/approve` | `ApproveAssignmentRequest { Feedback? }` | `Approve()`; `Status = Approved`, `TeacherFeedback` set edilir |
| Ödevi geri gönder | `POST /api/assignments/{assignmentId}/return` | `ReturnAssignmentRequest { Feedback }` | `ReturnForRevision()`; `Status = ReturnedForRevision`; **geri bildirim zorunlu** (`assignments.feedback_required` → 400) |
| Ödevi puanla (M06-4) | `POST /api/assignments/{assignmentId}/grade` | `GradeAssignmentRequest { Score, Feedback? }` | `Grade()`; **0–100** ve yalnız `Approved` durumunda; `Score`/`GradedOnUtc` set edilir, `AssignmentGradedDomainEvent` yayılır |

> Sahiplik `AssignmentTeacherAuthorizer` ile: yalnızca ödevin öğretmeni (veya admin) onay/geri gönder yapabilir
> (`assignment.TeacherUserId == currentUser`); aksi halde `shared.forbidden` (403). Her ikisi de `AssignmentResponse` döner.
> Geri gönderilen ödev, öğrenci yeniden teslim ettiğinde (`SubmitWork`) `InProgress`'e döner.

### 3.4 ⚠️ Eksik / Önerilen Endpoint'ler

| Yetenek | Öneri | Gerekçe |
|---------|-------|---------|
| Ödev güncelle/iptal | `PUT /api/assignments/{assignmentId}` | Başlık/açıklama/son teslim/iptal |
| ~~Kaynak ekle/listele~~ ✅ **eklendi (2026-09-03, P04/M06-1)** | `POST /api/assignments/lesson-resources` (multipart: `title`, `description`, `url` **veya** `file`, `studentId?`, `lessonSessionId?`) · `GET /api/assignments/lesson-resources?teacherUserId=&studentId=&lessonSessionId=` · `GET /api/assignments/lesson-resources/{resourceId}/file` (yetkili indirme) · `DELETE /api/assignments/lesson-resources/{resourceId}` (arşivle) | — |
| ~~Yükleme değerlendir~~ ✅ **eklendi (2026-09-04, P06/M06-4)** | `POST /api/assignments/{assignmentId}/grade` | — |
| Öğrenci not/kaynak görünümü | `GET /api/assignments/students/{studentId}/notes`, `.../resources` | Öğrenci kendi not/kaynaklarını görür |

---

## 4. İş Kuralları

1. **Önkoşul: tamamlanmış oturum (🟢 kodda):** Follow-up yalnızca `LessonSession.IsCompleted` ise oluşturulur; aksi halde `assignments.lesson_session_not_completed`.
2. **1 oturum : 1 not (🟢 kodda):** Bir oturumun tek `LessonNote`'u olur. Not + ödev birlikte oluşturulduktan sonra tekrar follow-up → `assignments.follow_up_exists` (409).
3. **Idempotent tamamlama davranışı (🟢 kodda):** Not zaten var ama **henüz ödev yoksa**, ikinci çağrı notu günceller ve gönderilen ödevleri **ekler** (append). Not + ödev birlikte varsa 409 döner.
4. **Otomatik özet üretimi (🟢 kodda):** `GET follow-up` çağrıldığında not yoksa ama oturum tamamlanmışsa, sistem otomatik bir `LessonNote` üretir (`BuildAutoSummary`: önce `TeacherNotes`, yoksa `CoveredContent`, yoksa `"{TopicTitle} konusu tamamlandı."`).
5. **Ödev başlangıç durumu (🟢 kodda):** Yeni ödev `Pending` ile başlar.
6. **`AttachmentUrl` sahipliği (🟢 kodda):** Bu alan **öğretmen** tarafının ekidir (öğrencinin teslimi değil). Öğrenci teslimi 2026-09-03'te (P04) ayrı `Attachment*` alanlarına taşındı; tam ayrım için hâlâ ayrı bir `AssignmentSubmission` aggregate'i düşünülebilir (⚠️).
7. **Son teslim uyarısı (P19 T4 / N-45):** `AssignmentDueScanner` kiralı olarak **saatte bir** koşar. `ILocalCalendar` şimdi ve 24 saat ufkunda bitmiş yerel günlerin UTC sınırlarını çözer; sorgu `DueDateUtc` üzerinde UTC aralığı kullanır, istemcide filtreleme yapmaz. Yaklaşan ve kaçırılan kuyruklarının her biri ayrı **200** satırla, `(DueDateUtc,Id)` sırasında işlenir (tur en fazla **400**, iki SELECT); eski birikim yeni uyarıları aç bırakmaz. Her iki sorgu `SubmittedOnUtc IS NULL`, `Pending/ReturnedForRevision` ve ilgili bildirim damgasının boşluğunu ister. Teslim geçmişi `IgnoreAutoIncludes` ile yüklenmez. Geçmişte kaçırma damgası olan ama yaklaşan damgası boş kalan satır yeniden aday olmaz; gönderilmemiş yaklaşan uyarısına sahte damga yazılmaz. Uyarı damgası ve olay aynı `SaveChanges` transaction'ında kalır; tekrar aynı olay üretilmez. Bildirim outbox → M11 tüketicileriyle öğrenciye ve kaçırmada uygun velilere gider.

   **İndeks göçü:** `AssignmentDueScanIndexes` iki `(DueDateUtc,Id)` kısmi indeks ekler: `IX_assignments_due_soon_scan` ve `IX_assignments_missed_scan`. İkisi de teslimsiz, tarihli, Pending/Returned satırları ve yalnız ilgili boş uyarı damgasını içerir. Genel `(Status,DueDateUtc)` indeksi korunur. Yeni kolon veya veri dönüşümü yoktur; Down yalnız bu iki indeksi düşürür, mevcut teslim ve uyarı damgaları korunur.
7a. **Puanlama (🟢 kodda, 2026-09-04 / M06-4):** Puan **0–100** ve yalnız `Approved` durumundaki ödeve verilir; tekrar puanlama serbesttir (son puan geçerlidir).
8. **Teslim geçmişi (P19 T3):** Dosyalı/dosyasız her teslim sürümlenir. `IsLate` yerel son teslim gününe göre kaydedilir. Öğrenci mobilinde (ÖD2 2026-11-29, ÖDD1 2026-12-02) ödev detayı katlı "Teslimlerin" bölümünde sürümleri, sürüm dosyasını (`?version=N`) ve "Geç teslim" hapını gösterir; öğretmen ekranında sürüm/gecikme rozeti henüz yoktur.
9. **Sahiplik (yetki):** Öğretmen yalnızca kendi öğrencisine ödev/not verir; öğrenci yalnızca kendi ödev/not/kaynaklarını görür (`AssignmentPolicies.cs`).

---

## 5. Olay Akışı (Event-Driven)

```
M05: LessonSessionCompletedDomainEvent
   → Assignments/Infrastructure/LessonSessionCompletedIntegrationEventHandler
       → ders sonrası NOT + ÖDEV akışını mümkün kılar (follow-up oluşturulabilir hale gelir)

POST follow-up → not + ödev(ler)
   → LessonNoteCreatedDomainEvent
   → AssignmentCreatedDomainEvent (her ödev için)
       → (öneri) m11 Notifications: öğrenciye "yeni ödev" bildirimi
       → (öneri) m09 Parents: veliye "çocuğunuza ödev verildi"

AssignmentDueScanner (saatlik, M06-3)
   → AssignmentDueSoonDomainEvent  → m11 AssignmentDueSoonNotificationHandler → öğrenciye "teslime 24 saat kaldı"
   → AssignmentMissedDomainEvent   → m11 AssignmentMissedNotificationHandler  → öğrenciye + onaylı Premium veliye
                                      ("kaçırılan ödev" tercihi açıksa; M09-3)

POST /assignments/{id}/grade (M06-4)
   → AssignmentGradedDomainEvent

Öğrenci ödev yükledi (AssignmentSubmissionVersion)
   → AssignmentSubmittedDomainEvent → öğretmene bildirim
POST /assignments/{id}/complete
   → AssignmentCompletedDomainEvent
       → (öneri) m10 ProgressTracking: tamamlanan ödev gelişime işlenir
```

> Çapraz-modül oturum erişimi `ILessonSessionAccessService` (`LessonSessionAccess.cs`) ile yapılır.
> Olaylar **Outbox** ile yayılır.

---

## 6. Mobil Ekranlar

### ✅ Mevcut
| Route | Sayfa | Açıklama |
|-------|-------|----------|
| `/assignments` | `AssignmentsPage` | Öğretmenin tüm ödevleri; filtre (Tümü/Bekleyen/Devam/Tamamlanan), özet kartı, shimmer yükleme. **Karta dokununca değerlendirme alt sayfası** (puan kaydırıcısı 0–100 + geri bildirim); ödev onaylı değilse önce `approve`, sonra `grade` çağrılır (M06-4). Puanlanmış ödevde puan rozeti görünür |
| `/student/assignments` | `StudentAssignmentsPage` | **ÖD2 (2026-11-29):** öğrencinin ödevleri son güne göre gruplu (Gecikti/Bu hafta/Sonra/Tarihsiz/Öğretmende + katlanır Biten); öğretmen adı + branş |
| `/student/assignments/:assignmentId` | `StudentAssignmentDetailPage` | **ÖDD1 (2026-12-02):** tam sayfa ödev — ödev kartı (ders · öğretmen · mesaj), 3 adımlı durum kartı (durum satırı, öğretmen notu, puan karosu, işlemler: Bitirdim onaylı yalnız Pending; Returned'da yalnız yeni çözüm; öğretmendeyken yeni dosya / dosyasızda "Dosya ekle"), katlı Teslimlerin (sürümler, eski sürümün geri bildirimi) |
| `/assignments/new`, `/assignments/:lessonSessionId` | `AssignmentFollowUpPage` | Tamamlanmış ders seçimi + çoklu ödev formu; mevcut not alanları korunur |
| `/lesson-notes/new` | `LessonNoteFormPage` | Gerçek tamamlanmış oturum/öğrenci seçimi; not API’ye kaydedilir. Mevcut konu/öneri/görünürlük korunur; ödev içeren takipte kayıt engellenir. Hata sonrası tekrar deneme girilen metni korur. Detay: [`lesson_note_form`](../pages/lesson_note_form.md) |
| `/lesson-sessions/detail/note` | `LessonNoteViewPage` | Not görüntüleme |

**Cubit'ler:**
- `AssignmentsListCubit` / `AssignmentsListState` — `GET /api/assignments?teacherUserId=` listeler.
- `AssignmentFollowUpCubit` / `AssignmentFollowUpState` — mevcut (follow-up kaydetme/yükleme).

**Domain:**
- `AssignmentItem`: `id, title, description, studentId, dueDateUtc, attachmentUrl, status, createdOnUtc, teacherFeedback, score, gradedOnUtc` (`isGraded` yardımcısı).
- `LessonNote`: yeni domain sınıfı (`id, lessonSessionId, summary, coveredTopics, recommendations, createdOnUtc`).
- `AssignmentRepository`: `listByTeacher(teacherUserId)`, `approveAssignment(id, feedback?)`, `gradeAssignment(id, score, feedback?)` (M06-4).

> `mobile/lib/features/assignments`, `flutter_bloc` (Cubit).

### ⚠️ Planlanan
- ✅ **Kaynak paylaşımı** (`LessonResource`, 2026-09-03): `LessonResourcesSection` — dosya (`file_picker`) veya bağlantı ekleme, uzun listede silme; bağlantılar `url_launcher` ile açılır, dosyalar yetkili uçtan indirilir.
- **Öğrenci tarafı:** "Ödevlerim", "Notlarım", "Kaynaklarım" listeleri + ödev **yükleme** (dosya seç).
- **Ödev durum yönetimi:** tamamla / geç teslim rozeti / son teslim geri sayımı.
- **Ödev detay sayfası** (assignment detail, status update).
- **Veli görünümü:** çocuğun ödev durumu + geç teslim uyarısı.

---

## 7. Kabul Kriterleri

- [x] Tamamlanmış derse not + ödev (follow-up) eklenebilir.
- [x] Aynı oturuma çift follow-up engellenir (409).
- [x] Not yoksa GET'te otomatik özet üretilir.
- [x] Öğretmen ödev/not listeleyebilir (teacherUserId/studentId/lessonSessionId).
- [x] Öğretmen eki (`AttachmentUrl`) paylaşabilir.
- [x] Öğretmen not görünürlüğünü (`Private`/`Student`/`StudentAndParent`) seçebilir (B-05).
- [x] Öğretmen ödevi onaylayabilir / geri bildirimle geri gönderebilir (T-06.7/8); geri gönderme için geri bildirim zorunlu.
- [x] Ödev "tamamla" endpoint'i (`POST /{id}/complete` → `MarkCompleted`) — 2026-07-09 eklendi.
- [x] `LessonResource` (ders kaynağı) — paylaşım + öğrenci görünümü **(2026-09-03, P04/M06-1)**; mobilde `LessonResourcesSection` öğretmen ders detayında "Kaynaklar" sekmesi, öğrenci ders detayında liste olarak.
- [x] **Öğrenci teslimi + değerlendirme** — `POST /{assignmentId}/submission` (dosya) → `Assignment.SubmitWork` + `AssignmentSubmittedDomainEvent`; öğretmen `approve`/`return` ile değerlendirir. (P19 T3: `AssignmentSubmissionVersion` çocukları teslimleri korur; güncel alanlar `Assignment` üzerinde de tutulur.)
- [x] **Son teslim uyarısı** (öğrenci + veli bildirimi) — `AssignmentDueScanner` + iki M11 tüketicisi **(2026-09-04, P06/M06-3)**.
- [x] **Ödev puanlama** (0–100, onaylı ödeve) + mobil değerlendirme akışı **(2026-09-04, P06/M06-4)**.
- [x] **Öğrenci görünümü uçları** — `GET /` (`studentId` filtresi ile `ListAssignmentsQuery`) + `GET /{assignmentId}/attachment` + `GET /lesson-resources?studentId=` (2026-09-03, P04).
- [x] Dosya depolama altyapısı **(P04)** — ortak `IFileStorage`: `LocalFileStorage` (dev) + `S3FileStorage` (S3/R2/MinIO).

---

## 8. Eksikler ve Yapılacaklar

> Öncelik sırasıyla:

1. ✅ **Dosya depolama altyapısı** — ortak `IFileStorage` (P04); bkz. [`mimari_inceleme.md`](mimari_inceleme.md).
2. ✅ **Teslim sürümleri + geçiş koruması** (P19 T3). Mobil sürüm/geç teslim gösterimi ve profilId erişim düzeltmesi P21 devri.
3. ✅ **`LessonResource` (ders kaynağı)** — aggregate + 4 endpoint + öğrenci görünümü **eklendi (2026-09-03, P04/M06-1)**.
4. **Ödev güncelle/iptal endpoint'leri** (`PUT/DELETE /{id}`). Ödev "tamamla" (`POST /{id}/complete`) zaten mevcut (2026-07-09).
5. ✅ **Son teslim uyarı otomasyonu** — `AssignmentDueScanner` + m11 tüketicileri (öğrenci + veli) **eklendi (2026-09-04, P06/M06-3)**.
6. **Öğrenci görünümü endpoint'leri** (kendi ödev/not/kaynak) + yetkilendirme testleri.

---

## 9. İlişkili Dokümanlar

- Tamamlama → follow-up tetikleyicisi → [`m05_lesson_sessions.md`](m05_lesson_sessions.md)
- Bildirim (son teslim) → [`m11_notifications.md`](m11_notifications.md) · Veli uyarısı → [`m09_parents.md`](m09_parents.md)
- Gelişim takibi → [`m10_progress_tracking.md`](m10_progress_tracking.md) · Öğrenci çalışma → [`m08_study.md`](m08_study.md)
- Roller → [`../roles/ogretmen.md`](../roles/ogretmen.md) · [`../roles/ogrenci.md`](../roles/ogrenci.md) · [`../roles/veli.md`](../roles/veli.md)
- Veri modeli → [`veri_modeli.md`](veri_modeli.md) · Mimari (dosya depolama) → [`mimari_inceleme.md`](mimari_inceleme.md) · Genel → [`00_genel_bakis.md`](00_genel_bakis.md)
- PRD → [`../ozel_ders_platformu_PRD_v2.md`](../ozel_ders_platformu_PRD.md) · UI → [`../architecture/mobile_flutter.md`](../architecture/mobile_flutter.md)

---

*Ödev, Not & Kaynak (M06) — Detaylı Tasarım | Güncelleme: 2026-11-17 (mobil ders notu formu mevcut API’ye bağlandı; gerçek oturum seçimi, kayıt hataları, metadata/ödev koruması) · 2026-09-04 (P08 Task 4 / M14-4: `IStudentAssignmentDigestDirectory` sözleşmesi eklendi — bir dönemdeki toplam/tamamlanan ödev sayısı Reporting'in PDF raporuna açıldı; dönem ölçütü teslim tarihi, yoksa oluşturulma tarihi, tamamlanmış = `Completed`+`Approved`) · 2026-09-04 (P06/M06-3: `AssignmentDueScanner` — 24 saat kala "teslime az kaldı", vade geçince "teslim edilmedi", ödev başına bir kez; iki M11 tüketicisi (öğrenci + Premium veli). P06/M06-4: `Assignment.Grade` 0–100 + `POST /{id}/grade` + `Score`/`GradedOnUtc`; mobilde öğretmen değerlendirme alt sayfası ve öğrenci puan rozeti) · 2026-09-03 (P04/M06-1: `LessonResource` aggregate + 4 uç + mobil `LessonResourcesSection`; P04/C-02: ödev teslimi ortak `IFileStorage`'a taşındı — `AttachSubmission` + `Attachment*` alanları + `GetAssignmentAttachmentQuery`; `IAssignmentFileStorage`/`LocalAssignmentFileStorage` silindi; göç: `scripts/migrate-assignment-files.sh`) · 2026-09-02 (F-03: öğrenci teslimi + öğrenci görünümü uçları kodda; dosya depolama P04'e etiketlendi) · 2026-08-19 (kod-senkron: API endpoint sayısı 3→8 düzeltildi — complete/submission/attachment/approve/return kodda; "tamamla endpoint'i eksik" iddiaları kapatıldı) · 2026-07-19 (Veli V-F: `IStudentNotesDirectory` — veliye görünür öğretmen notları yalnız `LessonNoteVisibility ∈ {Student, StudentAndParent}`; `Private` asla; Shared.Contracts) · 2026-07-18 (Dilim B: not görünürlüğü B-05 + ödev onay/geri gönder + geri bildirim T-06.7/8)*

*Güncelleme: 2026-11-15 — P18 Task 1: xmin iyimser eşzamanlılık koruması ve 409 sözleşmesi.*

**Outbox teslimi (P19 T2 / N-42):** Otomatik ders notu zaten varsa başarılı etkisiz sonuç inbox'a yazılır. Kaynak oturum okunamıyorsa açık hata ile yeniden denenir; güncel kaynak tamamlanmış değilse atlanır. Null tamamlama/birleşme yükü poison olur. Ortak teslim, retry ve hata yalıtımı sözleşmesi: [Backend §7](../architecture/backend.md#7-outbox--event-akışı).

*Güncelleme: 2026-11-15 — P19 Task 2: açık olay tüketim sonuçları ve inbox güvenliği.*

*Güncelleme: 2026-11-15 — P19 Task 3 / N-44: durum koruması, teslim sürümleri, yerel geç teslim, eski dosyaların korunması, sürüm indirme ve göç.*

*Güncelleme: 2026-11-15 — P19 Task 4: yerel gün sonu, bağımsız tarama partileri ve teslimli revizyonlarda uyarı koruması.*

### P19 Task 7 — Cursor listeleri (N-54)

`after` veya `limit` verildiğinde yanıt `PagedResult<T>`: `{ items, page: 1, pageSize, totalCount: null, totalPages: null, nextCursor }`. Toplam sayımı yoktur; cursor son sayfada null olur. Varsayılan 50, üst sınır 100; geçersiz cursor veya 1–100 dışındaki limit `400 shared.invalid_pagination`. Cursor azalan `(UTC an, Id)` çiftidir; PostgreSQL row-value karşılaştırması bileşik indekse doğrudan atlar. Sahiplik ve mevcut filtreler her sayfada yeniden uygulanır.

`GET /api/assignments?teacherUserId=&studentId=&lessonSessionId=&after=&limit=` artık `(CreatedOnUtc,Id)` azalan sıralıdır. Parametresiz çağrı eski JSON dizi biçiminde **ilk 50** kaydı döndürür. Öğretmen/öğrenci/oturum önekli üç `(…Id,CreatedOnUtc,Id)` indeks `ListKeysetIndexes` migration'ıyla eklenir; Down yalnız bu indeksleri kaldırır. Ders oturumu takip ayrıntısının tam ödev listesi değişmez. Öğretmen paneli tüm sayfaları okuyarak bekleyen toplamını korur.

Mobil öğretmen ve öğrenci listeleri 50'lik sayfalarda sonsuz kaydırır; kısa ilk sayfa görünümü doldurur, hata mevcut satırları ve cursor'u korur. Öğretmen özet ve durum filtreleri **yüklenen kayıtlar** içindir; etiket bunu belirtir. İki ekranın bütün görünen sabit metinleri tr/en ARB'dedir. ProfilId/UserId ayrımı (#267) bu görevde çözülmedi; P21'de kalır.

*Güncelleme: 2026-11-15 — P19 Task 7.*


### P19 Task 8 — Kapanış sözleşmesi

`IStudentAssignmentStatusReader` verilen öğrenci profil kimliklerinin güncel ödev durumlarını tek SQL grup sorgusuyla okur. Cancelled toplamdan dışlanır; Pending/ReturnedForRevision açık, InProgress (dosyalı teslim)/Completed/Approved tamamlanmış sayılır. Parents beş durum olayında bu kaynağı kullanır; olay yükü değişmez. Öğrenci haftası senaryosu iki dosya sürümü, revizyon geri bildirimi, onay ve 92 puanı gerçek HTTP/depolama/outbox ile doğrular.

*Güncelleme: 2026-11-15 — P19 Task 8.*


### P20 Task 5 — Yaşam döngüsü ve gönderim süresi

LessonResourcesCubit kapanıştan sonra yükleme/kayıt/arşiv sonuçlarını state’e göndermez; ekleme tamamlanırken ekran kapanmışsa yeni liste tazelemesi başlamaz. ApiClient dosya ve multipart gönderimleri, idempotent tekrar dahil, deneme başına 120 saniye gönderim süresi kullanır; JSON isteklerinin 15 saniyelik varsayılanı değişmez.

Güncelleme: 2026-11-15

## 16 Kasım 2026 — Ekran onarımı

Ders detayı follow-up verisini doğru oluşumun gerçek oturum kimliğiyle okur. Yeni ödev formu boş/demo kimliğe POST yapmaz; yükleme başarısızsa kayıt kapalıdır. Ödev içeren takip yeniden oluşturulmaz; mevcut ödevler gösterilir. Yerel dosya yolunun attachmentUrl olarak gönderilmesi kaldırıldı, paylaşım mevcut Kaynaklar akışındadır.

### Canlı öğrenci erişimi — 2026-11-16

Güncelleme: 2026-11-16. Ödev listesi ve öğrenci tamamla/teslim/ek okuma yetkisi, öğrenci profilinin `IStudentDirectory.GetOwnerUserIdAsync` sonucuyla doğrulanır; `StudentId == UserId` varsayımı kaldırıldı. Liste handler'ı da sahiplik ve Student rolünü zorlar, sorgunun gerçek profil filtresini korur. Başka öğrenci profili, kullanıcıya bağlı olmayan profil ve Parent rolü bu genel uçlardan erişemez; veli mevcut Parents özeti üzerinden okumaya devam eder. Öğretmen kendi kullanıcı filtresiyle, Admin mevcut kapsamıyla devam eder.


## P21 T6 — Oluşum talebi ve kaynak erişimi

Kaynak liste/indirme aynı `LessonResourceAuthorizer.CanReadAsync` kuralını uygular: Student rolü ve gerçek profil sahipliği zorunludur. Genel kaynak ancak öğretmenle yaşayan Private bağ veya öğrencinin gerçek ders oturumu kapsamında görünür. Oturumlu kaynakta oturumun öğrenci ve öğretmeni doğrulanır; ScheduleId, SessionId yerine kabul edilmez. Öğretmen filtresi verilmeyen listede yabancı genel kaynaklar elenir. Arşivlenmiş bağ genel kaynağı kapatır; öğrencinin geçmiş gerçek oturum kaynakları okunabilir. Veli ve başka profil erişemez. Mobil kaynak başlıkları, hataları ve dosya boyutu birimleri tr/en ARB içindedir.

Güncelleme: 2026-11-17


## P21 T9 — Üç rol kapanış doğrulaması

Güncelleme: 2026-11-17

Gerçek PostgreSQL/Redis HTTP senaryosu: öğretmen profili → öğrenci daveti/kodla claim ve kanonik profil → öğrencinin koduyla veli doğrudan Approved → seçili tekrar oluşumundan tamamlanan ders/tek ücret → veli Ödedim → öğretmen onayı/tek tahsilat (tekrar onay 409). Ayrı senaryoda öğretmenin kayıtlı veli bağı Pending gelir; öğrenci onay/ret/iptal eder, iptal sonrası panel ve yeni mesaj 403 olur, sohbet geçmişi okunur. Davet kodu ve bağ kimlikleri API yanıtından alınır. T6 testleri kaynak erişimi, orijinal oluşum ve öğretmen onaylı erteleme/iptali kapsar.

Mobil gerçek router/cubit ağacında üç rolün davet, Velim, takvim, ödeme, talep, sohbet ve hesap girişleri; çıkışta önbellek/bildirim temizliği doğrulandı. Kayıt ekranından girişe geçiş seçilen öğrenci/veli rolünü korur. Bu fake testleri gerçek cihaz kanıtı değildir. Hukuk/yayın onayı P27, fiziksel cihaz/FCM ve mağaza işleri P25, IAP P28 açıktır. İsteğe bağlı paylaşım olmadan kayıt açılır; öğrenci dersi doğrudan iptal edemez.

Güncelleme: 2026-11-29 — ÖD2: mobil `AssignmentItem` artık `teacherUserId`, `lessonSessionId`, `completedOnUtc`, `submittedOnUtc`, `isLate`, `submissionVersions` alanlarını ayrıştırır; öğrenci liste + detay ekranları (backend değişmedi).

Güncelleme: 2026-12-02 — ÖDD1: öğrenci ödev detayı yeniden yerleşti (yalnız mobil; backend değişmedi).

## Veli Ödevler VÖ1 — `IParentAssignmentDirectory` (2026-12-03)

Yeni Shared.Contracts sözleşmesi `IParentAssignmentDirectory.GetForParentAsync(studentId, nowUtc, take)` (öğrenci **profil** kimliği) (`src/Shared/Contracts/ParentAssignmentDirectoryContract.cs`); uygulayıcı `Assignments/Infrastructure/ParentAssignmentDirectory.cs` (internal, scoped). Tek tüketicisi M09 veli çocuk paneli (`ChildDashboardResponse.AssignmentItems`).

- Öğrencinin **bütün öğretmenlerinden** ödevler; öğrenci **profil kimliğiyle** sorgulanır (ödev `lessonSession.StudentId` ile yazılır). **Düzeltildi (2026-12-03):** `IStudentAssignmentDigestDirectory` artık profil kimliği bekler; Reporting PDF'i öğrenci profil kimliğini geçirir (önce hesap kimliği geçiyordu ve ödev tamamlama oranı hep %0'dı). Gerçek Postgres testi: `RealStudentAssignmentDigestTests`.
- `Pending`, `InProgress`, `Completed`, `ReturnedForRevision` her zaman döner; `Approved` yalnız son 30 gün; `Cancelled` hiç dönmez.
- 30 gün ölçütü ve onaylıların sırası `GradedOnUtc ?? ApprovedOnUtc ?? SubmittedOnUtc ?? CompletedOnUtc ?? CreatedOnUtc` (en son değerlendirme anı; puan yalnız onaydan sonra verildiği için puan anı onaydan hep yenidir). `ApprovedOnUtc` olmayan eski kayıtlar eski ölçüte düşer. Testi: `RealParentAssignmentDirectoryTests.Approved_today_without_score_is_listed_even_if_submitted_long_ago`.
- Tavan `take` (panelde 60): önce açık ödevler (son güne göre artan, tarihsizler sonda), kalan yere en yeni onaylılar.
- `ParentVisibleAssignment` alanları: kimlik, öğretmen kullanıcı kimliği, başlık, açıklama, oluşturma, son gün, durum (enum adı), teslim zamanı, geç teslim, puan, puanlama zamanı, öğretmen geri bildirimi. Dosya, teslim sürümleri ve dosya adları **taşınmaz**.
- Tablo/göç değişmedi. Testler: `tests/Integration/RealParentAssignmentDirectoryTests.cs` (gerçek Postgres, 4 senaryo) ve `RealThreeRoleJourneyTests` (HTTP: ders sonrası verilen ödev veli panelinin `assignmentItems` alanında öğretmen adı ve dersiyle görünür).

Güncelleme: 2026-12-03 — VÖ1: `IParentAssignmentDirectory` (veliye tek tek ödev listesi).

Güncelleme: 2026-12-03 — `Assignment.ApprovedOnUtc` (göç `AssignmentApprovedOn`, boş geçilebilir sütun, geri alınabilir); veli ödev listesinin 30 gün penceresi onay anını okur (karar 5A).

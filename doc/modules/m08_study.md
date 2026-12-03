---
title: "M08 — Bireysel Çalışma (Study)"
summary: "Öğrencinin öğretmensiz bireysel çalışması (kronometre/test/hedef/streak/rozet) uçtan uca çalışır; platformun büyüme motoru"
tags: [modul, study, bireysel-calisma, streak, faz-2]
status: "🟢"
authority: code
code_refs:
  - src/Modules/Study/**
updated: 2026-11-28
---

# 📚 M08 — Bireysel Çalışma (Study) Modülü — Detaylı Tasarım Dokümanı

> **Kod Modülü:** `src/Modules/Study` · **Route Prefix:** `/api/study` · **Şema:** `study`
> **PRD Modülü:** M08 Bireysel Çalışma · **Faz:** 2 (Öğrenci Bireysel Çalışma)
> **Durum:** 🟢 **Uçtan uca çalışır** (Domain + Application/CQRS + Infrastructure + migration + API + mobil `study` feature)
> **Platform:** EğitimÜssü (EgitimUssu) — .NET 9 modüler monolit · PostgreSQL · Redis · Flutter
>
> **Amaç:** Öğrencinin **öğretmensiz, tam işlevsel** bireysel çalışmasını takip etmek: kronometreyle
> çalışma seansları, deneme/sınav (test) performansı, günlük hedefler, çalışma serisi (streak),
> başarım rozetleri ve konu bazlı çalışma kaydı. Bu modül platformun **büyüme motorudur** — öğretmen
> gerektirmeden değer üretir ve eşleştirmeye (M12) hazır bir öğrenci havuzu besler.

---

## 1. Mevcut Durum (Koddan Doğrulanmış)

### ✅ Var olan (uçtan uca — 2026-07-04'te inşa edildi)
- **Ç-06 (2026-07-19):** `StudySession`'a `LessonId` (Guid?, plana gevşek bağ — FK yok) eklendi; `POST /sessions/start` ve `/sessions/manual` opsiyonel `lessonId`/`subjectId`/`topicId` alır (`subjectId`/`topicId` verilirse katalogdan ad çözülüp `Subject`/`Topic` denormalize saklanır). Study, `IStudyPlanCompletionReader` (Shared/Contracts) sözleşmesini **yayınlar** (`StudyPlanCompletionReader`: tamamlanmış + `LessonId`'li seanslardan (LessonId, tarih)) → Scheduling takvim occurrence'ının `completed` rozetini doldurur. Migration `AddLessonIdToStudySession`. **P16 T5 / N-11 (2026-11-15):** tarih seans başlangıcının **Türkiye yerel günüdür** ve aralık yerel günlerin UTC karşılığıyla süzülür (sözleşme tarihleri yerel; Salı 01:30 TR seansı Salı).
- **Domain** (`Domain/StudyDomainModel.cs`): `StudySession` (kronometre; start/pause/resume/complete/discard, mola muhasebesi), `TestResult` (net doğrulama + hesabı; opsiyonel `MockExamId`), `MockExam` (çok dersli deneme; net toplama), `StudyGoal`, `StudyStreak` (`RegisterStudyDay`), `Achievement` (katalog) + `StudentAchievement` (kazanım), `StudyTopic` (konu rollup), `StudentSubjectCatalog` + `StudentTopicCatalog` (öğrencinin tanımladığı ders/konu kataloğu), `StudyStudent` (öğrenci↔kullanıcı bağı + paylaşım tercihleri). Enum'lar: `StudySessionStatus`, `StudySessionSource`, `TestType`, `AchievementCategory`. Domain olayları: `StudySessionStarted/Completed`, `TestResultRecorded`, `StudyGoalUpdated`, `StreakMilestoneReached`, `StreakBroken`, `AchievementEarned` (Outbox'a düşer).
- **Application (CQRS)** (`StudyContracts/SessionFeatures/TestFeatures/ProgressFeatures/Policies`): Start/Pause/Resume/Complete/Discard/Manual seans komutları; RecordTest; UpdateGoals. Sorgular: session, list-sessions, weekly-summary, test, list-tests, net-trend, goals, streak, achievements, dashboard. `StudyCompletionService` (konu rollup + streak + başarım değerlendirme), `AchievementEvaluator`, `StudyOwnershipGuard`/`StudyLinkResolver`.
- **Infrastructure**: `StudyDbContext` 8 `DbSet` + EF config'ler (snake_case, enum→string), `StudyRepository` (tek unit-of-work), `AddStudyModule` DI, `StudyDesignTimeDbContextFactory`, **`InitialStudy` migration** (`study` şeması + achievement katalog seed'i 10 rozet).
- **API** (`API/StudyModule.cs`): §3'teki tüm uçlar, `AuthenticatedUser` politikası, sahiplik yetkilendirmesi, hata→HTTP eşlemesi.
- **Mobil** (`mobile/lib/features/study/`): `student-home` (dashboard), `study/timer`, `study/test`, `student/goals-overview` (Hedefler H1: kartlarda yerinde hedef düzenleme + "Kimler görebilir?" paylaşım kartı — paylaşım M15'te; eski `study/goals` buraya yönlenir), `study/history` (G3: ay ısı takvimi + seçili günün seansları, yerinde düzenle/sil/elle ekle; Testler: net farkı + yerinde düzenle/sil), `study/achievements`. Rol bazlı `redirect` (öğrenci → `/student-home`). Self-register: profil yoksa `SelfRegistered` olarak otomatik oluşturulur.

### ✅ Doğrulama (2026-07-04, InMemory + gerçek uçlar)
Öğrenci kaydı → self profil → start/pause/resume/complete (mola muhasebesi), tek-aktif-seans **409**, manuel giriş, **test net=28** (30−8/4), günlük/haftalık özet, streak=1, dashboard, paylaşım güncelleme ve **sahiplik izolasyonu (başka öğrenci 403)** uçtan uca doğrulandı. Not: başarım kazanımı katalog seed'i migration ile geldiği için Postgres'te devrededir (InMemory'de seed uygulanmaz).

### ⚠️ Sınır / Gelecek işler
- **Sahiplik modeli (2026-12-03, karar 1A):** Study, kendi sınırı içinde `StudyStudent` bağını **ilk yazımda öğrenci profilinin hesabına** bağlar (`StudyLinkResolver`, `IStudentDirectory.GetOwnerUserIdAsync`); oturum kullanıcısına değil. Bağ yokken `StudyOwnershipGuard` erişimi yalnız profilin hesabına (ve Admin'e) açar: bağlı öğretmen, veli ya da başka bir hesap çalışma verisini ilk dokunuşla sahiplenemez (önceden ilk yazan sahip oluyordu). **Hesabı olmayan profil** (öğretmenin açtığı, öğrenci henüz bağlanmamış) için çalışma verisi kapalıdır — Admin dahil 403; resolver bağ kurmaz. Bağ varsa karar bağdaki `UserId`'dir (değişmedi). **Eski yanlış sahipler:** `scripts/sql/study_owner_mismatch.sql` salt okunur denetim sorgusu, profil hesabıyla eşleşmeyen `study_students` satırlarını gerekçesiyle listeler ("profil yok" / "profilin hesabı yok" / "başka hesap"); düzeltme kararı elle verilir. Testler: `tests/Unit/StudyOwnershipGuardTests.cs`, `tests/Integration/RealStudyOwnershipTests.cs`.
- **Yerel gün (streak):** P16 T1 / K-19 — gün hesapları sabit `UTC+3` yerine `ILocalCalendar` üzerinden yapılır ([backend.md §5.1](../architecture/backend.md)); dilim `Localization:TimeZone` (varsayılan `Europe/Istanbul`), kullanıcı başına dilim P24'te. Streak gün sınırı yerel 04:00'tir (`StudyLocalTime.StudyDay`, `ILocalCalendar` uzantısı); istatistik/haftalık özet ve "bugün" ise yerel gece yarısı tabanlıdır (`ToLocalDate` / `DayRangeUtc`). `StudyCompletionService`, `WeeklySummaryQueryHandler`, `GetStreakQueryHandler`, `GetStudyDashboardQueryHandler` takvimi enjekte eder.
- **Konu sözlüğü:** `Subject/Topic` serbest metin; M15 müfredat sözlüğüne bağlanmalı.
- **Veli/öğretmen okuma yolu:** Paylaşım M08'de tutulmaz; tek sahibi M15 (Settings) `user_settings` bayraklarıdır (`IStudentPrivacyDirectory`). Eski M08 kayıt/bağ bayrakları (`IsSharedWith*`, `StudyStudent.Share*With*`) ve `GET`/`PUT /students/{studentId}/sharing` uçları kaldırıldı (migration `DropLegacyStudySharing`).

---

## 2. Domain Modeli (✅ Kodda — `Domain/StudyDomainModel.cs`)

**P18 T1 — eşzamanlılık (K-22):** `StudyStreak`, `StudyTopic` `IVersioned` uygular; `uint Version { get; private set; }` PostgreSQL’in ürettiği `xmin` (`xid`) sistem kolonuna eşlenir. `ModuleDbContext` tip modele eklenirken concurrency + OnAddOrUpdate konvansiyonunu uygular. Aynı sürümü okuyan iki yazmadan kaybeden `409 shared.concurrency_conflict` alır: “Kayıt siz düzenlerken değişti. Lütfen yenileyip tekrar deneyin.” `AddVersionToken` yalnız model metadatasını kaydeder; yeni kolon/veri göçü yoktur. Outbox hatayı normal backoff ile yeniden teslim eder; yeni scope güncel veriyi yükler, başarısız iş ve inbox aynı transaction’da geri alınır.


> Tüm aggregate'ler `EgitimUssu.Shared.Kernel` içindeki `AggregateRoot<Guid>` / `Entity<Guid>` desenini izler:
> private parametresiz ctor (EF için), `private set` property'ler, enum değerleri `1`'den başlar,
> domain olayları `Raise(...)` ile yükseltilir ve `sealed record ...DomainEvent : DomainEvent` olarak tanımlanır.
> Tüm tablolar `study` şemasında oluşturulur. `StudentId`, M03 `Students` modülündeki `StudentProfile.Id`'ye
> mantıksal referanstır (modüller arası **doğrudan DB FK yok** — bkz. `00_genel_bakis.md` modül sınırı kuralı).

### 2.1 `StudySession` (AggregateRoot) — Çalışma seansı / kronometre

Öğrencinin bir konuya ayırdığı çalışma süresini ölçen sayaç. Mola süresi **net süreye dahil edilmez**.

| Alan | Tip | Zorunlu | Açıklama |
|------|-----|:------:|----------|
| `Id` | `Guid` | ✓ | Aggregate kimliği |
| `StudentId` | `Guid` | ✓ | Çalışan öğrenci (M03 `StudentProfile.Id`) |
| `Subject` | `string` | ✓ | Ders (örn. "Matematik") |
| `Topic` | `string?` | — | Konu (örn. "Türev"); `StudyTopic` ile eşlenebilir |
| `StartedAtUtc` | `DateTime` | ✓ | Sayaç başlangıcı (UTC) |
| `EndedAtUtc` | `DateTime?` | — | Sayaç bitişi; tamamlanınca dolar |
| `EffectiveMinutes` | `int` | ✓ | **Mola hariç** net çalışma (dakika) |
| `BreakMinutes` | `int` | ✓ | Toplam mola süresi (dakika), varsayılan 0 |
| `Status` | `StudySessionStatus` | ✓ | `Running`/`Paused`/`Completed`/`Discarded` |
| `LastResumedAtUtc` | `DateTime?` | — | Son devam/başlama anı (aktif dilim ölçümü için) |
| `PersonalNote` | `string?` | — | Seans sonu kişisel not |
| `Source` | `StudySessionSource` | ✓ | `Stopwatch` (kronometre) / `Manual` (sonradan giriş) |
| `CreatedOnUtc` | `DateTime` | ✓ | Kayıt anı |
| `UpdatedOnUtc` | `DateTime` | ✓ | Son güncelleme |

**Davranışlar (metotlar):**
- `Start(...)` → ctor; `Status = Running`, `StartedAtUtc = LastResumedAtUtc = now`. `StudySessionStartedDomainEvent` yükseltir.
- `Pause(nowUtc, clientEffectiveMinutes?)` → aktif dilimi `EffectiveMinutes`'e ekler, `Status = Paused`, mola sayacı başlar. **İstemci-otoriter süre (Ö-E):** `clientEffectiveMinutes` makul aralıktaysa (`0 < değer ≤ sunucu-hesabı + 2`) net süre olarak baz alınır.
- `Resume(nowUtc)` → ara biten süreyi `BreakMinutes`'e ekler, `LastResumedAtUtc = now`, `Status = Running`.
- `Complete(nowUtc, note?, clientEffectiveMinutes?)` → son aktif dilimi ekler, `EndedAtUtc` set, `Status = Completed`,
  **`StudySessionCompletedDomainEvent`** yükseltir (mimari dokümanında öngörülen `StudySessionEndedEvent`'in kanonik karşılığı). **İstemci-otoriter süre (Ö-E):** `clientEffectiveMinutes` makul aralıktaysa (`0 < değer ≤ sunucu-hesabı + 2`, `StudySession.ClientMinutesToleranceMinutes`) offline/arka planda birikmiş net süre kabul edilir; şişirme (ör. 999 dk) sunucu hesabıyla reddedilir.
- `RecoverStuck(effectiveMinutes, nowUtc)` (Ö-E) → çökme/kesinti sonrası takılı (`Running`/`Paused`) seansı bildirilen süreyle (`EffectiveMinutes = max(0, değer)`) `Completed` yapar ve `StudySessionCompletedDomainEvent` yükseltir. Süre şüpheli olduğundan sunucu-hesabı yapılmaz.
- `IsStale(nowUtc)` (Ö-E) → seans hâlâ `Running` ve son sürdürme/başlangıçtan bu yana **6 saatten** (`StudySession.StaleThresholdHours`) fazla geçtiyse "takılı/unutulmuş" sayılır (B-02/AKIŞ 4 tespiti).
- `Discard()` → yanlış başlatılan seansı iptal eder (`Status = Discarded`, istatistiğe dahil edilmez).

```csharp
public enum StudySessionStatus { Running = 1, Paused = 2, Completed = 3, Discarded = 4 }
public enum StudySessionSource { Stopwatch = 1, Manual = 2 }
```

### 2.2 `TestResult` (AggregateRoot) — Deneme / sınav performansı

Öğrencinin çözdüğü deneme/test sonucu. Zaman içindeki net **artış/azalış analizinin** ham verisidir (M10 besler).

| Alan | Tip | Zorunlu | Açıklama |
|------|-----|:------:|----------|
| `Id` | `Guid` | ✓ | |
| `StudentId` | `Guid` | ✓ | M03 `StudentProfile.Id` |
| `MockExamId` | `Guid?` | — | Çok dersli denemenin (`MockExam`) parçasıysa o denemenin kimliği; tekil test ise null (`AttachToMockExam`) |
| `Subject` | `string` | ✓ | Ders |
| `Topic` | `string?` | — | Konu (branş denemesi ise null olabilir) |
| `TestName` | `string?` | — | Deneme adı (örn. "3D Yayınları TYT-5") |
| `TestType` | `TestType` | ✓ | `Branch`/`General`/`Subject`/`Topic` |
| `TotalQuestions` | `int` | ✓ | Toplam soru |
| `Correct` | `int` | ✓ | Doğru |
| `Wrong` | `int` | ✓ | Yanlış |
| `Blank` | `int` | ✓ | Boş |
| `Net` | `decimal` | ✓ | Hesaplanan net (bkz. İş Kuralları 4.3) |
| `PenaltyDivisor` | `int` | ✓ | Net katsayısı (varsayılan 4; M15'ten konfigüre edilir) |
| `DurationMinutes` | `int?` | — | Testin çözüm süresi |
| `TakenOnUtc` | `DateTime` | ✓ | Testin çözüldüğü tarih |
| `CreatedOnUtc` | `DateTime` | ✓ | |

**Davranış:** ctor doğrulama — `Correct + Wrong + Blank == TotalQuestions` (aksi halde domain exception).
`Net = Correct - (Wrong / (decimal)PenaltyDivisor)` (yuvarlama M15 ayarına göre). Olay: `TestResultRecordedDomainEvent`.

```csharp
public enum TestType { Branch = 1, General = 2, Subject = 3, Topic = 4 }
```

### 2.2b `MockExam` (AggregateRoot) — Çok dersli deneme sınavı

Tam bir deneme oturumu (ör. tüm TYT/AYT/LGS). Her ders bir `TestResult` olarak eklenir; toplam net derslerin netlerinin toplamıdır. Öğrencinin **hedef sınavı** (M03 `StudentProfile.TargetExam`, S-03.9) net ceza bölenini belirler; Study modülü Students'a referans vermez, hedef sınav istemci tarafından **string** olarak geçer.

| Alan | Tip | Zorunlu | Açıklama |
|------|-----|:------:|----------|
| `Id` | `Guid` | ✓ | |
| `StudentId` | `Guid` | ✓ | M03 `StudentProfile.Id` |
| `ExamType` | `string` | ✓ | Deneme türü (örn. "TYT", "AYT", "LGS") — ders bazlı böleni de sürükler |
| `TakenOnUtc` | `DateTime` | ✓ | Denemenin çözüldüğü tarih |
| `TotalNet` | `decimal` | ✓ | Derslerin net toplamı (`AddSubject` ile birikir) |
| `EstimatedRank` | `int?` | — | Tahmini sıralama (dış hesap/istemci girdisi; `SetEstimatedRank`) |
| `CreatedOnUtc` | `DateTime` | ✓ | |

**Davranış:** `AddSubject(TestResult)` → ders sonucunu denemeye bağlar (`TestResult.AttachToMockExam`) ve `TotalNet += result.Net`. Deneme, her dersin `TestResult`'ıyla birlikte **tek `SaveChanges`** içinde yazılır (Task/B6).

### 2.3 `StudyGoal` (AggregateRoot) — Çalışma hedefleri

Öğrencinin kendine koyduğu hedefler. Streak ve günlük ilerleme bunlara göre değerlendirilir.

| Alan | Tip | Zorunlu | Açıklama |
|------|-----|:------:|----------|
| `Id` | `Guid` | ✓ | |
| `StudentId` | `Guid` | ✓ | (bir öğrenci için tek aktif hedef seti) |
| `DailyGoalMinutes` | `int` | ✓ | Günlük çalışma hedefi (dakika) |
| `WeeklyGoalMinutes` | `int?` | — | Haftalık hedef (opsiyonel) |
| `TargetNet` | `decimal?` | — | Ders/genel için hedef net |
| `TargetScore` | `decimal?` | — | Hedef puan (örn. sıralama/puan) |
| `Subject` | `string?` | — | Hedef belirli bir derse özelse |
| `StreakThresholdPercent` | `int` | ✓ | Günün seriye sayılması için günlük hedefin tamamlanması gereken yüzdesi (1–100, varsayılan 60; `Math.Clamp`) |
| `EffectiveFromUtc` | `DateTime` | ✓ | Hedefin geçerlilik başlangıcı |
| `IsActive` | `bool` | ✓ | Aktif mi |
| `UpdatedOnUtc` | `DateTime` | ✓ | |

**Davranış:** `UpdateGoals(...)` → değerleri günceller, `StudyGoalUpdatedDomainEvent` yükseltir.

### 2.4 `StudyStreak` (AggregateRoot) — Çalışma serisi & rekor

Motivasyon çekirdeği: ardışık çalışılan gün sayısı ve kişisel rekor. Öğrenci başına tekildir.

| Alan | Tip | Zorunlu | Açıklama |
|------|-----|:------:|----------|
| `Id` | `Guid` | ✓ | |
| `StudentId` | `Guid` | ✓ | Tekil (öğrenci başına 1) |
| `CurrentStreakDays` | `int` | ✓ | Mevcut ardışık gün |
| `LongestStreakDays` | `int` | ✓ | Kişisel rekor |
| `LastStudiedOnDate` | `DateOnly?` | — | Son çalışılan gün (öğrenci yerel saatine göre) |
| `TotalStudyDays` | `int` | ✓ | Toplam çalışılan gün sayısı |
| `UpdatedOnUtc` | `DateTime` | ✓ | |

**Davranış (P19 T1 / N-40):** `StudyStreakCalculator` tamamlanmış seansları **bitiş anının seri gününe** gruplar. SQL'de henüz görünmeyen mevcut seans ID ile birleştirilir; zaten listelenmişse ikinci kez eklenmez. `RegisterStudyDay(localDate, studyDays, today, nowUtc)` ve `Recalculate` tarih sıralı tekil günlerden toplamı, son günü, en uzun ve güncel ardışıklığı kurar. Aynı geçmiş güne iki manuel giriş yalnız bir gün sayar; eksik geçmiş gün ardışıklığı da birleştirir. `Recalculate` geçmiş bildirim olaylarını üretmez; normal tamamlamada yeni rekor ve ileri tarihte seri kırılması mevcut olaylarla bildirilir.

**Eşik ve saat:** Günlük hedef varsa `ceil(DailyGoalMinutes × StreakThresholdPercent / 100)`, hedef yoksa sabit **20 dk**. Pencere yerel **[04:00, ertesi gün 04:00)** (`StudyDayRangeUtc`); TR 01:30 önceki seri günüdür, tam 04:00 yeni gündür. `StudyDay` yerel duvar saatini kullanır; DST olan dilimlerde de 04:00 korunur. Yeniden hesap mevcut aktif hedefi kullanır; hedef geçmişi tutulmaz. İstatistikte bugünkü dakikalar ve haftalık özet yerel **gece yarısını** korur.

**Okuma:** `CurrentAt(studyDay)` son uygun gün dünden eskiyse **0** döndürür; rekor/toplam/son gün korunur. `GET streak` (`studiedToday` dahil), dashboard, başarım ilerlemesi ve veli `IStudyDigestDirectory` bu kuralı paylaşır. Seri eşiğine ulaşmamış bugünkü dakika, `studiedToday=true` yapmaz.

**Tek seferlik onarım:** `Study:RepairStreaksOnStartup=true` (varsayılan kapalı) ile migration/demo seed sonrası, HTTP öncesi `StudyStreakRepairJob` çalışır. Öğrencileri 100'lük partilerle seanslardan yeniden kurar; seansı kalmamış eski sayaçları da sıfırlar. PostgreSQL transaction advisory lock (`study:streak-repair-v1`) ile tüm onarım ve `module_states` işareti atomiktir. Sonraki açılışlar/çağrılar işaret nedeniyle yazmaz; hata açılışı durdurur ve tekrar denenebilir. Şema/migration değişmez; eski rozetler geri alınmaz ve eski olaylar tekrar yayımlanmaz. Oturum başına seans geçmişi yeniden okunur; özetlenmiş gün tablosu henüz yoktur.

**Kanıt:** EF InMemory ile kaydetmeden önce manuel/kronometre bitişi, 04:00 eşiği, geçmiş gün tekilliği, kırılmış okuma ve onarım; gerçek PostgreSQL + HTTP seri senaryosu. Ayrı yerel **Staging** veritabanındaki 12 demo seansta iki öğrencinin kontrollü `99/99/99` sayaçları **`0/1/6`** oldu; işaret yazımına eklenen yapay hata ara parti yazımlarını geri aldı; ikinci başarılı çağrı ve yeniden açılış aynı değerleri/tarihleri korudu (15 Kasım 2026).

### 2.5 `Achievement` / `StudentAchievement` — Başarım rozetleri

Öğrenciyi sistemde tutan oyunlaştırma. `Achievement` katalog (statik tanım), `StudentAchievement` kazanım kaydı.

`Achievement` (katalog):

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | |
| `Code` | `string` | Benzersiz kod (örn. `STREAK_7`, `FIRST_TEST`, `100H_MATH`) |
| `Title` | `string` | Görünen ad (örn. "7 Günlük Seri") |
| `Description` | `string` | Açıklama |
| `Category` | `AchievementCategory` | `Streak`/`StudyTime`/`TestPerformance`/`Goal`/`Consistency` |
| `Threshold` | `int` | Tetikleme eşiği (örn. 7 gün, 100 saat) |
| `IconKey` | `string?` | Mobil ikon anahtarı |

`StudentAchievement` (kazanım — `Entity<Guid>`):

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | |
| `StudentId` | `Guid` | |
| `AchievementId` | `Guid` | Katalog referansı |
| `EarnedOnUtc` | `DateTime` | Kazanım anı |
| `ProgressValue` | `int` | Kazanım anındaki değer |

**Olay:** kazanımda `AchievementEarnedDomainEvent` (M11 ile kutlama bildirimi tetikler).

```csharp
public enum AchievementCategory { Streak = 1, StudyTime = 2, TestPerformance = 3, Goal = 4, Consistency = 5 }
```

### 2.6 `StudyTopic` (Entity / referans) — Çalışılan konular

Öğrencinin çalıştığı konuları normalize eden hafif kayıt. Hem `StudySession`/`TestResult` etiketlemesinde
hem M10 `TopicMastery` ile hizalamada kullanılır.

| Alan | Tip | Açıklama |
|------|-----|----------|
| `Id` | `Guid` | |
| `StudentId` | `Guid` | |
| `Subject` | `string` | Ders |
| `Topic` | `string` | Konu adı |
| `FirstStudiedOnUtc` | `DateTime` | İlk çalışma |
| `LastStudiedOnUtc` | `DateTime` | Son çalışma |
| `TotalEffectiveMinutes` | `int` | Bu konuya ayrılan toplam net süre (rollup) |
| `SessionCount` | `int` | Seans sayısı |

> Not: `Subject`/`Topic` serbest metin yerine ileride M15 (Settings) tarafından yönetilen bir
> **müfredat/konu sözlüğüne** bağlanmalıdır (bkz. Eksikler 8).

### 2.7 Domain Olayları (özet)

| Olay | Tetikleyen | Tüketen (öneri) |
|------|-----------|------------------|
| `StudySessionStartedDomainEvent` | `StudySession.Start` | (analytics) |
| `StudySessionCompletedDomainEvent` | `StudySession.Complete` | M10 ProgressTracking, M09 Parents, Streak güncelleme |
| `TestResultRecordedDomainEvent` | `TestResult` ctor | M10 ProgressTracking, M09 Parents, M14 Reporting |
| `StudyGoalUpdatedDomainEvent` | `StudyGoal.UpdateGoals` | M10 (hedef hizalama) |
| `StreakMilestoneReachedDomainEvent` | `StudyStreak` | M11 Notifications |
| `StreakBrokenDomainEvent` | `StudyStreak` | M11 Notifications (geri kazanma teşviki) |
| `AchievementEarnedDomainEvent` | `StudentAchievement` | M11 Notifications |

> Domain olayları Outbox üzerinden Integration Event'e dönüşür (bkz. `00_genel_bakis.md` Mesajlaşma satırı).

---

## 3. API Sözleşmesi (✅ Kodda) — `/api/study`

> Not (koddan): manuel seans `POST /sessions/manual`; seans iptali `POST /sessions/{id}/discard`; paylaşım uçları kaldırıldı (paylaşım M15'tedir). `by-user` yerine öğrenci StudentId'si M03 `GET /api/students/profiles/by-user/{userId}` ile çözülür (mobil self-register).

> Tümü auth gerektirir; öğrenci yalnızca **kendi** `StudentId`'sine ait verilere erişir (sahiplik politikası).
> Veli/öğretmen erişimi gizlilik bayraklarına ve onaylı bağa tabidir (bkz. İş Kuralları 4.5).

### 3.1 Çalışma seansları (kronometre)
```
POST   /api/study/sessions/start
       body: { studentId, subject, topic?, source }            → 201 { sessionId, status, startedAtUtc }
POST   /api/study/sessions/{id}/pause
       body: { clientEffectiveMinutes? }                        → 200 { status, effectiveMinutes, breakMinutes }  (clientEffectiveMinutes: Ö-E istemci-otoriter süre)
POST   /api/study/sessions/{id}/resume                          → 200 { status, lastResumedAtUtc }
POST   /api/study/sessions/{id}/complete
       body: { personalNote?, clientEffectiveMinutes? }         → 200 { summary: süre, mola, konu }  (clientEffectiveMinutes: Ö-E istemci-otoriter süre)
POST   /api/study/sessions/{id}/recover                         (Ö-E)
       body: { effectiveMinutes }                               → 200 (takılı Running/Paused seansı bildirilen süreyle Completed yapar)
POST   /api/study/sessions/{id}/discard                         → 204
GET    /api/study/students/{studentId}/active-session           (Ö-E)
                                                                → 200 { session, isStale }  (aktif seans yoksa null; isStale=6 saat kuralı)
POST   /api/study/sessions/manual
       body: { studentId, subject, topic?, effectiveMinutes,
               studiedOnUtc, personalNote? }                    → 201 (kronometresiz manuel giriş)
GET    /api/study/sessions/{id}                                 → 200 seans detayı
PUT    /api/study/sessions/{id}
       body: { subject, topic?, effectiveMinutes, personalNote? } → 200 (yalnız tamamlanmış seans; konu rollup yeniden türetilir)
DELETE /api/study/sessions/{id}                                 → 200 (konu rollup yeniden türetilir)
GET    /api/study/students/{studentId}/sessions?from=&to=&subject=&after=&limit=
                                                                → 200 seans listesi (sayfalı)
GET    /api/study/students/{studentId}/weekly-summary?weekStart=
                                                                → 200 { totalMinutes, perSubject[], perDay[] }
```

### 3.2 Deneme / test sonuçları
```
POST   /api/study/test-results
       body: { studentId, subject, topic?, testType, testName?,
               totalQuestions, correct, wrong, blank,
               durationMinutes?, takenOnUtc }                   → 201 { testResultId, net }
GET    /api/study/test-results/{id}                             → 200
PUT    /api/study/test-results/{id}
       body: { subject, topic?, testType, testName?, totalQuestions,
               correct, wrong, blank, penaltyDivisor?, durationMinutes?,
               takenOnUtc }                                      → 200 (net yeniden hesaplanır)
DELETE /api/study/test-results/{id}                             → 200
GET    /api/study/students/{studentId}/test-results?subject=&topic=&from=&to=&after=&limit=
                                                                → 200 liste
GET    /api/study/students/{studentId}/net-trend?subject=&topic=
                                                                → 200 zaman serisi (net artış/azalış)
POST   /api/study/students/{studentId}/mock-exams
       body: { examType, takenOnUtc,
               subjects: [ { subject, topic?, testName?, totalQuestions,
                             correct, wrong, blank, penaltyDivisor?, targetExam? } ] }
                                                                → 200 { id, examType, totalNet, subjects[] } (çok dersli deneme)
GET    /api/study/students/{studentId}/mock-exams?examType=&limit=
                                                                → 200 [ { id, examType, takenOnUtc, totalNet } ] (yeniden eskiye)
```
> `test-results` (tekil) ve `mock-exams` (çok dersli) net'i aynı `ExamPenalty` böleniyle hesaplar (bkz. 4.3).
> `GET mock-exams`: `examType` büyük/küçük harf duyarsız süzer; `limit` varsayılan 20, 1–100 aralığına kırpılır; Free üyelikte yalnız son 30 gün döner (`MembershipGate.ClampFrom`, `test-results` ile aynı), Premium sınırsız. Mobil "önceki denemene göre" karşılaştırması için eklendi.
> `mock-exams`'te her ders satırının böleni: açık `penaltyDivisor` > yoksa satırın `targetExam`'ı > yoksa denemenin `examType`'ından türetilir.

**Veli paneli özeti (modüller arası, HTTP değil):** `IStudyTestDigestDirectory.GetRecentAsync(studentId, take)` (`Shared.Contracts`, `StudyTestDigestDirectory` uygular) son deneme/test sonuçlarını `StudyTestDigestItem(Title, Net, TakenOnUtc)` olarak yeniden eskiye döner; Parents dashboard'u `take: 5` ile çağırır ve yalnız öğrencinin `ShareTestsWithParent` bayrağı açıksa. Satırları `StudyTestDigestComposer` kurar: genel deneme (`MockExam`) **tek satır** "{ExamType} · Genel deneme" (net = `TotalNet`; ona bağlı `MockExamId`'li ders sonuçları ayrıca listelenmez); tekil test "{Ders} · {tür}" (Branch "Branş denemesi", General "Genel deneme", Subject "Ders denemesi", Topic "Konu testi").

### 3.3 Hedef, streak, başarım
```
GET    /api/study/students/{studentId}/goals                    → 200 aktif hedefler
PUT    /api/study/students/{studentId}/goals
       body: { dailyGoalMinutes, weeklyGoalMinutes?, targetNet?, targetScore?, subject?, streakThresholdPercent? }
       (streakThresholdPercent gönderilmezse kayıtlı eşik korunur; kayıt yoksa 60)
                                                                → 200
GET    /api/study/students/{studentId}/streak                   → 200 { current, longest, lastStudiedOn, todayProgress }
GET    /api/study/students/{studentId}/achievements             → 200 kazanılan + ilerleme
GET    /api/study/students/{studentId}/dashboard                → 200 birleşik özet (bugün/hafta/streak/son test)
```

### 3.4 Gizlilik (paylaşım kontrolü)
M08'de paylaşım ucu yoktur; öğrenci paylaşımı M15 `PUT /api/settings/users/{userId}/study-sharing` ile yönetir (bkz. [m15_settings.md](m15_settings.md)). Eski `GET`/`PUT /api/study/students/{studentId}/sharing` kaldırıldı (404).
> Bu tercihler M15 (Settings) bayraklarıyla senkron tutulur; M09 (Parents) ve öğretmen görünümü bunları okur.

### 3.5 Ders/konu kataloğu (✅ Kodda)
Öğrencinin tanımladığı ders (`StudentSubjectCatalog`) ve konu (`StudentTopicCatalog`) kataloğu. Kronometre,
deneme girişi ve takvim formu tutarlı ders/konu adlarını bu katalogdan alır (M10 gelişim takibinin de konu temeli).
```
GET    /api/study/students/{studentId}/subjects            → 200 dersler + konuları
POST   /api/study/students/{studentId}/subjects
       body: { name, colorHex? }                           → 200 ders
PUT    /api/study/subjects/{subjectId}
       body: { name, colorHex?, isActive }                 → 200 ders (+konular)
DELETE /api/study/subjects/{subjectId}                     → 200 (ders + konuları silinir)
POST   /api/study/subjects/{subjectId}/topics  body: { name }             → 200 konu
PUT    /api/study/topics/{topicId}  body: { name, orderIndex, isActive }  → 200 konu
DELETE /api/study/topics/{topicId}                         → 200
```
> Sahiplik: `students/{studentId}/subjects` öğrenci-scoped; `subjects/{id}` ve `topics/{id}` işlemleri
> ders/konu üzerinden çözülen sahiplik yetkilendiricileriyle korunur. Ders/konu silmek geçmiş seans/test
> kayıtlarını etkilemez (bu kayıtlar ders/konu adını metin olarak kopyalar).

### 3.6 Öğrenci ders notları (✅ Kodda)
Öğrencinin kendi tuttuğu not (`StudyNote`). Öğretmenin ders oturumuna bağlı `LessonNote`'undan (M06) **ayrıdır**;
öğrencinin kendi çalışma dünyasına aittir, opsiyonel ders/konu ile ilişkilendirilir.
```
GET    /api/study/students/{studentId}/notes?after=&limit=            → 200 notlar (oluşturulma zamanı/Id azalan)
POST   /api/study/students/{studentId}/notes
       body: { title, body, subject?, topic?, attachmentUrl? }        → 200 not
PUT    /api/study/notes/{noteId}   body: { title, body, subject?, topic?, attachmentUrl? }  → 200
DELETE /api/study/notes/{noteId}                                       → 200
```
> Sahiplik: liste/oluşturma öğrenci-scoped; güncelleme/silme not üzerinden çözülen yetkilendiriciyle korunur.

---

## 4. İş Kuralları

### 4.1 Kronometre & mola
- **Net süre = toplam aktif dilimlerin toplamı.** Mola süresi (`Paused` aralıkları) `EffectiveMinutes`'e **dahil edilmez**, ayrıca `BreakMinutes`'te tutulur (PRD §M08).
- Aynı anda bir öğrencinin yalnızca **bir `Running`/`Paused` seansı** olabilir (yeni başlatma öncekini engeller veya devralmayı önerir).
- `Discarded` seanslar hiçbir istatistiğe (süre, streak, konu rollup) **dahil edilmez**.
- Çok uzun (örn. > 8 saat) açık kalan seans için otomatik kapatma/uyarı önerilir (sayaç unutulması).
- **Seans düzenle/sil (S-08.10):** Yalnızca **tamamlanmış** seans düzenlenir (`EditCompleted`: ders/konu/süre/not; süre > 0). Düzenleme/silme sonrası ilgili `(Subject, Topic)` **konu rollup'ı** (`StudyTopic`) o öğrencinin tamamlanmış seanslarından **yeniden türetilir** (`StudyRecompute.RebuildTopicAsync`; konu değişirse hem eski hem yeni konu için). Kalan seans yoksa rollup silinir. Seri sayaçları düzenle/sil anında güncellenmez; bir sonraki tamamlama tüm seans geçmişinden yeniden hesaplar (olay yayılımı P19 T5).

### 4.2 Manuel giriş
- Kronometre kullanmadan geçmişe dönük seans eklenebilir (`Source = Manual`); `studiedOnUtc` bugünden ileri olamaz.

### 4.3 Test/net hesabı
- **Doğrulama:** `Correct + Wrong + Blank == TotalQuestions` (ihlalde komut reddedilir).
- **Net formülü:** `Net = Correct - (Wrong / PenaltyDivisor)`; varsayılan `PenaltyDivisor = 4` (4 yanlış 1 doğruyu götürür).
- **Sınav tipine göre ceza böleni (`ExamPenalty.DivisorFor`, B4):** Saf, testli yardımcı (Study/Application). Açık `PenaltyDivisor` verilmezse böleni öğrencinin **hedef sınavından** (string) türetir: **LGS → 3**, **TYT/AYT/diğer → 4**, **School/YDS → null** (okul denemesi ve YDS **yanlış götürmez**; handler bunu `int.MaxValue` bölene çevirir → `Net ≈ Correct`). `null/None/bilinmeyen → 4`. Hedef sınav M03 `StudentProfile.TargetExam`'da tutulur; Study, Students'a referans vermez — değer istemci üzerinden geçer.
- `Net` negatif olabilir; saklanır (ham veri).
- **Test düzenle/sil (S-08.18):** `TestResult.Edit` aynı doğrulamayı uygular ve **net'i D/Y/B'den yeniden hesaplar**; düzenlemede `PenaltyDivisor` verilmezse mevcut bölen korunur (LGS `3` ve yanlış götürmeyen okul sınavı metadata düzeltmesiyle `4`'e dönmez); silme kaydı kaldırır. Sahiplik `testResultId` üzerinden (öğrenci yalnız kendi kaydı; admin serbest).

### 4.4 Streak & hedef
- Yalnız tamamlanmış seanslar ve §2.4'teki günlük eşik sayılır; tek kısa seans kendiliğinden bir gün oluşturmaz.
- Seri günü `ILocalCalendar` üzerinde yerel 04:00'te döner. Günlük/haftalık dakika istatistiği gece yarısını kullanır.
- Günlük hedef karşılandığında dashboard ilerlemesi tamamlandı döner; seri rozetleri uygun günlerin ardışıklığından değerlendirilir.

### 4.5 Gizlilik & paylaşım (PRD §M08 "Veli ile Paylaşım")
- Öğrenci, her veri türü için (çalışma süresi / test) veli ve öğretmenle paylaşımı **ayrı ayrı** kontrol eder (tek kaynak M15 tercihleri; M08'de kayıt başına bayrak tutulmaz).
- **Reşit olmayan öğrenci:** veli erişimi varsayılan **açık** (KVKK velayet ilkesi); reşit öğrencide varsayılan **kapalı**, paylaşım öğrenci onayına tabi (bkz. `m09_parents.md`).
- Öğretmen yalnızca **bağlı olduğu** öğrencinin, paylaşıma açık verisini görür.

### 4.6 Plan çakışması önceliği (M04 ile) — 🟢 kodda (2026-09-04)
- Öğrencinin kendi çalışma planı ile öğretmenle yapılacak **özel ders** çakışırsa **özel ders önceliklidir**.
- **Oluşturma anında** çakışan bireysel plan zaten reddedilir (`409 scheduling.teacher_conflict`, 2026-07-08).
- **Sonradan oluşan** çakışma (öğretmen dersi sonradan açtı/erteledi) birleşik takvim yanıtındaki
  `ConflictsWithLesson` bayrağıyla yüzeye çıkar (M04-2/M08-1): bayrak yalnız `Self` kaynaklı occurrence'larda
  hesaplanır; mobilde kart uyarı zeminine (`warningSurface`/`warningBorder`) döner, **"Çakışıyor"** hapı ve **"Özel dersinle çakışıyor"**
  alt satırı gösterilir (`lesson_timeline_card.dart` — takvim ve liste görünümünde aynı kart).

### 4.7 Free/Premium kapıları (Ö-D — PRD §14.3 uyarlaması)
Öğrencinin üyelik seviyesi `MembershipTier` (`Free=1` / `Premium=2`) M03 `StudentProfile`'da hafifçe tutulur (M17 tam modülü gelene kadar; [`m17_membership.md`](m17_membership.md)). ⚠️ **P09 Task 2:** Study artık tier'ı `IEntitlementDirectory`'den okuyor (`StudyMembershipResolver` gövdesi değişti, imzası aynı); `IMembershipDirectory` yalnız Membership'in okuduğu **geçici köprü** oldu. Karar: **Free geniş** (streak tam + son 30 gün) — büyüme önce; **Premium yalnız derinlik**. Kapı mantığı saf + birim testlidir (`MembershipGate`). ⚠️ **P08 Task 4:** `MembershipGate` ve `PremiumFeature` `Study.Application`'dan **`Shared.Contracts`'a taşındı** — M14-4 PDF raporu aynı kapıyı kullanıyor. Study'nin davranışı değişmedi; **P09 Task 2**'de `IEntitlementDirectory` devraldı — `MembershipGate` (saf kapı mantığı) yerinde duruyor, yalnız tier'ın kaynağı değişti.

| Yetenek | Free | Premium |
|---------|------|---------|
| Kronometre / manuel seans / mola | ✅ | ✅ |
| Test/deneme girişi + net + net-trend | ✅ | ✅ |
| Streak (seri) — tam | ✅ | ✅ |
| Başarım rozetleri | ✅ | ✅ |
| Haftalık özet | ✅ | ✅ |
| **Çalışma/deneme geçmişi** | **son 30 gün** | **sınırsız** |
| **Net-trend penceresi** | son 30 gün | sınırsız |
| **Hedef net/puan takibi** (`TargetNet`/`TargetScore`) | ⛔ | ✅ |
| Aylık analiz | ⛔ *(endpoint henüz yok)* | ✅ *(planlı)* |
| Konu zayıflık analizi | ⛔ *(henüz yok)* | ✅ *(planlı)* |
| Streak dondurma | ⛔ *(Ö-A dondurma özelliğine bağlı — no-op)* | ✅ *(planlı)* |

**Uygulama:**
- Geçmiş sorguları (`ListStudySessions`, `ListTestResults`, `NetTrend`, **`WeeklySummary`** — 2026-12-03, karar 2A) Free'de `fromUtc = Max(istenen, now − 30 gün)`'e kısılır (`MembershipGate.ClampFrom`); Premium sınırsız. Haftalık özette kırpma sessizdir: pencereyi kesen haftada sınırdan önceki günler 0 dk görünür, tamamen dışındaki hafta boş (7 gün, 0 dk) döner ve veri hiç okunmaz.
- `UpdateStudyGoals`'ta `TargetNet`/`TargetScore` null değilse **ve mevcut aktif hedeften farklıysa** ve tier Free ise `study.premium_required` (**HTTP 402**) döner. Kayıtlı net/puan aynen yeniden gönderilirse (Premium'u bitmiş öğrenci günlük/haftalık hedefini kaydederken) kapı çalışmaz ve hedef silinmez. Seri eşiği (`streakThresholdPercent`) istekte yoksa `istek ?? kayıtlı ?? 60` uygulanır; her kayıtta 60'a sıfırlanmaz.
- Tier çözümü (`StudyMembershipResolver`): bu uçlar sahiplik kapısıyla korunduğundan erişen = öğrencinin kendisi; oturum kullanıcısının tier'ı okunur. **Admin → Premium** (tam erişim).
- Aylık analiz / konu zayıflık / streak dondurma için `MembershipGate.Allows(tier, PremiumFeature.…)` mekanizması hazırdır; ilgili endpoint'ler eklendiğinde bağlanır.

---

## 5. Olay Akışı

### 5.1 Çalışma seansı (kronometre) yaşam döngüsü
```
[Öğrenci konu seçer] → POST /sessions/start
     → StudySession(Status=Running) + StudySessionStartedDomainEvent
[Mola] → /pause (aktif dilim EffectiveMinutes'e eklenir, Status=Paused)
[Devam] → /resume (mola süresi BreakMinutes'e eklenir, Status=Running)
[Bitir] → /complete
     → EffectiveMinutes kesinleşir, Status=Completed
     → StudySessionCompletedDomainEvent  ──(Outbox→Integration)──┐
                                                                  ├─► StudyStreak.RegisterStudyDay → (rozet eşiği) AchievementEarnedDomainEvent → M11
                                                                  ├─► StudyTopic rollup güncelle
                                                                  ├─► M10 ProgressTracking (ProgressSnapshot/TopicMastery besle)
                                                                  └─► M09 Parents (paylaşıma açıksa veli paneli güncel)
```

### 5.2 Test sonucu
```
POST /test-results → doğrula (toplam=doğru+yanlış+boş) → Net hesapla
   → TestResultRecordedDomainEvent
        ├─► M10 ProgressTracking (net trend, TopicMastery)
        ├─► M14 Reporting (performans raporu)
        └─► M09 Parents (paylaşıma açıksa)
```

### 5.3 Streak/rozet
```
RegisterStudyDay → seri devam/kırılma → StreakMilestoneReached / StreakBroken → M11 Notifications
```

---

## 6. Mobil Ekranlar (Planlanan — Flutter `study` feature)

> Birincil renk `0xFF082B4F`. Öğrenci rolü için ayrı navigasyon gerekir (rol bazlı `redirect`, bkz. `../roles/ogrenci.md`).
> Feature klasörü: `mobile/lib/features/study/` (`data` / `domain` / `presentation`).

- `study_dashboard` — bugünkü çalışma, haftalık özet kartı, streak göstergesi, son test, aktif hedef.
- `study_timer` — konu seç → başlat / mola / devam / bitir; canlı kronometre + mola sayacı; seans sonu özet + not. **K6 (2026-11-26):** iki sekme — Kronometre (Programdan/Serbest/Elle gir hazırlığı, "Kaldığın yerden devam et", hedef süre) ve Kayıtlarım (son tamamlanmış seanslar + unutulan çalışmayı `POST …/sessions/manual` ile ekleme); ayrıntı [`../pages/study_student.md`](../pages/study_student.md). Aktif seans K6: 60 çentikli hedef kadranı, yuvarlak Mola ver / Bitir (molada yalnız Devam et), × → onay sayfası olmadan `discard` yok, özet → "Kayıtlarıma git". Hedef süre sunucuda tutulmaz; mobil cihazda `krono_target_<sessionId>` olarak saklar (yeniden açılışta geri yüklenir, tamamla/iptalde silinir).
- `study_history` — G3 (2026-11-28): ay ısı takvimi + seçili günün seansları (düzenle/sil/elle ekle) ve Testler (önceki sonuca göre net farkı, düzenle/sil); haftalık grafik Çalışma ekranında ve Performans'ta.
- `manual_session` — kronometresiz geçmiş çalışma girişi (`study_history` ve K6 ile kronometrenin Kayıtlarım sekmesi; aynı uç).
- `test_entry` — deneme/test girişi (Deneme gir T1): Konu/Branş → `POST test-results`; Genel deneme → sınav listesi (17 sınav) + Diğer → `POST students/{id}/mock-exams`; Boş kendiliğinden hesaplanır; kayıt sonrası özet + "önceki" karşılaştırması (`test-results` / `GET mock-exams`).
- `test_performance` — konu/ders bazlı net trend grafiği (artış/azalış).
- `goals_streak` — günlük/haftalık hedef belirleme, streak ve kişisel rekor, motivasyon. **Kodda (2026-11-28):** `/student/goals-overview` H1 — günlük/haftalık/net kartları yerinde düzenlenir; mobil `StudyGoal.streakThresholdPercent`'i yalnız ipucu için okur, PUT'ta göndermez; düzenlenmeyen alanlar (ücretsiz üyede kayıtlı `targetNet` dahil) aynen gönderilir. Ayrıntı [`../pages/study_student.md`](../pages/study_student.md).
- `achievements` — R2 (2026-11-28): seçili rozet paneli + vitrin; kilitli rozette kalan miktar istemcide tür + eşik − değerden hesaplanır ("19 sa 20 dk daha"), backend değişmedi.
- `study_privacy` — veli/öğretmenle paylaşım anahtarları. **Kodda (2026-11-28):** tek kaynak M15; Hedefler ve Gizlilik ekranları ortak `StudySharingCard`'ı kullanır, mobil `StudyRepository`'de paylaşım çağrısı yoktur.

---

## 7. Kabul Kriterleri

PRD §Faz 2: "Öğrenci kendi çalışmalarını öğretmen olmadan takip eder."

- [x] Öğrenci konu seçip kronometre **başlatabilir / mola verebilir / devam edebilir / bitirebilir**.
- [x] Mola süresi net süreye **eklenmez**; seans özeti net süre + mola süresini ayrı gösterir.
- [x] Manuel (kronometresiz) seans girişi yapılabilir.
- [x] Seans geçmişi + **haftalık çalışma özeti** (toplam süre, ders dağılımı, gün dağılımı) görüntülenir.
- [x] Test girişi: `doğru+yanlış+boş = toplam` doğrulaması; **net otomatik** hesaplanır (varsayılan katsayı 4; M15'ten konfigüre edilecek).
- [x] Konu/ders bazlı **net trend** (zaman serisi) gösterilir (`GET .../net-trend`).
- [x] Günlük/haftalık **hedef** belirlenebilir; bugünkü ilerleme görünür.
- [x] **Streak** (mevcut + rekor) hesaplanır ve gösterilir; seri kırılınca `StreakBrokenDomainEvent` (Outbox) tetiklenir.
- [x] **Başarım rozeti** seti (10 rozet) tanımlı; kazanımda `AchievementEarnedDomainEvent` yükseltilir. (M11 kutlama bildirimi ⚠️ bekliyor.)
- [x] Öğrenci, çalışma/test verisinin veli ve öğretmenle **paylaşımını ayrı ayrı** açıp kapatabilir (M15 `study-sharing`).
- [x] Bireysel plan ile özel ders çakışmasında **özel ders öncelikli** ve öğrenciye uyarı gösterilir (oluşturmada 409; sonradan oluşan çakışmada `ConflictsWithLesson` + mobil uyarı etiketi — M04-2/M08-1, 2026-09-04).

---

## 8. Eksikler ve Yapılacaklar (Öncelik Sırasıyla)

> **Önkoşullar:** M01 Identity (`Student` rolü, self-register) ve M03 Students (`StudentProfile`) mevcut (🟢).
> Mobilde **rol bazlı navigasyon** (öğretmen/öğrenci ayrımı) eklenmeli — bu Faz 2'nin ortak önkoşuludur.

1. **Domain'i sıfırdan inşa et** — `StudySession`, `TestResult`, `StudyGoal`, `StudyStreak`, `Achievement`/`StudentAchievement`, `StudyTopic` + enum + domain olayları.
2. **Application (CQRS)** — Start/Pause/Resume/Complete/Discard, RecordTest, UpdateGoals komutları; weekly-summary, net-trend, dashboard, streak sorguları; repository arayüzleri; sahiplik politikası.
3. **Infrastructure** — `StudyDbContext` `DbSet`'leri, EF konfigürasyonları, **`study` şeması migration'ı**, repository implementasyonları, Integration event publish/handler.
4. **API endpoint'leri** — Bölüm 3'teki sözleşme + auth + sahiplik kontrolü.
5. **Gizlilik entegrasyonu** — paylaşım tek kaynağı M15 (Settings) bayraklarıdır; M08 kendi `sharing` ucunu taşımaz.
6. **Çakışma uyarısı** — M04 (Scheduling) ile özel ders önceliği kuralının yüzeye çıkarılması.
7. **Konu sözlüğü** — serbest metin `Subject/Topic` yerine M15 müfredat sözlüğüne bağlama (M10 ile hizalı).
8. **Mobil `study` feature** — Bölüm 6 ekranları + öğrenci dashboard navigasyonu.
9. **Olay yayınları** — M10 (ProgressTracking) ve M09 (Parents) için integration event'lerin doğrulanması.

---

## 9. İlişkili Dokümanlar

- Öğrenci rolü (bu modülün birincil kullanıcısı) → [`../roles/ogrenci.md`](../roles/ogrenci.md)
- Veli paneli (Study verisini tüketir) → [`../roles/veli.md`](../roles/veli.md) · [`m09_parents.md`](m09_parents.md)
- Öğretmen rolü (bağlıysa paylaşıma açık veriyi görür) → [`../roles/ogretmen.md`](../roles/ogretmen.md)
- Öğrenci profili / sahiplik → [`m03_students.md`](m03_students.md)
- Plan çakışması / özel ders önceliği → [`m04_scheduling.md`](m04_scheduling.md)
- Ders oturumu (öğretmen verisi) → [`m05_lesson_sessions.md`](m05_lesson_sessions.md)
- Ödevler → [`m06_assignments.md`](m06_assignments.md)
- Ödeme → [`m07_payments.md`](m07_payments.md)
- Streak/rozet/test bildirimleri → [`m11_notifications.md`](m11_notifications.md)
- Gelişim takibi (Study'den beslenir) → [`m10_progress_tracking.md`](m10_progress_tracking.md)
- Raporlama → [`m14_reporting.md`](m14_reporting.md)
- Net katsayısı, konu sözlüğü, gizlilik tercihleri → [`m15_settings.md`](m15_settings.md)
- Veri modeli (ER + modüller arası referans) → [`veri_modeli.md`](veri_modeli.md)
- Genel durum tablosu → [`00_genel_bakis.md`](00_genel_bakis.md)
- Ürün gereksinimleri → [`../ozel_ders_platformu_PRD_v2.md`](../ozel_ders_platformu_PRD.md)

---

*M08 Bireysel Çalışma (Study) Modülü — Detaylı Tasarım | Faz 2 | Durum: 🟢 Uçtan uca | Güncelleme: 2026-11-16 (P16 Task 5 / N-11: `StudyPlanCompletionReader` yerel gün — aralık yerel günlerin UTC karşılığıyla süzülür, tarih seans başlangıcının yerel günü) · 2026-11-14 (P16 Task 1 / K-19: yerel gün hesapları `ILocalCalendar` üzerine taşındı, `StudyLocalTime.StreakDate` → `StudyDay`; davranış aynı). Önceki: 2026-10-16 (test sonucu düzenlemede gönderilmeyen ceza böleni korunur). Önceki: 2026-09-04 (P06/M08-1: bireysel plan ↔ özel ders çakışma uyarısı — `ConflictsWithLesson` + mobil etiket) · 2026-08-19 (kod-senkron: API 38 endpoint doğrulandı — seans 13 + test/deneme 7 + hedef/streak/dashboard 5 + paylaşım GET/PUT 2 + katalog 7 + not 4; §3.4'e GET /sharing eklendi). Önceki not — Ç-06: `StudySession.LessonId` (plana bağ) + `/sessions/start`·`/manual` `lessonId`/`subjectId`/`topicId`; `IStudyPlanCompletionReader` yayını (tamamlanmış+LessonId'li seanslardan completion); `AddLessonIdToStudySession` migration · Veli V-F: `IStudyDigestDirectory` — veli paneli için son 7 gün çalışma dk + streak + ders dağılımı canlı okuması; Shared.Contracts)*

<!-- Ö-B: MockExam (çok dersli deneme) + ExamPenalty (sınav tipine göre net böleni) eklendi; hedef sınav M03 TargetExam'de. -->
<!-- Ö-D: Free/Premium kapıları (§4.7) — MembershipTier + MembershipGate; tier kaynağı P09 Task 2'den beri IEntitlementDirectory; Free geçmiş 30 gün, hedef net/puan Premium (study.premium_required → 402). -->


*Güncelleme: 2026-11-15 — P18 Task 1: xmin iyimser eşzamanlılık koruması ve 409 sözleşmesi.*

*Güncelleme: 2026-11-15 — P19 Task 1 / N-40: kaydedilmemiş seans, 04:00 penceresi, tekil geçmiş gün, kırılmış seri okuması ve tek seferlik onarım.*

**Outbox teslimi (P19 T2 / N-42):** Profil birleşme tüketicisinde null yük açık poison hatasıdır; aynı event'in başarılı birleşme işlemi inbox ile tekrar uygulanmaz. Ortak teslim, retry ve hata yalıtımı sözleşmesi: [Backend §7](../architecture/backend.md#7-outbox--event-akışı).

*Güncelleme: 2026-11-15 — P19 Task 2: açık olay tüketim sonuçları ve inbox güvenliği.*

**P19 T5 — düzenleme/silme yayılımı (N-47, 2026-11-15):** `StudySession.EditCompleted` ve `TestResult.Edit` yeni `StudySessionEditedDomainEvent` / `TestResultEditedDomainEvent` üretir. Gerçek repository silmeden önce `NotifyDeleted` çağırır; `StudySessionDeletedDomainEvent` / `TestResultDeletedDomainEvent` silinen aggregate izlenirken aynı SaveChanges ile outbox'a alınır. Eski tamamlanma/kayıt olaylarının şeması korunur; yeni olaylar kaynak kayıt ve öğrenci kimliğini taşır. Mevcut edit/delete HTTP ve yanıt sözleşmesi değişmedi.

`IStudyStatisticsReader.ReadAsync(studentId, ct)` yalnız öğrencinin güncel tamamlanmış seanslarını ve testlerini döndürür (kişisel not/dosya/paylaşım alanı taşımaz). M10 hâkimiyeti ve M14 hafta/ay test satırları altı olayda bu kaynağa göre uzlaştırılır; silinen veya eski döneme taşınan katkı temizlenir. Gecikmiş eski kayıt olayı da güncel kaynağı okur, silineni diriltmez. Kaynak öğrenci bazındadır; P19 T7 ölçek ölçümü ve tam kaynak okuma kararı aşağıdadır.

`MockExam.TotalNet`, gerçek repository'de değişen/eklenen/silinen bileşenlerin DB netleri + izlenen değişikliklerinden yeniden hesaplanır. Deneme bazlı PostgreSQL transaction advisory kilidi, bileşen yazımı/toplam/outbox ile aynı transaction'dadır; farklı iki bileşenin eşzamanlı değişimi toplamı ezmez. Son bileşen silinince toplam sıfırdır, deneme kaydı korunur. Yeni kolon/migration yoktur. Bu görev tarihî snapshot/rozet/kapanmış hedefleri geri almaz; mevcut yerel konu rollup'ı ve seri onarım mekanizması korunur.

*Güncelleme: 2026-11-15 — P19 Task 5: düzenleme/silme olayları ve deneme toplamının atomik yeniden hesabı.*


### P19 Task 6 — YDS neti (N-55)

`ExamPenalty.DivisorFor("YDS")` büyük/küçük harf ve çevre boşluklarından bağımsız olarak `null` döndürür; School ile aynı cezasız yol kullanılır. Handler'ın mevcut int.MaxValue temsili, iki ondalıklı net hesabında yanlışların doğruyu azaltmamasını sağlar. Açık pozitif penaltyDivisor önceliği ve eski kayıtlar korunur.

### P19 Task 7 — Cursor listeleri (N-54)

`after` veya `limit` verildiğinde yanıt `PagedResult<T>`: `{ items, page: 1, pageSize, totalCount: null, totalPages: null, nextCursor }`. Toplam sayımı yoktur; cursor son sayfada null olur. Varsayılan 50, üst sınır 100; geçersiz cursor veya 1–100 dışındaki limit `400 shared.invalid_pagination`. Cursor azalan `(UTC an, Id)` çiftidir; PostgreSQL row-value karşılaştırması bileşik indekse doğrudan atlar. Sahiplik ve mevcut filtreler her sayfada yeniden uygulanır.

`GET /students/{studentId}/sessions?from=&to=&subject=&after=&limit=&after=&limit=`, `/test-results?subject=&topic=&from=&to=&after=&limit=` ve `/notes?after=&limit=` sayfalıdır. Parametresiz çağrıda eski dizi biçimiyle ilk50 korunur. Seans StartedAtUtc, test TakenOnUtc, not CreatedOnUtc anahtarını kullanır; not düzenlemek sayfa sırasını değiştirmez. Free son30gün geçmiş kapısı seans/test sorgusunda **her sayfadan önce** uygulanır. Öğrenci önekli üç zaman+Id indeksi `ListKeysetIndexes` ile eklenir.

Notlarım ekranı 2026-11-28'den (N2) beri cursor ile sayfalamaz: mobil `listNotes` `/notes` sayfalarını sırayla okuyup tüm notları bir kerede yükler ve son düzenlemeye (`updatedOnUtc`) göre gruplar; uç CreatedOnUtc anahtarıyla sayfalamaya devam eder. Çalışma geçmişi (G3, 2026-11-28) sayfalı listeyi ekranda kaydırmaz: görünen ayın seansları `from/to` ile tüm sayfaları okunarak, testler tam liste olarak yüklenir. Yükleme hatası yeniden denenebilir; yenilemeden önce başlayan eski istek yeni listeyi ezmez. Bu ekranlar tr/en ARB kullanır. Performans/analiz gibi tam geçmiş isteyen eski mobil repository metotları yeni sayfaları sırayla birleştirir; istatistikleri ilk50'de kesmez. İç seri/özet sorguları isteğe bağlı KeysetPage olmadan tam kaynağı okur.

**#272 ölçümü:** Gerçek, ayrı PostgreSQL veritabanında 5.000 tamamlanmış seans +5.000 test için `StudyStatisticsReader` iki dar SELECT ile yaklaşık28–32ms ve4,5MB tahsis kullandı. Değerler yerel test ölçümüdür. Kesin M10/M14 yeniden hesap anlamını korumak için sözleşme ve tam kaynak okuması tutuldu; UI sınırı bu okuyucuya uygulanmaz. Bellek ve maliyet geçmişle doğrusal büyür; ölçek artışında P26'da SQL özet/streaming sözleşmesi ayrıca değerlendirilmelidir.

*Güncelleme: 2026-11-15 — P19 Task 7.*


### P19 Task 8 — Kapanış sözleşmesi

Deneme bileşeni değişikliği/silmesi ve TotalNet yazımı, outbox ile aynı transaction içindedir. EF değişiklikleri commit başarılı olana kadar kabul edilmez; geçici commit hatasında kaynak ve outbox yeniden yazılır. Commit yanıtı kaybolduğunda aynı outbox kimliklerinin varlığı atomik başarıyı doğrular. Gerçek öğrenci haftası: TR 01:30 çalışması önceki çalışma gününe aittir; üç günün serisi 3, test ekleme/silme sonrası M10/M14 toplamları başlangıç değerine döner.

*Güncelleme: 2026-11-15 — P19 Task 8.*

## P20 T1 — mobil sahte veri temizliği

Mobil ana sayfadaki sabit haftalık sayaçlar, tahmini net hedefi ve sabit konu puanları kaldırıldı. Hedef takibi yalnız gerçek hedefle gösterilir. Öğrenci profilindeki yer tutucu eylemler ve gerçek ders bağı bulunmayan test/konu listeleri gizlendi; mevcut gerçek çalışma, deneme, katalog, hedef, rozet ve gelişim akışları korunur. Ödev okuma hatası hata/tekrar deneme sunar.

## 16 Kasım 2026 — Ekran onarımı

Mobil çalışma/performans/ders detayı kartları, kronometre ve katalog çipleri dar ekran/büyük yazıya uyarlanmıştır. Backend ve Study sözleşmeleri değişmedi.

*Güncelleme: 2026-11-26 — K6: kronometre Kronometre/Kayıtlarım sekmeleri; manuel seans Kayıtlarım'dan da eklenir; aktif seans kadranı, onaylı iptal, özet ve cihazda saklanan hedef süre (backend değişmedi).*

## Mobil istemci — Çalışma geçmişi G3 (2026-11-28)

`StudyRepository` artık backend'de zaten olan uçların istemcisini içerir (backend değişmedi):

| Metot | Uç | Not |
|---|---|---|
| `listSessionsBetween(studentId, fromUtc, toUtc)` | `GET /students/{id}/sessions?from=&to=&after=&limit=100` | imleçle tüm sayfalar; ay takvimi (yerel ay başı → sonraki ay başı) |
| `editSession(id, subject, topic, effectiveMinutes, personalNote)` | `PUT /sessions/{id}` | yalnız tamamlanmış seans; tarih alanı yok |
| `deleteSession(id)` | `DELETE /sessions/{id}` | konu rollup sunucuda yeniden türetilir |
| `editTest(original, total, correct, wrong, blank)` | `PUT /test-results/{id}` | diğer alanlar orijinalden; `penaltyDivisor: null` → sunucu mevcut böleni korur |
| `deleteTest(id)` | `DELETE /test-results/{id}` | |

Free üyelikte `MembershipGate.ClampFrom` son 30 günü döndürdüğü için takvimde daha eski ay seçilince bilgi notu gösterilir. Aylık toplam ucu yoktur; ay toplamı ve gün ısısı istemcide seans listesinden hesaplanır.

*Güncelleme: 2026-11-28 — G3 mobil istemci uçları.*

*Güncelleme: 2026-11-28 — Notlarım N2: mobil not listesi sayfalamıyor, tümünü yükleyip son düzenlemeye göre grupluyor (backend değişmedi).*

*Güncelleme: 2026-11-28 — Deneme gir T1: `GET /students/{studentId}/mock-exams` liste ucu (Study uç sayısı 38 → 39).*

*Güncelleme: 2026-11-28 — Derslerim D3-A: çakışan kendi dersi kartı "Çakışıyor" hapı + "Özel dersinle çakışıyor" satırıyla gösterilir.*

*Güncelleme: 2026-11-28 — Hedefler H1 Task 3: `IStudyTestDigestDirectory` (veli paneli deneme sonuçları özeti).*

*Güncelleme: 2026-11-28 — Eski M08 paylaşım mekanizması kaldırıldı: `StudyStudent.Share*With*`, `StudySession`/`TestResult` `IsSharedWith*`, `GET`/`PUT /students/{id}/sharing` ve yanıt alanları (migration `DropLegacyStudySharing`); paylaşımın tek sahibi M15'tir.  Sürümsüz kaldırma istisnası: `api_versioning.md` §7.*

*Güncelleme: 2026-11-28 — Hedef kaydı: seri eşiği gönderilmezse korunur; Premium kapısı yalnız mevcut hedeften farklı net/puan değerinde çalışır.*

*Güncelleme: 2026-11-28 — Mobil: `StudySharing` / `getSharing` / `updateSharing` kaldırıldı; `StudyGoal.streakThresholdPercent` okunur (varsayılan 60); Hedefler sayfası H1.*

*Güncelleme: 2026-12-03 — Sahiplik (1A): ilk erişim yalnız profilin hesabına; resolver bağı profil sahibine kurar; hesapsız profile çalışma verisi kapalı; `scripts/sql/study_owner_mismatch.sql` denetim sorgusu. Haftalık özet (2A) Free'de son 30 güne sessizce kırpılır.*

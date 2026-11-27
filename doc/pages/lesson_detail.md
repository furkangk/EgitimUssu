---
title: "Ders Detayı Ekranı"
summary: "Tek dersin detayı (Ders Notu/Ödevler/Kaynaklar/Ödeme sekmeleri); not, ödev, kaynak ve ödeme kayıtları gerçek ders oluşumuna bağlı"
tags: [sayfa, lesson-sessions, ogretmen]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/lesson_sessions/presentation/pages/lesson_detail_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-27
---

# Ders Detayı (`/lesson-sessions/detail`)

> **Feature:** `lesson_sessions` · **Dosya:** `mobile/lib/features/lesson_sessions/presentation/pages/lesson_detail_page.dart`
> **State:** Stateful (tab) · **Veri:** Gerçek ders oluşumuna bağlı kayıtlar · **Güncelleme:** 2026-11-27

## Amaç
Tek dersin detayı; sekmeler: **Ders Notu / Ödevler / Kaynaklar / Ödeme**. Ders meta verisi, ekler, ilgili ödevler, ödeme durumu.

## Kaynaklar sekmesi (2026-09-03, P04/M06-1)
`LessonResourcesSection` (`features/assignments/presentation/widgets/`) — **gerçek API**:
- Liste: `GET /api/assignments/lesson-resources?teacherUserId={self}&lessonSessionId={lessonSessionId}`
- Ekleme: "Kaynak ekle" → dosya (`file_picker`, maks. 10 MB) veya bağlantı → `POST .../lesson-resources` (multipart)
- Silme: çöp kutusu → onay diyaloğu → `DELETE .../lesson-resources/{id}` (**yumuşak silme**, iyimser liste güncellemesi; sunucu reddederse geri alınır)
- Açma: bağlantı `url_launcher` ile dış tarayıcıda; dosya yetkili uçtan indirilip geçici dizine yazılır ve yolu SnackBar ile bildirilir.

> Aynı bölüm öğrenci tarafında (`student_lesson_detail_page.dart`) `studentId` ile salt-okunur çalışır: öğrenci yalnız kendisine özel **veya** tüm öğrencilere açık (`studentId = null`) kaynakları görür.

## Route
- Veri `route.extra` ile `LessonDetailPayload` olarak gelir: `studentName`, `subject`, `dateLabel`, `timeLabel`, `modeLabel`, `accent`, `lessonId?`, `lessonStatus?`, `meetingUrl?`, **`lesson?`** (tam `LessonSchedule` — kalıcı düzenleme için).
- Tek sayfa/route'tur (`/lesson-sessions/detail`); hem **Dersler listesi** hem **Ana sayfa** ders kartları aynı sayfayı açar. İkisi de artık tam payload (`lessonId` + `lesson`) gönderir → tamamlama butonu, kalıcı düzenleme ve doğru "Bekliyor/Tamamlandı" durumu **her iki girişte birebir aynı** çalışır. (Önceden ana sayfa ince payload gönderiyordu; `DashboardTodayLesson`/`DashboardUpcomingLesson.lesson` alanı eklenerek giderildi.)

## Davranış
- **Online + `meetingUrl` doluysa** "Toplantıya Katıl" kartı görünür; tıklayınca link panoya kopyalanır (`Clipboard`; URL'yi açmak için ileride `url_launcher` eklenebilir). `meetingUrl` hem dersler listesinden hem **ana sayfa ders kartlarından** taşınır (dashboard: `DashboardTodayLesson`/`DashboardUpcomingLesson` → `meetingUrl`).
- **Dersi Düzenle:** Payload'da tam `lesson` (LessonSchedule) varsa — yani dersler listesinden açıldıysa — ortak **`LessonFormSheet` edit modu** açılır ve `SchedulingCubit.updateLesson` ile **kalıcı** olarak günceller (`PUT /api/scheduling/lessons/{id}`). Edit modunda öğrenci salt-okunur, konu serbest metin, tekrar seçimi gizli; tarih/saat seçicileri + format + online toplantı linki vardır. Kaydedince detay kartı güncel derse göre yenilenir.
- **Kaynak ders yoksa:** düzenleme kapalıdır; yerel sahte başarı üretilmez. Payload tamamen yoksa örnek öğrenci/ders yerine kayıt bulunamadı açıklaması gösterilir.
- **Durum rozeti:** Başlık kartında (`_HeroCard`) dersin durumu **her zaman** gösterilir: **Planlandı** (mavi) · **Bekliyor** (amber — başlama saati geçmiş planlı ders) · **Tamamlandı** (yeşil) · **İptal edildi** (kırmızı) · **Taslak** (gri). Durum bilinmiyorsa (payload'da `lessonStatus` yoksa) rozet gizlenir.
- **Dersi Tamamla (P17 T4, K-21):** Tam `lesson` ve `Planned` durumunda görünür. Ortak `completeScheduledSession`, orijinal oluşum anahtarıyla `POST /api/lesson-sessions/from-schedule` çağırır; dönen oturumu `/api/lesson-sessions/{id}/complete` ile tamamlar. Mevcut konu/not/yoklama korunur; Unknown katılım Attended olur, boş gerçek saatler planlı başlangıç/bitişle doldurulur. İşlem sürerken buton kilitlenir. Başarıda yerel durum `Completed` olur; takvim durumu outbox tesliminde eşitlenir. Aynı yardımcı ders kartında da kullanılır.
- **Dersi Başlat / Dersi İptal Et (P17 T5):** Başlat, orijinal oluşumdan oturum türetip `/start` çağırır. İptal doğrudan Scheduling `/lessons/{id}/cancel` yolundadır: tekrarlı derste kapsam, sonra enum neden + ücretsiz iptal seçimi + açıklama sorulur. İptalde oturum türetilmez; mevcut oturum outbox tüketicisiyle kapanır. İşlem boyunca düğmeler kilitlidir, başarıda durum Cancelled; hata varsa formun kaynak durumu korunur. Yeni metinler `cancellation_*` tr/en ARB’dedir.
- **Kaynağı tazeleme (2026-11-27):** Detay sistem geri hareketini **engellemez** (`PopScope` yok; iOS kenardan kaydırma tek çıkış yolu) ve pop sonucu taşımaz. Kaynak ekranlar (dersler listesi → `SchedulingCubit.loadForCalendar`, ana sayfa → `DashboardCubit.load`, takvim → `SchedulingCubit.load`) `await context.push(...)` dönüşünde **her zaman yenilenir**.

## Yerelleştirme (P17 T3)
Detay ekranının başlıkları, düğmeleri, durumları, diyalogları ve boş/hata durumları `lessonDetail_*` ARB anahtarlarından Türkçe/İngilizce okunur. Tarih biçimleme `intl.DateFormat` ile uygulamanın dilini izler. Sabit örnek not/ödev/ödeme içeriği kaldırıldı.

## Veri / API
- Ders notu/ödev/ödeme sekmeleri gerçek kayıtlardan okunur. Düzenleme `SchedulingCubit` ile `PUT /api/scheduling/lessons/{id}`; tamamlama doğrudan `LessonSessionRepository` ile kanonik oturum ucundan yapılır.
- **Ders oturumu yaşam döngüsü** doğrudan `LessonSessionRepository` ile çağrılır (cubit yok, sayfa yerel `_sessionBusy`/`_sessionStatus` durumu tutar): `createSessionFromSchedule` → `startSession` / `cancelSession` / `completeSession`.

## İlgili
- Modül: [`../modules/m05_lesson_sessions.md`](../modules/m05_lesson_sessions.md) (M05/M06)

*Güncelleme: 2026-11-17 — P17 Task 4 / N-03, K-21: tek oturum tamamlama yolu ve oluşum durum senkronizasyonu.*

## 16 Kasım 2026 — Ekran onarımı

Öğretmenin oturum listesi; plan kimliği, öğrenci, öğretmen ve **orijinal oluşum zamanı (`occurrenceKeyUtc`)** birlikte eşleştirilir. Başka haftanın aynı seri kimliği eşleşmez. Tamamlanmış oturumda follow-up okunur; ödeme listesi gerçek oturum ve öğrenci kimliğiyle süzülür. Kaynaklar plan kimliğiyle değil **oturum kimliğiyle** açılır.

Not Ekle mevcut `/lesson-notes/new`, Ödev Ekle `/assignments/{gerçekOturumId}` yolunu açar. Kayıt sonrası sekmeler yeniden yüklenir; tamamlanmamış derslerde açıklama ve kapalı eylemler vardır. API hatası boş kayıt gibi gösterilmez; tekrar deneme sunulur.

Başlık ve eylemler `NestedScrollView` ile kayar; `AdaptiveCardGrid` eylemleri kullanılabilir genişlik/yazı ölçeğine göre dizer. Büyük yazıda sabit üst alan içerik sekmelerini sıkıştırmaz.

Oturum JSON modelinde `occurrenceStartAtUtc` korunur. Eşleştirme bu orijinal anahtarı kullanır; alanı olmayan eski kayıtta `plannedStartAtUtc` kullanılır. Ertelemede güncel başlangıç ile orijinal anahtar birbirinden ayrılır.


## P21 Task 4 — Öğretmen takvim işlemleri

Dersi ertele aksiyonu tekrarlı derste Single/ThisAndFuture/All kapsamını sorar. Tarih/saat ve isteğe bağlı not kaydedilir; teacher_conflict aşılamaz, yalnız time_off_conflict teyitle yeniden gönderilebilir. Başarıda detay kapanır ve çağıran listeyi yeniden okur. Toplantı kartına dokunma http/https bağlantıyı harici uygulamada açar; başarısızlık görünürdür. Kopyala düğmesi ve uzun basma bağlantıyı kopyalar. Kimlik bilgisi içeren veya farklı şemalı URL açılmaz.

Güncelleme: 2026-11-17

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

*Güncelleme: 2026-11-27 — `PopScope(canPop: false)` kaldırıldı (iOS'ta kenardan kaydırma kapanıyordu); `_didChange` yok, çağıranlar dönüşte koşulsuz yenilenir.*

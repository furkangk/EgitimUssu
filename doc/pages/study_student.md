---
title: "Öğrenci — Bireysel Çalışma Ekranları (M08)"
summary: "Öğrenci study feature'ının tüm ekranları (Çalışma/Derslerim/Performans/Profil sekmeleri + kronometre/test/hedef/geçmiş/rozet alt ekranları); gerçek /api/study backend'ine bağlı"
tags: [sayfa, study, ogrenci]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/study/presentation/pages/student_home_page.dart
  - mobile/lib/features/study/presentation/pages/student_tests_page.dart
  - mobile/lib/features/study/presentation/pages/student_calendar_page.dart
  - mobile/lib/features/study/presentation/pages/student_lesson_detail_page.dart
  - mobile/lib/features/study/presentation/pages/student_goals_overview_page.dart
  - mobile/lib/features/study/presentation/pages/student_profile_page.dart
  - mobile/lib/features/study/presentation/pages/student_teacher_page.dart
  - mobile/lib/features/study/presentation/pages/study_timer_page.dart
  - mobile/lib/features/study/presentation/pages/test_entry_page.dart
  - mobile/lib/features/study/presentation/pages/study_goals_page.dart
  - mobile/lib/features/study/presentation/pages/study_history_page.dart
  - mobile/lib/features/study/presentation/pages/achievements_page.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-17
---

# 📱 Öğrenci — Bireysel Çalışma Ekranları (M08 `study` feature)

> **Feature:** `mobile/lib/features/study/` (`data` / `domain` / `presentation`) · **Backend:** `/api/study` (bkz. [`../modules/m08_study.md`](../modules/m08_study.md))
> **Rol:** Öğrenci (`Student`). Rol bazlı `redirect` öğrenciyi `/student-home`'a yönlendirir. Öğrenci StudentId'si M03 `by-user` ile çözülür; profil yoksa `SelfRegistered` olarak oluşturulur.
> **Veri:** 🟢 gerçek API. **Güncelleme:** 2026-11-16

---

## Ekranlar

| Route | Sayfa (dosya) | State | İçerik |
|-------|---------------|-------|--------|
| `/student-home` | `student_home_page.dart` (`StudyHomeCubit`) | dashboard | Selamlama, gerçek seri ve bugünkü çalışma/gerçek hedef, çalışma sayacı, ders/ödev/hedef/performans kısayolları. Sabit haftalık ödev ve ders sayaçları kaldırıldı. Yaklaşan dersler gerçek API’den; yaklaşan ödevler başarılı boş yanıtta boş durum, yükleme hatasında hata ve tekrar deneme gösterir. |
| `/student/performance` | `student_tests_page.dart` | özet | Gerçek deneme sayısı/ortalama/en iyi net, deneme girişi, net trendi, çalışma/deneme istatistikleri, haftalık/aylık analiz ve kişisel rekorlar. Hedefe kalan ve hedef takibi yalnız `StudyGoal.targetNet` mevcutsa gösterilir. Tahmini hedef ve sabit konu puanları kaldırıldı. Analiz/geçmiş ve gerçek gelişim ekranı girişleri korunur. |
| `/student/lessons` | `student_calendar_page.dart` | takvim/liste | **Derslerim sekmesi** (eski `/student/calendar` redirect'lenir; 2026-07-08; başlık "Derslerim" + "Ders araçları" bölümü eklendi — Task 4, 2026-07-21; **Liste/Takvim segmenti + kendi/öğretmen filtre + karttan Ders Detayı'na git — Task 6, 2026-08-19**): öğrencinin **birleşik ders programı**. `SchedulingRepository.getStudentCalendar` (öğretmen dersleri + kendi girdiler tek kaynaktan, `source`: `Teacher`/`Self`, tekrarlar backend'de genişletilmiş) hem Takvim hem Liste modunu besler. Üstte **Takvim/Liste segmenti** (`_ModeSwitcher`, varsayılan Takvim) + altında **Tümü/Kendi/Öğretmen filtre çipleri** (`_FilterChips`, `LessonFilter`) — filtre her iki modda da aynı süzülmüş kaynağı (`_filteredOccurrences`) besler. **Takvim modu** (değişmedi): öğretmen takvim ekranıyla birebir aynı — `SfCalendar` **Aylık/Haftalık/Günlük** geçişi + `‹ tarih Bugün ›` gezinme çubuğu → altında **öğretmen paneli stili** seçili gün listesi (renk çubuğu + "Öğretmen/Kendi" pill + saat + tekrar/konum, ⋮ menü Düzenle/Sil yalnız kendi derste). **Liste modu (Task 6):** kronolojik, **"Kendi derslerim"/"Öğretmen dersleri"** iki ayrı grup (`partitionLessons`, boş grup gizli); her kart `StudyOwnershipBadge` + tarih/saat + ders adı + tekrar/konum bilgi satırı + aksan rengi taşır, **dokununca `/student/lessons/${entryId}` (Ders Detayı, Task 5) açılır** (`CalendarOccurrence.entryId` = birleşik `LessonSchedule.Id`, hem Teacher hem Self kaynak için geçerli, bkz. backend `GetStudentCalendarQueryHandler`). Sahiplik ayrım/gruplama saf fonksiyonları: `presentation/lessons/lesson_ownership.dart` (`isOwnLesson`/`filterLessons`/`partitionLessons`, birim testli) — **kod gerçeği notu:** mobilde `teacherUserId` (`LessonSchedule`) non-nullable `String`dir, backend `null` yerine `''` sentinel'i döner (aynı sözleşim `student_lesson_detail_page.dart`/`student_teacher_page.dart`'ta), bu yüzden imza `String?`/`== null` değil non-null `String` + boş-dize kontrolüdür; `CalendarOccurrence`'ta gerçek bir `teacherUserId` alanı olmadığından (yalnız `source`) sayfa `isTeacher`'ı `isOwnLesson`in beklediği boş/boş-değil sözleşimine uyan sentetik bir dizeye çevirir (`_occurrenceTeacherId`). "Ders ekle" FAB → `StudyEntryFormSheet` (**tam ekran**, öğretmen `LessonFormSheet` düzeniyle uyumlu: tek/tekrarlı günlük·haftalık·aylık + ders adı/saat/**hatırlatma**/not). Öğretmen dersinin saatine çakışan kendi dersi eklenemez (`scheduling.teacher_conflict` → uyarı). **Sonradan oluşan çakışma (M04-2/M08-1, 2026-09-04):** öğretmen aynı saate ders açarsa/ertelerse, birleşik takvim yanıtındaki `conflictsWithLesson` bayrağı ile kendi plan kartı **uyarı rengine** (`AppColors.warning`) döner ve **"Bu saatte özel dersin var"** etiketi gösterilir — hem takvim günü listesinde (`_DayEventTile`) hem Liste modunda (`_LessonListTile`). Liste sonunda **Ders araçları** bölümü (2 tonlu-ikon giriş kartı, `_LessonToolTile`): **Dersler & Konular** (→`/study/catalog?studentId=`) · **Ödevlerim** (→`/student/assignments`) — **Öğretmenlerim/Notlarım kaldırıldı** (Task 6; Profil sekmesi/Ders Detayı'na taşındı, bkz. Task 5/6). Widget'lar: `scheduling/presentation/scheduling_format.dart`, `scheduling/presentation/widgets/study_entry_form_sheet.dart`, `presentation/widgets/study_tab_widgets.dart` (`StudyOwnershipBadge`). |
| `/student/lessons/:id` | `student_lesson_detail_page.dart` | detay | Gerçek ders/öğretmen bilgisi, çalışma/not/test/katalog/ödev erişimleri ve ders kaynakları korunur. Gerçek ders bağı bulunmayan Test & Deneme ve Konular listeleri gizlendi; genel performans ve katalog ekranları erişilebilir. Bekleyen ödevler öğrencinin tüm gerçek ödevleridir ve "Bekleyen ödevlerim" adıyla, notlar subject eşleşmesiyle "Branş notlarım" adıyla gösterilir. |
| `/student/goals-overview` | `student_goals_overview_page.dart` | özet | Gerçek günlük/haftalık/net hedef ilerlemesi ve çalışan hedef düzenleme erişimi. Backend alanı bulunmayan aylık/üniversite kartları gizlendi. |
| `/student/profile` | `student_profile_page.dart` | özet | Gerçek ad/sınıf/hedef/seri, çalışma/deneme ve rozet istatistikleri. Öğretmenlerim, mesajlar, hedef ekleme ve onaylı çıkış erişimleri korunur. Veri kaynağı olmayan Premium ayrımı/vaadi; profil düzenleme, veli bağlantısı, bildirim, gizlilik ve abonelik yer tutucuları P21 gerçek akışları gelene kadar gizlidir. |
| `/student/teacher` | `student_teacher_page.dart` | özet | **Öğretmenlerim** (AppBar'lı detay; Task 8, 2026-08-19: Profil sekmesi "Öğretmenlerim" menü satırından bağlandı, artık orphan değil): **yalnızca bağlı öğretmen(ler)i** gösterir. Öğretmenler, güvenli öğrenci-kapsamlı derslerin (`GET /api/scheduling/students/{id}/lessons`, sahiplik `IStudentDirectory` ile doğrulanır) `teacherUserId` kümesinden türetilir; her biri için `GET /api/teachers/profiles/{userId}` ile profil çekilip **açılır-kapanır gradient hero kartı** gösterilir: varsayılan **yalnızca başlık** (navy→mavi degrade band: avatar + ad + doğrulama rozeti + başlık + branş pill'i + sağda aç/kapat oku); **oka/başlığa dokununca** gövde `AnimatedSize` ile açılır (deneyim/eğitim/ücret istatistik satırı + konum/format meta + "Hakkında" biyografi). Birden fazla öğretmen desteklenir (kart listesi + sayaç). Dersler burada listelenmez (Derslerim'de); Ödevler/Ders Notları/Mesajlar "yakında". |
| `/study/timer` | `study_timer_page.dart` (`StudyTimerCubit`) | aktif seans | **Hazırlık formu (Task 4, 2026-08-19 — genişletildi):** navy→teal gradient hero + "Nasıl çalışacaksın?" altında belirgin **Serbest çalışma** çipi (mor, seçilince ders/konu alanları pasifleşir — `Opacity`+`IgnorePointer`) → varsa **Son çalıştıkların** hızlı seçim satırı (`StudyRepository.listSessions`'tan türetilen, en yeni 5 benzersiz ders/konu kombinasyonu; tek dokunuşla ders+konu doldurur) → **Programından seç** (ders programı çipleri, değişmedi) → `veya` ayracı → **Elle gir** (`AppTextField` ders + **çoklu konu seçimi**: seçili derse ait katalog konuları `Set<String>` ile toggle edilen çipler olarak listelenir — ders alanı hızlı seçimle değişse de `AnimatedBuilder(animation: subjectController)` sayesinde her zaman güncel — + serbest metin konu alanı; ikisi birleştirilip virgülle ayrılan tek `topic` string'i olarak gönderilir) → **Hedef süre** çipleri (25/45/60 dk + "Özel" dakika girişi — opsiyonel, yalnızca görsel hedef, kronometre mekaniğini etkilemez) → "Başlat" → altında ikincil **"Süre ekle / geçmiş"** butonu. **Aktif seans:** dairesel kadran (net çalışma saati, HH:MM:SS) + durum rozeti; altında iki **canlı** metrik kartı: **Toplam süre** (`TimerAccumulator.totalSeconds` = net çalışma + mola, HH:MM:SS biçiminde) ve **Mola** (sayı + süre; yalnızca molada artar). Sayaçlar cubit'te tek ticker ile izlenir: `elapsedSeconds` çalışırken, `breakSeconds` molada artar, `breakCount` her "Mola Ver" ile +1 (`StudyTimerState` alanları — brief'in önerdiği ayrı `isOnBreak` alanı eklenmedi, mevcut `!state.isRunning` zaten aktif seansta "Molada" anlamına geliyor). **"Molada" görsel durumu:** kadran halkası + durum rozeti turuncuya (`AppColors.accentOrange`) döner, kontrol alanı **tek büyük "Devam Et"** butonuna daralır (Bitir'e yalnızca devam edildikten sonra erişilir, yanlışlıkla erken bitirmeyi engeller); çalışırken iki buton (Mola Ver/tonal + Bitir/yeşil) yan yana. Her iki durumda da "Seansı iptal et" metin butonu altta. **Bitir → çalışma özeti:** değişmedi — net süre (yalnız `elapsedSeconds`) kaydedilir, mola eklenmez; seans otomatik kapanmaz, "Kapat" (`acknowledgeSummary`) ile sıfırlanır. Açılışta devam eden seansı geri yükler. `subject`/`topic` query param'ı ile ön-doldurulabilir ("Devam Et" akışı). **"Süre ekle / geçmiş" butonu (Task 4 rework, 2026-08-19):** demo/yerel bir sheet DEĞİL — doğrudan mevcut gerçek ekrana yönlendirir: `context.push('/study/history?studentId=<id>')`. Geçmişe dönük ("unutulan") manuel çalışma ekleme + seans/deneme/haftalık geçmiş orada backend'e yazan gerçek akışta yaşar (`StudyHistoryPage` → "Manuel seans" FAB → `StudyRepository.createManualSession`). Böylece ikinci bir yerel depo/mükerrer manuel-ekleme deneyimi oluşmaz. Saf mantık `TimerAccumulator` (`studySeconds`+`breakSeconds`=`totalSeconds`, `startBreak()`, `presentation/timer/timer_accumulator.dart`) yalnız ekrandaki "Toplam süre" gösterimi için kullanılır ve birim testlidir (`test/features/study/presentation/timer/timer_accumulator_test.dart`). |
| `/study/test` | `test_entry_page.dart` | form | Ders/konu/deneme adı/tür + toplam/doğru/yanlış/boş + süre; **canlı net önizleme**; `d+y+b=toplam` doğrulaması. |
| `/study/goals` | `study_goals_page.dart` | form | Günlük/haftalık/net hedef; veli & öğretmenle **paylaşım anahtarları** (çalışma/test ayrı). |
| `/study/history` | `study_history_page.dart` | sekmeler | Seanslar / Denemeler / Haftalık (gün-bazlı çubuk grafik + ders dağılımı) + **manuel seans** ekleme (bottom sheet). |
| `/study/achievements` | `achievements_page.dart` | liste | Rozet kataloğu + kazanım durumu + eşik ilerlemesi. |

## Navigasyon
- **Alt navigasyon (`StudentBottomNav`, 4 sekme — Task 1, 2026-08-19):** 🏠 Çalışma (`/student-home`) · 📚 Derslerim (`/student/lessons`) · 📊 Performans (`/student/performance`) · 👤 Profil (`/student/profile`). Keşfet sekmesi kaldırıldı (`student_discover_page.dart` silindi); `/student/discover` artık `/student/lessons`'a redirect'lenir. Eski rotalar redirect'lenir: `/student/tests`→`/student/performance`, `/student/calendar`→`/student/lessons`, `/student/studies`→`/student-home` (Task 3, 2026-07-21; sayfa silindi, içeriği Performans'a taşındı), `/student/more`→`/student/profile` (Task 6, 2026-07-21; sayfa silindi, "Diğer" hub'ı Profil'in Ayarlar menüsüne dağıtıldı). Sekme sayfaları `studentId`'yi bottom nav'dan almadığından `student_scope.dart` (`StudentScope.resolve`) ile oturumdan çözer (StudyHomeCubit ile aynı: M03 `by-user`, yoksa self-register).
- `student_home_page` "Hızlı erişim" ızgarasından (2×2 `StudyQuickAccessCard`) alt ekranlara gidilir: Derslerim/Performansım `context.go(...)` (bottom nav sekmeleriyle aynı rota, studentId gerekmez), Ödevlerim/Hedeflerim `context.push('<route>?studentId=<id>')`. Kronometre başlangıç formu ayrıca `subject`/`topic` query param'ı ile ön-doldurulabilir.
- Ortak sekme bileşenleri: `presentation/widgets/study_tab_widgets.dart` (StudyCard · StudyStatTile · StudySectionHeader · StudySessionTile · StudyQuickAccessCard · StudyProgressBar · StudyIconChip · StudyPressable — Task 2/3).
- `app_router.dart`: `Student` (öğretmen değil) → `/student-home`; öğretmene özel ekranlara düşerse geri alınır.

## İlgili
- Teknik modül → [`../modules/m08_study.md`](../modules/m08_study.md) · Rol → [`../roles/ogrenci.md`](../roles/ogrenci.md)

---
*Öğrenci Bireysel Çalışma Ekranları | Güncelleme: 2026-11-17 (M04-2/M08-1: özel ders çakışması uyarısı) · 2026-08-19*

## P19 Task 7 — Geçmiş ve not sayfaları

`/study/history` seans/deneme sekmeleri bağımsız50'lik cursor sayfalarıyla sonsuz kaydırır; haftalık toplam ayrı summary ucundan gelir. `/study/notes` oluşturulma zamanına göre notları sayfalar; düzenleme cursor anahtarını oynatmaz. Kısa ilk sayfa görünümü doldurur, devam hatası aynı cursor ile tekrar denenir. Yenileme/yeniden yükleme önceki istekleri geçersiz kılar. Bu iki ekranın sabit metinleri tr/en ARB, tarih/gün adları mevcut locale ile biçimlenir. Performans gibi tam geçmiş kullanan diğer ekranların repository adaptörleri tüm sayfaları okuyarak eski hesap anlamını korur.

*Güncelleme: 2026-11-16 — P19 Task 7.*

## P20 T1 — yerelleştirme ve gerçek veri

Yukarıdaki beş ekran ve ortak sekme widget’larının sabit kullanıcı metinleri tr/en ARB’ye taşınmıştır; `localization_test` tüm Study feature’ını taşınmış saymadan bu dosyaları tek tek korur. `StudyDemoBadge`, `StudyComingSoonCard` ve demo haftalık sayaç fabrikaları kaldırılmıştır. Genel ders/katalog/geçmiş ekranları bu görevde yeniden uygulanmamıştır.

P20 T1 inceleme regresyonu: rozet sayısı (`study_badgesEarned`) ve kısa "Ay" başlığı (`study_month`) da tr/en ARB’den gelir. Tarayıcı enterpolasyon sonrası kalan `/` işaretini rota sanmaz ve iki harfli başlıkları denetler; gerçek rota/URL ve gerekçeli teknik literal istisnaları korunur.

## 16 Kasım 2026 — Ekran onarımı

Çalışma ana sayfası, performans metrikleri/deneme kartları ve ders detayı hızlı eylemleri ortak `AdaptiveCardGrid` kullanır. Grafik alanı yazı ölçeğine uyarlanır. Bölüm başlıkları, öğretmen branşı, kronometre ders çipleri ve katalog konu çipleri dar alanda sarılır.

### Öğrenci ders detayı erişimi — 2026-11-16

Güncelleme: 2026-11-16. `GET /api/scheduling/lessons/{id}` öğretmen/Admin okumasına ek olarak Student rolündeki gerçek profil sahibine açıktır. Sahiplik `IStudentDirectory.GetOwnerUserIdAsync(lesson.StudentId)` ile doğrulanır; kullanıcı ve profil kimlikleri eşit varsayılmaz. Öğretmenin planladığı ders ve öğrencinin kendi çalışma dersi aynı detay yolundan açılır. Diğer öğrenciler, veli ve yabancı öğretmen bu uçtan okuyamaz. Bu okuma izni öğretmen iptal/silme/güncelleme yetkilerini değiştirmez.

## P21 T1 — Öğretmen koduyla katılım

`/student/teacher` üst çubuğundaki Kodla katıl, 8 karakterli kodu mevcut `/api/students/links/claim` ucuna gönderir. Tek uçuş, alan doğrulama ve API hata gösterimi vardır; 410/429 başarı sayılmaz. Başarıdan sonra kanonik öğrenci profili yeniden çözülür. Öğretmen kartları mevcut ders listesinden türemeye devam eder; henüz ders planlanmamış bağın kartı gösterilmez. Metinler tr/en ARB'dir.

Güncelleme: 2026-11-16

## P21 Task 2 — Profil menüsü

Profil adı JWT yerine güncel öğrenci profilinden gösterilir. Profilimi düzenle → `/student/profile/edit`; Velim → `/student/parents`; Üyeliğim → `/membership`; Bildirim tercihleri → `/settings/notifications`; Gizlilik → `/settings/privacy`. Üyelik gerçek MembershipCubit ekranıdır. Hesap/silme girişi Task 7'de açılacaktır.

Profil formu mevcut ad/sınıf/iletişim/hedef/sınav/doğum tarihini yükler, dar sahiplik PATCH'ine gönderir. Tarih YYYY-AA-GG doğrulanır; kaydet tek uçuşlu, hata görünürdür. Dönüşte ana profil sunucudan yenilenir; geç yükleme yanıtı yeni isteğin üzerine yazmaz.

Güncelleme: 2026-11-16


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğrenci takviminden seçilen dersin orijinal oluşumu detay rotasında korunur; ertelenen haftanın görünür tarihi ayrıca taşınır. Gelecekteki etkin öğretmen dersinde erteleme ve iptal talebi formları vardır. Ertelemede yeni başlangıç/bitiş, her iki türde gerekçe istenir. Öğrenci GET’i kalıcı durumları gösterir; Pending veya okuma hatasında yeniden gönderim engellenir. Kaynaklar gerçek LessonSession kimliğiyle okunur; oturum bulunmazsa kaynak olmadığı gösterilir. Öğretmensiz kendi derste öğretmene talep yoktur.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Profilde Hesap bilgileri girişi /account-info üretim rotasını açar; gerçek oluşturulma tarihi, parola sıfırlama, cihaz oturumları, silme talebi ve iptali kullanılabilir. Gizlilikte amaç bazlı rıza geri alınabilir.

Güncelleme: 2026-11-17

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
  - mobile/lib/features/study/presentation/timer/timer_prep_view.dart
  - mobile/lib/features/study/presentation/timer/timer_records_view.dart
  - mobile/lib/features/study/presentation/timer/timer_records_cubit.dart
  - mobile/lib/features/study/presentation/timer/timer_mode_tabs.dart
  - mobile/lib/features/study/presentation/timer/timer_form_parts.dart
  - mobile/lib/features/study/presentation/timer/timer_running_view.dart
  - mobile/lib/features/study/presentation/timer/timer_summary_view.dart
  - mobile/lib/features/study/presentation/timer/discard_confirm_sheet.dart
  - mobile/lib/features/study/presentation/timer/tick_dial.dart
  - mobile/lib/features/study/presentation/timer/timer_math.dart
  - mobile/lib/features/study/presentation/cubit/study_timer_cubit.dart
  - mobile/lib/features/study/presentation/pages/test_entry_page.dart
  - mobile/lib/features/study/presentation/pages/study_goals_page.dart
  - mobile/lib/features/study/presentation/pages/study_history_page.dart
  - mobile/lib/features/study/presentation/pages/achievements_page.dart
  - mobile/lib/features/study/presentation/achievements/achievement_logic.dart
  - mobile/lib/features/study/presentation/achievements/achievement_format.dart
  - mobile/lib/features/study/presentation/achievements/achievement_medal.dart
  - mobile/lib/features/study/presentation/achievements/achievement_spotlight.dart
  - mobile/lib/features/study/presentation/achievements/achievement_tile.dart
  - mobile/lib/core/routing/app_router.dart
updated: 2026-11-28
---

# 📱 Öğrenci — Bireysel Çalışma Ekranları (M08 `study` feature)

> **Feature:** `mobile/lib/features/study/` (`data` / `domain` / `presentation`) · **Backend:** `/api/study` (bkz. [`../modules/m08_study.md`](../modules/m08_study.md))
> **Rol:** Öğrenci (`Student`). Rol bazlı `redirect` öğrenciyi `/student-home`'a yönlendirir. Öğrenci StudentId'si M03 `by-user` ile çözülür; profil yoksa `SelfRegistered` olarak oluşturulur.
> **Veri:** 🟢 gerçek API. **Güncelleme:** 2026-11-28

---

## Ekranlar

| Route | Sayfa (dosya) | State | İçerik |
|-------|---------------|-------|--------|
| `/student-home` | `student_home_page.dart` (`StudyHomeCubit`) | dashboard | **Ç7 (2026-11-26):** `RoleScaffold` başlığı altında üç başlıksız bölüm. (1) Hafta kartı (`home/week_card.dart`): "Bu hafta {toplam}" + amber "{n} gün seri" hapı, 7 gün çubuğu (`home/week_bars.dart`: geçmiş teal, bugün lacivert, gelecek/0 dk 4px gri; `StudyHomeCubit` `getDashboard` ile paralel `getWeeklySummary` çeker, haftalık hata sayfayı bozmaz), bugün ilerlemesi ("{bugün} / {hedef} dk"; hedef 0 ise yalnız "{bugün} dk") ve kart içi **Çalışmaya başla** → `/study/timer` (kronometreden dönünce sayfa yeniden yüklenir; hafta kartı yeni seansı gösterir). (2) Kısayollar (`home/home_shortcuts.dart`): Derslerim · Ödevlerim · Hedeflerim · Performansım (rotalar aynı). (3) Zaman çizelgesi (`home/home_timeline.dart` + `home_timeline_view.dart`): en yakın 2 ders + en fazla 3 ödev zamana göre tek listede, süresiz ödev en sonda; ödev hatasında satır içi "Ödevler alınamadı" + "Tekrar dene", hepsi boşsa "Yaklaşan ödev yok". Sabit haftalık sayaç ve bölüm başlıkları yok. |
| `/student/performance` | `student_tests_page.dart` | özet | Gerçek deneme sayısı/ortalama/en iyi net, deneme girişi, net trendi, çalışma/deneme istatistikleri, haftalık/aylık analiz ve kişisel rekorlar. Hedefe kalan ve hedef takibi yalnız `StudyGoal.targetNet` mevcutsa gösterilir. Tahmini hedef ve sabit konu puanları kaldırıldı. Analiz/geçmiş ve gerçek gelişim ekranı girişleri korunur. |
| `/student/lessons` | `student_calendar_page.dart` | takvim/liste | **Derslerim sekmesi** (eski `/student/calendar` redirect'lenir; 2026-07-08; başlık "Derslerim" + "Ders araçları" bölümü eklendi — Task 4, 2026-07-21; **Liste/Takvim segmenti + kendi/öğretmen filtre + karttan Ders Detayı'na git — Task 6, 2026-08-19**): öğrencinin **birleşik ders programı**. `SchedulingRepository.getStudentCalendar` (öğretmen dersleri + kendi girdiler tek kaynaktan, `source`: `Teacher`/`Self`, tekrarlar backend'de genişletilmiş) hem Takvim hem Liste modunu besler. Üstte **Takvim/Liste segmenti** (`_ModeSwitcher`, varsayılan Takvim) + altında **Tümü/Kendi/Öğretmen filtre çipleri** (`_FilterChips`, `LessonFilter`) — filtre her iki modda da aynı süzülmüş kaynağı (`_filteredOccurrences`) besler. **Takvim modu** (değişmedi): öğretmen takvim ekranıyla birebir aynı — `SfCalendar` **Aylık/Haftalık/Günlük** geçişi + `‹ tarih Bugün ›` gezinme çubuğu → altında **öğretmen paneli stili** seçili gün listesi (renk çubuğu + "Öğretmen/Kendi" pill + saat + tekrar/konum, ⋮ menü Düzenle/Sil yalnız kendi derste). **Liste modu (Task 6):** kronolojik, **"Kendi derslerim"/"Öğretmen dersleri"** iki ayrı grup (`partitionLessons`, boş grup gizli); her kart `StudyOwnershipBadge` + tarih/saat + ders adı + tekrar/konum bilgi satırı + aksan rengi taşır, **dokununca `/student/lessons/${entryId}` (Ders Detayı, Task 5) açılır** (`CalendarOccurrence.entryId` = birleşik `LessonSchedule.Id`, hem Teacher hem Self kaynak için geçerli, bkz. backend `GetStudentCalendarQueryHandler`). Sahiplik ayrım/gruplama saf fonksiyonları: `presentation/lessons/lesson_ownership.dart` (`isOwnLesson`/`filterLessons`/`partitionLessons`, birim testli) — **kod gerçeği notu:** mobilde `teacherUserId` (`LessonSchedule`) non-nullable `String`dir, backend `null` yerine `''` sentinel'i döner (aynı sözleşim `student_lesson_detail_page.dart`/`student_teacher_page.dart`'ta), bu yüzden imza `String?`/`== null` değil non-null `String` + boş-dize kontrolüdür; `CalendarOccurrence`'ta gerçek bir `teacherUserId` alanı olmadığından (yalnız `source`) sayfa `isTeacher`'ı `isOwnLesson`in beklediği boş/boş-değil sözleşimine uyan sentetik bir dizeye çevirir (`_occurrenceTeacherId`). "Ders ekle" FAB → `StudyEntryFormSheet` (**tam ekran**, öğretmen `LessonFormSheet` düzeniyle uyumlu: tek/tekrarlı günlük·haftalık·aylık + ders adı/saat/**hatırlatma**/not). Öğretmen dersinin saatine çakışan kendi dersi eklenemez (`scheduling.teacher_conflict` → uyarı). **Sonradan oluşan çakışma (M04-2/M08-1, 2026-09-04):** öğretmen aynı saate ders açarsa/ertelerse, birleşik takvim yanıtındaki `conflictsWithLesson` bayrağı ile kendi plan kartı **uyarı rengine** (`AppColors.warning`) döner ve **"Bu saatte özel dersin var"** etiketi gösterilir — hem takvim günü listesinde (`_DayEventTile`) hem Liste modunda (`_LessonListTile`). Liste sonunda **Ders araçları** bölümü (2 tonlu-ikon giriş kartı, `_LessonToolTile`): **Dersler & Konular** (→`/study/catalog?studentId=`) · **Ödevlerim** (→`/student/assignments`) — **Öğretmenlerim/Notlarım kaldırıldı** (Task 6; Profil sekmesi/Ders Detayı'na taşındı, bkz. Task 5/6). Widget'lar: `scheduling/presentation/scheduling_format.dart`, `scheduling/presentation/widgets/study_entry_form_sheet.dart`, `presentation/widgets/study_tab_widgets.dart` (`StudyOwnershipBadge`). |
| `/student/lessons/:id` | `student_lesson_detail_page.dart` | detay | Gerçek ders/öğretmen bilgisi, çalışma/not/test/katalog/ödev erişimleri ve ders kaynakları korunur. Gerçek ders bağı bulunmayan Test & Deneme ve Konular listeleri gizlendi; genel performans ve katalog ekranları erişilebilir. Bekleyen ödevler öğrencinin tüm gerçek ödevleridir ve "Bekleyen ödevlerim" adıyla, notlar subject eşleşmesiyle "Branş notlarım" adıyla gösterilir. |
| `/student/goals-overview` | `student_goals_overview_page.dart` | özet | Gerçek günlük/haftalık/net hedef ilerlemesi ve çalışan hedef düzenleme erişimi. Backend alanı bulunmayan aylık/üniversite kartları gizlendi. |
| `/student/profile` | `student_profile_page.dart` | özet | Gerçek ad/sınıf/hedef/seri, çalışma/deneme ve rozet istatistikleri. Öğretmenlerim, mesajlar, hedef ekleme ve onaylı çıkış erişimleri korunur. Veri kaynağı olmayan Premium ayrımı/vaadi; profil düzenleme, veli bağlantısı, bildirim, gizlilik ve abonelik yer tutucuları P21 gerçek akışları gelene kadar gizlidir. |
| `/student/teacher` | `student_teacher_page.dart` | özet | **Öğretmenlerim** (`RoleScaffold` başlıklı detay; Task 8, 2026-08-19: Profil sekmesi "Öğretmenlerim" menü satırından bağlandı, artık orphan değil): **yalnızca bağlı öğretmen(ler)i** gösterir. Öğretmenler, güvenli öğrenci-kapsamlı derslerin (`GET /api/scheduling/students/{id}/lessons`, sahiplik `IStudentDirectory` ile doğrulanır) `teacherUserId` kümesinden türetilir; her biri için `GET /api/teachers/profiles/{userId}` ile profil çekilip **açılır-kapanır gradient hero kartı** gösterilir: varsayılan **yalnızca başlık** (navy→mavi degrade band: avatar + ad + doğrulama rozeti + başlık + branş pill'i + sağda aç/kapat oku); **oka/başlığa dokununca** gövde `AnimatedSize` ile açılır (deneyim/eğitim/ücret istatistik satırı + konum/format meta + "Hakkında" biyografi). Birden fazla öğretmen desteklenir (kart listesi + sayaç). Dersler burada listelenmez (Derslerim'de); Ödevler/Ders Notları/Mesajlar "yakında". |
| `/study/timer` | `study_timer_page.dart` (`StudyTimerCubit` + `TimerRecordsCubit`) | aktif seans | **K6 (2026-11-26):** `RoleScaffold` (rol başlığı 1D, `semanticTitle` "Çalışma kronometresi"; alt menü yok, uygulama içi geri düğmesi yok — sistem geri). Aktif seans yokken gövdenin üstünde alt çizgili iki sekme (`timer/timer_mode_tabs.dart`, `TimerMode.stopwatch/records`; sekme durumu sayfada, `IndexedStack` ile seçimler korunur; `onOpenRecords()` Kayıtlarım'ı açar — özetteki "Kayıtlarıma git" kullanır). Seans aktifken ya da özet açıkken sekmeler gizlenir; kadran/özet gövdenin tamamıdır. **Kronometre sekmesi** (`timer/timer_prep_view.dart`): (1) **Kaldığın yerden devam et** bandı — `listSessions`'tan **yalnız `Completed`** seanslar (devam eden, duraklatılmış ve iptal edilen seans hiçbir zaman önerilmez) içinden en yeni benzersiz ders/konu (en fazla 5 türetilir, ilki gösterilir); dokununca doğrudan aynı ders/konuyla `start` (katalog id'leri çözülür, `lessonId` yok); son seans yoksa gizli. (2) Gri segment **Programdan · Serbest · Elle gir** (`PrepSource`; varsayılan Programdan, takvimde yaklaşan ders yoksa Elle gir; geç gelen takvim yanıtı kullanıcının seçtiği segmenti ezmez). Programdan: `getStudentCalendar(now−1g…now+14g)` içinden henüz bitmemiş (`endAtUtc > şimdi`; dakikalar önce başlamış plan da dahil) en yakın 3 oluşum (başlangıca göre sıralı) radyo kart olarak (saat/gün kutusu: Bugün/Yarın/gün adı/"29 Kas"; alt satır `source == 'Teacher'` → "Özel ders" (öğretmen adı takvim yanıtında yok), `Self` → "Kendi planın"; seçili kart 2px lacivert kenar + dolu onay) + "{ders} konuları" çipleri (oluşum konusu + katalog konuları, çoklu seçim; seçililer `, ` ile tek `topic` olur; ilk konu katalogla `topicId`'ye çözülür; `lessonId` = oluşumun `entryId`'si). Serbest: bilgi kartı; `start` ders adı sabit `Serbest çalışma` (kayıtlı değer, dil bağımsız), konu/plan yok. Elle gir: Ders + Konu (isteğe bağlı) alanları; ders boşsa serbest çalışma olarak başlar. (3) **Hedef süre** −/+ (5'er dk, 5–180, varsayılan 45; `targetMinutes` olarak cubit'e). (4) 52px lacivert **Çalışmayı başlat**. `subject`/`topic`/`lessonId` query param'ı: programda eşleşen ders (önce `entryId`, sonra ders adı) varsa o kart + konu seçilir; yoksa Elle gir ön-doldurulur (plan bağı ders adı değişmediyse korunur). **Kayıtlarım sekmesi** (`timer/timer_records_view.dart` + `timer_records_cubit.dart`; API dışı hatada ham `toString()` yerine `krono_recordsError`/`krono_addFailed` yedek metni): kesik kenarlı **Unuttuğun bir çalışmayı ekle** → yerinde **Geçmişe süre ekle** formu (Ders zorunlu, Tarih — tarih seçici bugünden ileri gitmez, varsayılan dün; Süre −/+ 5'er dk 5–300, varsayılan 30; Vazgeç / Ekle) → `StudyRepository.createManualSession` (bugün için şimdiki an, geçmiş gün için o günün yerel öğleni UTC'ye çevrilerek gönderilir; backend `StudiedOnUtc > now+1dk`'yı reddeder). Altında son kayıtlar: `listSessions`'tan yalnız `Completed` (devam eden ve iptal edilen hariç — `study_history_page` ile aynı kural), en yeni 10; satır "ders · konu", "{Bugün|Dün|d MMMM} · Kronometre|Elle eklendi", süre. Özetteki **Kayıtlarıma git** listeyi yeniden yükler (yeni kayıt görünür). **Tüm geçmişi gör** → `context.push('/study/history?studentId=<id>')`. **Karar değişikliği:** 2026-08-19'daki "kronometrede ikinci bir manuel ekleme deneyimi yok, yalnız `/study/history`'ye yönlendir" kararı K6 ile kullanıcı onayıyla değişti — manuel ekleme kronometreye (Kayıtlarım) geri geldi; aynı backend ucu (`createManualSession`) kullanılır, ayrı yerel depo yoktur. **Çalışırken / Molada (K6, `timer/timer_running_view.dart`):** rol başlığının hemen altında (üst güvenli alan boşluğu eklenmez — başlık zaten karşılar; alt güvenli alan dolguya eklenir) kaydırılabilir gövde. Beyaz kart: üstte durum hapı (çalışırken "Çalışıyor · {ders · konu}" yeşil `successSurface`/`successText`, molada "Molada · …" `warningSurfaceStrong`/`warningText`; uzun ad kısalır) + sağ üstte 44px gri **×** (tooltip "Seansı iptal et"); 248px **60 çentikli kadran** (`timer/tick_dial.dart`: 6°'lik `Transform.rotate`, her 5. çentik 18px diğerleri 12px; dolu çentik = `filledTicks` = round(geçen/hedef × 60), en çok 60; çalışırken teal, molada turuncu, boş `#E5E7EB`; **animasyonsuz** — saniyelik yeniden çizim); ortada süre 44/800 (`formatClock`: 1 saatten kısa `MM:SS`, aksi `HH:MM:SS`; dar ekranda `FittedBox` ile küçülür), "hedef {n} dk", altında çalışırken kalan "{m} dk {s} sn kaldı" / "Hedefe ulaştın" (teal) ya da molada "Mola MM:SS" (`#9A5B00`). Çalışırken yuvarlak 64px **Mola ver** (`#EAF2FB`) + **Bitir** (`#127A5B`, beyaz); molada yalnız 76px lacivert **Devam et** (6px `#FFF3E0` hale) — Bitir'e yalnız devam edildikten sonra erişilir. İşlem sürerken (`isBusy`) düğmeler ve × devre dışı. Kartın altında **Toplam süre** (`TimerAccumulator.totalSeconds` = net + mola) ve **Mola** ("{n} kez · MM:SS") satırları. Sayaçlar cubit'te tek ticker: `elapsedSeconds` çalışırken, `breakSeconds` molada artar, `breakCount` her "Mola ver" ile +1. **Kilit ekranı eşitlemesi (2026-11-27):** ticker saniye saymaz; her tikte duvar saati çapasından (`_tickAnchor`, test için enjekte edilebilir `clock`) bu yana geçen tam saniyeleri ekler. `StudyTimerCubit` bir `WidgetsBindingObserver`dır: uygulama `resumed` olunca kilitte geçen süreyi hemen net süreye (çalışırken) ya da molaya (moladayken) işler — kadran, kalan süre ve özet telefonun kilitli kaldığı süreyi kaçırmaz. Hedef kalıcılığı ve başarısız bitir/iptal davranışı değişmedi. **Hedef süre kalıcılığı:** hedef sunucuda tutulmaz; `StudyTimerCubit.start` hedefi `SharedPreferences`'a `krono_target_<sessionId>` (int) yazar, `restore` devam eden seans için okur (uygulama yeniden açılınca kadran boş kalmaz), `complete`/`discard` anahtarı siler. Saklama en iyi çabadır: okuma/yazma hatası akışı durdurmaz; saklı değer yoksa hedef `null` → kadran boş, hedef/kalan satırları ve özetteki Hedef satırı gizli. **İptal (`timer/discard_confirm_sheet.dart`, `showDiscardConfirm`):** × tek dokunuşta seansı **silmez**; alttan onay açılır: "Seans iptal edilsin mi?" / "{n} dk'lık çalışma kaydedilmeyecek. Bunu geri alamazsın." (n = en az 1, yakın dakikaya yuvarlanmış net süre) / [Çalışmaya dön] (lacivert, birincil) [İptal et] (beyaz, `errorBorder` çerçeve, `#D32F2F` yazı). Yalnız "İptal et" `discard` çağırır; "Çalışmaya dön", dışarı dokunma ve sistem geri onayı kapatır, seans sürer. Başarılı iptalde "Seans iptal edildi" bildirimi, hazırlığa dönülür. **Özet (Bitir sonrası, `timer/timer_summary_view.dart`):** sekmesiz tam gövde; 56px yeşil onay dairesi + "Çalışma kaydedildi" + ders · konu; satırlar **Net çalışma** (800), **Toplam süre**, **Mola** ("{n} kez · MM:SS"), **Hedef** ("%{yüzde}" ya da yeşil "Ulaşıldı"; hedef yoksa satır yok) — değerler kronometrede canlı izlenen saniye hassas sürelerdir (sunucuya yalnız net süre kaydedilir, mola eklenmez). Özet otomatik kapanmaz; **Kayıtlarıma git** → `acknowledgeSummary` + Kayıtlarım sekmesi + `TimerRecordsCubit.load` (yeni kayıt listede). Açılışta devam eden seansı geri yükler. Saf hesaplar `timer/timer_math.dart` (`filledTicks`, `formatClock`, `targetPercent`) ve `TimerAccumulator` birim testlidir (`test/features/study/presentation/timer/timer_math_test.dart`, `timer_accumulator_test.dart`); görünüm testleri `timer_running_view_test.dart` (320×568 @1.5 TR/EN taşma dahil), kalıcılık `test/features/study/presentation/cubit/study_timer_cubit_test.dart`. |
| `/study/test` | `test_entry_page.dart` | form | Ders/konu/deneme adı/tür + toplam/doğru/yanlış/boş + süre; **canlı net önizleme**; `d+y+b=toplam` doğrulaması. |
| `/study/goals` | `study_goals_page.dart` | form | Günlük/haftalık/net hedef; veli & öğretmenle **paylaşım anahtarları** (çalışma/test ayrı). |
| `/study/history` | `study_history_page.dart` | sekmeler | Seanslar / Denemeler / Haftalık (gün-bazlı çubuk grafik + ders dağılımı) + **manuel seans** ekleme (bottom sheet). |
| `/study/achievements` | `achievements_page.dart` | vitrin | **R2 (2026-11-28):** üstte seçili rozet paneli (özet + 10 parçalı çubuk, madalyon, durum hapı, açıklama; kilitliyse kalan + ilerleme + Çalışmaya başla / Deneme gir), altında Tümü / Kazanılan / Yoldaki süzgeci ve 3 sütun vitrin. Giriş: Profil › rozet özeti. Ayrıntı §R2. |

## Navigasyon
- **Alt navigasyon (`StudentBottomNav`, 4 sekme — Task 1, 2026-08-19):** 🏠 Çalışma (`/student-home`) · 📚 Derslerim (`/student/lessons`) · 📊 Performans (`/student/performance`) · 👤 Profil (`/student/profile`). Keşfet sekmesi kaldırıldı (`student_discover_page.dart` silindi); `/student/discover` artık `/student/lessons`'a redirect'lenir. Eski rotalar redirect'lenir: `/student/tests`→`/student/performance`, `/student/calendar`→`/student/lessons`, `/student/studies`→`/student-home` (Task 3, 2026-07-21; sayfa silindi, içeriği Performans'a taşındı), `/student/more`→`/student/profile` (Task 6, 2026-07-21; sayfa silindi, "Diğer" hub'ı Profil'in Ayarlar menüsüne dağıtıldı). Sekme sayfaları `studentId`'yi bottom nav'dan almadığından `student_scope.dart` (`StudentScope.resolve`) ile oturumdan çözer (StudyHomeCubit ile aynı: M03 `by-user`, yoksa self-register).
- `student_home_page` "Hızlı erişim" ızgarasından (2×2 `StudyQuickAccessCard`) alt ekranlara gidilir: Derslerim/Performansım `context.go(...)` (bottom nav sekmeleriyle aynı rota, studentId gerekmez), Ödevlerim/Hedeflerim `context.push('<route>?studentId=<id>')`. Kronometre başlangıç formu ayrıca `subject`/`topic` query param'ı ile ön-doldurulabilir.
- Ortak sekme bileşenleri: `presentation/widgets/study_tab_widgets.dart` (StudyCard · StudyStatTile · StudySectionHeader · StudySessionTile · StudyQuickAccessCard · StudyProgressBar · StudyIconChip · StudyPressable — Task 2/3).
- **Başlık/geri (2026-11-26):** tüm öğrenci ekranları (K6 ile Kronometre dahil) `RoleScaffold` kullanır — lacivert rol başlığı (foto, ad, sınıf/rol hapları, bildirim zili); `AppBar`/`AppPageHeader` yok. İtilen ekranlarda uygulama içi geri düğmesi yoktur, sistem geri tuşu/hareketi kullanılır; `TabBar` (Geçmiş) gövdenin üstündedir; Öğretmenlerim'in "Kodla katıl" eylemi başlıkta. Profil düzenleme kaydı sonrası başlık profili (`HeaderProfileCubit`) yenilenir.
- `app_router.dart`: `Student` (öğretmen değil) → `/student-home`; öğretmene özel ekranlara düşerse geri alınır.

## İlgili
- Teknik modül → [`../modules/m08_study.md`](../modules/m08_study.md) · Rol → [`../roles/ogrenci.md`](../roles/ogrenci.md)

---
*Öğrenci Bireysel Çalışma Ekranları | Güncelleme: 2026-11-26 (K6 Kronometre hazırlık + Kayıtlarım + çalışırken/mola/onaylı iptal/özet, hedef süre kalıcılığı; Ç7 Çalışma gövdesi; RoleScaffold başlık/geri) · 2026-11-17 (M04-2/M08-1: özel ders çakışması uyarısı) · 2026-08-19*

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

Güncelleme: 2026-11-27 — Kronometre kilit ekranı sonrası duvar saatiyle eşitleme; Çalışma ana sayfası kronometreden dönünce yenilenir; Programdan listesi süren planı da gösterir; Kayıtlarım yerelleştirilmiş hata yedeği.

## R2 — Rozetler (2026-11-28)

Kaynak: spec `docs/superpowers/specs/2026-11-28-rozetler-r2-design.md`, plan `docs/superpowers/plans/2026-11-28-rozetler-r2.md`; tasarım ana tuvalde `Achievements.dc.html`.

- **Yapı:** `pages/achievements_page.dart` (yükleme + seçim + süzgeç; hata → "Tekrar dene"), `achievements/achievement_spotlight.dart` (üst panel), `achievement_tile.dart` (vitrin kutusu), `achievement_medal.dart` (madalyon; tür rengi `badgeColors`, ikon `badgeIcon`), saf hesaplar `achievement_logic.dart` (`badgeKindOf`, `badgePercent`, `badgeRemaining`, `earnedToday`, `defaultSpotlight`), metinler `achievement_format.dart` (`badgeHow`, `badgeLeft`, `badgeAmount`). Metinler `badge_*` ARB anahtarlarında (tr/en).
- **Panel:** "{kazanılan} / {toplam} rozet kazandın" + 10 parçalı çubuk; seçili rozetin 76px madalyonu, adı, hapı ("Yeni · Bugün kazandın" / "Kazanıldı · 18 Eylül" / "Kilitli · %61") ve açıklaması. Kazanılmışta sunucu açıklaması; kilitlide tür + eşikten üretilen "nasıl" + kalan ("Toplam 50 saat çalış. 19 sa 20 dk daha."; seride "Seri bozulursa sayaç sıfırdan başlar."), ilerleme çubuğu, "30 sa 40 dk / 50 sa" ve düğme: `TestPerformance` → **Deneme gir** (`/study/test`), diğerleri → **Çalışmaya başla** (`/study/timer`); dönünce rozetler yenilenir. Açılışta en yeni kazanılan rozet seçilir; hiç yoksa ilerlemesi en yüksek kilitli. Eşiği 1 olan rozette kalan eklenmez ("İlk denemeni gir." yeterli). Kronometre/deneme dönüşündeki yenileme sürerken ya da başarısız olursa son liste görünmeye devam eder.
- **Süzgeç + vitrin:** Tümü (n) · Kazanılan (n) · Yoldaki (n); 3 sütun kutucuk (68px madalyon, kilitlide tür renginde ilerleme halkası + kilit, ad, kısa tarih / "Bugün" / "%61"; bugün kazanılanda "Yeni"). Seçili kutu 2px lacivert kenar.
- **Tür renkleri:** Streak `warningSurfaceStrong`/`warningText`, StudyTime `tealSurface`/`tealText`, Consistency `primaryLight`/`primary`, TestPerformance `purpleSurface`/`purpleText`; kilitli `tabBackground` + `textSecondary`. Yüzde kilitlide en çok %99.
- **Mock:** rozet kategorileri sunucu adlarına çekildi (`Consistency`, `Streak`, `StudyTime`).
- **Testler:** `test/features/study/presentation/achievements/{achievement_logic,achievements_page}_test.dart` (320 genişlik + 1,5 yazı ölçeği dahil).

*Güncelleme: 2026-11-28 — R2 Rozetler.*

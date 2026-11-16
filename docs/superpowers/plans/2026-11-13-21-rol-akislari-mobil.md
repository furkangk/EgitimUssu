# P21 — Üç Rolün Bağ ve Günlük Akışları (Mobil) — Hafif Plan 🅻

> **Hafif plan:** Görevler, kapsadığı maddeler ve kabul kriterleri yazılıdır; adım adım `Files/Interfaces/Steps` **yoktur**. `/devam` bu plana geldiğinde **önce Task 0'ı** yürütür: planı kodu okuyarak 2026-09-02 plan biçiminde ayrıntılandırır, commit'ler, sonra Task 1'e geçer.

**Goal:** Backend'de hazır olan ama mobilde ekranı olmayan akışları tamamlamak: öğretmen öğrencisini ve velisini gerçekten davet edebilsin, veli çocuğunu kodla bağlayabilsin, öğrenci veli bağını onaylayabilsin, takvim ve ödeme mutabakatı mobilde yapılabilsin, hesap silinebilsin.

**Spec:** [`specs/2026-11-13-olgunlastirma-master-design.md`](../specs/2026-11-13-olgunlastirma-master-design.md) §5.3. **Kaynak:** rapor §2.1–2.3, N-61, N-66, §4 (4, 5, 7, 8, 9).
**Dal:** `feat/p21-rol-akislari` · **Ön koşul:** P15 (yeni kod biçimi, erişim), P17 (kapsam API'si), P18 (para/idempotency), P20 (rota tablosu).

## Global Constraints

- Yeni/değişen her ekran: ARB, widget testi, `doc/pages/<ekran>.md` + `00_pages_index.md`.
- Davet kodları K-24 biçiminde gösterilir/girilir (8 karakter, büyük harf, karışmayan alfabe); paylaşım `share_plus` ile.
- Para girişleri `Money.parseTr` (P18 T4); yazma çağrıları `idempotent: true`.
- **Görsel referans (2026-11-14):** [ekran taslakları tuvali](https://claude.ai/artifact/6e7YYdH63gdDy8yeQFf77Q) — 54 ekran, design system'e göre. Çelişkide **özellik ve alanlar koddan**, görsel dil taslaktan alınır; taslağın koddan saptığı yerler (ör. veli "Çocuk bağla" satır içi davet kodu kartı, sohbette karşı tarafın adı) öneridir, Task 0'da kapsama alınıp alınmayacağı yazılır.
- **Kullanıcı onaylı taslak önerileri (2026-11-14) — Task 0 bunları bir göreve yerleştirir:** (a) **O15 Diğer:** menüye "Ödevler" satırı (bugün yalnız panelden erişiliyor); (b) **O03 Öğrenci detayı:** Yeni Ders / Ödeme Ekle / Mesaj gönder aksiyonları profil kartının hemen altında; (c) K-30 (Task 4). Koda gömülü sahte puan/yorum/aktif öğrenci sayıları P20 Task 1'de kaldırılır.

---

### Task 0: Planı ayrıntılandır
- [ ] Her görev için ilgili backend uçlarını (`src/Modules/*/API/*Module.cs`) ve mevcut mobil ekranları oku; `Files/Interfaces/Steps` yaz; commit `docs(plan): P21 ayrintilandirildi`.

### Task 1: Öğretmen daveti gerçek uca (N-61, rapor 2.1-1)
- `students_page.dart` `_submitInvite` → öğrenci için `POST .../invite`, veli için `POST .../parent-invite`; kod + paylaş sayfası; bekleyen davetler listesi ve yeniden gönder/iptal.
- **Kabul:** davet üretildi → kod ekranda + paylaşılabilir; sahte snackbar yok; davet süresi görünür.

### Task 2: Öğrenci "Velim" + profil kutucukları (rapor 2.2-1, 2.2-2, §4-4)
- Bekleyen veli taleplerini onayla/reddet; onaylı velileri listele/kaldır; kendi veli davet kodunu üret/paylaş.
- Profil kutucukları gerçek ekranlara: profil düzenle, bildirim tercihleri, gizlilik, Aboneliğim (`/membership`), hesap; `_isPremium` sabiti kaldırılır (`MembershipCubit`'ten okunur).
- **Kabul:** veli talebi öğrenci tarafından onaylanınca veli panosu dolar; profilde "yakında" kalmaz.

### Task 3: Veli — kodla katılım ve hesap girişleri (rapor 2.3-1, 2.3-2, §4-4)
- `parent_children_page.dart` GUID alanı → **davet kodu** alanı (`claim-invite`); bekleyen bağlar için durum açıklaması ("Öğrencinin onayı bekleniyor").
- **Tasarım (kullanıcı onaylı 2026-11-14, taslak V02):** "Çocuk bağla" FAB + sheet yerine liste üstünde **satır içi davet kodu kartı** (8 karakter, K-24 biçimi, tek alan + "Bağla" düğmesi).
- Veli profilinde: mesajlar, bildirim gelen kutusu, bildirim tercihleri, gizlilik, cihaz oturumları, üyelik, hesap silme.
- **Kabul:** veli kodu girer → bağ **anında onaylı**, panoda çocuk görünür; hiçbir ekranda GUID istenmez.

### Task 4: Öğretmen takvim işlemleri (rapor 2.1-3, §4-7)
- **K-30 (kullanıcı onaylı 2026-11-14):** öğretmen alt menüsü 6 → 5 sekme — Ana sayfa · Program · Öğrenciler · Finans · Diğer; "Program" Takvim ve Dersler'i `Takvim | Dersler` bölümlü seçiciyle birleştirir (taslak O04/O08). Derin bağlantılar `/scheduling` ve `/lesson-sessions` çalışmaya devam eder.
- Tatil bloğu oluştur/listele/sil (P16 T4 çakışma uyarısıyla); öğrenci erteleme talepleri gelen kutusu (kabul/ret, oluşum bazlı — P17 T1); online ders linkine dokununca `url_launcher` ile açılır (kopyala ikincil).
- **Öğretmenin ders ertelemesi** — *2026-11-15 eklendi (P17 T1 devri):* mobil `/reschedule`'ı **hiç çağırmıyor**; repository + cubit metodu ve ekran girişi yazılır. Tekrarlı derste önce `showOccurrenceScopeSheet` (P17 T1, ARB'li), yük `scope` + **orijinal** `occurrenceStartAtUtc` (`LessonSchedule.occurrenceKeyUtc`) + `allowTimeOffOverride`; 409'lar `code` ile ayrılır (`teacher_conflict` / `time_off_conflict` → "Yine de ertele" — Öğrenilenler #224 d). Cubit birleştirmesi `id` ile değil oluşum anahtarıyla (P17 T5 notu).
- **Kabul:** tatil bloğu takvimde görünür ve içine ders açmak uyarı verir; talep kabulü yalnız o oluşumu taşır.

### Task 5: Ödeme mutabakatı (rapor 2.1-4, 2.3-3)
- Veli: borçlu kayıtta "Ödedim" beyanı (tutar varsayılan kalan bakiye).
- Öğretmen: bekleyen beyanlar → onay/ret; öğrenci bazlı ders ücreti (`/rate`); arşivlenmiş öğrenciyi geri al.
- **Kabul:** beyan onayı tahsilat hareketi üretir (P18 T2); öğrenci ücreti yeni ders ücret kaydına yansır.

### Task 6: Öğrenci erteleme/iptal talebi (rapor 2.2-3)
- Ders detayında "Erteleme iste" (önerilen yeni zaman + not) ve talep durumu.
- **Kabul:** talep öğretmenin gelen kutusuna düşer; aynı oluşuma ikinci talep engellenir (P17 T5).

### Task 7: Hesap ekranı + hesap silme + rıza (N-66, P-05 kısmi, §4-9)
- `account_info_page.dart` sahte satırları kaldırılır; gerçek veriler (`/api/identity/me`, oturumlar); şifre değiştir; **hesap silme talebi** + bekleme süresi + iptal.
- Backend: `ConsentRecord` (kullanıcı, metin türü, sürüm, zaman, kanal) + `POST /api/identity/consents`; kayıt akışında aydınlatma metni + açık rıza onay kutuları (metin içerikleri `doc/legal/` taslağından, sürüm `v0-taslak`).
- **Kabul:** App Store 5.1.1(v) / Play hesap silme kuralı: uygulama içinden silme başlatılabilir; kayıt sırasında rıza alınmadan hesap açılmaz.

### Task 8: Sohbet adları ve veli sohbet başlatma (rapor 2.3-4)
- `ConversationSummaryResponse`'a karşı tarafın görünen adı (Identity/Students sözleşmesiyle); veli, onaylı çocuğunun özel öğretmenleriyle sohbet başlatabilir.
- **Tasarım (kullanıcı onaylı 2026-11-14, taslak G01/G02/G03):** satırda ve sohbet başlığında baş harfli avatar + **ad**, altında rol etiketi (Öğrenci / Veli / Öğretmen); salt-okunur ve engelli sohbet rozetleri (G01), salt-okunur sohbette yazma alanı yerine kilitli bilgi kutusu (G03, #198).
- **Kabul:** gelen kutusunda isimsiz satır yok.

### Task 9: Kapanış — üç rol senaryosu + doküman çelişkileri
- Mobil entegrasyon testi (fake repository) + gerçek cihaz turu: öğretmen davet → öğrenci katılır → veli kodla bağlanır → öğrenci onaylar → ders → ödedim → onay.
- `roles/veli.md` (ödedim, çalışma durumu tutarlılığı — §4-5), `roles/ogretmen.md` (online link — §4-7), parite dokümanı R-10/R-11 notu (§4-8), `doc/legal/00_legal_index.md` (§4-9).

## 16 Kasım 2026 — Kullanıcının PDF tasarım incelemesi ✅

Kullanıcı doğrudan ekran taslaklarının kontrolünü ve projedeki uyumsuzlukların düzeltilmesini istedi. Bu ek iş P21 Task 0 veya backend akışlarını tamamlandı saymaz.

**Files:** `mobile/lib/core/theme/app_theme.dart`, `mobile/pubspec.yaml`, `mobile/assets/fonts/inter/*`, `mobile/lib/shared/widgets/{app_bottom_nav,teacher_program_shell,state_views}.dart`, `mobile/lib/core/routing/app_router.dart`, `mobile/lib/features/scheduling/presentation/pages/scheduling_page.dart`, `mobile/lib/features/lesson_sessions/presentation/pages/lesson_sessions_page.dart`, `mobile/lib/features/more/presentation/pages/more_page.dart`, `mobile/lib/features/students/presentation/pages/student_detail_page.dart`, `mobile/lib/l10n/app_{tr,en}.arb`, ilgili `mobile/test/shared/*`, `mobile/test/core/routing/*`, `mobile/test/features/students/*`, `mobile/test/features/more/*`; `doc/architecture/{design_system,widgets,ux_rules}.md`, `doc/pages/{scheduling,lesson_sessions_list,more,students_detail,00_pages_index}.md`, `docs/superpowers/ILERLEME.md`.

**Interfaces:** Backend/depo arayüzleri değişmez. Program kabuğu mevcut `/scheduling` ve `/lesson-sessions` rotalarını durumlarını koruyarak birleştirir. Ekranlar bağımsız test/kullanımı koruyan `embedded` parametresi alır. Öğrenci hızlı eylemleri mevcut işlevleri çağırır.

**Steps:** PDF'nin 55 sayfasını görsel olarak incele; mevcut kodla farkları ayır. Önce navigasyon/yerleşim regresyonlarını kırmızı gör; ortak tema ve lisanslı Inter varlığını bağla; beş sekmeli menü ve Program geçişini uygula; Ödevler girişini ve öğrenci eylemlerini düzenle. Flutter test/analyze ve ilgili widget görüntülerini kontrol et. Proje doğrulama komutlarını çalıştır. Sonuçları ve desteklenmeyen PDF önerilerini kaydet.

Güncelleme: 2026-11-16

**Ek bulgular:** Gerçek widget görüntülerinde hızlı işlem metinleri kesiliyordu; ikon/metin dikey düzene geçirildi. Diğer profil özeti kompaktlaştırıldı; boş ödeme metriği `—` oldu. Boş ders filtresi açıklaması ve yükleme hatasından tekrar deneme eklendi (`ErrorStateView.retryLabel` geriye uyumlu isteğe bağlı alan). `?create=1` sağlayıcı hatası kırmızı testle kanıtlanıp giderildi. Rol izin envanteri testi yeni kabuk içindeki rotaları da özyinelemeli tarar.

**P21 devri:** Taslak O15 Ödevler girişi, O03 hızlı işlemler ve K-30'un beşli menü/Program görünümü bu ek işte uygulandı. T4'ün tatil, erteleme ve toplantı bağlantısı işleri açık; Task0 plan ayrıntılandırması ve diğer görevler tamamlandı sayılmaz.

**Doğrulama:** 546 Flutter testi ve `flutter analyze --fatal-infos` temiz; Release derlemesi 0 uyarı/0 hata; Docker ile 19 mimari + 1312 birim + 214 integration testi, 0 başarısız/0 atlanan. Gerçek widget görüntüleri tr/en ve 320/390 genişlikte incelendi; karşılaştırma raporu `output/design-review/review.html` (yerel, gitignore). Fiziksel cihazda tüm akışlar doğrulanmadı.

## 16 Kasım 2026 — Tüm sayfalarda yerleşim onarımı ✅

Kullanıcının “bozuk sayfaların hepsini düzelt” talebi: mevcut üç rol ve kimlik ekranlarında genişletilmiş görsel/etkileşim taraması. Önceki dört ekranla sınırlı değildir. Yeni ürün akışları veya ertelenmiş yayın/ödeme entegrasyonu bu görsel onarımın kapsamı değildir.

**Files:** İnceleme: `mobile/lib/features/*/presentation/pages/*.dart`, bağlı widget'lar ve ortak `mobile/lib/shared/widgets/*.dart`; gerçek rota kaydı `mobile/lib/core/routing/app_router.dart`. Regresyon matrisi `mobile/test/shared/all_pages_layout_test.dart`, test verisi `mobile/test/helpers/screen_audit_fixture.dart`. Kanıtlanan sorunların dosyaları onarım öncesi burada kaydedilir. İlgili `doc/pages/*.md`, `doc/architecture/{widgets,ux_rules,accessibility}.md`, `docs/superpowers/ILERLEME.md`.

**Interfaces:** Üretim depo/API sözleşmeleri korunur; test verisi yalnız testte kullanılır. Ekranlar gerçek tema/font/yerelleştirmeyle çizilir.

**Steps:** Tüm ürün rotalarını envanterle; dolu veriyle normal/dar/büyük yazı ekran testlerini çalıştırıp hataları kırmızı gör; hata kaynaklarını düzelt; görüntüleri incele; menü/sekme/form erişimini doğrula; tam Flutter ve Docker testlerini çalıştır; doküman ve ilerleme kaydını güncelle.

**Kırmızı testle doğrulanan onarım dosyaları:** `mobile/lib/features/dashboard/presentation/pages/dashboard_page.dart`, `mobile/lib/features/assignments/presentation/pages/assignments_page.dart`, `mobile/lib/features/study/presentation/widgets/study_tab_widgets.dart`, `mobile/lib/features/study/presentation/pages/student_teacher_page.dart`, `mobile/lib/features/study/presentation/pages/study_timer_page.dart`, `mobile/lib/features/study/presentation/pages/subject_catalog_page.dart`, `mobile/lib/features/lesson_sessions/presentation/pages/lesson_detail_page.dart`, `mobile/lib/features/payments/presentation/pages/payment_form_page.dart`, `mobile/lib/features/parent/presentation/pages/parent_profile_page.dart`, `mobile/lib/features/settings/presentation/widgets/settings_widgets.dart`, `mobile/lib/features/parent/presentation/widgets/parent_widgets.dart`.

**Görsel turda ek doğrulanan kapsam:** `mobile/lib/core/theme/app_theme.dart`, `mobile/lib/features/auth/presentation/pages/welcome_page.dart`, `mobile/lib/features/lesson_sessions/presentation/pages/{lesson_detail_page,lesson_note_view_page}.dart`, `mobile/lib/features/assignments/presentation/pages/assignment_follow_up_page.dart`, `mobile/lib/l10n/app_{tr,en}.arb`; `mobile/test/shared/all_pages_behavior_test.dart`. Açılış fallback açıklaması üstteki metinle çakışıyor, bazı FAB etiketleri arka planla aynı renk. Ders detayında sabit örnek not/ödev/ödemeler, kozmetik not kaydetme ve demo oturum bağlantısı bulundu. Gerçek ders oluşumuna ait kayıtlar okunacak; not/ödev mevcut tamamlanmış oturum kimliğiyle açılacak. Boş/eksik bağlantı örnek içerik üretmeyecek.

**Ek yerleşim dosyaları:** `mobile/lib/shared/widgets/adaptive_card_grid.dart`, `mobile/lib/features/study/presentation/pages/{student_home_page,student_tests_page,student_lesson_detail_page}.dart`, `mobile/lib/features/parent/presentation/pages/parent_home_page.dart`; son görsel turda para birimi kesilen metrik için `mobile/lib/features/students/presentation/pages/student_detail_page.dart`. Kaynak kart düzeni korunarak metin sarması ve dar ekranda sütun sayısı uyarlanır.

**Son kod incelemesi — oluşum sözleşmesi:** Sunucu yanıtı zaten `occurrenceStartAtUtc` taşır; mobil model bunu düşürüyordu. `mobile/lib/features/lesson_sessions/domain/{lesson_session_contracts,scheduled_session_completion}.dart`, `data/models/lesson_session_model.dart`, `data/repositories/lesson_session_repository_impl.dart` kapsama eklendi. Geriye uyumlu isteğe bağlı model alanı korunur; repository metot imzaları/backend değişmez. Ertelenmiş dersin orijinal anahtar eşleşmesi ve JSON dönüşümü kırmızı testle doğrulanır.

**Doküman kapsamı:** `doc/modules/{00_genel_bakis,m05_lesson_sessions,m06_assignments,m07_payments,m08_study,m09_parents,m15_settings}.md`, `doc/architecture/mobile_flutter.md` ve yukarıda listelenen sayfa/mimari belgeleri.

**Doğrulama:** İlk yerleşim ve davranış regresyonları gerçek RED→GREEN. Son **729 Flutter testi**, fatal-infos temiz. **57 rota × 3 koşul = 171 görünüm** gerçek Inter fontuyla çizdirildi; başlangıç/orta/son kaydırma konumları kontrol edildi. Son oluşum JSON/erteleme regresyonları dahil 12 davranış testi yeşil. Docker **19 mimari + 1312 birim + 214 integration**, 0 başarısız/0 atlanan; Release derlemesi 0 uyarı/0 hata. Doc health yeni bulgu yok (mevcut 1 YELLOW + 1 BLUE). Yerel rapor `output/page-audit/review.html`; fiziksel cihaz turu yapılmadı. P21 Task0/diğer görevler açık kalır.

**Commit:** `fix(mobile): tum ekranlarda yerlesim ve ders baglantilarini onar`.

## 16 Kasım 2026 — Kullanıcının canlı uygulama kontrolü ✅

Kullanıcı ekranları kendimin kontrol etmesini istedi; macOS uygulamasında giriş bağlantı hatasını ayrıca bildirdi. Yerel API test hesaplarıyla 200 dönerken uygulama sandbox ağ istemcisi izni içermiyor.

**Files:** `mobile/macos/Runner/{DebugProfile,Release}.entitlements`; gerekirse girişte doğrulanan macOS saklama yapılandırması; `doc/architecture/mobile_flutter.md`, `docs/superpowers/ILERLEME.md`. Oluşabilecek diğer gerçek ekran hataları önce burada kaydedilir.

**Interfaces:** Backend/depo API sözleşmeleri değişmez. Mevcut macOS uygulamasının API bağlantısı için ağ istemcisi yetkisi eklenir; sandbox kapatılmaz. Test sunucusu yalnız 127.0.0.1 üzerinde, InMemory ve açıkça demo hesaplarla çalışır.

**Steps:** Gerçek uygulamada bağlantı hatasını doğrula (RED); yerel API sağlık/girişini bağımsız doğrula; gerekli uygulama yetkisini düzelt; yeniden derleyip gerçek UI ile öğretmen/öğrenci/veli girişi ve temel gezinmeyi kontrol et. Cihaz yoksa gerçek cihaz diye raporlama. Kalıcı değişiklik varsa proje doğrulamalarını ve belge kaydını tamamla.

**Canlı girişte doğrulanan ek kapsam:** `mobile/lib/core/storage/token_storage.dart`, `mobile/lib/core/network/api_client.dart`, `mobile/lib/features/auth/data/repositories/auth_repository_impl.dart`, `mobile/test/features/auth/data/auth_repository_impl_test.dart`, `mobile/test/core/network/token_storage_failure_test.dart`. İlk web girişinde iki token paralel yazılırken güvenli depolama paketi iki farklı AES anahtarı oluşturabiliyor; takip eden okumalar `OperationError` ile kalıyor. Token yazımı sıralanır, interceptor depolama hatasını sonlandırılmış isteğe dönüştürür. macOS geliştirme sertifikası bulunmadığı için debug/profile derlemede sistem login Keychain kullanılır; release Data Protection Keychain ve gerekli entitlement korunur. Düz metin saklama eklenmez.

**Ek doğrulama:** Bozuk eski token yeni giriş isteğini engellememeli; anonim login/register mevcut bearer depolamasını okumaz. Bu durum da RED→GREEN regresyonla kapsanır. Belge kapsamı `doc/modules/{m01_identity,00_genel_bakis}.md` ile tamamlanır.

**Canlı öğrenci 403 onarımı:** `src/Modules/Assignments/Application/{AssignmentFeatures,AssignmentPolicies,AssignmentStudentFeatures}.cs`, `tests/Unit/AssignmentStudentOwnershipTests.cs`, `doc/modules/m06_assignments.md`. Öğrenci profil kimliği kullanıcı kimliğine eşit değildir. Mevcut `IStudentDirectory.GetOwnerUserIdAsync` ile sahiplik doğrulanır; liste handler'ı da aynı kısıtı bağımsız uygular. Yalnız Student rolü kendi profiline erişir; başka öğrenci, bağlı olmayan profil ve veli genel ödev servisine alınmaz. Öğrenci tamamla/teslim/ek okuma da aynı sahiplik düzeltmesini kullanır. Tüm constructor çağrıları arandı; doğrudan test kurucusu yok, DI sözleşmesi kayıtlıdır. Backend Release ve Docker tam paket tekrar çalıştırılacak.

**Integration fixture düzeltmesi:** `tests/Integration/RealKeysetPaginationTests.cs` ödevleri StudentProfile olmadan ve StudentId=UserId yazarak eski hatayı gizliyordu. Gerçek ayrı profil kaydı eklenir; mevcut sayfalama/başka hesap engelleme assertions korunur.

`tests/Integration/RealAssignmentSubmissionTests.cs` aynı eksik profil varsayımına sahipti; teslim/anonimleştirme senaryoları ayrı gerçek StudentProfile kimliğiyle güncellenir. Başarı, yarış kaybedeni, yabancı kullanıcı engeli ve dosya sürümü beklentileri korunur.

**Canlı kanıt:** macOS öğretmen giriş/panel, öğrenci listesi/detayı ve finans; macOS veli giriş/gelişim; Chrome 390×844 öğrenci giriş/dersler/performans/ödevler. Öğrenci demo ödevi gerçek API üzerinden tamamlandı; ekran `output/live-login-review/student-assignments.jpg`. Üç hesabın HTTP login'i 200; `/health/ready` Healthy (yerel Redis çalışıyor). Fiziksel cihaz bağlı değil. İlk kontrolde Simulator.app bulunamadı; takip eden kullanıcı talebinde simülatörün Xcode Device Hub içine taşındığı doğrulandı. Bu makinenin SDK'sı için macOS derlemesinde yalnız geçici `/tmp/egitimussu-live-macos.xcconfig` ile deployment target 12 kullanıldı; otomatik Xcode/lock değişiklikleri geri alındı. İmzalı Release macOS uygulaması test edilmedi.

- [x] Canlı bağlantı ve depolama hatalarını yeniden üret ve düzelt.
- [x] Üç rol ile giriş, temel gezinme ve öğrenci ödev tamamlama kontrolü.
- [x] 3 Flutter regresyonu RED→GREEN; tam 732 Flutter/fatal-infos temiz.
- [x] Öğrenci sahiplik regresyonu: 6 birim testi, ayrı profil kimlikli gerçek integration verisi.

**Commit:** `fix(auth): canli giris ve ogrenci odev erisimini onar`. P21 Task0 başlamadı.

**Son doğrulama:** 732 Flutter testi, fatal-infos temiz. Release 0 uyarı/0 hata. Docker tam paket 19 mimari + 1318 birim + 214 integration = 1551 test; 0 başarısız, 0 atlanan, exit 0. Başlangıçtaki bilinen DispatcherCacheTests aralıklı hatası sonraki tam koşumda yok; 4 eski integration fixture StudentId=UserId varsayımı düzeltilerek tümü geçti. Doc health yeni bulgu yok (mevcut 1 YELLOW + 1 BLUE).

**16 Kasım takip — emülatörde başlatma:** `/Applications/Xcode.app/Contents/Applications/DeviceHub.app` üzerinden kayıtlı iPhone 17 Pro (iOS 26.5, `118838E4-6161-49B7-B8D4-53C8D55E6FB2`) açıldı. `XCODE_XCCONFIG_FILE=/tmp/egitimussu-live-ios.xcconfig` (`IPHONEOS_DEPLOYMENT_TARGET = 15.0`) ile `flutter run -d 118838E4-6161-49B7-B8D4-53C8D55E6FB2 --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:5296` başarılı; açılış ekranı Device Hub içinde görüldü. API Healthy. Uygulama/emülatör açık bırakıldı; otomatik Podfile.lock değişikliği geri alındı. Üretim kodu değişmedi, test paketleri tekrarlanmadı; fiziksel cihaz kanıtı değildir.

## 16 Kasım 2026 — Öğrenci ders detayında 403 onarımı ✅

Kullanıcı iPhone simülatöründe öğrenci ders kartına dokunduğunda detay açılamadığını bildirdi; gerçek UI “Bu işlemi yapma yetkiniz yok” ile doğrulandı. Liste öğrencinin profil sahipliğine bakarken tek ders GET yalnız öğretmen/Admin kabul ediyor.

**Files:** `src/Modules/Scheduling/Application/LessonSchedulePolicies.cs`, `tests/Integration/RealCrossTenantAccessTests.cs`, `doc/modules/{m04_scheduling,00_genel_bakis}.md`, `doc/pages/study_student.md`, `doc/roles/ogrenci.md`, `docs/superpowers/ILERLEME.md`. Constructor adı tarandı; Release derlemesi `WriteEndpointLinkAuthorizationTests` içindeki hedef türden çıkarılan `new(...)` çağrısını ortaya çıkardı.

**Interfaces:** Var olan `IStudentDirectory.GetOwnerUserIdAsync` eklenir. Yalnız GET okuma yetkisi Student rolü + dersin gerçek StudentProfile sahibine açılır; başka öğrenci, veli, yabancı öğretmen ve anonim ret; öğretmen yazma uçları değişmez. Hem öğretmenli hem öğretmensiz ders için geçerli. HTTP yolu/gövdesi değişmez.

**Steps:** Derlenen constructor imzası; gerçek Postgres HTTP pozitif/negatif ve salt okuma regresyonu RED; en küçük yetki düzeltmesi GREEN; Release/Docker tam paket; yerel API yeniden başlatıp iPhone simülatöründe ders detayını aç; aynı commit belgeler ve ayrı ilerleme kaydı. P21 Task0 başlamaz.

**Files eklemesi:** `tests/Unit/WriteEndpointLinkAuthorizationTests.cs` hedef türden çıkarılan kurucusuna mevcut `FakeStudentDirectory` geçirilir; öğretmen yazma regresyonları korunur.

**Doğrulama:** Öğretmenli/öğretmensiz ders için 2 gerçek Postgres HTTP regresyonu 403 RED→200 GREEN; yabancı öğrenci/öğretmen, veli ve anonim erişimi ile öğrenci iptal/silme reddi korundu. Release `-warnaserror` 0 uyarı/0 hata; Docker tam paket **19 mimari + 1318 birim + 216 integration = 1553**, 0 başarısız/0 atlanan, exit 0. Yerel API yeni Release ile yeniden başlatıldı, öğrenci hesabıyla iPhone 17 Pro simülatöründe 9 Kasım Matematik ders detayı açıldı ve açık bırakıldı. Mobil kod değişmediği için Flutter paketleri tekrar çalıştırılmadı. Doc health yeni bulgu yok (mevcut 1 YELLOW + 1 BLUE).

**Commit:** `fix(scheduling): ogrencinin kendi ders detayini acmasini sagla`.

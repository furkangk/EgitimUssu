---
title: "Mobil Mimari & UI — Flutter"
summary: "Flutter uygulamasının mimarisi (katmanlar, state, DI, routing, ağ) ve görsel UI rehberi (20 ekran); öğretmen/öğrenci/veli rollerini kapsar"
tags: [mimari, mobile, flutter]
authority: code
code_refs:
  - mobile/lib/**
updated: 2026-12-03
---

# 📱 Mobil Mimari & UI — Flutter

> **Kapsam:** Flutter uygulamasının (`mobile/`) hem **mimarisi** (katmanlar, state yönetimi, DI, routing, ağ) hem
> **görsel UI rehberi** (tasarım uygulaması + 20 ekran). Eski `tutormatch_flutter_ui_design.md` bu dosyada toplandı.
> Mimari kısımlar **koddan doğrulanmıştır.**
>
> **Otorite:** Görsel token'lar → [`design_system.md`](design_system.md) (çelişkide o esas). Gerçek domain/endpoint →
> [`../modules/00_genel_bakis.md`](../modules/00_genel_bakis.md). Kanonik değerler → [`../INDEX.md`](../INDEX.md) §0.
> App **üç rolü de** kapsar: öğretmen (`/dashboard`), **öğrenci** (`features/study` → `/student-home` + çalışma zamanlayıcı/test/hedef/geçmiş/başarımlar) ve **veli** (`features/parent` → `/parent`). Rol bazlı yönlendirme `app_router` redirect'inde (2026-07: öğrenci/veli deneyimleri uygulandı; eski "planlanan" notu geçersiz).
>
> **Güncelleme:** 2026-11-17 (P15 T7 / N-63, N-67: `TokenRefreshInterceptor` tek uçuş + token değiştiyse yenilemeden tekrar + çıkış yalnız refresh 400/401'de; `AuthRepositoryImpl.refreshSession` tekilleştirme, `restoreSession` ağ hatasında oturumu korur) · 2026-10-16 (token yenileme sonrası tekrar isteği: yapılandırılmış taşıma katmanı korunur, multipart gövdesi klonlanır, 401 dışındaki tekrar hataları oturumu düşürmez).

---

## İçindekiler

**Mimari:** §1 Yaklaşım · §2 Klasör · §3 Katmanlar · §4 State (Bloc/Cubit) · §5 DI · §6 Routing · §7 Ağ/Config · §8 Feature↔Modül · §9 Rol navigasyonu · §10 Paketler
**Tasarım:** §11 Tasarım sistemi · §12 Ortak widget'lar · §13 Ekran-ekran tasarım (20) · §14 Veri modelleri · §15 Responsive/Erişilebilirlik · §16 Animasyon · §17 Kodlama standartları

---

# BÖLÜM A — MİMARİ

## 1. Genel Yaklaşım

Feature-based **Clean Architecture**. Her özellik (feature) kendi `data / domain / presentation` katmanlarını içerir;
özellikler backend modülleriyle eşleşir (§8). State yönetimi **`flutter_bloc` / Cubit**, DI **`get_it`**, yönlendirme
**`go_router`**, ağ **`dio`** ile yapılır.

> ⚠️ **Önemli düzeltme:** Eski UI dokümanında geçen "Riverpod" önerisi **geçersizdir**. Kanonik ve koddaki gerçek
> state yönetimi **`flutter_bloc` / Cubit**'tir (bkz. [`../INDEX.md`](../INDEX.md) §0).

## 2. Klasör Yapısı (koddan)

```txt
mobile/lib/
├── main.dart                  # giriş: DI kur → runApp(EgitimUssuApp)
├── app/
│   └── app.dart               # MaterialApp.router, MultiBlocProvider<AuthCubit + NotificationsCubit>, tema, tr-TR locale
├── core/
│   ├── config/                # AppConfig (--dart-define ile ortam)
│   ├── constants/             # app_strings.dart
│   ├── di/                    # injector.dart (get_it kayıtları)
│   ├── network/               # api_client.dart (Dio sarmalayıcı), api_exception.dart
│   ├── routing/               # app_router.dart (go_router + redirect)
│   ├── storage/               # token_storage.dart (secure), local_cache.dart (shared prefs), cache_store.dart (oturum kapsamı)
│   └── theme/                 # app_theme.dart (+ design_system token bağlama)
├── shared/
│   └── widgets/               # app_primary_button, state_views, form_fields … (Atomic)
└── features/<ozellik>/
    ├── data/                  # models/ (DTO + json), repositories/ (impl)
    ├── domain/                # contracts (entity + repository arayüzü)
    └── presentation/          # cubit/ (state), pages/ (ekran), widgets/
```

Mevcut feature'lar: `auth, teacher_profile, students, scheduling, lesson_sessions, assignments, payments, more, dashboard, notifications, study, progress, parent`.

## 3. Katmanlar

| Katman | Sorumluluk | Örnek |
|--------|------------|-------|
| **domain** | Entity + repository **arayüzü** (saf sözleşme) | `auth/domain/repositories/auth_repository.dart` |
| **data** | DTO model (json serileştirme) + repository **impl** (ApiClient kullanır) | `auth/data/repositories/auth_repository_impl.dart` |
| **presentation** | Cubit (state) + pages + widgets | `auth/presentation/cubit/auth_cubit.dart` |

Bağımlılık yönü içe doğrudur: `presentation → domain ← data`. Cubit, repository **arayüzüne** bağımlıdır; somut impl
`get_it` ile enjekte edilir.

## 4. State Yönetimi — `flutter_bloc` / Cubit

Her feature için bir `Cubit<XState>`. State sınıfı immutable + `copyWith`. UI `BlocBuilder`/`BlocListener` ile dinler.

```dart
mixin SafeEmit<S> on Cubit<S> {
  void safeEmit(S state) {
    if (!isClosed) emit(state);
  }
}
```

Asenkron sonuç yayınlayan Cubit bu mixin’i kullanır. Oturum veya yükleme kuşağı kontrolü
`safeEmit` çağrısından önce yapılır; kapanış koruması eski isteğin yeni oturuma yazmasını tek başına engellemez.

`AuthCubit` uygulama kökünde `BlocProvider.value` ile sağlanır; oturum durumu router redirect'ini besler (§6).

Kökte `MultiBlocProvider` ile ayrıca **`NotificationsCubit` global** sağlanır. `app.dart`'taki bir `BlocListener<AuthCubit>` oturum (`session.userId`) değiştiğinde bildirimi yükler. Ortak başlık [`RoleHeader`](widgets.md) zilin rozetini `context.select((NotificationsCubit c) => c.state.unreadCount)` ile okur; böylece tüm ana ekranlarda bildirim butonu çalışır ve rozet gerçek okunmamış sayısını gösterir.

## 5. Bağımlılık Enjeksiyonu — `get_it`

Tüm bağımlılıklar `core/di/injector.dart` içinde `configureDependencies()` ile **lazy singleton** kaydedilir;
`main()` çalışmadan önce çağrılır.

```dart
final GetIt injector = GetIt.instance;
Future<void> configureDependencies() async {
  injector
    ..registerLazySingleton<AppConfig>(AppConfig.fromEnvironment)
    ..registerLazySingleton<TokenStorage>(SecureTokenStorage.new)
    ..registerLazySingleton<LocalCache>(() => cache)
    ..registerLazySingleton<Dio>(() => Dio(BaseOptions(baseUrl: injector<AppConfig>().apiBaseUrl, /* timeouts */)))
    ..registerLazySingleton<ApiClient>(() => ApiClient(dio: injector<Dio>(), tokenStorage: injector<TokenStorage>()))
    ..registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(/* apiClient, tokenStorage, localCache, config */))
    ..registerLazySingleton<StudentRepository>(() => StudentRepositoryImpl(/* … */));
  // … diğer repository'ler
}
```

## 6. Yönlendirme — `go_router`

`AppRouter`, oturum durumunu `AuthCubit.stream` üzerinden izler. Giriş/kayıt sonrası `RouteAccess.roleFor` ile rol seçilir, `homeFor` ile ana ekran bulunur. İzinlerin tek kaynağı `core/routing/route_access.dart` içindeki tam rota şablonlarıdır; `startsWith` ile rol izni verilmez. Router eşleşmiş `fullPath` üzerinden kontrol eder, dinamik kimlikler rol denetimini değiştirmez. Kaynak sahipliği ve paylaşım yetkisi ayrıca API'de uygulanır.

| Alan | İzin |
|------|------|
| `/messages`, `/messages/:conversationId`, `/notifications`, `/settings/notifications`, `/settings/privacy`, `/account/sessions`, `/membership`, `/membership/paywall` | Tüm oturumlu roller |
| `/student/reports` | Mevcut ortak analiz ekranı; öğrenci erişimi API tarafından denetlenir |
| `/parent` ve kayıtlı çocuk/profil/bildirim/özet alt rotaları | Parent |
| `/student-home`, kayıtlı `/student/*` (reports hariç), `/study/*` | Student |
| `/dashboard`, `/more`, `/students/*`, `/scheduling`, `/lesson-sessions/*`, `/lesson-notes/new`, `/assignments/*`, `/payments/*`, `/teacher-profile`, `/teacher/reports` | Teacher / Admin |

Tablodaki `*` gruplama anlatımıdır: yalnız router'da kayıtlı **tam şablonlar** açıktır. Yeni rota eklenince izin tablosuna da eklenmesi envanter testiyle zorlanır. Çok rollü hesapta mevcut Parent > Teacher > Student > Admin önceliği korunur. Bilinmeyen rol öğretmen yetkisi kazanmaz; ortak bildirim merkezi ana ekranıdır. Yetkisiz bilinen rota rolün ana ekranına döner. Bilinmeyen rota ARB tabanlı “Sayfa bulunamadı” ve “Ana sayfaya dön” ekranını açar.

Oturumsuz kullanıcı karşılama akışına yönlendirilir; hesap kurtarma bağlantıları açık kalır. `/account-info`, `/account-info-preview`, `/teacher-panel-preview` yalnız `kDebugMode && enablePreviewRoutes` ile kaydolur (P20 T1). Öğretmen alt menüsünü beşe indiren K-30 uygulaması P21 T4'tedir.

## 7. Ağ Katmanı, Config & Depolama

**`ApiClient`** — `Dio` sarmalayıcı. İki interceptor içerir:

1. **Request interceptor** — `TokenStorage`'dan access token okuyup `Authorization: Bearer` ekler.
2. **`TokenRefreshInterceptor`** (düz `Interceptor`, **tek uçuş** — P15 T7, 2026-11-14) — 401 yanıtını yakalar; `onRefreshToken` callback'i ile `POST /api/identity/refresh` çağırır.
   - **Token değiştiyse yenileme yok (N-67):** 401 alan isteğin gönderildiği token depodakinden (`readAccessToken`) farklıysa başka bir istek zaten yenilemiştir → istek **yenilemeden** depodaki token'la tekrarlanır.
   - **Tek uçuş (N-67, S-1):** aynı anda 401 alan istekler tek bir yenilemeyi (`_refreshInFlight`) bekler; dashboard'ın 5 paralel çağrısı 1 refresh yapar. Eskiden (`QueuedInterceptorsWrapper`) kuyruktaki her 401 ayrı rotasyon yapıyordu; sunucu artık aynı token'la eşzamanlı isteklerden yalnız birini kazandırdığı için (N-30) kaybedenler 401 alıp oturumu düşürürdü.
   - Refresh **başarılıysa:** orijinal isteği yeni token ile yeniden gönderir (caller'a şeffaftır). Tekrarlar paralel yürür.
   - Tekrar isteği, aynı Dio adapter/transformer ayarlarını taşıyan interceptor'sız bir klonla gönderilir; yeniden 401 gelmesi sonsuz döngüye yol açmaz. Multipart gövdesi ilk gönderimde tüketildiği için tekrar öncesi klonlanır.
   - Refresh başarılı olup tekrar isteği **500, zaman aşımı veya validasyon hatası** verirse gerçek hata ekrana iletilir; oturum kapanmaz. Tekrar isteği de **401** dönerse oturum kapanır (oturum/hesap sunucuda kapatılmış).
   - **Çıkış yalnız refresh 400/401 dönerse (N-63):** `unauthorizedEvents` → `AuthCubit.expireSession()`. Refresh **ağ hatası, zaman aşımı, 429 ya da 5xx** ile düşerse oturum korunur; istek `ApiException` (yanıtsızsa `ApiErrorKind.network`) olarak ekrana iletilir, bağlantı gelince bir sonraki istek yeniden dener. Eskiden `injector.dart`'taki callback her hatayı `null`'a çeviriyordu → metroda uygulamayı açan kullanıcı açıklamasız çıkışa atılıyordu.
3. **`AuthRepositoryImpl.refreshSession`** de tekilleştirir (`Completer`): açılıştaki `restoreSession` ile interceptor'ın yenilemesi çakışırsa ikisi aynı HTTP çağrısını bekler. `restoreSession` süresi dolmak üzere olan oturumu yenileyemezse yalnız **400/401**'de çıkış yapar; ağ hatasında oturumu döndürür (ilk istek 401 alırsa interceptor yeniden dener).

> Metotlar: `get`/`getList`/`post`/`put`/`delete` (2026-07-08: `delete` eklendi — öğrenci kişisel program girdisi silme için, `DELETE /api/scheduling/study-entries/{id}`).

```
TokenStorage: access_token + refresh_token → flutter_secure_storage
ApiClient ──onRefreshToken──> AuthRepository.refreshSession() ──refreshDio──> POST /api/identity/refresh
                                                                         (auth interceptor'ından bağımsız ham Dio)
```

**`AppConfig`** — `--dart-define` ile ortam değişkenleri:

| Değişken | Varsayılan | Açıklama |
|----------|------------|----------|
| `API_BASE_URL` | platforma göre: Android `http://10.0.2.2:5296`, iOS/masaüstü `http://localhost:5296` | Backend taban URL (`API.Host` varsayılan portu 5296; verilirse override eder) |
| `APP_ENV` | `development` | `development` / `beta` / `production` |
| `USE_MOCK_FALLBACK` | **`false`** (A-05, 2026-09-02) | Sahte veriye düşme; yalnız açık niyetle `--dart-define=USE_MOCK_FALLBACK=true` ile açılır |
| `MOCK_FALLBACK_FEATURES` | `*` | Hangi feature'lar mock'a düşer (`USE_MOCK_FALLBACK` kapalıyken etkisiz) |

`isMockFallbackEnabled(feature)` production-benzeri ortamda kapanır **ve 2026-09-02'den itibaren geliştirmede de varsayılan kapalıdır**: bayrak verilmedikçe uygulama daima gerçek API'yi kullanır, API hatası ekranda görünür (A-05 — sahte veri gerçek entegrasyon hatalarını gizliyordu). Bayrak açıkken backend hazır olmayan feature'lar mock veri döndürür. Öğrenci çalışma panosu akışı da mock destekler: `study` feature'ı (tüm `StudyRepository` metotları) ile `students` altında `getByUser`/`createSelfProfile` mock modda gerçek API'ye gitmeden veri üretir — böylece backend kapalıyken de "çalışma panom" açılır.

**Depolama:** `SecureTokenStorage` (access/refresh token — Android'de `EncryptedSharedPreferences`), `SharedPrefsLocalCache` (`LocalCache` ham read/write/remove/keys) ve DI'da tek `CacheStore`.

**P20 T3 / N-68…N-70:** Cache anahtarı `cache.<userId>.<feature>.<key>`; bileşenler encode edilir, kimlik oturumdan alınır. `CachedValue<T>` veri, UTC `savedAt` ve `isStale` taşır. Repository dönüş tipleri korunur; kökte `staleSince` dinlenerek bütün tüketiciler için `StaleDataBanner` gösterilir. Beş yol: ödeme özet/kayıt, öğretmen öğrenci listesi, öğretmen/öğrenci ders listeleri. Yalnız bağlantı/timeout hatası cache'e düşer; HTTP 403/500, iptal, sertifika ve ayrıştırma hataları düşmez. Boş liste geçerli cache'tir; bozuk cache orijinal ağ hatasını gizlemez. Yazma hatası canlı API sonucunu düşürmez, türüyle loglanır. Aynı anahtar tazelenince uyarı kaldırılır; birden çok eski sorguda en eski kayıt zamanı gösterilir.

Takvim istek ve cache anahtarı birlikte UTC gün sınırına normalize edilir (başlangıç 00:00, bitiş gününün 23:59:59.999999'u). Profil/öğretmen kimliği sorguya, oturum kimliği sahibine aittir. `clearUser` yalnız hedef kullanıcının cache'ini, `clearAll` tüm `cache.*` ve eski `payments.*`/`students.*`/`scheduling.*` anahtarlarını siler. Eski anahtarlar açılışta da temizlenir; tema gibi tercihler korunur. Oturum kuşağı ve yazma kuyruğu, geç yanıtın çıkıştan sonra cache'i yeniden yazmasını önler.

Çıkış önce oturum kuşağını geçersiz kılar, sunucuya mevcut bearer + refresh token ile interceptor'sız logout gönderir. Hata yalnız türüyle loglanır; finally token/profil/cache temizliğini yapar. `ApiClient.clearSession` bekleyen idempotent gövdeleri/anahtarları siler; eski otomatik tekrar yeni hesaba taşınmaz. Login/refresh persist kuyruğu geç token yazımını engeller. Kök `NotificationsCubit` ve `MembershipCubit` reset ile başlangıca döner, bekleyen eski yanıtları da kuşakla eler; T2 push bekletmesi korunur. 401 interceptor tekrarı ve unauthorized olayı da isteğin kuşağıyla sınırlıdır; eski isteğin gövdesi yeni hesabın bearer'ıyla gönderilmez. Refresh sırasında iptal/sertifika/parse hatası network'e çevrilmez. Sunucuda rotasyonu bitmiş fakat istemciye geç ulaşmış refresh yanıtı yeni tokenla ayrıca logout gönderir; token yerelde saklanmaz. Bu geç iptal çağrısı da ağ yokken garanti edilemez ve hata türü loglanır. Başarısız tazeleme tüketicinin elindeki eski veriyi kaldırmadığı için eski veri uyarısını da gizlemez.

> **Güvenlik (Y7, 2026-07-02):** Oturum önbelleği (`user_session` → `LocalCache`/SharedPreferences) **token içermez** — yalnız gizli-olmayan profil (userId/email/fullName/roles/expiry). Access/refresh token'lar **yalnız** secure storage'da tutulur; `restoreSession` token'ı oradan okuyup profille birleştirir. `AndroidManifest`'te `allowBackup="false"`. Önceden `toCache()` token'ları düz-metin yazıyordu (denetim Y7).

### 7.0a Para ve idempotent yazma (P18 T4 / K-23)

Ödeme domain/model Amount alanları **int kuruş** taşır. `Money.parseTr` sıkı TR biçimini kabul eder (`1.500`=150000, `750,50`=75050); `Money.fromJson/toJsonAmount` yalnız API sınırında decimal dönüşümü yapar, `formatTr` kuruşu tam iki ondalık ve ISO koduyla gösterir. Üst sınır 999.999.999.999,99, bozuk giriş/taşma reddedilir. Eski dashboard modelinin ana birim köprüsü Cubit'tedir; ödeme toplamlarını başka yerde double'a dönüştürme.

`ApiClient.post/postFile/postMultipart(idempotent: true)` her yeni işlemde güvenli UUID v4 üretir. Token refresh ve tek otomatik ağ tekrarı aynı başlığı/gövdeyi kullanır; multipart gövde klonlanır. Ağ/5xx/işlem sürüyor hatasından sonra aynı kullanıcı/uç/kanonik içerikle manuel tekrar anahtarı ve orijinal gövdeyi kullanır; başarı girişi temizler. `retryIdentity` yalnız değişken gönderim zamanını dışlayan kararlı işlem kimliğidir (ödeme create/collection); tutar/not değişirse yeni işlem olur. Multipart kimliği form alanları + dosya yol/boyut/değişiklik zamanıdır. Başlıklar ve sonuçsuz işlem belleği kullanıcı JWT `sub` değeriyle ayrılır; açık `idempotencyKey` de verilebilir. Uygulama yeniden başlatıldığında sonuçsuz işlem kurtarma yoktur; sunucu cache ömrü 24 saattir. Gövde özeti doğrulaması T5'tir.

İşaretli repository yolları: ödeme oluşturma/tahsilat/iptal, ödev follow-up/complete/submit/approve/return, sohbet aç/gönder, ders oluştur/iptal ve çalışma planı oluştur. GET'ler anahtar taşımaz. Finans özet/donut/aylık grafik seçili para birimini kullanır; öğrenci detayındaki metrikler para birimi başına ayrı tutulur. Ödeme formu/listesi/sheet/grafikleri ve öğrenci detay sayfası tr/en ARB'dedir; ödeme filtre sheet'i ve diğer öğrenci sayfaları bu görevde taşınmadı.

### 7.1 Push Bildirim (A-04, 2026-09-03)

`core/push/` sorumlulukları:

| Dosya | Sorumluluk |
|-------|-----------|
| `push_service.dart` | `PushService` — izin isteği, cihaz token kaydı/silme, token yenileme aboneliği, `taps` akışı. **Firebase'e bağlı değildir**: `tokenProvider` / `permissionRequester` / `tokenRefreshes` / `incomingTaps` dışarıdan verilir → platform kanalı olmadan test edilebilir. |
| `push_route_mapping.dart` | OS push ve bildirim merkezi için rol bazlı, yalnız kayıtlı uygulama içi hedef eşlemesi. |
| `firebase_push_binding.dart` | `FirebasePushBinding` — `Firebase.initializeApp()`, arka plan handler'ı ve `FirebaseMessaging` kaynaklarının `PushService`'e bağlanması. |

**Yaşam döngüsü:** `AuthCubit` giriş / kayıt / oturum geri yükleme sonrasında `PushService.registerForUser(userId)`,
çıkış ve oturum düşmesinde `PushService.unregister()` çağırır. Kayıt `POST /api/notifications/device-tokens`
(`DeviceTokenRepositoryImpl`), silme `DELETE /api/notifications/device-tokens/{token}`.
`DevicePlatform` **sayısal** gönderilir (`android=1`, `ios=2`, `web=3`) — backend enum'u JSON'da sayıdır.

**Derin bağlantı (P20 T2):** `app.dart` `PushService.taps` akışını dinler; `mapPushRoute` ile hedefi rol izin tablosundan doğrular. `/scheduling` öğretmende takvim, öğrencide `/student/lessons`, velide `/parent/lessons`; veli ödeme/ödev bildirimleri `/parent/payments` özetini ve `/parent/assignments` ödev listesini (VÖ1, ayrı `ParentAssignmentsPage`, 2026-12-03) açar. Sohbet kimliği ve sorgu parametreleri korunur. Boş/bilinmeyen/yetkisiz/dış URL hedefi `/notifications` olur. Bildirim merkezi aynı eşleyiciyi kullanır; hedef yine merkezse yeni kopya açmaz.

Oturum geri yüklenirken son dokunma bekletilir; oturum ve ilk frame hazır olunca bir kez açılır. Çıkışta bekleyen hedef temizlenir. Bu, Firebase'e bağımlı olmayan widget akışıyla doğrulanır; gerçek cihaz FCM Q8/P25, ön plan `onMessage` ve sohbet poll P20 T4 ile uygulanmıştır.

> **Bilinçli fail-open:** `google-services.json` / `GoogleService-Info.plist` yoksa `Firebase.initializeApp()`
> başarısız olur; uygulama **açılmaya devam eder** ve konsola bir **uyarı** basılır. Push o oturumda çalışmaz.
> (Backend tarafı bunun tersi: `PushOptionsGuard` eksik ayarda fail-fast eder.) Kurulum adımları:
> [`mobile/README_PUSH.md`](../../mobile/README_PUSH.md).

---

## 8. Feature ↔ Backend Modül Eşlemesi

| Mobil feature | Backend modül | Not |
|---------------|---------------|-----|
| `auth` | Identity (M01) | giriş/kayıt/rol/oturum |
| `teacher_profile` | Teachers (M02) | profil |
| `students` | Students (M03) | öğretmenin öğrenci yönetimi |
| `scheduling` | Scheduling (M04) | takvim (syncfusion) |
| `lesson_sessions` | LessonSessions (M05) | oturum + not |
| `assignments` | Assignments (M06) | ödev/takip |
| `payments` | Payments (M07) | ödeme liste/form |
| `more` | Settings (M15) | ayarlar/hesap |
| `dashboard` | (çapraz) | öğretmen ana ekranı |
| `study` | Study (M08) | öğrenci bireysel çalışma: `student-home`, `study/timer`, `study/test`, `study/goals`, `study/history`, `study/achievements` |
| `progress` | ProgressTracking (M10) | öğrenci gelişim analizi: `student/progress` (`ProgressOverviewPage`, `ProgressRepository` DI kayıtlı) |
| _(planlanan)_ | Matching/Reviews/Reporting/Messaging/Membership/Feedback | yeni özellik ekranları |

## 9. Rol Bazlı Navigasyon

`app_router.dart` redirect'i artık **role göre farklı kabuğa yönlendirir** (öğretmen + veli + öğrenci uygulandı):

- **Öğretmen:** Ana Sayfa · Dersler · Öğrenciler · Takvim · Finans · Diğer — kodda **uygulandı**: ortak `AppBottomNav` widget'ı (`AppNavTab` sekmeleri, `shared/widgets/app_bottom_nav.dart`).
- **Veli:** Ana Sayfa · Çocuklar · Bildirim · Profil — kodda **uygulandı**: `ParentBottomNav` + `/parent` rota grubu (`parent_home`/`children`/`child_detail`/`notifications`/`profile`). Redirect: `session.roles` içinde `'Parent'` varsa `/parent`'e yönlendirir; veli öğretmen ekranlarına ya da öğretmen veli ekranlarına düşerse geri alınır. `role_selection_page` 'Veli' kartı `/register?role=veli`'ye gider.
- **Öğrenci:** kodda **uygulandı** — dedike alt navigasyon `StudentBottomNav` (`lib/features/study/presentation/widgets/student_bottom_nav.dart`, `study` feature). **4 sekme** (`StudentNavTab`): 🏠 Çalışma (`/student-home`) · 📚 Derslerim (`/student/lessons`) · 📊 Performans (`/student/performance`) · 👤 Profil (`/student/profile`). Sekme dışı push sayfalar: ⏱️ Kronometre (`/study/timer`, Çalışmaya Başla girişinden açılır) · 📖 Ders Detayı (`/student/lessons/:id`, ders kartından açılır). Eski **Keşfet** sekmesi kaldırıldı — `/student/discover` artık `/student/lessons`'a redirect eder; öğretmenler Profil PR2'den (2026-12-02) beri Profil'in kişi şeridinde gösterilir; eski Öğretmenlerim listesi (`/student/teacher`) 2026-12-03'te silindi (katılma `/student/teacher/join` ve ayrıntı `/student/teacher/:teacherUserId` kalır). Redirect: `session.roles` içinde `'Student'` (ve `'Teacher'` yok) ise `/student-home`'a yönlendirir; öğrenci öğretmene özel ekranlara (`/dashboard`, `/students`, `/scheduling`, `/lesson-sessions`, `/assignments`, `/payments`, `/teacher-profile`) düşerse geri alınır. Öğrenci StudentId'si M03 `by-user` ile çözülür; profil yoksa `SelfRegistered` olarak otomatik oluşturulur.

Feature klasörü **uygulandı:** `parent` (M09), `study` (M08), `progress` (M10), `membership` (M17 — üyelik + paywall),
`messaging` (M16 — gelen kutusu + sohbet). Planlanan: `listings` (M12), `reviews` (M13), `feedback` (M18),
`membership`in reklam yerleşimi (P09 Task 5).
Detay: [`../roles/`](../roles/00_roller_genel_bakis.md).

## 10. Paketler

**Kaynak: `mobile/pubspec.yaml`** (aşağıdaki liste 2026-09-05'te ona karşı doğrulandı).

```yaml
dependencies:
  flutter_localizations    # l10n (§10.1)
  intl                     # tarih/sayı biçimlendirme + ARB araç zinciri
  flutter_bloc             # state (Cubit) ← kanonik
  go_router                # routing
  dio                      # ağ
  get_it                   # DI
  equatable                # değer eşitliği
  flutter_secure_storage   # token
  shared_preferences       # yerel önbellek
  syncfusion_flutter_calendar + syncfusion_localizations  # takvim
  shimmer                  # iskelet yükleme
  fl_chart                 # grafik (donut/line) — öğrenci/veli ekranları
  firebase_core            # Firebase başlatma (push — A-04)
  firebase_messaging       # FCM push (A-04)
  file_picker              # dosya ekleme (ders notu)
  image_picker             # profil fotoğrafı
  url_launcher             # dış bağlantı / toplantı linki
  open_filex               # indirilen dosyayı sistem görüntüleyicisinde açma (M14-4)

dev_dependencies:
  flutter_test · flutter_lints
```

### Kaldırılan paketler (D-18)

| Paket | Ne zaman | Neden |
|-------|----------|-------|
| `flutter_chat_ui` | P10 Task 4 | Kendi teması/girdi alanı/model tipleriyle geliyordu; sohbet balonları tasarım sistemi token'larıyla yazıldı |
| `flutter_local_notifications` | **P13 Task 6** | ⚠️ Plan "kullanılıyor" diyordu — **kullanılmıyordu**. Push tamamen `firebase_messaging` üzerinden çalışıyor; `lib/` ve `test/` altında tek bir import'u yoktu |
| `cupertino_icons` | P13 Task 6 | `CupertinoIcons` hiç kullanılmıyor |
| `flutter_screenutil`, `flutter_svg`, `cached_network_image`, `lottie`, `modal_bottom_sheet` | P13 Task 6 | Hiçbir dosyada import edilmiyordu |
| `freezed`, `freezed_annotation`, `json_serializable`, `build_runner` | P13 Task 6 | Kod üretimi hiç kullanılmamış — repoda tek bir `*.freezed.dart` / `*.g.dart` yok |

> **Ölçüt:** bir paket, `lib/` veya `test/` altında `package:<ad>/` biçiminde import edilmiyorsa
> kullanılmıyordur. İstisnalar bilinçlidir: `flutter_lints` `analysis_options.yaml`'dan,
> `flutter_localizations` `l10n.yaml` araç zincirinden gelir.

---

## 10.1 Yerelleştirme (l10n) — D-19 / K-12

Kullanıcıya görünen metinler **ARB dosyalarında** yaşar; varsayılan dil **Türkçe**, `en` iskelet olarak korunur.

| Dosya | Rol |
|-------|-----|
| `mobile/l10n.yaml` | Araç yapılandırması (`arb-dir: lib/l10n`, şablon `app_tr.arb`, `nullable-getter: false`) |
| `mobile/lib/l10n/app_tr.arb` | **Şablon** — anahtar kümesinin kaynağı |
| `mobile/lib/l10n/app_en.arb` | İngilizce karşılıklar (anahtar kümesi tr ile **birebir aynı** olmalı) |
| `mobile/lib/l10n/app_localizations*.dart` | **Üretilir** — `flutter pub get` (pubspec `generate: true`) yazar, `.gitignore`'dadır |

**Kullanım:** `AppLocalizations.of(context).<anahtar>`
**Anahtar adı:** `<ekran>_<eleman>` — `more_logoutTitle`, `auth_signIn`, `common_cancel`.

```dart
// Widget testlerinde delegate ve yerel ayar açıkça verilmelidir; yoksa
// AppLocalizations.of(context) null döner ya da İngilizce değer render edilir.
MaterialApp(
  locale: const Locale('tr', 'TR'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: ...,
)
```

### Taşıma durumu

Taşıma **feature feature** yürür (P13 Task 6b) ve her tur `localization_test.dart`'taki
`_migratedFeatures` listesine bir feature ekler. Liste yalnız **kanıtlanmış** feature'ları taşır:
tarayıcı o feature'da kullanıcıya görünen tek bir sabit metin bulursa test kırılır.

| Alan | Durum |
|------|-------|
| Altyapı + `app.dart` delegate | 🟢 Tamam |
| `features/dashboard` (179 ARB anahtarının 48'i) | 🟢 ARB'de — taramayla kilitli |
| `features/auth` · `features/more` | 🟡 **Kısmi** — `more_page` ve giriş/kayıt ekranları taşındı, ama `account_info_page`, `device_sessions_page`, rol etiketleri ve hata mesajları hâlâ kaynakta (auth 38 · more 53 kalıntı) |
| Kalan ~48 ekran | 🟡 **Sırada** — `scheduling` → `lesson_sessions` → `students` → … |

**Kural — görünen metin üretimi presentation katmanındadır.** Cubit/state sabit Türkçe metin
üretmez; anlamsal veri taşır (`DashboardActivityKind` enum'u, `DateTime occurredAt`, `Duration`)
ve etiketi ekran çözer. Yedek metinler de öyle: cubit `null` döndürür, ekran
`dashboard_studentFallback`'i koyar.

**Gün/ay kısaltmaları ARB'ye girmez** — `DateFormat('EEE'/'d MMM', locale)` kullanılır; yerel
ayarın kendi kısaltmasını verir ve 19 anahtar tasarruf ettirir.

**Sözleşme değerleri çevrilmez.** `'Online'`, `'InPerson'`, `'Planned'`, `'TRY'` gibi API/sayfa-arası
değerler kaynakta kalır; testteki `_contractLiterals` haritasında gerekçesiyle listelenir.

**Sahte/önizleme verisi kapsam dışıdır**: `// l10n-ignore-start` … `// l10n-ignore-end` bloğuyla
işaretlenir (`DashboardState.preview()`, `DashboardRepositoryImpl._mockSummary()`).

> **Metinlerin Türkçe karakter doğruluğu ekrandan bağımsız olarak sağlanmıştır** (D-20): taşınmamış
> ekranlarda da metin doğru yazılır ve `test/l10n/localization_test.dart` bunu **tüm `lib/**`** için
> her koşumda denetler. Yani ARB'ye taşıma teknik borç kapatır, marka kalitesi zaten kapalıdır.

> **Widget testlerinde taşma:** test yazı tipi her glifi tam kare çizer, metinler gerçek
> uygulamadan belirgin geniştir. Sabit genişlikli kartlarda (ör. 172 px ders kartı) yalnız testte
> `RenderFlex overflowed` çıkar; `while (tester.takeException() != null) {}` ile yutulur.

---

---

# BÖLÜM B — GÖRSEL UI REHBERİ

## 11. Tasarım Sistemi (Flutter Bağlama)

> Token **değerleri** [`design_system.md`](design_system.md)'dendir; çelişkide o esastır. Aşağıdaki Dart sınıfları
> o token'ların Flutter karşılığıdır (`core/theme/`).
>
> **Durum:** `AppColors` (`core/theme/app_colors.dart`) **gerçeklendi** ve **tüm ekran sayfaları** sayfa-içi `static const`
> renk sabitlerinden buna taşındı (sayfalarda yerel renk sabiti yok). Öğretmen-paneli varyant değerleri kanonik token'lara
> yakınsatıldı; token'ı olmayan birkaç renk ek token oldu (`amber`, `skyBorder`, `tabBackground`, `purple`). Token'a
> eşleşen inline hex literalleri de taşındı. **`AppShadows.soft`** (`core/theme/app_shadows.dart`) gerçeklendi ve tüm
> ekranlardaki elle yazılmış `BoxShadow`'lar buna indirgendi. `AppTextStyles`/`AppSpacing`/`AppRadius` henüz yok (planlanan).

```dart
abstract final class AppColors {
  static const Color primary = Color(0xFF082B4F);
  static const Color primaryDark = Color(0xFF061F3A);
  static const Color primaryLight = Color(0xFFEAF2FB);
  static const Color secondary = Color(0xFF3D8BFF);
  static const Color accentBlue = Color(0xFF3D8BFF);
  static const Color accentOrange = Color(0xFFFFA726);
  static const Color accentGreen = Color(0xFF20B486);
  static const Color accentRed = Color(0xFFFF5A5F);
  static const Color accentTeal = Color(0xFF20A4A9);
  static const Color background = Color(0xFFF7F9FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF0F2F5);
  // §3 token'ı olmayan, koddaki ekranlarda yaygın ek aksanlar:
  static const Color amber = Color(0xFFFFB84D);
  static const Color skyBorder = Color(0xFFD7E7F8);
  static const Color tabBackground = Color(0xFFF3F5F8);
  static const Color purple = Color(0xFF8B5CF6);
  // Semantik durum (hata/aciliyet kartları): accent + surface + surfaceStrong + border
  static const Color error = Color(0xFFD32F2F);
  static const Color errorSurface = Color(0xFFFFF5F5);
  static const Color errorSurfaceStrong = Color(0xFFFFEBEE);
  static const Color errorBorder = Color(0xFFFFCDD2);
  static const Color warning = Color(0xFFE65100);
  static const Color warningSurface = Color(0xFFFFF9F0);
  static const Color warningSurfaceStrong = Color(0xFFFFF3E0);
  static const Color warningBorder = Color(0xFFFFE0B2);
  static const Color infoSurface = Color(0xFFE8F1FF);
  static const Color successSurface = Color(0xFFE8F8F4);
}

class AppTextStyles {
  static const h1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2);
  static const h2 = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.25);
  static const h3 = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.3);
  static const title = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.35);
  static const body = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, height: 1.45);
  static const caption = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.35);
  static const small = TextStyle(fontSize: 10, fontWeight: FontWeight.w500, height: 1.3);
}

class AppSpacing { static const xs=4.0, sm=8.0, md=12.0, lg=16.0, xl=20.0, xxl=24.0, xxxl=32.0; }
class AppRadius  { static const sm=8.0, md=12.0, lg=16.0, xl=20.0, pill=999.0; }

// core/theme/app_shadows.dart — GERÇEKLENDİ; tüm kart/sheet/panel bunu kullanır.
abstract final class AppShadows {
  static const List<BoxShadow> soft = <BoxShadow>[
    BoxShadow(color: Color(0x12082B4F), blurRadius: 24, offset: Offset(0, 12)),
  ];
}
```

**Layout kuralları:** `SafeArea`, yatay padding sabit 16, geniş ekranda içerik maks. 430-480 px. Genel şablon:
`Scaffold(backgroundColor: background, appBar: AppHeader, body: SafeArea(Padding(symmetric(horizontal:16))), bottomNavigationBar: AppBottomNav)`.

## 12. Ortak Widget'lar (`shared/widgets`)

> **Tam liste, API ve durum (🟢/🟡/🔴) için → [`widgets.md`](widgets.md) (Ortak Widget Kataloğu).** Aşağıda özet.

Sürdürülebilirlik için tüm ekranlar şu component'leri kullanır:

- **AppButton** — varyantlar: primary (koyu lacivert, ~48px, radius 12), secondary outline, danger, icon, small.
- **AppCard** — beyaz zemin, hafif border + `softShadow`, radius 16, padding 14-16.
- **AppHeader** — geri/bildirim/menü/sadece-başlık varyantları.
- **AppBottomNav** (🟢 `app_bottom_nav.dart`) — tüm ana ekranların ortak alt menüsü; şu an öğretmen seti (6 sekme, §9). Sayfa `current: AppNavTab.x` verir, widget `context.go` ile yönlendirir. İleride rol bazlı item setine genişler.
- **MetricCard** — başlık + ana değer + alt açıklama (+ ikon/trend/progress). KPI/özet kartları.
- **AppSegmentedTab** — segment kontrolü (aktif: koyu lacivert+beyaz; pasif: açık gri+gri). Detay → [`../tab_widget.md`](../tab_widget.md).
- Liste tile'ları: `StudentListTile`, `LessonCard`, `AssignmentTile`, `PaymentTile`, `NotificationTile`, `ProfileMenuTile`.
- Durum görünümleri: `EmptyState`, `LoadingState`, `ErrorState` (`state_views.dart`), form alanları (`form_fields.dart`).

**Geliştirme sırası:** AppTheme → AppColors → AppTextStyles → AppSpacing → AppButton → AppCard → AppHeader →
AppBottomNav → AppTextField → AppAvatar → AppBadge → AppSegmentedTab → MetricCard → LessonCard → StudentListTile →
AssignmentTile → PaymentTile → NotificationTile → ProfileMenuTile → EmptyState/LoadingState/ErrorState.

## 13. Ekran-Ekran Tasarım

> Aşağıdaki ekranlar, ilgili sayfa dokümanlarıyla ([`../pages/`](../pages/00_pages_index.md)) eşleşir.
> Veri alanları idealize olabilir; gerçek alanlar için modül dokümanlarına bakın (§14).

### 13.1 Splash / Welcome
**Amaç:** Karşılama + marka + giriş/kayıt. **UI:** üstte logo+ad, slogan ("Özel ders süreçlerinizi tek bir yerde
yönetin."), ortada 3D illüstrasyon, altta `Giriş Yap` / `Kayıt Ol`. **Flutter:** `Column`+`Spacer` ile dengeli; SVG logo, asset illüstrasyon. → `pages/auth_welcome.md`

### 13.2 Hesap Türü Seçimi
**Amaç:** Rol belirleme. **UI:** başlık "Hesap türünü seçin", 3 `RoleSelectionCard` (Öğretmen/Öğrenci/Veli; avatar+başlık+açıklama+ok), altta giriş bağlantısı.
`RoleSelectionCard(title, description, imagePath, onTap)`. → `pages/auth_role_selection.md`

### 13.3 Öğretmen Paneli (Dashboard)
**Amaç:** Günlük operasyon tek ekranda. **Bölümler:** header (sağda bildirim+badge), günlük özet kartları
(Streak `14 Gün` turuncu / Bugünün Dersleri `2` koyu lacivert), yaklaşan ders kartı (öğrenci avatar + ders + online badge),
hızlı işlemler (Ders Planla / Ödev Ver / Not Ekle / Ödeme Ekle), son aktiviteler listesi, bottom nav.
**Flutter:** `CustomScrollView`; KPI `Row`+`Expanded`; quick actions `GridView.count`; aktiviteler `ListView.separated(shrinkWrap)`. → `pages/dashboard.md`

### 13.4 Öğrenci Listesi
**Amaç:** Öğretmenin öğrencileri araması/görmesi. **UI:** header, arama input, liste, altta `+ Yeni Öğrenci Ekle`, bottom nav.
**Kart (`StudentListTile`):** avatar, ad, sınıf, son ders, sağda skor (≥85 yeşil / 70-84 turuncu / ≤69 kırmızı).
`StudentListTile(name, grade, lastLessonText, score, avatarUrl, onTap)`. → `pages/students_list.md`

### 13.5 Öğrenci Detay
**Amaç:** Bir öğrencinin ders/ödev/ödeme/performansı. **UI:** header (geri+menü), profil, segment tab
(Genel/Dersler/Ödevler/Ödemeler), metrik kartları (Ders Saati `36`, Ortalama `92`, Devam `%95`), yakın dersler listesi, `Ders Planla`. → `pages/students_detail.md`

### 13.6 Takvim
**Amaç:** Dersleri tarih bazlı gösterme + planlama. **UI:** geri, aylık takvim (seçili gün koyu lacivert daire),
seçili günün ders listesi (saat + ders/öğrenci + tip + renkli nokta), altta `+ Ders Planla`.
**Paket:** kodda **`syncfusion_flutter_calendar`** (doküman alternatifi `table_calendar`). → `pages/scheduling.md`

### 13.7 Ders Planla
**Amaç:** Yeni ders oluşturma. **Form:** Öğrenci, Ders, Tarih, Saat aralığı, Ders şekli, Tekrar, Not.
**Validasyon:** öğrenci/ders/tarih zorunlu; başlangıç < bitiş; aynı saatte çakışma uyarısı. Alt buton `Kaydet`.

### 13.8 Ders Notu
**Amaç:** İşlenen ders + ödev notu. **UI:** header, ders bilgi alanı, ders notu input, ödev input, dosya ekleme, `Kaydet`.
**Flutter:** çok satırlı `TextFormField(maxLines:5)`, `file_picker`; dosya kartı (ikon+ad+boyut+chevron). → `pages/lesson_note_form.md`

### 13.9 Ödevler (Öğretmen)
**Amaç:** Verilen ödevler + teslim durumu. **UI:** header, segment tab (Verilenler/Teslim Edilenler), liste, `+ Yeni Ödev Ver`.
**Kart:** başlık, öğrenci, teslim tarihi, teslim oranı (`2/5`), progress bar; durum rengi (yeşil/turuncu/kırmızı). → `pages/assignment_follow_up.md`

### 13.10 Ödeme Takibi
**Amaç:** Alacak/tahsil/bekleyen takibi. **UI:** header+filtre, 3 özet kart (Toplam Alacak ₺12.500 / Tahsil ₺7.500 / Bekleyen ₺5.000),
segment (Tümü/Tahsil/Bekleyen), liste (avatar+ad+ay+tutar+durum), `+ Ödeme Ekle`. Durum: Ödendi yeşil / Bekliyor turuncu / Gecikti kırmızı. → `pages/payments_list.md`

### 13.11 Öğrenci Paneli
**Amaç:** Öğrencinin günlük çalışma/ders/gelişimi. **UI:** karşılama ("Merhaba, Ali 👋"), streak kartı,
bugünkü çalışma süresi (koyu lacivert büyük kart + progress/circular), hızlı işlemler (Çalışma Odası/Test Çöz/Ödevlerim/Derslerim), yaklaşan ders. _(planlanan)_

### 13.12 Çalışma Odası
**Amaç:** Odaklı çalışma sayacı. **UI:** ders/konu kartı, büyük sayaç (`01:15:24`), kırmızı `Durdur`, günlük hedef (progress + %).
**Flutter:** `Timer.periodic`; arka plan için lifecycle yönetimi; local cache + backend sync. _(planlanan, M08)_

### 13.13 Gelişim Analizi
**Amaç:** Çalışma süresi + test başarısı + ders performansı. **UI:** konu dağılımı sayaçları, ders başına
**snapshot çizgi grafiği** (0–100 hâkimiyet skoru), haftalık çalışma **çubuk grafiği**, ders bazlı **net oranı**
çubukları. **Paket:** `fl_chart` (`LineChart`/`BarChart`).
**Uygulandı (2026-09-04, P08 Task 5):** `features/progress` (`ProgressCubit` + `ProgressSnapshotChart`) ve
`features/reporting` (`WeeklyStudyBarChart`, `SubjectNetChart`, `ReportCard`).
→ `pages/progress_overview.md` · `pages/teacher_reports.md`

### 13.14 Veli Paneli
**Amaç:** Velinin sade takibi. **UI:** karşılama, çocuk kartı, 3 metrik (Bu Hafta Çalışma `08:45`, Ders Saati `03`, Ortalama `%88`), haftalık bar chart. _(planlanan, M09)_

### 13.15 Veli — Öğrenci Detay
**Amaç:** Daha detaylı inceleme. **UI:** profil, segment (Genel Bakış/Dersler/Ödevler/Ödemeler), çalışma süresi kartı (haftalık karşılaştırma `%35 ↑`), ders dağılımı donut. _(planlanan)_

### 13.16 Dersler (Öğrenci/Veli)
**Amaç:** Yaklaşan/geçmiş dersler. **UI:** segment (Yaklaşan/Geçmiş), ders kartı (ad, tarih/saat, tip badge Online/Yüz Yüze, durum badge Tamamlandı/Planlandı). → `pages/lesson_sessions_list.md`

### 13.17 Ödev Durumu (Öğrenci)
**Amaç:** Aktif/tamamlanan ödevler. **UI:** segment (Aktif/Tamamlananlar), ödev kartı (başlık, veriliş, teslim, durum). Durum: Devam Ediyor mor/lacivert / Teslim Edildi yeşil / Gecikti kırmızı. _(planlanan)_

### 13.18 Test Performansı
**Amaç:** Test sonuçları + trend. **UI:** filtre (Aylık), ortalama başarı kartı (`%82`, `%6 ↑`), son testler listesi (ad, tarih, %). _(planlanan)_

### 13.19 Bildirimler
**Amaç:** Ders/ödev/not/ödeme hatırlatmaları. **UI:** segment (Tümü/Okunmamış/Önemli), bildirim kartı (ikon+başlık+açıklama+tarih).
Tipler: Ders mor/pembe · Ödev yeşil · Not mavi · Ödeme kırmızı.

### 13.19b Üyelik ve Paywall (P09 Task 6)
**Amaç:** Üyelik durumu, iptal, referans kampanyası ve premium vitrini.
**UI:** `/membership` — seviye rozeti + dönem sonu kartı, referans kodu (kopyala) ve kod kullanma alanı;
`/membership/paywall` — "Plus'a geç" PL1 vitrini (2026-12-02): lacivert kartta rolün kapılı hakları + tek "30 gün ücretsiz dene", yan yana aylık/yıllık fiyat (kazanç katalogdan), Arkadaşını getir; satın alma yok (P28). Kullanıcıya ad "Plus", sunucu seviyesi `Premium`.
→ `pages/membership.md`, `pages/paywall.md`

**Kural (K-09'un mobil karşılığı):** premium kararı **tek** kaynaktan gelir — `MembershipCubit`
uygulama kökünde (`app/app.dart`) `AuthCubit`/`NotificationsCubit` ile birlikte sağlanır ve oturum
değişince tazelenir. Ekranlar kendi tier alanını taşımaz; kilit için ortak `PremiumLock` /
`PremiumLockCard` kullanılır (bkz. [`widgets.md`](widgets.md) §3). Kilit yalnız **sunucunun gerçekten
uyguladığı** kapıların önüne konur; uygulanmayan bir kısıtı istemcide taklit etmek yasaktır.

### 13.19c Mesajlaşma (P10 Task 4)
**Amaç:** Öğretmen↔öğrenci ve öğretmen↔veli sohbeti.
**UI:** `/messages` — sohbet listesi (avatar baş harfi, son mesaj önizlemesi, göreli zaman, okunmamış rozeti);
`/messages/:conversationId` — balonlar (kendi sağda primary zeminde), 1-5 satır büyüyen yazma alanı, engelleme menüsü.
→ `pages/messaging_inbox.md`, `pages/messaging_chat.md`

**Kurallar:**
- **Keyset sayfalama.** Liste `reverse: true` çizilir; geçmişe kaydırma imleci son görülen mesajın
  `sentOnUtc`'sidir. Offset kullanılsaydı yeni mesaj geldiğinde satırlar kayar, kullanıcı bir mesajı
  iki kez görürdü. Sonsuz scroll — "daha fazla yükle" düğmesi yok (ux_rules §6).
- **İyimser gönderim.** Mesaj sunucu yanıtı beklenmeden listeye girer; hata olursa **kaybolmaz**,
  "Tekrar dene" aynı metni yeniden gönderir (ux_rules §4 optimistik güncelleme).
- **Sohbet balonları paket değil, token.** `flutter_chat_ui` bağımlılığı **kaldırıldı** (D-18):
  paket kendi teması, kendi girdi alanı ve kendi model tipleriyle geliyordu ve tasarım sistemine
  uymuyordu. Balonlar `features/messaging/presentation/widgets/messaging_widgets.dart` içinde
  `AppColors`/`AppShadows` token'larıyla yazıldı.
- **Push'tan derin bağlantı ek kod istemez:** sunucu bildirimi `route = "/messages/{conversationId}"`
  ile yazar, kökteki push dinleyicisi bu rotayı olduğu gibi `push` eder.

### 13.20 Profil
**Amaç:** Hesap/güvenlik/bildirim/yardım/çıkış. **UI:** avatar+ad+rol, menü (Kişisel Bilgiler, Şifre Değiştir,
Bildirim Ayarları, Gizlilik, Yardım & Destek, Çıkış Yap — kırmızı), bottom nav. → `pages/more.md`, `pages/account_info.md`

## 14. Veri Modelleri (UI — idealize)

> ⚠️ Bu modeller **UI çizimine yönelik basitleştirilmiş** örneklerdir; gerçek backend domain modelleriyle birebir
> aynı **değildir** (ör. `Student.averageScore`/`attendanceRate` gerçek `StudentProfile`'da yoktur). **Gerçek için** →
> [`../modules/00_genel_bakis.md`](../modules/00_genel_bakis.md) ve [`../modules/veri_modeli.md`](../modules/veri_modeli.md).

```dart
enum UserRole { teacher, student, parent }
enum LessonType { online, faceToFace }       enum LessonStatus { planned, completed, cancelled }
enum AssignmentStatus { active, submitted, completed, late }   enum PaymentStatus { paid, pending, overdue }

class Student { final String id, fullName, grade; final String? avatarUrl; final int averageScore, attendanceRate; final DateTime? lastLessonDate; }
class Lesson  { final String id, studentId, studentName, subject, topic; final DateTime startTime, endTime; final LessonType type; final LessonStatus status; final String? note; }
class Assignment { final String id, title, studentId, studentName; final DateTime assignedAt, dueDate; final AssignmentStatus status; final int submittedCount, totalCount; }
class Payment { final String id, studentId, studentName; final int amountMinor; final String period; final PaymentStatus status; final DateTime? paidAt; }
class StudySession { final String id, studentId, subject, topic; final DateTime startedAt; final DateTime? endedAt; final Duration duration; }
```

## 15. Responsive & Erişilebilirlik

- Metin taşmaları `ellipsis`; KPI kartlarında `Expanded`; grafik alanları oranlı (sabit yükseklik değil); alt buton `SafeArea`.
- Tıklanabilir alan min `44×44`; renk tek başına durum göstergesi değil (metin/badge ile); font scaling; görsellere semantic label.

## 16. Animasyon

Hafif mikro etkileşimler: sayfa geçişi fade+slide, kart scale, progress/circular dolum animasyonu, liste staggered fade-in,
form hatası için sade error text. Paketler: `flutter_animate`, `animations`.

## 17. Kodlama Standartları

- Büyük ekranları küçük widget'lara böl; sayfa dosyasında iş mantığı olmasın (Cubit'e taşı); her kart ayrı widget.
- Sabit string'ler localization'a (`app_strings.dart`); renkler `AppColors`, metin `AppTextStyles` üzerinden — **doğrudan değer yazma**.
- Dosya adı: `*_page.dart`, `*_cubit.dart`, `*_state.dart`, `*_tile.dart`, `*_card.dart`, `*_repository_impl.dart`.

### 17.1 Test sahteleri (`test/helpers/`) — tek nokta kuralı

Bir repository arayüzünün sahtesi (`Fake*`) **test dosyası içinde tanımlanmaz**; `mobile/test/helpers/` altında
tek bir dosyada tutulur ve tüm testler onu import eder. Gerekçe: arayüze yeni metot/parametre eklendiğinde
her test dosyasındaki kopya sessizce eskiyor ve **testler derlenmeyip "atlanıyor"** (A-02 kök nedeni).

| Sahte | Dosya | Ayar noktaları |
|-------|-------|----------------|
| `FakeAuthRepository` | `test/helpers/fake_auth_repository.dart` | `session` (restore/login/register dönüşü), `hangOnRestore` (restore hiç tamamlanmaz), `loginCallCount` / `logoutCount` sayaçları, `FakeAuthRepository.defaultSession(...)` |
| `FakeSchedulingRepository` | `test/helpers/fake_scheduling_repository.dart` | `teacherLessons`, `studentLessons`, `studentCalendar`; yazma metotları `UnimplementedError` atar |
| `FakeMembershipRepository` | `test/helpers/fake_membership_repository.dart` | `snapshot`, `plans`, `referral`; **çağrı başına ayrı hata alanı** (`meError`/`trialError`/…) ve komut sonrası durum (`afterTrial`/`afterCancel`/`afterRedeem`) + çağrı kayıtları |
| `FakeMessagingRepository` | `test/helpers/fake_messaging_repository.dart` | `inbox`, `store` (sunucudaki mesajlar), `detail`; çağrı başına ayrı hata alanı (`inboxError`/`sendError`/…). **`sendError` değiştirilebilir** — "önce hata, sonra başarı" (tekrar dene) senaryosu tek sahteyle kurulur. Sayfalama **gerçek keyset semantiğini** taşır (`beforeUtc`'den eski, yeniden eskiye, `take` kadar): aksi hâlde sayfalama testi yalnız çağrının yapıldığını doğrular, doğruluğunu değil |

Kural: **arayüz imzası değişince yalnız `test/helpers/` altındaki sahte güncellenir.** Yeni bir repository için
ikinci kez yerel sahte yazmak yerine buraya bir `Fake*` eklenir.

```dart
class SectionHeader extends StatelessWidget {        // örnek reusable widget
  final String title; final String? actionText; final VoidCallback? onActionTap;
  const SectionHeader({super.key, required this.title, this.actionText, this.onActionTap});
  @override Widget build(BuildContext c) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
    Text(title, style: AppTextStyles.title),
    if (actionText != null) GestureDetector(onTap: onActionTap,
      child: Text(actionText!, style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w700))),
  ]);
}
```

---

> İlgili: sistem geneli → [`00_genel_bakis.md`](00_genel_bakis.md) · token'lar → [`design_system.md`](design_system.md) ·
> sayfalar → [`../pages/00_pages_index.md`](../pages/00_pages_index.md) · tab widget → [`../tab_widget.md`](../tab_widget.md) ·
> backend (API gerçeği) → [`../modules/00_genel_bakis.md`](../modules/00_genel_bakis.md)

*Mobil Mimari & UI (Flutter) | Güncelleme: 2026-11-17 (P15 T7: §7 token yenileme akışı — tek uçuş, yalnız 400/401'de çıkış) · 2026-09-06 (P13 Task 6b / D-19: §10.1 taşıma durumu yeniden yazıldı — `dashboard` ARB'ye taşındı (48 anahtar) ve `localization_test.dart`'taki feature taraması ile kilitlendi; `auth`/`more` "tam taşındı" sanılıyordu, tarama 91 kalıntı buldu ve durumları 🟡 Kısmi'ye çekildi; görünen metin üretiminin presentation katmanında kalması, `DateFormat` ile gün/ay kısaltmaları, sözleşme değerleri ve `l10n-ignore` blokları kurala bağlandı) · 2026-09-05 (P13 Task 6 / D-18…D-22: **§10 paket listesi gerçeğe göre yeniden yazıldı** (11 kullanılmayan paket kaldırıldı — `flutter_local_notifications` dahil, plan onu "kullanılıyor" sanıyordu), **yeni §10.1 Yerelleştirme (l10n)** — ARB altyapısı, anahtar konvansiyonu, test kurulumu ve taşıma durumu; tüm Türkçe karakter kusurları kapatıldı ve `localization_test.dart` ile kilitlendi) · 2026-09-04 (P10 Task 4: §9 feature listesine `messaging` eklendi, §13.19c mesajlaşma ekranları + keyset/iyimser gönderim kuralları, §10 `flutter_chat_ui` **kaldırıldı** (D-18), §17.1 `FakeMessagingRepository`) · 2026-09-04 (P09 Task 6: §13.19b üyelik/paywall + kök `MembershipCubit` kuralı, §17.1 `FakeMembershipRepository`) · 2026-09-04 (P08 Task 5: §10 `open_filex` gerekçesi, §13.13 gelişim/rapor grafikleri uygulandı) · 2026-09-03 (P03/A-04: §7.1 push bildirim — `PushService` + `FirebasePushBinding` + `DeviceTokenRepository`, oturum yaşam döngüsü ve `data.route` derin bağlantısı) · 2026-09-02 (`USE_MOCK_FALLBACK` varsayılanı `false` — A-05; §17.1 test sahteleri tek-nokta kuralı — A-02) · 2026-08-20 (kod-drift düzeltmesi: study/progress "Planlanan"dan mevcut'a; feature listesi tamamlandı) · 2026-08-19 (Öğrenci alt navigasyonu 4-sekme IA'ya güncellendi: Keşfet sekmesi kaldırıldı, Kronometre/Ders Detayı sekme-dışı push sayfa olarak dokümante edildi)*

*Güncelleme: 2026-11-16 — P18 T4 mobil para ve idempotency.*

## P20 T1 — gerçek verili yüzeyler ve debug rotaları

`/teacher-panel-preview`, `/account-info-preview` ve aynı statik hesap ekranını kullanan `/account-info` yalnız `kDebugMode && enablePreviewRoutes` ile kaydedilir. Tercih testte debug kapısını kapatabilir; release/profile derlemesinde açamaz. More ve öğrenci profilinden statik hesaba giriş gizlidir.

Takvim seed üretmez; öğretmen profili ilk API yanıtından önce/hata sonrasında örnek profil göstermez. Yorum ve aktif öğrenci sayısı gerçek kaynak gelene kadar görünmez. Study yüzeylerinde sabit sayaç/hedef/konu puanı ve işlem yapmayan satırlar kaldırılmıştır. `localization_test` mevcut feature listesine ek olarak P20’nin dokunduğu ekran ve widget dosyalarını tek tek tarar. API’nin sunucudan gelen `message`/validation metni aynen kalır; istemci fallback metni ARB’den alınır (mevcut uygulamanın sabit tr locale’i varsayılan, açık locale seçimi test edilebilir).

P20 T1 inceleme düzeltmesi: `TeacherRepositoryImpl.getProfile` 404 yanıtını normal modda aynen hata olarak iletir; profil yokluğu demo öğretmen üretmez. Demo yalnız `AppConfig.isMockFallbackEnabled("teacher_profile")` açıkken mümkündür; production/beta bu bayrağı engeller. Başarılı gerçek profil yanıtı korunur, yeni profil oluşturma akışı bu göreve eklenmez.

*Güncelleme: 2026-11-16 — P20 Task 3: cache ve oturum sınırı.*

## P20 Task 4 — Ön plan tazeleme

PushEventBus DI’da tek örnektir; PushService giriş/çıkışta oturum kimliğini etkinleştirir/temizler. Oturum kuşağı gecikmiş okuma sonuçlarını eler; en son 128 FCM messageId tekrarları tekilleştirilir. Firebase onMessage yetkili bildirim/mesaj API okumalarını tetikler; bildirim dokunması ayrı güvenli rota akışında kalır. Açık sohbet yalnız rota en üstte ve uygulama resumed iken 10 sn poll yapar; dönüşte anında tazeler, kapanınca timer/abonelikleri iptal eder. Token yazmaları sıralıdır: çıkış öncesi bekleyen izin/token sonucu atılır, geç başarılı kayıt bir sonraki kullanıcı kaydından önce kaldırılır. Ağda token kaldırma başarısızlığı loglanır; sunucuda iptal garantisi yoktur. Platformdan bağımsız akış testlidir; gerçek cihaz FCM Q8/P25 kapısıdır.

Güncelleme: 2026-11-16


### P20 Task 5 — Yaşam döngüsü ve gönderim süresi

P20 T5: `core/bloc/safe_emit.dart` içindeki `SafeEmit<S>` kapanmış Cubit’e geç state gönderimini eler. Auth, chat, conversations, student_report, lesson_resources, progress, teacher_reports, settings, notification_center, password_reset ve email_verification Cubit’leri kullanır. Bu koruma istek iptali değildir; mevcut oturum/okuma kuşakları, push aboneliklerinin ve poll zamanlayıcısının kapatılması sürer. Rapor indirilirken ekran kapanırsa dosya açılmaz; çok adımlı rapor/gelişim okumaları kapanışta devam etmez. Auth login/register/restore beklenmeyen hatada genel ARB mesajıyla `unauthenticated` olur, yalnız hata türü loglanır; push kaydı hatası başarılı oturumu düşürmez. `ApiClient.postFile/postMultipart` tüm FormData gönderimlerinde (idempotent tekrar dahil) **120 saniye sendTimeout** kullanır. JSON isteklerinin varsayılan 15 saniyesi ve bağlantı/yanıt süreleri korunur.

Güncelleme: 2026-11-16

### P20 Task 6 — Bekleyen yazmanın oturum ve anahtar sahipliği

`ApiClient` bir belirsiz POST sonucunun tekrar anahtarını yalnız aynı oturum kuşağında saklar; başarı veya kesin hata sonrasında silerken de hem kuşağı hem kayıtlı anahtarı karşılaştırır. Aynı kullanıcı çıkıp yeniden giriş yapsa bile eski 200/400/500 yanıtı yeni oturumun bekleyen yazmasını silemez. Böylece yeni oturumdaki manuel tekrar ilk anahtarı korur. Koruma süreç belleğindedir; uygulama kapanışı veya sunucunun erişilemeyen idempotency deposu için ek garanti vermez.

Güncelleme: 2026-11-16

## 16 Kasım 2026 — Ekran onarımı

Ders detayı sabit örnek kayıtlar yerine gerçek oluşumun oturum/not/ödev/ödeme kayıtlarını okur. Ödev formu tamamlanmış oturum seçer; mevcut not alanlarını korur ve ödev bulunan takipte tekrar oluşturmayı kapatır. Ortak `AdaptiveCardGrid`, kart yüksekliği ve sütun sayısını metin ölçeğine uyarlar; ekran matrisi `test/shared/all_pages_layout_test.dart` dosyasındadır.

Oturum JSON modelinde `occurrenceStartAtUtc` korunur. Eşleştirme bu orijinal anahtarı kullanır; alanı olmayan eski kayıtta `plannedStartAtUtc` kullanılır. Ertelemede güncel başlangıç ile orijinal anahtar birbirinden ayrılır.

### 16 Kasım 2026 — Canlı giriş kontrolü

Güncelleme: 2026-11-16. macOS Debug/Profile ve Release sandbox ağ istemcisi izni taşır. Geliştirme sertifikası olmayan debug/profile derlemeler tokenları sistem login Keychain içinde saklar; Release Data Protection Keychain ve keychain entitlement kullanır, imzalama sertifikası ister. Sandbox ve şifreli depolama korunur.

Web güvenli depolama ilk şifreleme anahtarını oluştururken yarış oluşmaması için access/refresh token yazımları sırayla beklenir. Oturum profili bu yazımlar tamamlanınca kaydedilir. API interceptor güvenli depolama okuma hatasında isteği reddederek sonsuz yüklemeyi önler. Anonim login/register eski tokenı okumaz; bozuk eski oturumdan yeniden giriş mümkündür. Backend endpoint sözleşmeleri değişmez.

## P21 T1 — Davet katmanı

Students altında ayrı `StudentInvitationRepository` ve `StudentInvitationsCubit` bulunur; mevcut StudentRepository sorumluluğu genişletilmez. `/student-invitations` Teacher rotasıdır. Yazmalar idempotency anahtarı taşır, tek uçuşlu çalışır, başarı sonrası liste sunucudan tazelenir; geç okuma cevabı mutasyon sonucunu ezmez. Ortak InviteCodeField/Card kod doğrulama, süre, kopyalama ve paylaşımı sağlar. `share_plus: 11.0.0` mevcut Android Gradle 8.9.1/Gradle 8.12 ile uyumlu gereksinimleri nedeniyle sabitlendi ([paket belgesi](https://pub.dev/packages/share_plus/versions/11.0.0)); iPad kaynak dikdörtgeni verilir. Sistem paylaşımı iptali başarı mesajı üretmez.

Güncelleme: 2026-11-16

## P21 Task 2 — Öğrenci veli ve profil akışları

`StudentParentsCubit` listeleme/onay/ret/kaldır ve self daveti yönetir; mutasyon sonrası sunucuyu okur, 409 onay sonucunu doğrular, geciken yüklemeyi kuşak numarasıyla ezer. `/student/parents` ve `/student/profile/edit` Student rotalarıdır. Profil adı güncel StudentRepository kaynağından gelir. ApiClient PATCH, POST ile ortak idempotency/retry çekirdeğini kullanır; anahtar kimliği HTTP methodunu da içerir. Yeni ekranlar tr/en ARB kullanır.

Güncelleme: 2026-11-16


## P21 Task 3 — Veli katılımı ve panel

ParentCubit yükleme ve çocuk seçimi istek kuşağı, kullanıcı ve öğrenci kimliğiyle korunur. Liste yenilemede geçersiz seçim ve dashboard temizlenir. Kod claim tek uçuşludur; başarı gerçek bağ listesinden doğrulanır. isShared JSON alanı korunur; 403 erişim kaybı ve ağ/500 yeniden deneme ayrıdır.

Güncelleme: 2026-11-16


## P21 Task 4 — Öğretmen takvim işlemleri

SchedulingRepository tipli TimeOffBlock/CreatedTimeOff/LessonChangeRequest sözleşmeleriyle mevcut API’ye bağlanır. SchedulingCubit pencere yüklemeleri istek kuşağıyla korunur; ders ve tatil aynı aralıkta okunur. LessonRequestsCubit tek uçuş ve 409 yeniden okuma sağlar. DELETE idempotent seçeneği ortak belirsiz yanıt tekrar anahtarını kullanır. Yeni `/lesson-requests` rota matrisi ve tr/en/dar görünüm testlerine eklendi.

Güncelleme: 2026-11-17

### P21 T5 — Ödeme ve bağ durumları

`PaymentDeclarationsCubit` öğretmenin bekleyen beyanlarını ve gerçek ödeme kayıtlarını yükler; para birimi kayıt üzerinden çözülür. `DeclarePaidSheet` açılışta sunucudan kendi beyanını okur; ağ hatasında yazmayı kapatır. `StudentDetailCubit` profil ve öğretmen bağını ayrı okur; ücret/arşiv işlemlerinden sonra bağ kaynağı yenilenir. `StudentsCubit` arşiv filtresini korur ve nesil sayacıyla eski yanıtları eler. `ApiClient.put` mevcut idempotent ortak yazma altyapısını kullanabilir.


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğrenci takvim rotası seri kimliğine ek orijinal `occurrenceStartAtUtc` ve görünür `startAtUtc` ipucu taşır. İpucu yalnız yetkili takvim okumasının penceresini seçer; kimlik yerine kullanılmaz. Detay doğrulanmış oluşumu ve salt okunur oturum listesini eşler. `StudentLessonRequestsCubit` tek uçuş, 409 yeniden okuma, kullanıcı/istek kuşağı ve dispose koruması sağlar.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

AccountRepository /me ve mevcut deletion-request GET/POST/DELETE uçlarını kullanır; AccountCubit tek uçuş ve geç yanıt/dispose korumasıyla gerçek sunucu tarihlerini taşır. /account-info üretimde üç role açıktır. Registration tek Identity isteğinde noticeVersion ve ayrı kapalı seçimleri gönderir; isteğe bağlı Settings kurulumu başarısızsa hesap authenticated kalır ve Gizlilik ekranında ayrı hata gösterilir. SettingsCubit paylaşımı iyimser açmaz; hata sonrası etkin sunucu durumunu yeniden okur.

Güncelleme: 2026-11-17


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.


## P21 T9 — Üç rol kapanış doğrulaması

Güncelleme: 2026-11-17

Gerçek PostgreSQL/Redis HTTP senaryosu: öğretmen profili → öğrenci daveti/kodla claim ve kanonik profil → öğrencinin koduyla veli doğrudan Approved → seçili tekrar oluşumundan tamamlanan ders/tek ücret → veli Ödedim → öğretmen onayı/tek tahsilat (tekrar onay 409). Ayrı senaryoda öğretmenin kayıtlı veli bağı Pending gelir; öğrenci onay/ret/iptal eder, iptal sonrası panel ve yeni mesaj 403 olur, sohbet geçmişi okunur. Davet kodu ve bağ kimlikleri API yanıtından alınır. T6 testleri kaynak erişimi, orijinal oluşum ve öğretmen onaylı erteleme/iptali kapsar.

Mobil gerçek router/cubit ağacında üç rolün davet, Velim, takvim, ödeme, talep, sohbet ve hesap girişleri; çıkışta önbellek/bildirim temizliği doğrulandı. Kayıt ekranından girişe geçiş seçilen öğrenci/veli rolünü korur. Bu fake testleri gerçek cihaz kanıtı değildir. Hukuk/yayın onayı P27, fiziksel cihaz/FCM ve mağaza işleri P25, IAP P28 açıktır. İsteğe bağlı paylaşım olmadan kayıt açılır; öğrenci dersi doğrudan iptal edemez.

Güncelleme: 2026-12-02 — Öğrenci Profil PR2: Öğretmenlerim listesine profilden giriş kalktı (öğretmenler Profil kişi şeridinde).

Güncelleme: 2026-12-02 — §13.19b Plus'a geç PL1 vitrini.

Güncelleme: 2026-12-03 — Veli Ödevler VÖ1: `/parent/assignments` derin bağlantısı ayrı `ParentAssignmentsPage`'i açar.

Güncelleme: 2026-12-03 — Eski `/student/teacher` listesi silindi (rota, erişim kaydı, sayfa ve 7 çeviri anahtarı).

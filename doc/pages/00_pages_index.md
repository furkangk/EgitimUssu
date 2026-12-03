---
title: "Sayfa (Ekran) Dokümanları — İndeks"
summary: "doc/pages/ altındaki tüm sayfa dokümanlarının indeksi: route, dosya, veri durumu tablosu (Auth/Dashboard/Students/Study/Lesson Sessions/Scheduling/Payments/Assignments/Teacher Profile/Progress/Reporting/Membership/Messaging/More/Notifications/Parent)"
tags: [sayfa-index, indeks, mobil]
authority: derived
updated: 2026-12-03
---

# 📱 Sayfa (Ekran) Dokümanları — İndeks

> Her dosya, kodda **var olan** bir Flutter ekranını belgeler (route, dosya, state, veri kaynağı, durum).
> Kaynak: `mobile/lib/core/routing/app_router.dart` + feature klasörleri.
> **Yeni ekran eklendiğinde buraya bir satır + ekranın md'si eklenir** (bkz. kökteki `CLAUDE.md`).
> **Son güncelleme:** 2026-12-03 (Veli Ödevler VÖ1: `/parent/assignments` ayrı sayfa — ayrıntı [parent](parent.md#ödevler-vö1--parentassignments)) · 2026-12-02 (Çocuklarım ÇK1: `/parent/children` yeniden çizildi, yeni itilen rota `/parent/children/add` — ayrıntı [parent](parent.md)) · 2026-12-02 (Plus'a geç PL1: `/membership/paywall` lacivert vitrin + yan yana fiyatlar; ürün adı Premium → Plus — ayrıntı [paywall](paywall.md)) · 2026-12-02 (Profil PR2: `/student/profile` hedef kartı + kişi şeridi + ayar karoları; Öğretmenlerim listesine profilden bağlantı kalktı — ayrıntı [study_student](study_student.md)) · 2026-11-28 (Öğretmenlerim Ö1: `/student/teacher` bağdan beslenen kişi satırları; yeni itilen rotalar `/student/teacher/:teacherUserId` (tam sayfa öğretmen ayrıntısı) ve `/student/teacher/join` (tam sayfa "Öğretmen ekle") — ayrıntı [study_student](study_student.md)) · 2026-11-28 (öğrenci Ders Detayı D2b + test formu ön doldurma — ayrıntı `study_student.md`) · 2026-11-28 (Notlarım N2: `/study/notes` gruplu liste + arama ve kendiliğinden kaydeden tam ekran not sayfası; giriş ders detayından, `?subject=&new=1` ile yeni not — ayrıntı [study_student](study_student.md)) · 2026-11-28 (Hedefler H1: `/student/goals-overview` yerinde düzenleme + paylaşım kartı; `/study/goals` yönlendirmeye döndü) · 2026-11-27 (rol başlığı + S2 alt menü: tüm oturumlu ekranlar `RoleScaffold` kullanır, AppBar/geri düğmesi yok; öğrenci Çalışma sekmesi "Ç7" ana sayfa ve Kronometre "K6" yenilendi — ayrıntı ilgili sayfa md'lerinde) · 2026-11-16 (57 rota ekran onarımı; ayrıntılar aşağıda) · 2026-09-05 (P13 Task 7: `device_sessions` sayfa md'si eklendi; `/account/sessions` rotası ve `/more` → "Cihaz oturumları" girişi — M01-4/D-03) · 2026-09-04 (P10 Task 4: `messaging_inbox` + `messaging_chat` sayfa md'leri eklendi; `/messages` ve `/messages/:conversationId` rotaları; giriş noktaları — öğretmen `/more` "Mesajlar", öğretmen öğrenci detayı "Mesaj Gonder", öğrenci `/student/profile` "Mesajlar" ve `/student/teacher` kartında "Mesaj gönder", veli ana sayfa başlık ikonu — D-08) · 2026-09-04 (P09 Task 6: `membership` + `paywall` sayfa md'leri eklendi; `/membership` ve `/membership/paywall` rotaları; `/more` "Uyelik" aktif — D-10/D-15) · 2026-09-04 (P08 Task 5: `progress_overview` + `teacher_reports` sayfa md'leri eklendi; `/student/reports` ve `/teacher/reports` rotaları; `/more` "Raporlar" aktif; veli çocuk detayına gelişim grafikleri) · 2026-09-03 (P05/D-14..D-17: `/settings/notifications` + `/settings/privacy` eklendi; `/more` sahte kartlardan temizlendi; veli ekranlarındaki `mock-parent-user` sentinel'i kaldırıldı) · 2026-09-03 (P04/M06-1: ders detayına "Kaynaklar" sekmesi — 🔴 → 🟡) · 2026-09-03 (P03/D-11: `/notifications` bildirim merkezine dönüştü — sayfa md'si eklendi, 🟡 → 🟢) · 2026-09-02 (P02/D-01, D-02: şifre sıfırlama + e-posta doğrulama ekranları ve `egitimussu://` derin bağlantısı) · 2026-08-20 (kod-drift düzeltmesi: payments_list/students_list rozetleri 🔴→🟡 — gerçek API + demo fallback) · 2026-08-19 (temizlik Geçiş 3 — kod-senkron: eksik `/notifications` ekranı eklendi; ekran envanteri koddan doğrulandı)

**Veri durumu:** 🟢 gerçek API'ye bağlı · 🟡 karışık (kısmen demo) · 🔴 tamamen demo/UI.

## Auth
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Karşılama | `/` | [auth_welcome](auth_welcome.md) | — |
| Hesap türü seçimi | `/role-selection` | [auth_role_selection](auth_role_selection.md) | — |
| Giriş | `/login` | [auth_login](auth_login.md) | 🟢 |
| Kayıt | `/register` | [auth_register](auth_register.md) | 🟢 |
| Şifremi unuttum (kod isteme) | `/password-reset` | [auth_password_reset](auth_password_reset.md) | 🟢 |
| Şifremi unuttum (yeni şifre) | `/password-reset/confirm` | [auth_password_reset](auth_password_reset.md) | 🟢 |
| E-posta doğrulama | `/verify-email` | [auth_email_verification](auth_email_verification.md) | 🟢 |

## Dashboard
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Öğretmen paneli | `/dashboard` | [dashboard](dashboard.md) | 🟡 |
| Panel önizleme | `/teacher-panel-preview` | [dashboard_preview](dashboard_preview.md) | 🔴 |

## Students
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Öğrenci listesi | `/students` | [students_list](students_list.md) | 🟡 |
| Öğrenci detayı | `/students/:studentId` | [students_detail](students_detail.md) | 🔴 |

## Study (Öğrenci — Bireysel Çalışma, M08)
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Çalışma (sekme) | `/student-home` | [study_student](study_student.md) | 🟢 |
| Derslerim (sekme) | `/student/lessons` | [study_student](study_student.md) | 🟢 (eski `/student/calendar` redirect'lenir; birleşik ders programı; 2026-11-28: D3-A düzeni — noktalı ay + zaman çizelgesi kartları, yerinde açılan kart eylemleri, ders formu v2) |
| Ders Detayı (push) | `/student/lessons/:id` | [study_student](study_student.md) | 🟢 D2b (2026-11-28): özet kart (Katıl/Haritada aç, Mesaj, ⋯ talep) + kart içi kısayollar (Çalış · Not ekle · Testler · Konular) + Ödevler/Notlarım/Kaynaklar sekmeleri |
| Performans (sekme) | `/student/performance` | [study_student](study_student.md) | 🟢 (**PF1-B, 2026-11-29:** dönem düğmesi + genel özet + süreye göre ders kartları [net grafiği, doğru/yanlış/boş, konulara göre süre] + Konu gelişimi / Çalışma geçmişi bağlantıları; eski `/student/tests` redirect'lenir, `/student/studies` `/student-home`'a redirect) |
| Profil (sekme) | `/student/profile` | [study_student](study_student.md) | 🟢 PR2 (2026-12-02): hedef kartı + öğretmen/veli şeridi (bekleyen veli talebi burada onaylanır) + Mesajlar + 2×2 ayar karoları + onaylı çıkış |
| Hedefler (Çalış sekmesi kısayolu) | `/student/goals-overview` | [study_student](study_student.md) | 🟢 (2026-11-28: H1 — günlük/haftalık/net kartları yerinde düzenlenir, ücretsiz üyede net kilidi, "Kimler görebilir?" paylaşım kartı; 2026-07-21: erişim yolu Diğer yerine Çalış kısayolları) |
| Öğretmenlerim (2026-12-02'den beri profilden bağlantı yok; öğretmenler Profil şeridinde) | `/student/teacher` | [study_student](study_student.md) | 🟢 Ö1 (2026-11-28): öğretmen–öğrenci bağından beslenen kişi satırları (dersi olmayan bağlı öğretmen de görünür) + satırdan mesaj + "Öğretmen ekle" satırı |
| Öğretmen ayrıntısı (push) | `/student/teacher/:teacherUserId` | [study_student](study_student.md) | 🟢 tam sayfa profil (Deneyim/Eğitim/Saatlik, Konum, Ders biçimi, biyografi) + "Mesaj gönder"; profil 404 → ad + mesaj (2026-11-28) |
| Öğretmen ekle (push) | `/student/teacher/join` | [study_student](study_student.md) | 🟢 tam sayfa davet kodu formu → `/api/students/links/claim` (2026-11-28) |
| Kronometre | `/study/timer` | [study_student](study_student.md) | 🟢 |
| Deneme gir | `/study/test` | [study_student](study_student.md) | 🟢 (2026-11-28: `?subject=&type=` ile ön doldurma) |
| Hedefler & paylaşım (eski) | `/study/goals` | [study_student](study_student.md) | ↪ `/student/goals-overview`'a yönlenir (2026-11-28; eski form silindi) |
| Çalışma geçmişi | `/study/history` | [study_student](study_student.md) §G3 (ay ısı takvimi + Testler, yerinde düzenle/sil) | 🟢 |
| Rozetler (Profil › rozet özeti) | `/study/achievements` | [study_student](study_student.md) §R2 (seçili rozet paneli + vitrin) | 🟢 (R2 2026-11-28; giriş artık Profil'deki rozet özeti) |
| Dersler & Konular (Derslerim → Ders araçları) | `/study/catalog` | [study_student](study_student.md) | 🟢 (2026-07-09: ders/konu kataloğu yönetimi) |
| Notlarım (Ders detayı) | `/study/notes` | [study_student](study_student.md) | 🟢 (2026-11-28: N2 defter — Bugün/Bu hafta/Daha önce gruplu liste + arama, kendiliğinden kaydeden tam ekran not sayfası, onaylı silme; `?subject=…&new=1` ile doğrudan yeni not · 2026-07-09: öğrenci kendi ders notları) |
| Gelişimim (Performans sekmesi kısayolu) | `/student/progress` | — | 🟡 (2026-07-09: M10 konu hâkimiyeti/eksik-güçlü; Task 6, 2026-07-21: erişim yolu Diğer yerine Performans) |

## Lesson Sessions
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Dersler | `/lesson-sessions` | [lesson_sessions_list](lesson_sessions_list.md) | 🟡 |
| Ders detayı | `/lesson-sessions/detail` | [lesson_detail](lesson_detail.md) | 🟢 gerçek oluşuma bağlı not/ödev/kaynak/ödeme |
| Ders notu formu | `/lesson-notes/new` | [lesson_note_form](lesson_note_form.md) | 🟡 gerçek API; tamamlanmış oturumlarda not kaydı, ödev içeren takip güncellemesi kapalı |
| Ders notu görüntüleme | `/lesson-sessions/detail/note` | [lesson_note_view](lesson_note_view.md) | 🟡 payload görüntüleme; demo fallback yok |

## Scheduling
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Takvim | `/scheduling` | [scheduling](scheduling.md) | 🟡 |

## Payments
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Ödeme takibi | `/payments` | [payments_list](payments_list.md) | 🟡 |
| Ödeme ekle | `/payments/new` | [payment_form](payment_form.md) | 🟢 |

## Assignments
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Ödevler (öğretmen) | `/assignments` | [assignments](assignments.md) | 🟢 (liste + filtre; 2026-09-04: karta dokununca **değerlendirme alt sayfası** — puan 0–100 + geri bildirim, M06-4) |
| Ödev/takip | `/assignments/new`, `/assignments/:lessonSessionId` | [assignment_follow_up](assignment_follow_up.md) | 🟢 |
| Ödevlerim (öğrenci) | `/student/assignments` | [assignments](assignments.md) | 🟢 (2026-11-29 **ÖD2**: son güne göre gruplar Gecikti/Bu hafta/Sonra/Tarihsiz/Öğretmende + katlanır Biten) |
| Ödev detayı (öğrenci) | `/student/assignments/:assignmentId` | [assignments](assignments.md) | 🟢 (2026-12-02 **ÖDD1**: ödev kartı + 3 adımlı durum kartı, işlemler kartta — Bitirdim onaylı, dosya seç → Teslim et; katlı Teslimlerin; alt çubuk yok) |

## Veli

| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Veli ana sayfa | `/parent` | [parent](parent.md) | 🟢 |
| Veli Ödevler (VÖ1) | `/parent/assignments` | [parent](parent.md#ödevler-vö1--parentassignments) | 🟢 (2026-12-03: özet çubuğu, son güne göre gruplar, yerinde ayrıntı, katlı Onaylananlar; ortak çocuk seçici) |
| Veli ödeme özeti | `/parent/payments` | [parent](parent.md) | 🟢 onaylı çocuk dashboard'u |
| Veli Dersler (VD1) | `/parent/lessons` | [parent](parent.md#dersler-vd1--parentlessons) | 🟢 (2026-12-02: sıradaki ders kartı, sonraki dersler, son ders, öğretmen notları; ortak çocuk seçici) |

## Teacher Profile
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Öğretmen profili | `/teacher-profile` | [teacher_profile](teacher_profile.md) | 🟢 |

## Progress / Reporting (M10 · M14)
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Gelişim (konu dağılımı + snapshot çizgi grafiği) | `/student/progress?studentId=` | [progress_overview](progress_overview.md) | 🟢 (P08 Task 5: `ProgressCubit` + `fl_chart`; öğretmen/veli kapsamı aynı gövdede) |
| Çalışma analizi + PDF rapor | `/student/reports?studentId=` | [teacher_reports](teacher_reports.md) §2 | 🟢 (AN3, 2026-12-02: tek grafik Süre/Çalışma/Test · 8 hafta/6 ay + derslerde aylık net oranı + tek satır PDF; `402` → Plus'a geç) |
| Öğretmen raporları (aylık özet + boş zamanlar) | `/teacher/reports` | [teacher_reports](teacher_reports.md) §1 | 🟢 (M14-1/M14-5 projeksiyonları) |

## More / Settings
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Diğer/Ayarlar | `/more` | [more](more.md) | 🟢 (sahte sheet'ler kaldırıldı — D-14/D-15; **"Raporlar" P08'de**, **"Uyelik" P09 Task 6'da aktifleşti** → `/membership`; "Plus üye" rozeti artık gerçek üyelikten gelir) |
| Üyelik | `/membership` | [membership](membership.md) | 🟢 |
| Plus'a geç (paywall) | `/membership/paywall` | [paywall](paywall.md) | 🟡 (PL1 vitrin 2026-12-02; katalog + deneme gerçek; satın alma P28) |
| Bildirim ayarları | `/settings/notifications` | [settings_notifications](settings_notifications.md) | 🟢 |
| Gizlilik ve güvenlik | `/settings/privacy` | [settings_privacy](settings_privacy.md) | 🟢 |
| **Cihaz oturumları** | `/account/sessions` | [device_sessions](device_sessions.md) | 🟢 (M01-4/D-03) |
| Hesap bilgileri | `/account-info` (üretim); `/account-info-preview` (debug) | [account_info](account_info.md) | 🟢 |

## Messaging (Mesajlaşma)
> `mobile/lib/features/messaging/` · `ConversationsCubit` / `ChatCubit` · `MessagingRepository` · üç rol de aynı ekranları kullanır.

| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Mesajlar (gelen kutusu) | `/messages` | [messaging_inbox](messaging_inbox.md) | 🟡 (liste/rozet gerçek; karşı tarafın **adı** sunucudan gelmiyor, rol etiketi gösterilir) |
| Sohbet | `/messages/:conversationId` | [messaging_chat](messaging_chat.md) | 🟡 (mesaj/gönderim/okundu/engelleme gerçek; şikayet P12, gerçek zamanlı v2) |

## Notifications
| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Bildirimler (bildirim merkezi) | `/notifications` | [`notifications.md`](notifications.md) | 🟢 (`NotificationsPage` + `NotificationCenterCubit`; Tümü/Okunmamış filtresi, okundu, `route` derin bağlantısı, zil rozeti — mock fallback yok) |

## Parent (Veli)
> `mobile/lib/features/parent/` · `ParentCubit` · `ParentRepository` (mock fallback) · `ParentBottomNav` · rol bazlı `/parent` yönlendirme (`app_router.dart`).

| Ekran | Route | md | Veri |
|-------|-------|-----|------|
| Veli ana sayfa (çocuk seçici + haftalık KPI + çubuk grafik + ödeme özeti) | `/parent` | — | 🟡 (oturum yoksa `SessionRequiredView` — D-17) |
| Çocuklarım ÇK1 (çocuk kartları: son 7 gün / açık ödev / biten ders; bekleyen; katlanır geçmiş; boşken kod formu) | `/parent/children` | [parent](parent.md) | 🟢 |
| Çocuk ekle (tam sayfa davet kodu) | `/parent/children/add` | [parent](parent.md) | 🟢 |
| Çocuk detayı **ÇD1 Gelişim** (son 7 gün + 8 hafta, derslere göre başarı, denemeler, sekme bağlantıları) | `/parent/child-detail` | [parent](parent.md) "Çocuk detayı (ÇD1)" | 🟢 |
| Bildirim tercihleri (switch + kanal) | `/parent/notifications` | — | 🟡 |
| Veli profili (+ çıkış) | `/parent/profile` | — | 🟡 |

---

> **Not:** Bu indeks yalnızca **kodda var olan** ekranları belgeler (öğretmen + **veli** tarafı). **Planlanan** öğrenci
> ekranları ve yeni özellik ekranları (mesajlaşma, ilan/keşif, üyelik/paywall) için rol ve modül dokümanlarına bakın →
> [`../roles/ogrenci.md`](../roles/ogrenci.md), [`../roles/veli.md`](../roles/veli.md), [`../modules/00_genel_bakis.md`](../modules/00_genel_bakis.md).
> Yeni ekran kodda eklendikçe buraya bir satır + ekranın md'si eklenir (bkz. kökteki `CLAUDE.md`).

*Güncelleme: 2026-11-17 — P19 Task 7: ödev listeleri belgesi ve sonsuz kaydırma.*

## 16 Kasım 2026 — Mevcut ekranlarda taslak uyumu

Yeni ürün rotası eklenmedi. Program, mevcut `/scheduling` ve `/lesson-sessions` için ortak kabuktur. Öğrenci detayı ve Diğer ekranlarının güncel düzeni ilgili sayfa belgelerinde açıklanır. Görsel kaynak 55 sayfalık EğitimÜssü Ekran Taslakları PDF'idir; örnek içerikler ürün verisine taşınmadı.

Güncelleme: 2026-11-16

## 16 Kasım 2026 — Ekran onarımı

Gerçek router üzerinde **57 ürün rotası × 3 görüntü koşulu = 171 senaryo** tarandı. Misafir, öğretmen, öğrenci ve veli ekranları; 390 dp tr/en ve 320 dp / 1,5× tr. `all_pages_behavior_test.dart` kayıt ilişkileri, eksik payload, ödev kaydı ve para kesilmesini doğrular. Önizleme/redirect alias’ları ayrı ürün sayfası sayılmadı. Yerel görsel rapor `output/page-audit/review.html`; fiziksel cihaz ve tüm sunucu yazma senaryoları bu matrisin kanıtı değildir.

## P21 T1 — Davetler

| Sayfa | Rota | Rol |
|---|---|---|
| [Davetler](student_invitations.md) | `/student-invitations` | Teacher |

Güncelleme: 2026-11-16

## P21 Task 2 ekranları

| Sayfa | Rota | Kapsam |
|---|---|---|
| [Velim](student_parents.md) | `/student/parents` | Student, gerçek veli bağları ve davet kodu |
| Profilimi düzenle | `/student/profile/edit` | Student, sahiplik PATCH formu |

Güncelleme: 2026-11-16


## P21 Task 3 — Veli katılımı ve panel

Mevcut `/parent/children`, `/parent/child-detail`, `/parent/profile` ve ana panel güncellendi: satır içi kod, bağlantı geçmişi, gerçek hata/erişim durumları ve hesap menüleri. Yeni rota yoktur; ayrıntılar [veli ekranı](parent.md).

Güncelleme: 2026-11-16


## P21 Task 4 — Öğretmen takvim işlemleri

| Ekran | Rota | Belge |
|---|---|---|
| Öğretmen ders talepleri | `/lesson-requests` | [Ders talepleri](lesson_requests.md) |

Güncelleme: 2026-11-17

- [Ödeme beyanları](payment_declarations.md): veli beyan durumu ve öğretmen onay/ret (`/payment-declarations`).


## P21 T6 — Oluşum talebi ve kaynak erişimi

Öğrenci ders detayı erteleme/iptal talebi ve kalıcı durumları; öğretmen `/lesson-requests` tür ve iptal ücreti teyidini içerir. Yeni bağımsız rota eklenmedi; mevcut ders detay linki orijinal oluşum anahtarını taşır.

Güncelleme: 2026-11-17


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

/account-info artık üretimde üç rolün ortak hesap ekranıdır; preview flag gerektirmez. /account-info-preview debug tercihi arkasında kalır. Kayıt ve Gizlilik sayfaları sürümlü metin/ayrı rıza seçimleriyle güncellendi.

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

Güncelleme: 2026-11-28 — Rozetler R2 (seçili rozet paneli + Tümü/Kazanılan/Yoldaki + 3 sütun vitrin).

Güncelleme: 2026-11-28 — Çalışma geçmişi G3 (ay takvimi + seçili gün + Testler; Haftalık sekmesi ve yüzen manuel seans düğmesi kalktı).

Güncelleme: 2026-11-28 — Notlarım satırı: giriş "Ders detayı", N2 notu.

Güncelleme: 2026-11-29 — ÖD2 öğrenci Ödevlerim + ödev detayı satırları.

Güncelleme: 2026-12-02 — Profil PR2 satırı; Öğretmenlerim satırına giriş notu.

Güncelleme: 2026-12-02 — Ödev detayı (öğrenci) satırı: ÖDD1.

Güncelleme: 2026-12-02 — Çalışma analizi satırı: AN3.

Güncelleme: 2026-12-03 — Veli Dersler satırı: VD1 ayrı sayfa.

Güncelleme: 2026-12-03 — Veli Çocuk detayı satırı: ÇD1.

---
title: "Veli Rolü"
summary: "Veli, çocuğun gelişimini ve öğretmen etkileşimlerini şeffaf grafik/rapor ağırlıklı biçimde izleyen read-model rol"
tags: [rol, veli, read-model]
status: "🟡"
authority: derived
updated: 2026-12-03
---

# 👪 Veli Rolü — Detaylı Tasarım Dokümanı

> **Öncelik: 3️⃣** · **Faz 2-3 — Veli Paneli** · **Durum: 🟡 Kısmi (Faz 2 uygulandı)**
>
> **Amaç:** Veli, çocuğunun gelişimini **şeffaf** ve **grafik/rapor ağırlıklı** biçimde takip etsin; özel ders alıyorsa
> ödemeleri ve öğretmen etkileşimlerini izlesin.
>
> İlgili: [`00_roller_genel_bakis.md`](00_roller_genel_bakis.md) · [`ogrenci.md`](ogrenci.md) · [`ogretmen.md`](ogretmen.md) · [`../modules/m09_parents.md`](../modules/m09_parents.md)
> **Güncelleme:** 2026-12-03


**Ders hatırlatması (P17 T6):** Gelecek 7 günün her aktif oluşumu için öğretmen, bağlı öğrenci hesabı ve ders tercihi açık onaylı velilere ayrı push planlanır. Genel push/ders tercihi gönderimde uygulanır; veli onayı yeniden denetlenir. İptal/silme eski hatırlatmayı kapatır, erteleme saati/metni yeniler. Başlayan ders veya 30 dakikadan fazla gecikmiş uyarı gönderilmez. Gerçek cihaz FCM doğrulaması Q8/P25 T5'tedir.

---

> **P17 Task 3 (2026-11-15):** Veli `GET /api/lesson-sessions` ve `/{id}` üzerinden yalnız **onaylı** çocuklarının oturumlarını okuyabilir. Bağ iptali/ret sonrası liste kapsamından çıkar ve detay 403 olur. Bu, API erişiminin doğrulanmasıdır; mobil rol akışının tamamı P21 kapsamındadır.

**P18 T2 (2026-11-15):** Öğretmenin veli beyanını onaylaması `ParentDeclaration` yöntemiyle kalıcı tahsilat hareketi açar. Sonradan not/vade düzenlemek bu tahsilatı silmez; iade ayrı harekettir. Beyan hâlâ güncel kalan bakiyeyi tam kapatmalıdır; P18 T3 ile ödeme başına tek bekleyen beyan vardır; ikinci istek 409 alır. Ret sonrası tekrar beyan verilebilir. Kendi beyanınızın onay/ret sonucu bildirim merkezine gelir; üyelik kapısı yoktur.


## 1. Tasarım İlkesi
Veli, **kendi verisi üretmeyen**, çoğunlukla diğer modüllerin verisini veli perspektifinden **okuyan/birleştiren** bir roldür (read-model). Velinin önceliği çocuğun **gelişim takibidir** ve bu güçlü **grafik ve raporlarla** desteklenmelidir.

> **Önemli kural:** Veli **yalnızca gerçek, kayıtlı bir kullanıcı** olabilir (öğrenci manuel olabilir; veli olamaz). Veli–çocuk bağı **onaya** dayalıdır ve bir velinin **birden çok çocuğu** olabilir.

---

## 2. Kullanıcı Tipi ve Giriş
- Kayıt: `Parent` rolüyle (gerçek kişi) — [`../modules/m01_identity.md`](../modules/m01_identity.md) (`UserRole.Parent = 4`).
- Çocuğa bağlanma: davet kodu / öğrenci e-postası ile **onaylı** bağ (`ParentChildLink`). Bağ noktası kodda hazır: `StudentProfile.ParentUserId`.

---

## 3. İki Veri Kaynağı (PRD M09)

| Kaynak | İçerik | Önkoşul | Modül |
|--------|--------|---------|-------|
| **Bireysel çalışma** | Haftalık çalışma süresi, konu dağılımı, test performansı, seri | Öğretmen gerekmez | [`m08_study`](../modules/m08_study.md) |
| **Öğretmen bağlıysa** | Son ders özeti, ödevler, öğretmen notları, **ödeme özeti** | Öğrenci bir öğretmene bağlı | [`m05_lesson_sessions`](../modules/m05_lesson_sessions.md), [`m06_assignments`](../modules/m06_assignments.md), [`m07_payments`](../modules/m07_payments.md) |

---

## 4. Yetenek Haritası

| Yetenek | Modül | Durum |
|---------|-------|-------|
| Veli profili + çocuğa onaylı bağ (çoklu çocuk) | [`m09_parents`](../modules/m09_parents.md) | 🟢 |
| Bireysel çalışma görünümü (veli paneli/dashboard) | [`m09_parents`](../modules/m09_parents.md) | 🟢 (Veli V-F: canlı digest — çalışma "0" bug fix) |
| Zengin panel: çalışma dağılımı + yaklaşan/son ders + öğretmen notları + ödeme detay | [`m09_parents`](../modules/m09_parents.md) | 🟢 (Veli V-F) |
| Bildirim tercihleri (ödev kaçırma/haftalık özet/ders/test/ödeme + kanal) | [`m09_parents`](../modules/m09_parents.md) | 🟢 |
| Çocuğun ders durumu/programı | [`m04_scheduling`](../modules/m04_scheduling.md) / [`m05_lesson_sessions`](../modules/m05_lesson_sessions.md) | 👁️ |
| Çocuğun **hedef + gelişim** (grafik/rapor) | [`m10_progress_tracking`](../modules/m10_progress_tracking.md) / [`m14_reporting`](../modules/m14_reporting.md) | 🟢 Gelişim özeti (`GET /parents/{id}/children/{id}/overview`) + **Çocuk detayı ÇD1** (2026-12-03) — `/parent/child-detail`: son 7 gün + önceki haftalarla kıyas, dokunulabilir 8 hafta, derslere göre net oranı (önceki aya göre), son 5 deneme (öncekine göre fark), Dersler/Ödevler/Ödemeler sekmelerine bağlantı (M14-2/M14-3 uçlarından, onaylı bağ + gizlilik kapılı) → [`../pages/parent.md`](../pages/parent.md) |
| Bireysel çalışma verisi (süre/test/seri) | [`m08_study`](../modules/m08_study.md) | 🔴 |
| **Özel ders ödemeleri** (paylaşılırsa) | [`m07_payments`](../modules/m07_payments.md) | 🟢 veri / ⚠️ paylaşım bayrağı |
| **"Ödedim" beyanı** (öğretmen teyitli mutabakat) | [`m07_payments`](../modules/m07_payments.md) | 🟢 (Veli V-G) |
| Öğretmen-öğrenci **etkileşimleri** | [`m05`](../modules/m05_lesson_sessions.md)/[`m06`](../modules/m06_assignments.md) | 👁️ |
| Öğretmenle **mesajlaşma** | [`m16_messaging`](../modules/m16_messaging.md) | 🟡 (P10: veli ana sayfa başlık ikonundan gelen kutusu; okur ve **yanıtlar**. Sohbeti **başlatamaz** — veli panelinde öğretmenin kullanıcı kimliği yok, öğretmen başlatır. **P15 T5 / K-28:** veli bağı iptal/ret edilince ya da öğretmenin öğrenciyle bağı bitince sohbet **anında** salt-okunur — gönderim `403 messaging.relationship_ended`, geçmiş okunur) |
| Bildirimler (ödev kaçırma vb.) | [`m11_notifications`](../modules/m11_notifications.md) | 🟢 (M09-3 kapandı — 2026-09-04, P06/M06-3) |
| **Veli bildirim motoru** (olay + haftalık özet, **Premium**) | [`m11_notifications`](../modules/m11_notifications.md) | 🟢 (Veli V-E) |
| Profil/bildirim/üyelik | [`m15_settings`](../modules/m15_settings.md) / [`m17_membership`](../modules/m17_membership.md) | 🟡/🔴 |

---

### Mobil rota erişimi (P20 T2)

Veli artık `/messages` ve sohbet detayına, `/notifications`, `/settings/notifications`, `/settings/privacy`, `/account/sessions` ve üyelik rotalarına girebilir. Ana sayfadaki mesaj ve zil düğmeleri gelen kutularını açar; profilde mesajlar, gelen kutusu, tercihler, gizlilik, oturumlar ve üyelik girişleri vardır. `/parent/notifications` eski veli tercih ekranıdır; ortak bildirim gelen kutusu `/notifications` ile ayrıdır.

Bildirimden `/parent/assignments`, `/parent/payments` veya `/parent/lessons` açılınca onaylı çocuk seçicisi ve ilgili gerçek dashboard özeti gösterilir. **Ödevler** (`/parent/assignments`, VÖ1, 2026-12-03): çocuğun bütün öğretmenlerinden ödevler tek tek — üstte durum çubuğu (gecikti/yapacak/öğretmende/onaylandı), son güne göre gruplar (Gecikti, Bu hafta, Sonra, Tarihsiz, Öğretmende), satıra dokununca ayrıntı yerinde açılır (durum bandı, açıklama, öğretmenin notu); onaylananlar son 30 gün, katlı. Veli öğretmenin geri bildirimini ve puanı görür; dosya görmez, işlem yapamaz. **Dersler** (`/parent/lessons`, VD1, 2026-12-02): çocuğun sıradaki dersi geri sayımla öne çıkar; altında sonraki dersler, son ders ve öğretmen notları. Ders yoksa "Planlanmış ders yok". Tüm veli ekranlarında çocuk seçici aynıdır: harfli renkli yuvarlak avatar + ilk ad, yalnız 2+ çocukta, çoksa yana kayar. Özetler salt okunur; “Ödedim” mobil akışı P21 T5'tedir. Ayrıntılar: [`../pages/parent.md`](../pages/parent.md).

## 5. Altın Akış (Golden Path)

```
Kayıt (Parent, gerçek kişi) → çocuğa bağlan (davet/e-posta → onay)
  → Veli paneli: bu hafta kaç saat çalıştı, hangi derslere ne kadar
    → Test performansı + gelişim grafikleri
      → (öğretmen bağlıysa) son ders, ödevler, öğretmen notları, ödeme özeti
        → Öğretmenle mesajlaş → ödev kaçırma bildirimleri
```

---

## 6. Rol-Özel İş Kuralları

1. **Gerçek kişi zorunlu** (promp): veli manuel olamaz.
2. **Onaylı bağ:** Veli–çocuk bağı onay gerektirir (özellikle büyük yaş grubu için); KVKK gereği reşit öğrencide öğrenci onayı esas, reşit olmayanda veli erişimi varsayılan.
3. **Çoklu çocuk:** Bir veli birden çok öğrenciye bağlanabilir; panelde çocuk seçici bulunur.
4. **Yalnız görüntüleme:** Veli ders/ödev/ödeme verisini **düzenleyemez**, yalnızca görüntüler.
5. **Gizlilik:** Öğrenci, hangi verilerin veliye yansıyacağını kontrol edebilir (M15); ödeme yalnızca `IsSharedWithParent` ise görünür (M07). **(Veli V-B, 2026-07-19 — uygulandı)** Öğrenci `PUT /api/settings/users/{userId}/study-sharing` ile çalışma verisi paylaşımını kapatabilir; kapalıysa veli panelinde çalışma alanları (haftalık dakika, streak) **"paylaşılmıyor"** işaretiyle (`IsShared=false`, değer 0) döner — değer sızmaz. **P15 T4 / N-27:** öğretmenin davetiyle hesabına bağlanan öğrencinin "Gizli" seçimi de artık veli panelinde uygulanır (eskiden yok sayılıyordu); öğrencinin hesabı henüz bilinmiyorsa çalışma verisi **gösterilmez** (fail-closed). **Değişmez kural:** çocuğun kişisel seans notu veliye hiçbir koşulda açılmaz.
6. **Ödev kaçırma bildirimi (🟢 kodda, 2026-09-04 — M09-3):** Öğrenci ödevini son teslim tarihine kadar teslim etmezse, `AssignmentDueScanner` `AssignmentMissedDomainEvent` üretir; `AssignmentMissedNotificationHandler` **onaylı Premium** veliye (`Prefs.MissedAssignment` açıksa) hem `ParentNotification` hem `UserNotification(Kind=AssignmentMissed)` yazar (M06-3 + M11).
7. **Sessizce bağlanma yok + birincil veli (Veli V-C, 2026-07-19 — uygulandı):** Bir bağ onaylandığında şeffaflık olayı (`ParentLinkConnectionNoticeDomainEvent`) yayılır — çocuk ve varsa mevcut birincil veli "X hesabı veli olarak bağlandı" bilgilendirilir (teslim V-E). Bir çocuğun tek **birincil velisi** olabilir; ikinci veli birincil olmak isterse mevcut birincil veli (veya admin) onaylamadıkça olamaz (`parents.primary_exists`, 409). Yani veli, çocuk/mevcut veli **haberdar edilmeden bağlanamaz**. **P15 T4 / N-32:** kural veritabanında da zorlanır (öğrenci başına tek onaylı birincil veli) — iki veli aynı anda bağlanırsa biri birincil olur, diğeri `409` alır ve tekrar denediğinde ikincil veli olarak bağlanır (davet kodu kaybolmaz).
7a. **Bağ biterse erişim biter (P15 T4 / N-26):** Bağ iptal edilir (veli, öğrenci ya da Admin) ya da reddedilirse veli çocuğun profilini (iletişim, doğum tarihi, hedefler) **o anda** göremez olur — yetki bağın kendisinden okunur; eskiden iptal edilen veli okumaya devam ediyordu. Reddedilmiş/iptal edilmiş bağ yeniden onaylanamaz (`409 parents.invalid_link_transition`); veli yeni talep açar. Birincil olmayan onaylı veli de profili okuyabilir.
8. **Öğretmen→veli davet kodu (Veli V-D, 2026-07-19 — uygulandı):** Öğretmen bir öğrenci için veli davet kodu üretir (`POST /api/students/profiles/{studentId}/parent-invite`); veli kaydolup kodu `POST /api/parents/children/claim-invite` ile girerek çocuğuna bağlanır. Kod girmek onay eylemidir → bağ doğrudan **Approved** (öğretmen kodu = öğretmen onayı, veli kod = veli onayı). İlk veli birincil olur. Telefon eşleştirme yok; kod modeli.
9. **"Ödedim" beyanı (Veli V-G, 2026-07-19 — uygulandı):** Veli bir ödeme kaydı için "ödedim" beyan eder (`POST /api/payments/records/{id}/declare-paid`) → öğretmenin bekleyen beyan listesine girer (yeni beyan öğretmen bildirimi henüz yok, P21 T5) → öğretmen **teyit** edince (`.../confirm`) kayıt tam tahsil edilmiş (`Paid`) işaretlenir; reddederse kayıt değişmez. **Para transferi değildir**, mutabakat kaydıdır (PRD "platform para tahsil etmez" korunur). Yetki: yalnız onaylı veli beyan eder, yalnız ilgili öğretmen teyit eder. Beyan tutarı güncel kalan borca eşit olmalıdır; iptal edilmiş/ödenmiş kayıtlar veya beyan sonrası değişen bakiye için teyit reddedilir, yanlış tahsilat yazılmaz.
10. **Bildirimler Premium (Veli V-E, 2026-07-19 — uygulandı):** Veli bildirimleri (yeni ödev, ders tamamlandı, ödeme güncellemesi, bağlantı bildirimi + haftalık özet) yalnız **Premium** veliye gider (`ParentProfile.MembershipTier`; PRD 9.3) ve velinin tercih anahtarlarına saygılıdır. Bağlantı bildirimi güvenlik gereği koşulsuz (yine de Premium). Satın alma altyapısı olmadığından başlangıçta tüm veliler Free — Premium yalnız Admin `PUT /membership-tier` ile verilir. Liste: `GET /api/notifications/parents/{parentUserId}/notifications`.
11. **Zenginleştirilmiş panel (Veli V-F, 2026-07-19 — uygulandı):** Veli paneli artık canlı digest'lerle beslenir: çalışma süresi + **ders bazlı dağılım** (panelde "hep 0" bug'ı düzeltildi), yaklaşan dersler, son ders özeti (konu), **veli-görünür öğretmen notları** (yalnız Student/StudentAndParent; Private asla), ödeme kalem listesi. Çalışma verisi gizlilik kapalıysa maskeli döner (V-B); kişisel seans notu hiçbir koşulda görünmez.

### 6.1 Yetki Sınırları — Veli Neyi Yapamaz

Veli rolü **yapamadıklarıyla** tanımlanır — read-model rolüdür. Arşivlenen fonksiyonel dokümandan taşındı (18 yaş altı maddesi ertelendiği için çıkarıldı; velinin eşleştirmede olmaması bir hata değil, kanonik kuraldır — bkz. `00_roller_genel_bakis.md` §3):

| # | Veli ŞUNU YAPAMAZ | Neden |
|---|---|---|
| 1 | Ders ekleyemez/değiştiremez/iptal edemez | M04 öğretmene ait |
| 2 | Ödev veremez / ödevi kapatamaz | M06 öğretmene ait |
| 3 | Çocuğunun sayacını başlatamaz/durduramaz | M08 öğrenciye ait |
| 4 | Çocuğunun test/deneme kaydını değiştiremez | M08 öğrenciye ait |
| 5 | Çocuğunun **kişisel seans notlarını** göremez | Mahremiyet çekirdeği — değişmez kural |
| 6 | Çocuğunun gizlediği/paylaşmadığı veriyi göremez | M15 gizlilik (V-B) |
| 7 | Ödemeyi "tahsil edildi" işaretleyemez — yalnız "ödedim" **beyan** eder, teyit öğretmende | M07 (V-G) |
| 8 | Platform üzerinden ödeme yapamaz | M07 (yalnız mutabakat kaydı) |
| 9 | Öğretmene yorum/puan yapamaz | M13 (yalnız ders alan öğrenci) |
| 10 | Öğretmenin özel (Private) notunu göremez | M06 not görünürlüğü |
| 11 | Öğretmenin diğer öğrencilerini / başka velinin çocuğunu göremez | Rol izolasyonu |
| 12 | Çocuğunun hesabını silemez | — |
| 13 | Öğretmen arama / ilan / eşleştirme (M12) yapamaz | Velinin eşleştirme yetkisi yok |

---

## 7. Mobil Ekranlar

**Mevcut ✅** (`mobile/lib/features/parent/`, rota grubu `/parent`, `ParentBottomNav`):
`parent_home_page` (çocuk seçici + haftalık KPI kartları + haftalık çalışma çubuk grafiği + ödeme özeti),
`parent_assignments_page` (VÖ1, 2026-12-03: `/parent/assignments` ödev listesi + yerinde ayrıntı),
`parent_children_page` (ÇK1: çocuk kartları — son 7 gün/açık ödev/biten ders, bekleyen kart, katlanır geçmiş; boşken sayfada kod formu), `parent_add_child_page` (`/parent/children/add`, tam sayfa davet kodu), `parent_child_detail_page`
(ÇD1 Gelişim, 2026-12-03: son 7 gün + 8 hafta, derslere göre başarı, denemeler, Mesaj; ders/ödev/ödeme yalnız sekme bağlantısı), `parent_notifications_page` (bildirim tercihleri + kanal seçimi), `parent_profile_page` (profil + çıkış).
Rol bazlı yönlendirme uygulandı: `session.roles` 'Parent' içeriyorsa `/parent`.

**Planlanan ⚠️:** ~~Öğretmenle mesajlaşma (M16, P10)~~ ✅ **P10 Task 4 — kısmi**: veli gelen kutusunu görür ve yanıtlar; sohbeti öğretmen başlatır (veli panelinde `teacherUserId` yok — bkz. §Eksikler). ~~Gelişim grafikleri (M10/M14)~~ ✅ P08 Task 5 — çocuk detayında
gelişim (2026-12-03 ÇD1: dokunulabilir 8 hafta + derslere göre net oranı). Sunucu gizlilik kapalıyken 403 değil boş liste ve
paylaşım bayrakları (`study.isShared`, `tests.isShared`) döndürür; ekran kapalı türü "{ad} … seninle paylaşmıyor."
kartıyla gösterir ve çocuk detayında son 5 deneme (başlık, tarih, net) listelenir → [`../pages/parent.md`](../pages/parent.md).

---

## 8. Bireysel vs Eşleşmiş Kullanım
- **Öğretmensiz (Faz 2):** Çocuğun bireysel çalışma verisini izler.
- **Öğretmen bağlıysa (Faz 3):** Ders/ödev/öğretmen notu + ödeme özeti + öğretmenle mesajlaşma eklenir.

## 9. Üyelik Etkisi (Free/Premium)
Premium veli: reklamsız, detaylı gelişim grafikleri, haftalık rapor, çalışma süresi geçmişi, gelişmiş bildirimler. Free: temel özet + reklam (PRD §9.3, [`../modules/m17_membership.md`](../modules/m17_membership.md)).

> **Yeni (P09 Task 3, 2026-09-04 — backend, mobil arayüz yok):** Kullanıcı **ilk ay ücretsiz** denemesini
> `POST /api/membership/subscriptions/start-trial` ile başlatır (**kullanıcı başına bir kez** — iptal, hakkı geri vermez),
> `POST /api/membership/subscriptions/cancel` ile iptal eder (**erişim dönem sonuna kadar sürer**), referans kodunu
> `GET /api/membership/referral-code` ile alır ve `POST /api/membership/referral/redeem` ile kullanır — davet edene **ve**
> gelene **1 ay premium** yazılır (ödül mevcut dönemi ezmez, uzatır). Fiyat listesi hâlâ hipotez (**Q2**); paywall ekranı Task 6'da geldi.

> **Yeni (P09 Task 6, 2026-09-04 — mobil arayüz geldi):** `Diğer → Üyelik` → **Üyelik** ekranı (`/membership`)
> mevcut planı, dönem sonunu, iptali ve referans kodunu gösterir; **Paywall** (`/membership/paywall`)
> rol bazlı Free/Premium karşılaştırmasını, plan kartlarını ve ücretsiz denemeyi taşır. Premium'a özel
> alanlar ortak `PremiumLock` ile kilitlenir ve kilit kartı paywall'a götürür.
> **2026-12-02 — "Plus'a geç" (PL1):** kullanıcıya görünen ad artık **Plus** (sunucu seviyesi `Premium`). Vitrin bu rol için
> yalnız bugün kapılı hakları (haftalık gelişim özeti, ödev uyarıları, ders ve ödeme bildirimleri) ve tek "30 gün ücretsiz dene" düğmesini gösterir; aylık/yıllık fiyat yan yana,
> yıllık kazanç katalogdan hesaplanır. Karşılaştırma tablosu ve plan kartları kalktı — [`../pages/paywall.md`](../pages/paywall.md).
> ⚠️ **Satın alma düğmesi pasiftir** — ödeme entegrasyonu P09 Task 4 (Q1 bloke).

> **Kapanış (P09 Task 7, 2026-09-04 — kısmi):** Üyelik zinciri (deneme → premium → dönem sonu → Free)
> gerçek Postgres'te uçtan uca doğrulandı; velinin bildirim seviyesi bu tek kaynaktan okunuyor.
> ⚠️ Velinin bugün premium olmasının tek yolu **deneme veya referans ödülüdür** — **satın alma yok**
> (Task 4 / Q1) ve **reklamsızlık uygulanmıyor** (reklam altyapısı yok, Task 5 / Q3).

> **Kod gerçeği (Veli V-E, 2026-07-19):** `ParentProfile.MembershipTier` (Free/Premium) eklendi ve **veli bildirim motoru (M11) Premium kapılı** çalışır. Satın alma/aile paketi altyapısı henüz yok — tier yalnız Admin `PUT /api/parents/{id}/membership-tier` ile set edilir (sonraki faz: V-Premium).

## 10. Kabul Kriterleri
**Faz 2 (öğretmensiz):**
- [x] Veli profili + çocuğa onaylı bağ (çoklu çocuk).
- [~] Çocuğun bireysel çalışma verisi (süre, konu, test, seri) — panel + read-model hazır, **M08 verisi bekliyor**.
- [x] İzin bazlı görünürlük (yalnız `Approved` bağ, salt-okunur) + bildirim tercihleri.

**Faz 3 (öğretmen verisi):**
- [ ] Son ders, ödevler, öğretmen notları, ödeme özeti. (Ödevler tek tek: VÖ1 2026-12-03 ✅)
- [~] Öğretmenle mesajlaşma — **kısmi** (P10 Task 4): veli okur ve yanıtlar; **başlatamaz**, çünkü veli dashboard sözleşmesi öğretmenin kullanıcı kimliğini taşımıyor. Sohbeti başlatabilmesi için `ParentChildDashboard`'a `teacherUserId` eklenmeli. *(Ödev kaçırma bildirimi ✅ 2026-09-04, P06/M06-3.)*

## 11. İlişkili Dokümanlar
- Çocuğun verisi → [`ogrenci.md`](ogrenci.md) · Öğretmen verisi → [`ogretmen.md`](ogretmen.md)
- Teknik → [`../modules/m09_parents.md`](../modules/m09_parents.md), [`m07_payments`](../modules/m07_payments.md), [`m10_progress_tracking`](../modules/m10_progress_tracking.md), [`m11_notifications`](../modules/m11_notifications.md)

---

*Veli Rolü — Detaylı Tasarım | Güncelleme: 2026-12-03 (Ödevler VÖ1: ödevler tek tek, son güne göre gruplu, yerinde ayrıntı, öğretmen notu ve puan görünür; iptal edilen ödev gösterilmez, onaylılar son 30 gün) · 2026-12-03 (Ödemeler ÖM1+ÖM2+ÖM5: lacivert "Ödenecek" kartı, ay ay döküm, durum hapları Gecikti/Yaklaştı/Bekliyor/Onayda/Onaylanmadı/Ödendi/İptal, alttan ödeme detayı + 3 adım + "Ödedim, öğretmene bildir" — tutar alanı yok, kalan tutarın tamamı bildirilir; listede öğretmen onayı bekleyen beyan görünür) · 2026-12-03 (Dersler VD1: sıradaki ders kartı + sonraki dersler + son ders + öğretmen notları; ortak yuvarlak avatar çocuk seçici S2) · 2026-12-02 (Ana sayfa VA2 + S1: çocuk kartı, yaklaşan dersler, ödeme kartında en acil ödeme + Ödedim, öğretmen notu; çocuk seçici yalnız 2+ çocukta) · 2026-12-02 (Çocuklarım ÇK1: çocuk kartında son 7 gün çalışma süresi — öğrenci paylaşmıyorsa "Paylaşmıyor"; çocuk ekleme tam sayfa `/parent/children/add`) · 2026-12-02 (Plus'a geç PL1: ad "Plus", vitrinde 3 bildirim hakkı ayrı) · 2026-11-28 (çocuk detayı: Deneme sonuçları + paylaşılmıyor kartları) · 2026-11-17 (P17 T3: oluşum anahtarlı ders oturumu, öğrenci/veli okuması ve çift katılım koruması) · 2026-11-14 (**P15 Task 5 / N-46, K-28**: veli bağı ya da öğretmen bağı bitince sohbet anında salt-okunur, gönderim 403; geçmiş okunur) · 2026-11-14 (**P15 Task 4 / N-26, N-27, N-32**: madde 5 — davetle bağlanan öğrencinin "Gizli" ayarı uygulanır, kullanıcı bilinmiyorsa fail-closed; madde 7 — birincil veli tekilliği veritabanında; yeni madde 7a — bağ bitince profil erişimi anında kesilir, reddedilmiş bağ yeniden onaylanmaz). Önceki: 2026-10-16 (ödeme beyanında açık bakiye/tutar uyuşması; geçersiz teyit engellenir). Önceki: 2026-09-04 (**P10 Task 4 / M16-1 + D-08 — kısmi**: veli ana sayfa başlık ikonundan gelen kutusuna girer, öğretmenin başlattığı sohbeti okur ve yanıtlar. Sohbeti **başlatamaz**: veli dashboard sözleşmesi öğretmenin kullanıcı kimliğini taşımıyor — `ParentChildDashboard`'a `teacherUserId` eklenmeli. Önceki not — **P09 Task 7 — kısmi kapanış**: üyelik zinciri (deneme → premium → dönem sonu → Free) gerçek Postgres'te doğrulandı, veli bildirim seviyesi tek kaynaktan okunuyor; satın alma (Q1) ve reklam (Q3) hâlâ yok. Önceki not — P09 Task 6 / D-10+D-15: üyelik ekranı (`/membership`) ve paywall (`/membership/paywall`) **mobilde**; ücretsiz deneme ve referans akışları arayüzden çalışıyor, satın alma pasif (Task 4/Q1). Önceki not — 2026-09-04 (P09 Task 3 / M17-3: ücretsiz deneme (kullanıcı başına bir kez), abonelik iptali (erişim dönem sonuna kadar) ve referans kampanyası (iki tarafa 1 ay) **backend'de** — mobil arayüz Task 6'da. Önceki not — P08 kapanış / Task 5+6: veli çocuk detayına **gelişim grafikleri** eklendi (haftalık çalışma + ders bazlı net); M10 ve M14 🟢. Önceki not — P08 Task 3 / M14-2 + M14-3: onaylı veli çocuğunun haftalık çalışma analizini ve ders bazlı aylık performansını `GET /api/reporting/students/{id}/study-analysis` ve `.../performance` uçlarından okur; gizlilik `Hidden`/kapalı ise boş, `Limited` ise yalnız haftalık toplam süre) · 2026-09-04 (P08 Task 2 / M10-2: veli **onaylı** bağı olan çocuğunun gelişim özetini okuyabilir (`GET /api/progress-tracking/parents/{parentUserId}/children/{studentId}/overview`); onaysız bağda 403, öğrencinin veli paylaşımı kapalıysa veya `PrivacyLevel.Hidden` ise **boş özet**, `Limited` ise yalnız sayaçlar — konu kırılımı gizli) · 2026-09-04 (P06 Task 9 / M03-1 + M03-3: öğretmen artık kayıtlı bir veliyi öğrenciye **doğrudan** bağlama talebi açabilir — davet kodu tek yol değil; bağ yine `Pending` başlar ve mevcut `children/{linkId}/approve` akışıyla onaylanır. Ayrıca `GET /api/students/profiles/by-parent/{parentUserId}` ile velinin **onaylı** çocukları doğrudan listelenebilir; veli yalnız kendi listesini görür) · 2026-09-04 (P06/M06-3 → M09-3 kapandı: ödev kaçırma bildirimi gerçek — `AssignmentDueScanner` → `AssignmentMissedNotificationHandler` → onaylı **Premium** veliye `Prefs.MissedAssignment` kapısıyla `ParentNotification` + `UserNotification`) · 2026-08-19 (doküman temizliği: §6.1 "Neyi Yapamaz" yetki sınırları matrisi arşivlenen fonksiyonel dokümandan taşındı) · 2026-07-19 (Veli V-F: zenginleştirilmiş panel — canlı digest'ler + çalışma verisi bug fix + öğretmen notları görünürlük filtreli; Veli V-E: Premium veli bildirim motoru + `MembershipTier`; Veli V-G: "ödedim" beyanı öğretmen teyitli; Veli V-D: öğretmen→veli davet kodu claim; Veli V-C: bağlantı şeffaflığı + birincil veli; Veli V-B: gizlilik filtresi — çalışma verisi paylaşım kontrolü)*

*Güncelleme: 2026-11-15 — P17 T6: oluşum/alıcı anahtarlı hatırlatma, kayan 7 gün, kaynak uzlaştırması ve süre/tercih kapıları.*

*Güncelleme: 2026-11-15 — P18 T2: ödeme hareketleri ve niyet komutları.*

*Güncelleme: 2026-11-15 — P18 T3: tek bekleyen ödeme beyanı ve veliye onay/ret bildirimi (backend; mobil beyan ekranları P21).*


### P19 Task 6 — Her çocuk için haftalık bildirim

Premium ve haftalık gelişim özeti tercihi açık velinin her onaylı çocuğuna ayrı haftalık “özet hazır” bildirimi gelir. Bir çocuğun bildirimi diğerini bastırmaz; hafta Türkiye yerel Pazartesi sınırına göre tekilleşir. Mevcut bildirim metni sabittir, çalışma/ödev ayrıntıları otomatik özete eklenmiş sayılmaz.


## P21 Task 3 — Veli katılımı ve panel

Veli GUID girmeden davet koduyla doğrudan Approved bağ kurar. Öğretmenin ayrı bağlama talebi Pending kalır; bu iki yol karıştırılmaz. Geçmiş bağlar panel açmaz. Profilde mesajlar, ortak bildirim gelen kutusu, veli bildirim tercihleri, gizlilik, cihaz oturumları ve üyelik vardır; hesap silme T7’dedir.

Güncelleme: 2026-11-16

### P21 T5 — Ödedim ve bakiye

Onaylı çocuğun ödeme paneli her para birimini ayrı toplar ve son 20 kaydı gösterir. Ödedim işlemi seçilen kaydın kalan tutarı için öğretmen onayına gönderilen beyandır; uygulama para transfer etmez. Veli yalnız kendi beyan/notunu yeniden okuyabilir, başka velininki açılmaz. Öğretmen onaylayınca bakiye/tahsilat yenilenir; reddedilirse yeniden beyan verilebilir.


## P21 T7 — Gerçek hesap ve amaç bazlı rıza

Profil → Hesap bilgileri gerçek hesap/silme/iptal/cihaz yollarını açar. Öğrenci çalışma verisinin görünmesi, bağlantı ve mevcut diğer kapılara ek olarak ayar+geçerli amaç rızasını gerektirir; ayar kaydı yoksa açık sayılmaz.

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

*Güncelleme: 2026-12-03 — Çocuk detayı ÇD1 Gelişim: sayfa yalnız gelişimi gösterir (çalışma eğilimi, derslere göre başarı, son denemeler); Dersler/Ödevler/Ödemeler aynı çocuk seçili sekmeye gider; "Mesaj" hapı her zaman görünür.*

*Güncelleme: 2026-12-03 — Ödevler: puansız onaylanan ödev de onaydan sonra 30 gün listede kalır (onay anı artık saklanıyor).*

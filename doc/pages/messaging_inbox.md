---
title: "Mesajlar (Gelen Kutusu)"
summary: "M16 gelen kutusu: sohbet listesi, son mesaj önizlemesi, okunmamış rozeti ve engel işareti; üç rol de aynı ekranı kullanır"
tags: [sayfa, messaging, mesajlasma, gelen-kutusu, m16]
status: "🟡"
authority: code
code_refs:
  - mobile/lib/features/messaging/presentation/pages/messaging_inbox_page.dart
  - mobile/lib/features/messaging/presentation/cubit/conversations_cubit.dart
  - mobile/lib/features/messaging/domain/messaging_contracts.dart
  - mobile/lib/features/messaging/data/repositories/messaging_repository_impl.dart
  - mobile/lib/features/messaging/presentation/widgets/messaging_widgets.dart
updated: 2026-12-02
---

# Mesajlar (Gelen Kutusu)

> **Route:** `/messages` · **Feature:** `messaging` · **Veri:** 🟢 `GET /api/messaging/conversations`
> **Giriş:** öğretmen `/more` → "Mesajlar" · öğrenci `/student/profile` → "Mesajlar" · veli `/parent/home` başlık ikonu
> **State:** `ConversationsCubit` (ekran ömrü — kökte tek örnek değildir)
> **Güncelleme:** 2026-11-15

---

## 1. İçerik

| Bölüm | Kaynak | Not |
|-------|--------|-----|
| Başlık | `ConversationsState.totalUnread` | "N okunmamış mesaj"; sıfırsa alt başlık hiç çizilmez |
| Sohbet satırı | `GET /conversations` | Avatar (baş harf) + karşı tarafın adı ve hemen yanında rol hapı (Öğrenci mavi / Veli teal / Öğretmen lacivert, avatarla aynı renk ailesi) + göreli zaman (`textSecondary`) · alt satırda son mesaj önizlemesi + okunmamış rozeti. Kart iki satırdır (MS4) |
| Engel işareti | `isBlocked` | Satırda kırmızı 🚫; sohbete girilebilir ama yazılamaz |
| Boş durum | — | "Henüz mesajın yok" + nereden sohbet başlatılacağı |

**Göreli zaman:** bugün → saat, dün → "Dün", son 7 gün → gün kısaltması, öncesi → `gg.aa`.

## 2. Kritik davranışlar

- **Karşı taraf isteği yapana göredir.** Sunucu `counterpartUserId`/`counterpartRole` alanlarını
  çağıranın perspektifinden döner: öğretmene öğrenci/veli, öğrenciye öğretmen görünür. Ekran bu
  hesabı tekrar etmez.
- **Boş liste hata değildir.** Henüz kimseyle konuşmamış kullanıcı normal bir durumdur;
  `EmptyStateView` gösterilir, `ErrorStateView` değil.
- **Sohbetten dönünce liste tazelenir** — okunmamış rozeti, sohbette okunanları yansıtmalı.
- **Pull-to-refresh** desteklenir (ux_rules §4).
- Oturum yoksa `SessionRequiredView` (D-17): sahte kullanıcı uydurulmaz.

## 3. Henüz olmayan

| Eksik | Neden | Nerede gelecek |
|-------|-------|----------------|
| Karşı tarafın adı | ✅ P21 T8: gerçek ad/baş harf/rol; kapatılmış hesap yerelleştirilir | Fotoğraf ayrı kapsam |
| Sayfalama (sonsuz scroll) | Gelen kutusu tek seferde 50 satır çeker; bu sayının aşılması beklenmiyor | ihtiyaç doğarsa |
| Sohbet arama / filtre | — | ihtiyaç doğarsa |
| Sohbet susturma | Uç yok; bildirim tercihi M15'te | — |

---

> İlgili: sohbet ekranı → [`messaging_chat.md`](messaging_chat.md) · modül → [`../modules/m16_messaging.md`](../modules/m16_messaging.md)

*Mesajlar (Gelen Kutusu) | Güncelleme: 2026-11-17 (P10 Task 4 — D-08)*

## P20 Task 4 — Ön plan tazeleme

Ön planda mesaj bildirimi geldiğinde açık gelen kutusu ve okunmamış toplamı yetkili API’den yeniden okunur. Tek uçuş ve bir bekleyen yenileme push yığınlarını birleştirir. Hesap değişiminde ekranın cubit’i yeniden oluşturulur; eski yanıtlar uygulanmaz. Sohbetten dönüş ve elle yenileme korunur. Ekran/ortak mesaj widget metinleri tr/en ARB’dedir.

Güncelleme: 2026-11-15


## P21 T8 — Sohbet kimliği ve veli başlatma

Güncelleme: 2026-11-17

Sohbet listesi gerçek karşı adı ve rolü gösterir. Identity `IUserDisplayNameDirectory` yalnız görünen adları toplu okur; kapatılmış hesap için null döner ve mobil bunu yerelleştirir. E-posta/telefon paylaşılmaz. Yetkili GET `/api/messaging/conversations/{id}` katılımcı denetiminden sonra teacher/counterpart adlarını ve güncel `isReadOnly` durumunu döner; kimlik alanlarının anlamı değişmedi. Gelen kutusunda sayfa başına tek ad sorgusu vardır.

GET `/api/students/profiles/{studentId}/teachers` yalnız profil sahibi, onaylı veli veya Admin içindir. Yaşayan Private bağlar listelenir (arşivsiz Linked veya öğretmenin kendi TeacherManaged profilindeki Manual/InviteSent); genel öğretmen araması değildir. Veli çocuk detayında öğretmeni seçer; mevcut sohbet açma yanıtı başarılı olduktan sonra navigasyon yapılır. Aynı öğretmenle iki çocuk ayrı sohbet bağlamıdır.

Mobil sohbet yüklemesi ve görünürlük poll'u ayrıntıyı yeniler. İlişki bitince geçmiş kalır, composer gizlenir ve açıklama görünür; 403 `messaging.relationship_ended` gönderimi/yeniden denemeyi hemen kapatır. Bekleyen mesaj metni ve composer taslağı korunur. Kuşak ve izin revizyonu gecikmiş poll'un daha yeni engeli/kimliği geri almasını önler. Dar görünüm ve tr/en üç rol widget testleri vardır. Şikayet/moderasyon P12, fiziksel cihaz/FCM yayın öncesi doğrulama olarak açıktır.

*Güncelleme: 2026-11-26 — `MessagingHeader` gelen kutusundan kaldırıldı (ortak `RoleScaffold` başlığı); "N okunmamış" satırı listenin üstünde, geri düğmesi yok.*

## MS4 — Rol hapı (2026-12-02)

Tasarım turunda (öneri tuvali `mesajlar` sayfası, MS4–MS6) MS4 seçildi ve ana tuvaldeki Mesajlar ekranına işlendi. Adın altındaki ayrı rol satırı ("Öğrenci" / "Veli" / "Öğretmen") kalktı; rol, adın hemen yanında avatarla aynı renk ailesinde küçük bir hap oldu (`_RolePill`). Kart üç satırdan ikiye indi. Uzun ad kısalır, hap ve saat her zaman görünür kalır. Hap sabit yükseklikte değildir (en az 20px), büyük yazıda büyür; hap ile en az 72px ad aynı satıra sığmıyorsa (ör. 320px + 2× yazı) hap adın altına iner, ad kaybolmaz ve satır taşmaz (tr/en 2× testleri). Saat rengi `textMuted`'tan `textSecondary`'ye koyulaştı (beyaz zeminde 4.5:1). Ayrı gölgeli kartlar, renkli avatar, kırmızı okunmamış rozeti ve kilit/engel ikonları değişmedi. Yalnız mobil; sunucu ya da ek istek yok.

Güncelleme: 2026-12-02

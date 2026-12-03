# Veli Çocuklarım ÇK1 — Tasarım

**Tarih:** 2026-12-02 · **Durum:** Onaylandı (kullanıcı: "ÇK1 beğendim, ana tuvale ve koda uygula")
**Tasarım kaynağı:** ana tuval `ParentChildren.dc.html` (4dFcjB7EX2iWbf3JywELCG, sürüm 1796214522-7e21); öneri tuvali `CocukKart.dc.html` (sayfa `cocuklar`).

## Sorun
Kullanıcı mevcut `/parent/children` ekranının dört noktasını beğenmedi: davet kodu formu en üstte sürekli açık; çocuk kartları sönük (avatar yok, istatistikler düz yazı); her kartta tekrar eden ilişki ("Anne") ve 10 px "Onaylı" hapı; bekleyen ve geçmiş bağlar listeyi kalabalıklaştırıyor.

Koddan bulgu: liste ucu `GET /api/parents/{parentUserId}/children` `progress.weeklyStudyMinutes` alanını `ChildProgressSnapshot`'tan okur; bu alan hiç yazılmaz, ekranda hep 0 dk görünür. Uç öğrencinin paylaşım ayarına (`ShareStudyDataWithParent`) da bakmaz; çocuk detayı ucu bakar.

## Karar (ÇK1)
1D başlık + S2 alt menü korunur; sayfa başlığı ve açıklama satırı yok.

- **Onaylı çocuk kartı** (dokununca `/parent/child-detail`): 48 px harfli renkli avatar · ad (17/800) · altında "Son ders {tarih}" ya da "Henüz ders yok" · sağda ok. Ayırıcının altında üç sayı: **Son 7 gün** (`4 sa 5 dk`), **Açık ödev** (>0 ise amber `AppColors` uyarı metni), **Biten ders**. Çalışma paylaşılmıyorsa ilk sütun: değer "Paylaşmıyor" (gri, 14 px), etiket "Çalışma bilgisi". İlişki ve "Onaylı" hapı yok.
- **Bekleyen çocuk kartı** (dokunulmaz): kesikli amber halkalı avatar · ad · "Onay bekliyor" hapı (12 px) · "{ad} onaylayınca çalışmasını, derslerini ve ödevlerini burada görürsün." · "{tarih} tarihinde istendi".
- **Çocuk ekle satırı** (en az bir onaylı/bekleyen çocuk varken): + ikonlu satır "Çocuk ekle / Davet koduyla bağlan" → tam sayfa `/parent/children/add`. Başarıda bildirim ("Çocuğunla bağlantın kuruldu.") + geri dönüş; liste yenilenir.
- **Boş durum** (onaylı ya da bekleyen çocuk yok): kod formu sayfanın içinde açık gelir ("Çocuğunu ekle" başlığı + açıklama + kod alanı + "Kodla bağlan").
- **Geçmiş bağlantılar** (Rejected/Revoked): kapalı gelen çerçeveli satır "Geçmiş bağlantılar · N"; açılınca gri avatarlı satırlar "Erişim kaldırıldı" / "Talep reddedildi". Tarih yok (yanıtta kaldırılma tarihi yok).
- Etiket "Bu hafta" değil **"Son 7 gün"**: çalışma özeti (`IStudyDigestDirectory`) son 7 günü toplar.

## Backend
`ListChildrenQueryHandler` onaylı her bağ için:
- dersler/ödevler `ChildProgressSnapshot`'tan (değişmez);
- paylaşım: `GetKnownStudentAsync(studentId)?.UserId` → `IStudentPrivacyDirectory.ShareStudyDataWithParent`; kullanıcı çözülemezse **kapalı** (P15/N-27 fail-closed, çocuk detayıyla aynı);
- paylaşım açıksa `IStudyDigestDirectory.GetWeeklyDigestAsync(studentId, clock.UtcNow)` → `WeeklyStudyMinutes`; kapalıysa özet çağrılmaz, 0.

`ChildProgressSummaryResponse`'a sona `bool IsStudyShared` eklenir. Bekleyen/geçmiş bağlarda `Progress` yine `null`.

## Mobil
- `ChildProgressSummary.isStudyShared` (JSON'da yoksa `false` — gizlilikte kapalı varsay).
- Yeni `ParentClaimCubit` (ekle sayfası için; liste sayfası boş durumda mevcut `ParentCubit.claimInvite`'ı kullanır).
- Yeni rota `/parent/children/add` (`RouteAccess` Parent).
- Metinler tr/en ARB'de `parentChildren_*`; kullanılmaz hale gelen `p21parent_codeHelp`, `p21parent_pendingHelp`, `p21parent_noLinks` silinir.

## Kapsam dışı
Gün gün çubuk, sıradaki ders, velinin bağı kendisinin kaldırması, kaldırılma tarihi.

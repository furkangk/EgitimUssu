# Öğrenci · Rozetler R2 — tasarım

**Tarih:** 2026-11-28 · **Durum:** Onaylandı ("R2 onaylıyorum", "koda da al")
**Tuval:** öneri tuvali `rozetler` sayfası (R2 · `RozetVitrin`), ana tuval `Achievements.dc.html`.
**Rota:** `/study/achievements?studentId=` (değişmez). Giriş: Profil › rozet özeti.

## Neden

Mevcut ekran 10 rozeti düz liste gösteriyor; kazanılanların hepsi turuncu kenarlı, süre rozetlerinde dakika ham ("1840 / 3000"),
kazanma tarihi yok, metinler ARB dışı.

## Ekran

1D başlık (`RoleScaffold`), alt menü ve uygulama içi geri yok.

1. **Seçili rozet paneli** (beyaz kart, köşe 16): "**6 / 10** rozet kazandın" + 10 parçalı çubuk (kazanılan `accentOrange`,
   diğer `border`; kazanılanlar önde). Altında seçili rozet: 76px madalyon (kilitliyse çevresinde ilerleme halkası), ad
   (18/800), durum hapı:
   - bugün kazanıldıysa "Yeni · Bugün kazandın" (`warningSurfaceStrong`/`warningText`),
   - kazanıldıysa "Kazanıldı · 18 Eylül" (`successSurface`/`successText`; tarih yoksa yalnız "Kazanıldı"),
   - kilitliyse "Kilitli · %61" (`tabBackground`/`textBody`).
   Açıklama: kazanıldıysa sunucu açıklaması; kilitliyse nasıl kazanılır + kalan ("Toplam 50 saat çalış. 19 sa 20 dk daha.";
   seri rozetinde "Seri bozulursa sayaç sıfırdan başlar." eklenir). Kilitliyse ilerleme çubuğu + "30 sa 40 dk / 50 sa" ve
   48px lacivert düğme: deneme rozetinde **Deneme gir** (`/study/test`), diğerlerinde **Çalışmaya başla** (`/study/timer`);
   dönünce rozetler yenilenir.
   Varsayılan seçim: en yeni kazanılan rozet; hiç yoksa ilerlemesi en yüksek kilitli rozet (eşitlikte liste sırası).
2. **Süzgeç:** Tümü (n) · Kazanılan (n) · Yoldaki (n) — 44px, seçili lacivert dolu.
3. **Vitrin:** 3 sütun kutucuk (beyaz, köşe 16; seçili 2px lacivert kenar): 68px madalyon (kilitliyse halka + kilit), ad
   (13/700, ortalı), alt satır kazanıldıysa kısa tarih ("18 Eyl" / "Bugün"), kilitliyse "%61". Bugün kazanılanda "Yeni" hapı.
   Boş süzgeç: "Henüz rozetin yok. İlk çalışmanı tamamlayınca ilk rozetin burada görünür." / "Yolda rozet kalmadı. Hepsini kazandın."

## Kategori → renk, metin

| Sunucu `category` | Renk (zemin/ön) | Nasıl | Kalan | Birim |
|---|---|---|---|---|
| `Streak` | `warningSurfaceStrong` / `warningText` | "{n} gün üst üste çalış." | "{n} gün daha" | "{n} gün" |
| `StudyTime` (dakika) | `tealSurface` / `tealText` | "Toplam {saat} saat çalış." | "{süre} daha" | "1 sa 10 dk" |
| `Consistency` | `primaryLight` / `primary` | eşik 1: "İlk çalışma seansını tamamla." · "{n} çalışma seansı tamamla." | "{n} seans daha" | "{n} seans" |
| `TestPerformance` | `purpleSurface` / `purpleText` | eşik 1: "İlk denemeni gir." · "{n} deneme gir." | "{n} deneme daha" | "{n} deneme" |
| diğer (`Goal`…) | `primaryLight` / `primary` | sunucu açıklaması | — | sayı |

Kilitli madalyon `tabBackground` zemin + `textSecondary` ikon + beyaz kilit rozeti. Yüzde = round(değer/eşik×100), kilitlide en çok 99.

## Veri

`StudyRepository.getAchievements` (değişmez). "Bugün" = `earnedOnUtc` yerel tarihi bugün. Backend değişmez. Mock
kategorileri sunucu adlarına (`Consistency`, `Streak`, `StudyTime`) çekilir.

# Öğrenci · Çalışma geçmişi G3 — tasarım

**Tarih:** 2026-11-28 · **Durum:** Onaylandı (kullanıcı: "g3 güzel, ana tuvale uygula koda da uygula")
**Tuval:** öneri tuvali `gecmis` sayfası (G3 · `GecmisTakvim`), ana tuval `StudyHistory.dc.html` (G3 uygulanmış hâli, ücretsiz üyelik notu + test kartında yerinde düzenleme ile).
**Rota:** `/study/history?studentId=` (değişmez). Giriş: Kronometre › Kayıtlarım › "Tüm geçmişi gör".

## Neden

Mevcut ekran (Seanslar / Denemeler / Haftalık sekmeleri + yüzen "Manuel seans") düz liste: gün gruplaması, düzenleme/silme,
ay bakışı yok; "Haftalık" sekmesi Çalışma ekranındaki hafta kartının tekrarı; süre biçimi "1s 10dk".

## Ekran

1D başlık (RoleScaffold), alt menü ve uygulama içi geri yok. Başlığın altında K6 tarzı alt çizgili iki sekme:
**Çalışmalar** · **Testler**. Haftalık sekmesi ve FAB kalkar.

### Çalışmalar

1. **Ay kartı** (beyaz, köşe 16, kenar `border`):
   - `‹` / `›` (44px) ile ay değişir; başlık "Kasım 2026", altında "**16 sa 15 dk** · 20 gün çalıştın" (ayın toplamı, çalışılan gün sayısı).
     `›` içinde bulunulan ayda kapalı; `‹` en çok 23 ay geriye gider.
   - Pzt…Paz başlık satırı + 7 sütunlu gün ızgarası (Pazartesi başlar; boş hücreler boşluk). Hücre 44px düğme, gün numarası.
   - Isı rengi o günün toplam çalışılan dakikasına göre: 0 → beyaz/`textBody`; 1–29 → `tealSurface`/`tealText`;
     30–59 → `heatMid` #8FD3D5 / `heatMidText` #0B3B3D; ≥60 → `tealText` zemin / beyaz yazı.
   - Bugün: 2px lacivert çerçeve. Seçili gün: lacivert zemin, beyaz yazı. Gelecek günler: `textMuted`, kapalı.
   - "Az ▢▢▢▢ Çok" lejantı.
   - Ücretsiz üyelik + ayın ilk günü 30 günlük pencereden eskiyse turuncu not: "Ücretsiz üyelikte son 30 günün kayıtları
     görünür." + "Plus'a geç" (→ `/membership/paywall`). Sunucu (MembershipGate) zaten 30 günle sınırlıyor.
   - Altta "Yalnız bu haftayı göster" / "Tüm ayı göster" (44px): ızgarayı seçili günün haftasına indirir.
2. **Seçili gün paneli:** "Bugün · Perşembe" / "Dün · Çarşamba" / "24 Kasım · Salı" + sağda günün toplamı.
   - Kayıtlar tek beyaz kutuda satırlar (en yeni üstte). Satır: 40px ikon kutusu (kronometre `primaryLight`/`primary`;
     elle eklenen kalem `tabBackground`/`textBody`), "Ders · Konu", alt satır "14:20–15:10 · Kronometre" ya da "Elle eklendi",
     sağda süre ("45 dk", "1 sa 10 dk"), açılma oku.
   - Dokununca kart açılır: üç bilgi kutusu (Kronometre: Saat / Mola / Çalışılan; Elle: Kaynak / Gün / Çalışılan),
     varsa not, **Düzenle** (`primaryLight` zemin) + **Sil** (44px, kırmızı ikon). Aynı anda tek kart açık.
   - **Düzenle** kartı yerinde forma çevirir: Ders (zorunlu), Konu, Çalışılan süre (−/+ 5 dk, 5–600), Not;
     "Gün değiştirilemez. Yanlış güne girdiysen kaydı silip doğru güne yeniden ekle."; Vazgeç / Kaydet.
     `PUT /api/study/sessions/{id}` (`subject, topic, effectiveMinutes, personalNote`).
   - **Sil** alttan onay: "Bu kayıt silinsin mi?" · "{başlık} · {süre}. Bu süre günlük ve haftalık toplamından düşer.
     Bunu geri alamazsın." · [Vazgeç] lacivert / [Sil] kırmızı çerçeveli. `DELETE /api/study/sessions/{id}`.
   - Kayıt yoksa "Bu gün çalışma kaydı yok."
   - Gelecek olmayan günde kesikli "**{Bugün | 24 Kasım} için çalışma ekle**" → yerinde form (Ders, Konu isteğe bağlı,
     Süre −/+ 5–300, varsayılan 30; Vazgeç / Ekle). Bugünse şimdiki an, geçmiş günse o günün yerel öğleni gönderilir
     (K6 `addManual` kuralı).

### Testler

- Kesikli "**Test sonucu gir**" → `/study/test?studentId=`; dönünce testler yenilenir.
- Ders hapları: Tümü + sonuçlardaki dersler (44px).
- Her sonuç ayrı kart (en yeni üstte): "Ders · Konu", "Dün · Konu testi · 20 soru", sağda büyük net + "net";
  D/Y/B çubuğu (doğru `successText`, yanlış `accentRed`, boş `dashedBorder`) ve "15 doğru · 4 yanlış · 1 boş";
  sağda fark hapı: aynı ders + tür + konudaki bir önceki sonuca göre "+2,25 net" (yeşil) / "−1,5 net" (kırmızı) /
  "İlk sonuç" (gri).
- Dokununca: Süre / Saat / Önceki kutuları + Düzenle / Sil.
- **Düzenle** yerinde: Soru / Doğru / Yanlış −/+ (Soru 1–300, D ve Y ≥ 0), "Boş: N · Net kaydedince yeniden hesaplanır.",
  D+Y > Soru ise kırmızı uyarı ve Kaydet kapalı. `PUT /api/study/test-results/{id}` — diğer alanlar (ders, konu, tür,
  ad, süre, tarih) aynen; `penaltyDivisor: null` (sunucu mevcut böleni korur). Net sunucudan döner.
- **Sil** alttan onay: "Bu sonuç silinsin mi?" · "{başlık} · {net} net. Sonuç net gelişiminden de kalkar. Bunu geri
  alamazsın." `DELETE /api/study/test-results/{id}`.
- Tür etiketleri: General "Genel deneme", Branch "Branş denemesi", Subject "Ders denemesi", Topic "Konu testi".

## Veri

- Ay seansları: `GET /api/study/students/{id}/sessions?from=&to=` (from = yerel ay başı, to = sonraki ay başı, UTC),
  imleçle tüm sayfalar; yalnız `Completed`. Gün = `startedAtUtc` yerel tarihi (K6 Kayıtlarım ile aynı).
- Testler: mevcut `listTests` (tüm sayfalar). Fark hesabı istemcide.
- Üyelik: uygulama genelindeki `MembershipCubit.state.isPremium`; sağlanmamışsa (testler) premium varsayılır (not çıkmaz).
- Backend değişmez.

## Kapsam dışı

- Seans tarihini değiştirme (backend `EditSessionRequest`'te tarih yok).
- Haftalık özet (Çalışma ekranında ve Performans'ta var).
- Deneme gir ekranının düzenleme modu (başka dallarda Deneme gir yeniden yapılıyor; test düzenleme kartın içinde).

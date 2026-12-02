# Öğrenci "Derslerim" — D3-A ve yeni ders formu (tasarım)

**Tarih:** 2026-11-28 · **Durum:** Kullanıcı onayladı · **Tasarım kaynağı:** ana tuval
`https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG` → Öğrenci sayfası `StudentLessons` (Derslerim) ve
`StudentLessonForm` (Dersi düzenle / ekle). Öneri turları: `https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#page-derslerim`.

## Neden
Mevcut `StudentCalendarPage` ilk derse ulaşmadan dört kontrol satırı (Takvim/Liste, filtre, Aylık/Haftalık/Günlük,
tarih okları) ve 520px'lik `SfCalendar` ay ızgarası gösteriyor; ders adları 9px. Yüzen "Ders ekle" içeriği örtüyor.
Kullanıcı üç tur öneriden **D3-A**'yı ve form v2'yi seçti.

## Kararlar (kullanıcı)
- **Kart:** sol renkli şerit YOK ("yapay zekâ belli oluyor"). Ç7 (Çalışma) ile aynı zaman çizelgesi: solda saat
  sütunu (başlangıç kalın, bitiş soluk), renkli nokta + dikey çizgi, sağda beyaz kart (Kaynak hapı + durum hapı,
  başlık, alt satır).
- **Kendi dersi:** karta dokununca kart **yerinde açılır**: `Başla` (lacivert) · `Düzenle` (açık mavi) · çöp kutusu
  (açık kırmızı, 44px). Alttan açılan seçenek sayfası / açılır menü YOK.
- **Öğretmen dersi:** karta dokununca Ders Detayı (`/student/lessons/:id`).
- **Takvim/Liste geçişi:** filtre satırının sağında iki ikonlu düğme. Liste = bugünden itibaren gün gün.
- **Ay takvimi:** kompakt, ders adı yerine en çok 3 renkli nokta; altında "Yalnız bu haftayı göster / Tüm ayı göster"
  daraltması (beğenildi). Aylık/Haftalık/Günlük seçici kaldırılır.
- **Ekle:** yüzen düğme yok; gün listesinin altında tam genişlik "Perşembe'ye ders ekle" (seçili günle açılır).
- **Ders araçları:** başlıksız 2'li karo: Dersler ve konular · Ödevlerim.
- **Form:** 1D başlık; "Dersi düzenle/Ders ekle" + çöp (yalnız düzenlemede) + ×. Kartlar: Ders (katalog çipleri +
  "Yeni ders" → serbest ad alanı; Konu alanı) · Zaman (Tek sefer/Her hafta; Tek sefer → Tarih; Her hafta → gün
  düğmeleri + Başlangıç tarihi + Bitiş tarihi; Başlangıç saati + Bitiş saati; altında otomatik "Süre: 1 sa") ·
  Hatırlatma · Not. Altta sabit "Değişiklikleri kaydet/Dersi kaydet". **Hazır süre çipleri ve "18:00'e kaydır"
  gibi kısayollar YOK** — tarih ve saatler `showDatePicker`/`showTimePicker` ile serbest seçilir.
- **Doğrulama:** bitiş saati ≤ başlangıç, haftalıkta gün yok, bitiş tarihi < başlangıç, ders adı boş → kırmızı satır
  + Kaydet pasif. Çakışma (öğretmen dersiyle) yalnızca bilgi kutusu; kaydı engellemez (backend 409 ayrıca snack).
- **Silme:** çöp → alttan onay ("Ders silinsin mi?" + açıklama; [Vazgeç] lacivert, [Dersi sil] kırmızı çerçeve).

## Kapsam dışı / bilinçli
- Ders kaydında öğretmen adı/toplantı linki yok → kartlarda gösterilmez.
- Kendi dersinin Ders Detayı'na takvimden giriş kalkar (D3-A onayı); Ders Detayı'na öğretmen derslerinden girilir.
- Günlük/Aylık tekrar formdan kalkar. Düzenlemede `FREQ=DAILY` → 7 gün haftalık gösterilir; `FREQ=MONTHLY`
  kural, kullanıcı tekrar alanlarına dokunmadıkça aynen korunur.
- Backend değişmez.

## Düzeltilen mevcut hata
Eski form tekrarlı dersi düzenlerken kuralı okumuyordu (gün = Pzt, bitiş tarihi boş) → kaydetmek imkânsız ya da
kural `BYDAY=MO` ile bozuluyordu. Yeni form `BYDAY` ve `UNTIL`'ı ayrıştırıp ön-doldurur.

# Öğrenci Ders Detayı — D2b (tasarım)

**Tarih:** 2026-11-28 · **Durum:** Kullanıcı onayladı · **Tasarım kaynağı:** ana tuval
`https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG` → Öğrenci sayfası `StudentLessonDetail` (Ders detayı).
Öneri turları: `https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#page-dersdetay` (D1/D2/D3 → D2a/D2b/D2c).

## Neden
Mevcut `StudentLessonDetailPage` 1520px uzunluğunda, her bölümün başlığı var; toplantı linki düz metin;
5'li hızlı erişim ızgarası dersten bağımsız genel ekranlara gidiyor ("Test" ve "Deneme" aynı formu açıyor);
erteleme/iptal butonları en üstte. Kullanıcı üç öneriden **D2**'yi, kısayol biçimi olarak **D2b**'yi seçti.

## Kararlar (kullanıcı)
- **Özet kart** (beyaz, r16, 1px `navBorder`, gölgesiz): solda 56×60 lacivert tarih bloğu (gün + ay kısaltması),
  ortada ders adı (20/800), "Gün · saat aralığı · biçim", öğretmen adı; yüz yüze derste konum satırı.
  Sağ üstte ⋯ (44px) → Erteleme / İptal talebi seçimi → mevcut `LessonChangeRequestSheet`.
- **Ana eylem satırı:** Online + toplantı linki → `Katıl · 2 sa 15 dk` (lacivert, harici uygulamada açar);
  Yüz yüze + konum → `Haritada aç` (harita araması); tamamlanmış → yeşil "Ders tamamlandı" hapı;
  iptal → kırmızı "İptal edildi" hapı. Öğretmen dersinde yanında `Mesaj` (çerçeveli) → öğretmenle sohbet.
- **Kısayollar kartın içinde (D2b):** ince ayırıcının altında 4 eşit sütun ikon + etiket:
  **Çalış · Not ekle · Testler · Konular**. Hepsi bu dersle açılır: Çalış → kronometre ders + lessonId seçili;
  Testler → test formu ders dolu + tür "Konu testi"; Not ekle → notlar; Konular → konu kataloğu.
  Ad: "Testler" (kullanıcı kararı; "Test sonucu" / "Deneme gir" değil).
- **Talep durumu:** bekleyen/kabul/ret satırı kartın altında renkli bant. Oluşum seçilmemiş (eski tekrarlı link)
  derste mevcut "Takvimden seç" bloğu korunur.
- **Sekmeler:** Ödevler (n) · Notlarım (n) · Kaynaklar (n) — alt çizgili, sayı rozetli. Kendi dersinde Kaynaklar
  sekmesi yok. Bölüm başlıkları yok; liste sonlarında "Tüm ödevlerim" / "Tüm notlarım" çerçeveli buton.

## Kapsam dışı / bilinçli
- Ödevler derse bağlı değil (`AssignmentItem`'da ders alanı yok) → öğrencinin bekleyen ödevleri gösterilir.
  Notlar `subject` metin eşleşmesiyle süzülür (mevcut davranış).
- Konum adres değil serbest metindir (`locationLabel`); "Haritada aç" bu metinle harita araması yapar.
- Backend değişmez.

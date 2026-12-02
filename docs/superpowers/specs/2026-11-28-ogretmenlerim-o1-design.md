# Öğrenci · Öğretmenlerim — Ö1 yeniden tasarımı (tasarım notu)

**Tarih:** 2026-11-28 · **Boyut:** küçük değişiklik (tek ekran + iki itilen sayfa, yalnız mobil)
**Görsel karar:** öneri tuvali https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#page-ogretmenlerim (Ö1 "BEĞENİLDİ"),
ana ekran tuvali https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG (öğrenci sayfası: `StudentTeacher`, `StudentTeacherDetail`, `StudentTeacherAdd`).

## Niyet ve neden
Kullanıcı mevcut öğretmen kartını (navy→mavi degrade bant + açılır gövde) yeni sade dile (1D başlık, S2 menü, Ç7 kartları) "uymuyor" buldu.
Üç öneriden **Ö1** seçildi; ardından iki düzeltme istendi: ayrıntı **yarım açılan sayfa yerine tam sayfa** olsun ve **telefonun geri tuşuyla** kapansın;
prototipteki telefon gezinme çubuğu taklidi kaldırıldı ("o telefonun kendisinde olacak").

## Hedefler
- `/student/teacher` → tek beyaz kartta öğretmen satırları (baş harf avatarı/foto 48, ad + doğrulama rozeti, "Branş · Ders biçimi", sağda 44px mesaj düğmesi) + altında "Öğretmen ekle · Öğretmeninin verdiği davet koduyla katıl" satırı.
- Satıra dokununca **tam sayfa öğretmen detayı** (itilen rota): profil kartı (avatar 64, ad + rozet, branş hapı, kısa tanıtım), 3 bilgi kutusu (Deneyim / Eğitim / Saatlik), Konum + Ders biçimi satırları, biyografi kartı, en altta "Mesaj gönder".
- "Öğretmen ekle" → **tam sayfa davet kodu formu** (itilen rota): başlık, açıklama, `InviteCodeField`, "Kodla katıl". Başarıda bildirim "Öğretmen bağlantın kuruldu." ve listeye dönüş.
- Listedeki öğretmenler **öğretmen–öğrenci bağından** gelsin: davetle bağlanıp henüz dersi olmayan öğretmen de görünsün.

## Hedef olmayanlar
- Backend değişikliği yok (gerekli uç zaten var: `GET /api/students/profiles/{studentId}/teachers`).
- Sıradaki ders / ders geçmişi detay sayfasına eklenmez (Ö3 fikri, seçilmedi).
- Uygulama içi geri düğmesi yok; sistem geri asla engellenmez (`PopScope(canPop:false)` yok — ux_rules §2).

## Anti-hedefler (çalışsa bile başarısızlık sayılır)
- Degrade bant, bölüm başlığı ("Hakkında" vb.), metin bağlantısı biçiminde eylem, alttan yarım sayfa.
- Bir öğretmenin profili alınamadı diye bütün listenin hata ekranına düşmesi.
- 320×568 / 1.5 yazı ölçeğinde taşma (all_pages_layout_test).

## Kısıtlar
- `RoleScaffold` (1D başlık), go_router rotaları (`context.push`), renkler `AppColors` token'larından, metinler tr/en ARB.
- ux_rules §2: çağıran ekran `await context.push(...)` sonrasında kendini yeniler; pop sonucu taşınmaz.
- `RouteAccess.routes` her özel rotayı açıkça listeler.

## Yaklaşımlar (görsel tur)
| | Öneri | Takas | Sonuç |
|---|---|---|---|
| Ö1 | Kişi satırları + ayrıntı ayrı sayfada | En sade/kısa; ayrıntı bir dokunuş uzakta | **Seçildi** (tam sayfa ayrıntı ile) |
| Ö2 | Kaydırmalı ortalı profil kartı | Profil bilgisini en iyi gösterir; öğretmen sayısı artınca zorlaşır | — |
| Ö3 | Sıradaki ders odaklı kart | İlişkiyi öne çıkarır; profil bilgisi ikinci planda | — |

Ayrıntı için yarım sayfa (bottom sheet) yerine tam sayfa: iOS'ta kenardan kaydırarak geri, Android geri tuşu, diğer itilen ekranlarla (Ders detayı, Kronometre) tutarlılık ve biyografiye yer.

## Kullanıcının kararları
- Ö1 + tam sayfa öğretmen detayı + tam sayfa "Öğretmen ekle"; geri = yalnız sistem geri tuşu/hareketi; gezinme çubuğu taklidi yok.

## Benim kararlarım (inceleme için)
1. **Veri kaynağı:** öğretmen kimlikleri `MessagingRepository.listStudentTeachers` (bağ listesi; yaşayan bağ: Linked, ya da öğretmenin oluşturduğu profilde Manual/InviteSent; arşivli bağ hariç). Ders oluşturma zaten yaşayan bağ istediği için (Scheduling `AuthorizeStudentWrite`) bu yalnız **bağı arşivlenmiş eski öğretmenleri** listeden düşürür — "Öğretmenlerim" için doğru anlam.
2. **Profil 404:** profili olmayan bağlı öğretmen satırı bağdaki `displayName` ile gösterilir (alt satır "Profil henüz hazır değil"); ayrıntı sayfası ad + mesaj düğmesi gösterir. Diğer hatalar tüm ekran hatasıdır (yeniden dene).
3. **Rotalar:** `/student/teacher/join` ve `/student/teacher/:teacherUserId` (`join` önce tanımlanır). Ayrıntı yalnız kimlikten çizilebilir (profili kendisi çeker); listeden `extra` ile gelen profil anında gösterilir.
4. **Öğrenci kimliği:** ayrıntı sayfası mesaj için `studentId`'yi sorgu parametresinden alır; yoksa `StudentScope.resolve` ile çözer.
5. **Katılım:** form sayfası kendi controller/cubit'ini tutar; başarıda bildirim gösterip `context.pop()` yapar; liste `await push` sonrası her durumda yeniler. Kaydederken geri engellenmez.
6. **Avatar rengi:** öğretmen kimliğinden türetilen sabit dört ton (liste ve ayrıntıda aynı renk) (primaryLight/primary, tealSurface/tealText, warningSurfaceStrong/warningText, purpleSurface/purpleText); foto varsa foto.
7. Başlıktaki eski "Kodla katıl" eylemi kaldırılır (gövdedeki satıra taşındı); "N öğretmenle çalışıyorsun" sayacı tasarımda yok, kaldırılır.
8. Boş durumda da "Öğretmen ekle" satırı görünür; boş durum alt metni "Öğretmeninden aldığın davet koduyla ekleyebilirsin." olur.

## Uygulayıcıya kalanlar
Widget bölme, test isimleri, ARB anahtar adları, küçük boşluk değerleri (tuvaldeki ölçülere yakın, token'larla).

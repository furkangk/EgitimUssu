# Öğrenci Ödevlerim — ÖD2 (son güne göre liste + tam sayfa ödev)

**Tarih:** 2026-11-29 · **Karar:** 2026-11-28 kullanıcı ÖD2'yi seçti; "Öğretmenin eki" satırı kaldırıldı; ana tuval + kod.
**Tasarım kaynağı:** ana tuval `StudentAssignments.dc.html` (liste) + `StudentAssignmentDetail.dc.html` (detay) — https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG
**Kapsam:** yalnız mobil (`mobile/`). Backend değişmez.

## 1. Sorun (bugünkü ekran)
- Son teslim günü hiç görünmüyor (`dueDateUtc` geliyor ama kullanılmıyor).
- `InProgress` "Devam" diye etiketleniyor; anlamı "teslim edildi, öğretmen bakıyor".
- Teslim edilmiş ödevde de "Çözüm yükle / Tamamla" var; `ReturnedForRevision`'da backend'in reddettiği dosyasız "Tamamla" gösteriliyor.
- Dosyasız tamamlama tek dokunuşla ve geri alınamaz.
- `attachmentUrl` "Çözüm yüklendi" diye gösteriliyor; teslim geçmişi, geç teslim ve öğretmen adı yok.

## 2. Liste (`/student/assignments`)
- `RoleScaffold` (1D başlık), sayfa başlığı satırı yok, FAB yok.
- Gruplar (küçük gri başlık + tek beyaz kutuda satırlar):
  **Gecikti** (kırmızı başlık; yapılacak + son gün bugünden önce) · **Bu hafta** (bugün … bu Pazar) · **Sonra** · **Tarihsiz** · **Öğretmende** (InProgress / Completed, son teslime göre yeni → eski). Boş grup gösterilmez.
  "Yapılacak" = `Pending`, `ReturnedForRevision`, bilinmeyen/boş durum. Gruplar içinde son güne göre artan.
- En altta katlanır **Biten ödevler** (sayı hapı): `Approved`, `Cancelled`.
- Satır (min 72px, tamamı dokunulabilir): solda 44×48 tarih karosu (gün + KAS; gecikti = dolu kırmızı, bugün/yarın = açık kırmızı, diğer yapılacak = açık mavi, öğretmende/biten = gri; tarihsiz = takvim ikonu), başlık, "Öğretmen adı · branş", gerekirse haplar (Düzeltme istendi · Dosyasız · Onaylandı · N puan · Geç teslim · İptal edildi), sağda göreli metin (Gecikti: "N gün geçti"; Bugün; Yarın; bu hafta: gün adı; sonra: "N gün var"; öğretmende: son teslim günü "25 Kas"), ›.
- Satır → `/student/assignments/:assignmentId` (tam sayfa). Dönünce liste yenilenir.
- Boş: "Henüz ödevin yok" kartı. Yükleme/hata: ortak `LoadingStateView` / `ErrorStateView` + Tekrar dene. Aşağı çekip yenileme.
- Veri: `AssignmentRepository.listByStudent(studentId)` (tüm sayfalar; gruplar istemcide). Öğretmen adı `MessagingRepository.listStudentTeachers`, branş `TeacherRepository.getProfile(userId).subject` (öğretmen başına bir kez, hata sessiz → yalnız ad; ad da yoksa "Öğretmenin").

## 3. Ödev detayı (`/student/assignments/:assignmentId`)
- Tam sayfa push; uygulama içi geri yok, sistem geri / iOS kaydırma çalışır (PopScope yok).
- Özet kartı: 56×60 tarih karosu (lacivert; gecikti kırmızı; tarihsiz ikon), başlık (19/800), öğretmen · branş, "Verildi: 24 Kasım" (`createdOnUtc`), durum bandı:
  - Düzeltme istendi — "{gün} {tarih} gün sonuna kadar yeni çözümünü yükle." (tarihsiz: "Yeni çözümünü yükle.")
  - Bekliyor: tarihsiz "Son tarih yok"; geçmiş "N gün gecikti / Son gün … idi. Hâlâ teslim edebilirsin."; bugün/yarın kırmızı; diğer gri "Son gün {tarih} / {gün}, gün sonuna kadar · N gün var".
  - InProgress "Teslim ettin · öğretmen bakıyor"; Completed "Bitirdin · öğretmen bakıyor"; Approved "Onaylandı · N puan"; Cancelled "İptal edildi".
- "Ödev" kartı: açıklama (boşsa "Öğretmenin açıklama yazmadı.").
- "Teslim geçmişi" kartı (olay varsa): `submissionVersions` sırayla → "N. teslim" + zaman + dosya satırı (indir) veya "dosya eklemeden bitirdin", Geç teslim hapı; sürümde geri bildirim varsa ve sonrasında yeni teslim varsa ya da durum Returned ise "{öğretmen} düzeltme istedi" + alıntı; uç: Returned "Sıra sende", InProgress/Completed "Öğretmen bakıyor", Approved "Onaylandı (· N puan)" + öğretmen notu, Cancelled "İptal edildi". Sürüm yok ama `submittedOnUtc` varsa tek teslim olayı türetilir.
- Alt sabit çubuk:
  - Pending: [Mesaj 52] [Bitirdim] [Çözüm yükle]
  - Returned: [Mesaj] [Yeni çözüm yükle]
  - InProgress/Completed: [Mesaj] [Yeni dosya gönder]
  - Approved/Cancelled: [Öğretmenine yaz]
- Yükleme: sistem dosya seçici → çubuk dosya paneline döner (ad + boyut + "en çok 10 MB"; >10 MB ise kırmızı uyarı ve Teslim et pasif; son gün geçtiyse "geç teslim olarak görünür" uyarısı) → [Vazgeç] [Teslim et] → `submitWork`. Başarı: ödev yanıtla güncellenir, snack "Teslim edildi. Öğretmenine bildirildi."
- Bitirdim: alttan onay (K6): "Dosya eklemeden bitirilsin mi?" · [Vazgeç] lacivert / [Bitirdim] çerçeveli → `completeAssignment`.
- Mesaj: `openConversationAndGo(counterpartRole: Teacher, counterpartUserId: teacherUserId, studentId)`.
- İndir: `GET /api/assignments/{id}/attachment?version=N` → geçici dizin → `OpenFilex.open`.
- Detay verisi: route `extra` ile gelen `AssignmentItem` hemen çizilir; yoksa (derin bağlantı) liste uçtan çekilip id ile bulunur; bulunamazsa "Ödev bulunamadı" hata görünümü.

## 4. Model
`AssignmentItem` + `AssignmentItemModel.fromJson`: `teacherUserId`, `lessonSessionId`, `completedOnUtc`, `submittedOnUtc`, `isLate`, `submissionVersions` (`AssignmentSubmissionVersion`: number, submittedOnUtc, isLate, attachmentUrl, fileName, sizeBytes, score, gradedOnUtc, teacherFeedback). Mevcut imzalar değişmez (yeni alanlar opsiyonel).

## 5. Diğer ekranlar
- Ç7 zaman çizelgesindeki ödev satırı doğrudan o ödevin detayını açar (`/student/assignments/{id}`), id yoksa liste.
- Ders detayı ödev satırları bu dalda değişmez (ders detayı D2b ayrı dalda); birleşmede detaya bağlanabilir.

## 6. Kapsam dışı
Öğretmen eki (backend'de ayrı alan yok), çoklu dosya, öğrenci teslim notu, sunucu tarafı süzgeç/sıralama, bildirim derin bağlantısı (payload'da id yok).

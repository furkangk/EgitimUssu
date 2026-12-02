# Notlarım N2 (Defter) — Tasarım

**Tarih:** 2026-11-28 · **Dal:** `feat/notlarim-n2` (main `1e4ac8c`'den) · **Worktree:** `.claude/worktrees/notlarim-n2` · **Commit:** YOK (kullanıcı karar verir)

**Kaynak:** Kullanıcı öneri tuvalindeki N2'yi seçti ("n2 güzel ana tuvale ve koda uygula").
- Ana tuval: `StudyNotes.dc.html` = N2 (https://claude.ai/artifact/4dFcjB7EX2iWbf3JywELCG#artboard-StudyNotes).
- Öneri: https://claude.ai/artifact/1SHpFiQ8AroFQBoxELGGo5#artboard-NotDefter.

Tuvaldeki çizim görsel kaynaktır; bu belge davranışta bağlayıcıdır. **Backend değişmez.**

## 1. Kapsam

Öğrencinin kendi ders notları ekranı (`/study/notes`, `StudyNotesPage`) iki görünüme ayrılır:

- **Liste:** arama + "Yeni not", notlar son düzenlemeye göre **Bugün / Bu hafta / Daha önce** gruplarında satır satır.
- **Not sayfası:** tam ekran yazma sayfası. Yazdıkça kendiliğinden kaydeder, × ile listeye döner.

Kaldırılanlar:
- yüzen "Not ekle" düğmesi (FAB);
- alttan açılan form (`showModalBottomSheet` editör);
- onaysız tek dokunuşla silme;
- gölgeli ve `skyBorder` kenarlı kartlar;
- cursor sayfalama (`PagedListBoundary`) — §3.

Kapsam dışı:
- fotoğraf ekleme (`AttachmentUrl` backend'de var, yükleme yok);
- Notlarım'a yeni giriş noktası (bugün yalnız ders detayından giriliyor);
- backend arama ya da ders parametresi;
- ders detayındaki "Notlarım" sekmesi (D2b dalı).

## 2. Liste görünümü

`RoleScaffold` (1D başlık, `semanticTitle` "Notlarım") kullanılır. Sayfa başlığı metni yoktur. Gövde `AppColors.background` üzerinde, padding 16/16/40 olur.

Yukarıdan aşağı:

1. **Üst satır** (gap 8):
   - **Arama alanı:** 48 px, r12, `AppColors.border` kenar, büyüteç ikonu, ipucu metni "Ara", erişilebilir etiketi "Notlarında ara". Yalnız not varken görünür.
   - **"Yeni not" düğmesi:** 48 px, `AppColors.primary` zemin, beyaz kalem ikonu ve metin. Not yokken tam genişliktir.
2. **Boş hâl:** Not yoksa beyaz kutu gösterilir: "Henüz not yok" (15/700) ve altında "“Yeni not” ile bir sayfa aç; yazdıkça kendiliğinden kaydedilir." (13, `textSecondary`).
3. **Eşleşme yok:** Arama sonuç vermezse ortalı metin gösterilir: "“{q}” geçen not bulunamadı."
4. **Gruplar:** Sıra Bugün → Bu hafta → Daha önce; boş grup gizlenir.
   - Grup etiketi 13/700 `textSecondary` olur.
   - Altında tek beyaz kutu gelir: r16, 1 px `AppColors.border`, gölge yok. Satırlar arasında 1 px `AppColors.navBorder` çizgi bulunur.
5. **Satır** (`InkWell`, en az 68 px, padding 12/14, gap 12). Soldan sağa:
   - **40×40 r12 ders karosu:** dersin ilk iki harfi (14/800, renk §6). Dersi olmayan notta gri karo ve not ikonu gösterilir.
   - **Başlık:** 15/600, tek satır, `…` ile kısalır.
   - **İkinci satır:** `konu · gövdenin ilk satırı`; konu yoksa yalnız ilk satır. 13 punto, `textSecondary`, tek satır, `…`.
   - **Sağ üstte zaman etiketi** (§4), 12/500 `textSecondary`.
   - Satıra dokununca not sayfası açılır.
6. **Durumlar:**
   - Yüklenirken `LoadingStateView`.
   - Hatada `ErrorStateView` ve Tekrar dene.

## 3. Yükleme ve sıralama

- **Yükleme:** Notlar `StudyRepository.listNotes(studentId)` ile **bir kerede ve tümü** yüklenir. Bu mevcut metot sayfaları sırayla okur.
  - **Gerekçe:** Backend `/notes` uçları oluşturma zamanına göre sayfalar, ekran ise son düzenlemeye göre gruplar. Sayfa sayfa yüklemede, eskiden oluşturulup bugün düzenlenmiş bir not ilk sayfada çıkmaz.
- **Sıralama:** `updatedOnUtc` azalan, eşitlikte `id` azalan.
- **Arama:** Tamamen istemcide, §5'teki katlamayla `title + body + subject + topic` içinde yapılır.
- **Yenileme yok:** Liste not sayfasından dönünce yeniden yüklenmez. Kaydedilen not bellekte güncellenir ya da eklenir, silinen çıkarılır. Yeniden yükleme, uçuştaki bir PUT ile yarışıp eski veriyi geri yazabilirdi.
- Bu ekranın `StudyRepository` imzaları değişmez; yeni metot eklenmez.

## 4. Tarih etiketleri (yerel saat, hafta pazartesi başlar)

`now` dışarıdan verilir; saf fonksiyonlar test edilir.

| Not zamanı | Grup | Satır etiketi | Durum satırı ("Son düzenleme: …", "Kaydedildi · …") |
|---|---|---|---|
| Bugün | Bugün | `HH:mm` | `bugün HH:mm` |
| Dün (bu hafta içinde) | Bu hafta | `Dün` | `dün HH:mm` |
| Bu haftanın daha önceki bir günü | Bu hafta | gün adı (`Salı`) | `24 Kas HH:mm` |
| Dün ama önceki hafta (bugün pazartesi) | Daha önce | `Dün` | `dün HH:mm` |
| Daha eski, bu yıl | Daha önce | `24 Kas` | `24 Kas HH:mm` |
| Önceki yıllar | Daha önce | `24 Kas 2025` | `24 Kas 2025 HH:mm` |

- Ay kısaltmaları: Oca Şub Mar Nis May Haz Tem Ağu Eyl Eki Kas Ara.
- Gün adları: Pazartesi … Pazar.
- Gelecekteki bir zaman (saat kayması) Bugün sayılır.
- Metinler ARB'den gelir (tr/en). Bu ekranın sabit metinleri tr ve en ARB'ye eklenir.

## 5. Arama katlaması

`foldTr(s)` sırasıyla:
1. `İ`→`i` ve `I`→`ı`;
2. `toLowerCase()`;
3. U+0307'yi siler;
4. `ı→i ş→s ğ→g ü→u ö→o ç→c â→a î→i û→u` eşlemesini uygular.

Sorgu kırpılıp katlanır; boşsa süzme yapılmaz.

Not: T1 dalındaki `exam_catalog.dart` içinde de bir `foldTr` var, main'de yok. İki dal birleşince tek yerde toplanabilir (bilinen tekrar).

## 6. Ders rengi ve kısaltma

- **Kısaltma:** Kırpılmış ders adının ilk iki harfi (`characters`). İlk harf Türkçe kuralla büyük yazılır (`i`→`İ`), ikinci harf olduğu gibi kalır: "Matematik"→"Ma", "türkçe"→"Tü".
- **Renk:** Ders adının katlanmış hâlinden kararlı bir özet hesaplanır. Bu değer aşağıdaki 6 token çiftinden birini seçer:
  1. `primaryLight`/`primary`
  2. `tealSurface`/`tealText`
  3. `purpleSurface`/`purpleText`
  4. `warningSurfaceStrong`/`warningText`
  5. `successSurface`/`successText`
  6. `infoSurface`/`infoText`

  Dart `hashCode` değil; örneğin karakter kodlarının toplamı mod 6 kullanılır.
- **Neden katalog rengi değil:** `SubjectCatalog.colorHex` kullanıcının seçtiği keyfi bir renk. Metin kontrastı garanti olmuyor ve notun dersi serbest metin olduğundan katalogla eşleşmeyebilir.
- **Dersi olmayan not:** `tabBackground` zemin, `textBody` ikon.

## 7. Not sayfası (tam ekran)

Liste, `Navigator.push(MaterialPageRoute(fullscreenDialog: true))` ile açar; bu `student_calendar_page` formuyla aynı kalıp. Sayfa `RoleScaffold` (1D başlık) kullanır. Uygulama içi geri satırı yoktur; sistem geri **engellenmez** (`PopScope` yok).

**Araç satırı** (kaydırılmaz; beyaz zemin, alt kenarda 1 px `navBorder`, padding 6/4/6/16):
- **Ders hapı:** 44 px, r999. Metin ders adıdır, yoksa "Ders seç"; yanında aşağı ok bulunur.
  - Ders seçiliyken §6 zemin ve metin rengini alır. Seçili değilken beyaz zemin, `#D1D5DB` kenar ve `textBody` metin kullanır.
  - En geniş 160 px'tir; uzun ad `…` ile kısalır ("Türk Dili ve Edebiyatı").
  - Dokununca araç satırının altında yerinde **ders çipleri** açılır: 44 px yükseklikte `Wrap`; seçili çip `primary` dolgulu ve beyaz metinli olur. Dokunulan çip dersi ayarlar ve çip alanını kapatır. Seçenekler §8'dedir.
- **Konu alanı:** Kenarsız, ipucu "Konu ekle", `Expanded`, 44 px, tek satır.
- **Çöp düğmesi:** 44 px, `AppColors.error` ikon, etiket "Notu sil". Yalnız not sunucuda varken (`noteId != null`) görünür.
- **× düğmesi:** 44 px, etiket "Notu kapat", `Navigator.maybePop`.

**Gövde:** Beyaz zemin, **tek kaydırma görünümü**; klavye açıkken ve büyük yazıda taşmaz. Padding 20/20/32. İçinde sırayla:
1. **Başlık alanı:** Kenarsız, 22/800, ipucu "Başlık", en çok 200 karakter (sayaç görünmez), tek satır.
2. **Durum satırı:** 12/600, §9'daki metinler.
   - "Kaydedildi" iken başında onay ikonu olur, renk `successText`.
   - Hata metinleri `AppColors.error` rengindedir.
   - Diğer durumlar `textSecondary`.
3. **Not alanı:** Kenarsız, 16 punto, satır yüksekliği 26/16, ipucu "Notunu yaz…", en çok 8000 karakter, `minLines` 12, `maxLines` sınırsız.

**Denetleyici kuralları:**
- Denetleyiciler (`TextEditingController`) yalnız açılışta doldurulur.
- Sunucu yanıtı, kırpılmış metin ya da kayıt sonucu **asla denetleyiciye geri yazılmaz**; yazmakta olan kullanıcının imleci kaymasın.

**Açılışta:**
- Mevcut not: alanlar notla dolar, durum "Son düzenleme: …" olur.
- Yeni not: alanlar boştur, ders `initialSubject` (varsa) olur, başlık alanı odak alır. Durum "Başlık ve not yazınca kendiliğinden kaydedilir." olur.

## 8. Ders seçenekleri

Sıra:
1. Öğrencinin kataloğundaki dersler (`listSubjects(studentId)`, yalnız `isActive`, katalog sırasıyla). Not sayfası bu listeyi açılışta kendisi yükler; hata olursa sessizce atlanır.
2. Listedeki notlarda geçen diğer dersler (A→Z).
3. `initialSubject` ve notun mevcut dersi, listede yoksa.
4. En sonda "Ders yok" (dersi `null` yapar).

Aynı ad büyük/küçük harf ve Türkçe katlama farkı gözetilmeden tek sayılır; ilk görülen yazım kalır.

## 9. Kendiliğinden kayıt (`NoteAutosaver`)

Kayıt mantığı arayüzden bağımsız, düz bir Dart sınıfıdır. Sınıfın **sahibi liste sayfasıdır**. Not sayfası kapanınca (× ya da sistem geri) bekleyen kaydın tamamlanması gerekir; sistem geri engellenemediği için kaydın ömrü not sayfasından uzun olmalıdır.

- **Taslak:** `title, body, subject?, topic?`.
- **Geçerlilik:** Kırpılmış başlık ve kırpılmış gövde boş değil.
- **Gönderilen değerler:** Başlık ve gövde kırpılmış gider. Ders ve konu kırpılır; boşsa `null` olur.
- **Değişiklik denetimi:** Gönderilecek değerler son kaydedilen hâlle (yeni notta: hiç) aynıysa kayıt yapılmaz. Hiç dokunulmadan kapanan not hiçbir istek göndermez.
- **Gecikme:** Her taslak değişikliğinde zamanlayıcı **900 ms** ile yeniden kurulur.
  - Taslak geçersizse zamanlayıcı kurulmaz.
  - Durum: yeni notta "Başlık ve not yazınca…", mevcut notta "Başlık ve not boş kalamaz; son kaydedilen hâli duruyor." (hata rengi).
- **Tek istek:** Aynı anda yalnız bir kayıt isteği uçuşta olabilir.
  - İstek sürerken gelen değişiklik "yeniden kaydet" işareti koyar. İstek bitince son taslakla bir kez daha kaydedilir.
  - İlk kayıt `createNote` (POST) ile yapılır; dönen `id` saklanır, sonrakiler `updateNote` (PUT) ile. POST sürerken yazılanlar **ikinci bir not oluşturmaz**, POST bitince PUT olur.
- **Durumlar** (`ValueListenable`):
  - `idle`: açılış;
  - `invalid`;
  - `pending`: zamanlayıcı kurulu. Durum metni "Kaydediliyor…";
  - `saving`: "Kaydediliyor…";
  - `saved`: "Kaydedildi · {etiket}", etiket sunucunun döndürdüğü `updatedOnUtc`'den §4 ile;
  - `failed`: "Kaydedilemedi: {ApiException.message}" ve yanında "Tekrar dene" metin düğmesi (en az 44 px).
- **Başarılı kayıt:** `onSaved(StudyNote)` çağrılır; liste bellekteki notu günceller ya da ekler.
- **`flush()`:** Zamanlayıcıyı iptal eder. Taslak geçerli ve değişmişse hemen kaydeder, uçuştaki ve takip eden kayıtları bekler.
- **`settle()`:** Zamanlayıcıyı iptal eder, uçuştaki isteği bekler, yeni kayıt başlatmaz. Silmeden önce kullanılır.
- **`close()`:** Sonrasında hiçbir kayıt başlatılmaz. Zamanlayıcı iptal edilir; geç dönen bir istek "yeniden kaydet" tetiklemez. Silinen notun geç bir kayıtla geri gelmemesini sağlar.
- **Hatalar:** Yalnız `ApiException` mesajı gösterilir. Diğer hatalar "Not kaydedilemedi." olur. Hata sonrası yeni bir değişiklik ya da "Tekrar dene" kaydı yeniden dener.

**Kapanış (liste tarafı):** `await push` döndüğünde liste `autosaver.flush()` çağırır.
- Başarılıysa `close()` edilir.
- `failed` ise liste bir SnackBar gösterir: "Son değişiklikler kaydedilemedi." ve "Tekrar dene" eylemi. Taslak kaybolmaz; eylem `flush()`'ı yeniden dener. SnackBar kapanınca autosaver kapatılır.
- Yeni not hiç geçerli olmadan kapandıysa ama başlık ya da gövdeye bir şey yazılmışsa SnackBar gösterilir: "Başlık ya da not boş olduğu için kaydedilmedi."
- Liste sayfası `dispose` olurken bütün autosaver'ları `close()` eder; bekleyen zamanlayıcı kalmaz.

## 10. Silme

Not sayfasındaki çöp düğmesi alttan onay açar. Bu sheet K6 `discard_confirm_sheet` görünümündedir; seçenek sayfası değil, yalnız onaydır.
- Başlık: "Not silinsin mi?"
- Metin: "“{başlık}” kalıcı olarak silinir."
- Düğmeler: [Vazgeç] (`primary` dolgulu) ve [Sil] (beyaz zemin, `errorBorder` kenar, `error` metin). Yalnız "Sil" `true` döner.

Onaylanınca:
1. `autosaver.settle()`;
2. `deleteNote(id)` (sürerken çöp ve × pasif);
3. Başarılıysa `autosaver.close()`, sonra `Navigator.pop(NoteEditorResult.deleted)`. Liste notu çıkarır ve "Not silindi" SnackBar'ını gösterir.
4. Hata olursa not sayfasında SnackBar (`ApiException` mesajı, diğer hatalarda "Not silinemedi.") gösterilir; sayfa açık kalır ve autosaver çalışmayı sürdürür.

## 11. Ders detayından gelişin uyumu (D2b dalı)

D2b dalı (`feat/ogrenci-ders-detay-d2b`, commit yok) bu sayfaya `/study/notes?studentId=…&subject=…&new=1` ile gelir.
- **Yapıcı:** `StudyNotesPage({required studentId, String? initialSubject, bool openEditor = false})`, D2b ile **birebir aynı**.
- **Router:** `app_router.dart`'taki iki satır D2b'dekiyle **aynı**:
  - `initialSubject: state.uri.queryParameters['subject'],`
  - `openEditor: state.uri.queryParameters['new'] == '1',`
- **Açılış:** `openEditor` true ise ilk karede yeni not sayfası `initialSubject` dersiyle açılır; liste o sırada yüklenebilir.
- **Birleştirme notu:** D2b'deki `mobile/test/features/study/study_notes_prefill_test.dart` eski formu test ediyor (ders `TextField`'ı ve düz açılışta hiç `TextField` olmaması). N2'de iki testi de geçersiz olur. İkinci birleşen dal bu dosyayı **silmeli**. `study_notes_page.dart` çakışmasında **bu dalın** sürümü alınır. Bu dalın testleri aynı davranışı kapsar (§12).

## 12. Testler

- **Saf mantık** (`notes_logic.dart`):
  - gruplama sınırları (pazartesi, pazar, gece yarısı, önceki yıl, gelecek);
  - satır ve durum etiketleri;
  - `foldTr` ve arama (İstanbul/istanbul, ŞEKER/seker);
  - kısaltma;
  - renk kararlılığı;
  - ders seçenekleri (katlamalı tekilleştirme, sıra, "Ders yok" yok sayılmaz);
  - gövdenin ilk satırı.
- **`NoteAutosaver`** (`fakeAsync`, sahte repo):
  - geçersizken istek yok;
  - 900 ms gecikme;
  - POST sürerken yazı → tek POST + bir PUT;
  - dokunulmamış flush → istek yok;
  - kırpılmış eşit → istek yok;
  - hata → `failed` + mesaj, yeniden deneme;
  - `close` sonrası geç yanıt yeni istek başlatmaz;
  - `settle`.
- **Widget** (`study_notes_page_test.dart`):
  - gruplar ve etiketler;
  - arama ve eşleşme yok;
  - satır → not sayfası;
  - yeni not yazıp 900 ms → tek `createNote`;
  - × → listede Bugün altında;
  - sistem geri (`tester.binding.handlePopRoute()`) bekleyen kaydı tamamlar;
  - silme onayı → listeden çıkar + SnackBar;
  - `openEditor` + `initialSubject: 'Matematik'` → not sayfası "Matematik" hapıyla açık;
  - boş hâl;
  - 320 px genişlik + `textScaler` 2.0'da liste ve not sayfası (uzun ders adıyla) taşmaz.
- `test/shared/all_pages_layout_test.dart` (`/study/notes?studentId=student`) ve `role_route_access_test.dart` yeşil kalır.

## 13. Dokümanlar (aynı iş)

- **`doc/pages/study_student.md`:**
  - `/study/notes` satırı eklenir ya da güncellenir: N2 düzeni, kayıt, silme, D2b girişi.
  - "`/study/notes` oluşturulma zamanına göre notları sayfalar…" cümlesi düzeltilir: artık tümü yüklenip son düzenlemeye göre gruplanıyor.
- **`doc/pages/00_pages_index.md`:** Notlarım satırı "Ders detayı" girişini ve 2026-11-28 N2 notunu alır. "Derslerim → Ders araçları" eskidi.
- **`doc/roles/ogrenci.md`:** Notlar akışı.
- **`doc/architecture/ux_rules.md` §3:** Yeni kural: kendiliğinden kaydeden tam ekran yazma sayfası. Sistem geri engellenmez, bekleyen kayıt sayfayı açan ekranca tamamlanır, kayıt hatasında taslak kaybolmaz ("Tekrar dene").
- Her dokümanın "Güncelleme" tarihi 2026-11-28 yapılır.

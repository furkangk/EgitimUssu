---
title: "Rapor Ekranları (Öğretmen aylık + Öğrenci analizi/PDF)"
summary: "M14 raporlama ekranları: öğretmen aylık ders/tahsilat özeti + boş zaman analizi; öğrenci çalışma analizi AN3 (tek grafik, derslerde aylık net oranı, tek satır PDF)"
tags: [sayfa, reporting, rapor, grafik, pdf, m14]
status: "🟢"
authority: code
code_refs:
  - mobile/lib/features/reporting/presentation/pages/teacher_reports_page.dart
  - mobile/lib/features/reporting/presentation/pages/student_analysis_page.dart
  - mobile/lib/features/reporting/presentation/analysis/analysis_logic.dart
  - mobile/lib/features/reporting/presentation/analysis/analysis_chart_card.dart
  - mobile/lib/features/reporting/presentation/analysis/analysis_subjects_card.dart
  - mobile/lib/features/reporting/presentation/analysis/analysis_report_row.dart
  - mobile/lib/features/reporting/presentation/cubit/teacher_reports_cubit.dart
  - mobile/lib/features/reporting/presentation/cubit/student_report_cubit.dart
  - mobile/lib/features/reporting/presentation/widgets/report_charts.dart
  - mobile/lib/features/reporting/data/repositories/reporting_repository_impl.dart
  - mobile/lib/features/reporting/data/services/device_report_file_opener.dart
updated: 2026-12-02
---

# Raporlar

> **Feature:** `reporting` · **Veri:** 🟢 `/api/reporting` (event-beslemeli projeksiyonlar)
> **Güncelleme:** 2026-12-02

Bu doküman iki ekranı kapsar; ikisi de aynı feature'da ve aynı `ReportingRepository` üzerinde çalışır.

---

## 1. Öğretmen raporları (`/teacher/reports`)

> **Dosya:** `teacher_reports_page.dart` · **State:** `TeacherReportsCubit` · **Giriş:** `/more` → "Raporlar"

### İçerik
| Bölüm | Kaynak | Not |
|-------|--------|-----|
| Ay değiştirici | — | `TeacherReportsCubit.showPreviousMonth/showNextMonth`, yıl sınırını doğru geçer |
| Ders özeti | `GET /teachers/{id}/monthly` (M14-1) | Tamamlanan / iptal / aktif öğrenci |
| Tahsilat | aynı uç | Tahsil edilen, oran çubuğu, kalan tutar |
| Boş zamanların | `GET /teachers/{id}/free-slots` (M14-5) | **Her zaman bugünden itibaren 7 gün** — geçmiş bir ayın boş saatini göstermek planlanamaz olduğu için anlamsız |

### Davranış
- Projeksiyon henüz beslenmemişse (`isEmpty`) hata değil **"bu ay için kayıt yok"** kartı gösterilir.
- Ay değiştirme sırasında oklar pasifleşir (çift istek yok).

---

## 2. Öğrenci çalışma analizi + PDF rapor (`/student/reports?studentId=`) — AN3 "Grafik ve eğilim"

> **Dosya:** `student_analysis_page.dart` + `presentation/analysis/` (`analysis_logic`, `analysis_format`,
> `analysis_chart_card`, `analysis_subjects_card`, `analysis_report_row`) · **State:** `StudentReportCubit`
> **Giriş:** Gelişim ekranındaki "Çalışma analizi ve PDF rapor" köprüsü ([`progress_overview.md`](progress_overview.md));
> köprü sayfayı `fromProgress: true` ile açar. **Tasarım:** ana tuval `StudentAnalysis` (AN3, 2026-12-02);
> spec `docs/superpowers/specs/2026-12-02-calisma-analizi-an3-design.md`.

### İçerik
| Bölüm | Kaynak | Davranış |
|-------|--------|----------|
| Grafik kartı | `GET /students/{id}/study-analysis` (M14-2) | Ölçü **Süre / Çalışma / Test** (paylaşılmayan türün ölçüsü yok), dönem **8 hafta / 6 ay**. Son sütun bu hafta/ay ("sürüyor" hapı); sunucunun döndürmediği hafta/ay **0** ile doldurulur; ay = o ay *başlayan* haftaların toplamı. Sütuna dokununca etiket + değer + tamamlanan sütunların ortalamasına göre "Ortalamanın X üstünde/altında" hapı; ortalama çizgisi + "Ortalama: haftada X (tamamlanan 7 hafta)". Dar ekranda / yazı ölçeği >1,3'te dönem düğmesi değerin altına iner. |
| Derslerde net oranı · {bu ay} | `GET /students/{id}/performance` (M14-3) | Bu ay + önceki iki ayda testi olan her ders bir satır: "Ekim %47 → Kasım %61" + "+14 puan" hapı (fark **iki ayın oranından**; yanıttaki `delta` hâkimiyet farkıdır, kullanılmaz), "Kasım ayında ilk sonuç · N test", "Kasım ayında test yok · son sonuç Eylül %44". Sıra: bu ay sonucu olan → bu ayın test sayısı → ad. Dokununca son üç ayın mini sütunları + "{Ders} konularına bak" (Gelişim'den gelindiyse geri döner, değilse `/student/progress?studentId=`). İlk satır açık başlar. |
| PDF satırı | `POST /students/{id}/report` → `GET /reports/{reportId}/file` (M14-4) | Tek satır: "Son bir ayın özeti" + **Oluştur** ("Hazırlanıyor…"). Başarıda "Rapor indirildi: {dosya}" SnackBar'ı. |

Sayfa `load(studentId, from: analysisFrom(now))` ile **bu ayın 5 ay öncesinin 1'inden** itibaren yükler (tüm geçmiş
çekilmez); "şimdi" `clock` parametresiyle verilir. Hiç veri yoksa grafik yerine boş kart (öğrencide "Çalışmaya başla"
→ `/study/timer`, ders kartında "Test sonucu gir" → `/study/test`; öğretmen/velide yalnız metin); son üç ayda test
yoksa ders kartı "Son üç ayda test sonucu yok." der. Alt ekrandan dönünce veri tazelenir; aşağı çekince yenilenir.

### PDF akışı
1. "Rapor oluştur" → `POST .../report` (sunucuda QuestPDF ile üretilir, `IFileStorage`'a yazılır).
2. `GET /reports/{reportId}/file` ile **yetkili** indirme (dosya public URL ile sunulmaz).
3. `DeviceReportFileOpener` baytları geçici dizine yazar ve `open_filex` ile sistem görüntüleyicisinde açar.

Üç adım ayrı ayrı başarısız olabilir; kısmi başarı korunur (rapor üretildi ama açılamadıysa kayıt durumda kalır).

### Premium kilidi
Üyelik yüklü ve Premium değilse (`MembershipCubit`) PDF satırı baştan "Plus üyelikte" + **Plus'a geç**
(`/membership/paywall`) gösterir. Üyelik bilinmiyorsa Oluştur denenir; `402` gelirse
`ReportingStatus.premiumRequired` olur ve satır aynı hale geçer. **`403` (paylaşım/yetki) artık kilit sayılmaz**
(2026-12-02): `failure` olur ve kırmızı SnackBar'da sunucu mesajı görünür — Plus almak bunu çözmez. Grafikler her
durumda görünmeye devam eder; analiz serilerinin durumu (`status`) ile rapor üretiminin durumu (`reportStatus`)
bilinçli olarak ayrı taşınır.

### Gizlilik
Sunucu, öğrenci paylaşımı kapalıyken 403 değil **boş liste** ve hangi türün paylaşıldığını söyleyen bayraklar
döndürür: `study-analysis` → `{isStudyShared, isTestsShared, weeks[]}`, `performance` → `{isShared, months[]}`.
`StudentReportState` bunları `isStudyShared` / `isTestsShared` olarak taşır (`isTestsShared` iki uçtaki bayrağın
VE'sidir); `isEmpty` yalnız gerçekten boş veri içindir. Ekran önce bayrağa bakar:
- Çalışma kapalı → grafikte yalnız **Test** ölçüsü kalır (sunucu bu durumda haftaları test sayısıyla döndürür) ve
  kartın üstünde "Öğrenci çalışma süresini seninle paylaşmıyor; yalnız test sayısı görünüyor." notu çıkar.
- Deneme kapalı → Test ölçüsü yok; ders kartı yerine `NotSharedCard` ("… deneme sonuçlarını seninle paylaşmıyor.").
- İkisi de kapalı → grafik yerine tek `NotSharedCard` ("… çalışma ve deneme verisini seninle paylaşmıyor."); PDF
  satırı "Paylaşılan veri olmadığı için oluşturulamaz" + pasif Oluştur. Biri açıksa düğme etkindir.
Sayfa öğrenci adını bilmez; mesajlarda "Öğrenci" yedeği kullanılır. Öğrencinin kendi görünümünde sunucu her iki
bayrağı da `true` döndürür, bu yüzden değişiklik yoktur.

---

## 3. Veli çocuk detayındaki gelişim bölümü

Veli çocuk detayı ÇD1 (2026-12-03) bu grafikleri artık kullanmaz. Aynı rapor uçlarını `StudentReportCubit` ile
AN3'ün saf mantığından (`weeklyBuckets`, `subjectTrends`) okur: 8 haftalık dokunulabilir çubuk ve derslere göre net
oranı (önceki aya göre fark mobilde, `delta` kullanılmaz). Yetki onaylı veli bağıyla, gizlilik öğrencinin ayarıyla
sunucuda uygulanır; kapalı tür için hiçbir değer gösterilmez. Ayrıntı: [`parent.md`](parent.md) "Çocuk detayı (ÇD1)".

## İlgili
- Modül: [`../modules/m14_reporting.md`](../modules/m14_reporting.md) · [`../modules/m10_progress_tracking.md`](../modules/m10_progress_tracking.md)
- Rol: [`../roles/ogretmen.md`](../roles/ogretmen.md) · [`../roles/veli.md`](../roles/veli.md)
- Giriş noktası: [`more.md`](more.md) · [`progress_overview.md`](progress_overview.md)

---

*Rapor Ekranları | Güncelleme: 2026-11-28 (analiz yanıtı paylaşım bayrakları + `NotSharedCard`)*

*Güncelleme: 2026-11-26 — `AppBar`/`AppPageHeader`/özel geri düğmesi yerine ortak `RoleScaffold` başlığı; uygulama içi geri düğmesi yok (sistem geri).*

*Güncelleme: 2026-11-28 — PDF indirme artık güncel paylaşımı da denetler: öğrenci bir paylaşım anahtarını kapatırsa (paylaşımı yalnız öğrenci yönetir) o bölümü içeren daha önce üretilmiş PDF indirilemez (403 `reporting.report_not_shared`, "Bu rapor artık paylaşılmıyor."); yeni rapor üretmek gerekir.*

*Güncelleme: 2026-12-02 — §2 Çalışma analizi AN3 "Grafik ve eğilim": tek grafik (Süre / Çalışma / Test, 8 hafta / 6 ay, sütuna dokununca ortalamaya fark), derslerde önceki aya göre net oranı (fark iki ayın oranından, `delta` kullanılmaz), tek satır PDF; sayfa `from` ile son 6 ayı yükler; `403` artık Plus kilidi değil hata.*

*Güncelleme: 2026-12-03 — §3 veli çocuk detayı ÇD1: grafik bileşenleri yerine AN3 mantığıyla 8 hafta + net oranı.*

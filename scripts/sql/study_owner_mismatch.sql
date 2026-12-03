-- Çalışma verisi sahipliği denetimi (2026-12-03, karar 1A). SALT OKUNUR — hiçbir satırı değiştirmez.
--
-- 2026-12-03'e kadar öğrenci Çalışma'yı hiç kullanmamışken ilk gelen girişli kullanıcı (bağlı öğretmen,
-- veli ya da Admin) çalışma verisinin sahibi olabiliyordu. Bu sorgu sahibi öğrenci profilinin hesabıyla
-- uyuşmayan bağları listeler. Sonuç bir inceleme listesidir, otomatik düzeltme değildir:
--   * "başka hesap"         → öğrencinin yerine başka biri sahip olmuş olabilir (asıl aranan durum).
--   * "profilin hesabı yok" → profil hesapsız kaldı (ör. hesap silme anonimleştirmesi); çoğu zaman beklenen.
--   * "profil yok"          → bağ silinmiş/hiç olmamış bir profile ait (eski test verisi vb.).
-- Kullanım: psql "$DATABASE_URL" -f scripts/sql/study_owner_mismatch.sql
SELECT
    s."Id"           AS student_id,
    s."UserId"       AS study_owner_user_id,
    p."UserId"       AS profile_user_id,
    CASE
        WHEN p."Id" IS NULL THEN 'profil yok'
        WHEN p."UserId" IS NULL THEN 'profilin hesabı yok'
        ELSE 'başka hesap'
    END              AS reason,
    s."CreatedOnUtc" AS linked_on_utc
FROM study.study_students AS s
LEFT JOIN students.student_profiles AS p ON p."Id" = s."Id"
WHERE p."Id" IS NULL OR p."UserId" IS DISTINCT FROM s."UserId"
ORDER BY s."CreatedOnUtc";

namespace EgitimUssu.Shared.Contracts;

// M14-4: Teachers uygular; Reporting (PDF rapor başlığı) tüketir. Uygunluk sözleşmesinden ayrıdır
// (ITeacherAvailabilityDirectory takvim verisi taşır) — kimlik/ad okuması kendi sözleşmesinde durur.
// Veli Ödevler VÖ1 (2026-12-03): Parents (çocuk paneli ödev satırları) toplu kart okumasını tüketir.

/// <summary>
/// Öğretmenin kısa kartı: görünen ad + ana branş (<c>TeacherProfile.Subject</c>).
/// </summary>
/// <param name="UserId">Öğretmen kullanıcı kimliği.</param>
/// <param name="FullName">Tam ad.</param>
/// <param name="Subject">Ana branş (ders adı olarak gösterilir; boş olabilir).</param>
public sealed record TeacherCard(Guid UserId, string FullName, string Subject);

public interface ITeacherDirectory
{
    /// <summary>
    /// Öğretmenin görünen adı. Profil yoksa <c>null</c> döner; çağıran taraf bunu "öğretmen değil"
    /// ya da "profil açılmamış" olarak yorumlar ve uydurma ad üretmez.
    /// </summary>
    /// <param name="teacherUserId">Öğretmen kullanıcı kimliği.</param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    /// <returns>Öğretmenin tam adı ya da <c>null</c>.</returns>
    Task<string?> GetDisplayNameAsync(Guid teacherUserId, CancellationToken cancellationToken);

    /// <summary>
    /// Verilen öğretmenlerin kartları tek sorguda. Profili olmayan kimlik için kart dönmez (uydurma yok);
    /// boş girişte veritabanına gidilmez.
    /// </summary>
    /// <param name="teacherUserIds">Öğretmen kullanıcı kimlikleri.</param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    /// <returns>Bulunan öğretmenlerin kartları (sıra garanti değil).</returns>
    Task<IReadOnlyCollection<TeacherCard>> GetCardsAsync(
        IReadOnlyCollection<Guid> teacherUserIds, CancellationToken cancellationToken);
}

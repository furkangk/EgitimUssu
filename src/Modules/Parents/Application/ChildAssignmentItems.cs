using EgitimUssu.Shared.Contracts;

namespace EgitimUssu.Modules.Parents.Application;

/// <summary>
/// Veli Ödevler VÖ1: çocuk panelindeki tek bir ödev satırı (salt okunur). Öğretmen adı ve ders, öğretmenin profilinden
/// (ana branş) gelir; profil yoksa ikisi de <c>null</c> kalır (uydurma yok). <paramref name="Status"/> Assignments
/// durum adıdır (<c>Pending</c>, <c>InProgress</c>, <c>Completed</c>, <c>Approved</c>, <c>ReturnedForRevision</c>).
/// </summary>
/// <param name="Id">Ödev kimliği.</param>
/// <param name="Title">Başlık.</param>
/// <param name="Description">Açıklama.</param>
/// <param name="TeacherName">Öğretmenin adı (profil yoksa <c>null</c>).</param>
/// <param name="Subject">Ders = öğretmenin ana branşı (yoksa <c>null</c>).</param>
/// <param name="CreatedOnUtc">Verildiği an.</param>
/// <param name="DueDateUtc">Son gün.</param>
/// <param name="Status">Durum adı.</param>
/// <param name="SubmittedOnUtc">Son teslim anı.</param>
/// <param name="IsLate">Geç teslim mi.</param>
/// <param name="Score">Puan.</param>
/// <param name="GradedOnUtc">Puanlandığı an.</param>
/// <param name="TeacherFeedback">Öğretmenin notu (veliye görünür, karar 2026-12-03).</param>
public sealed record ChildAssignmentItemResponse(
    Guid Id,
    string Title,
    string? Description,
    string? TeacherName,
    string? Subject,
    DateTime CreatedOnUtc,
    DateTime? DueDateUtc,
    string Status,
    DateTime? SubmittedOnUtc,
    bool IsLate,
    int? Score,
    DateTime? GradedOnUtc,
    string? TeacherFeedback);

/// <summary>Veli Ödevler VÖ1: Assignments satırlarını Teachers kartlarıyla birleştirir.</summary>
internal static class ChildAssignmentItems
{
    /// <summary>Panelde en çok bu kadar ödev satırı (karar 2026-12-03).</summary>
    public const int Take = 60;

    /// <summary>
    /// Öğrencinin veliye görünür ödevleri, öğrenci profil kimliğiyle (Assignments'ın anahtarı). Öğrencinin hesabı
    /// çözülmese de okunur: ödevler öğretmen verisidir, çalışma paylaşım ayarına bağlı değildir. Öğretmen kartları tek
    /// toplu okumayla alınır.
    /// </summary>
    /// <param name="assignments">Ödev dizini.</param>
    /// <param name="teachers">Öğretmen dizini.</param>
    /// <param name="studentId">Öğrenci profil kimliği.</param>
    /// <param name="nowUtc">Şimdiki an.</param>
    /// <param name="cancellationToken">İptal belirteci.</param>
    /// <returns>Dizinin sırasıyla satırlar.</returns>
    public static async Task<IReadOnlyCollection<ChildAssignmentItemResponse>> ReadAsync(
        IParentAssignmentDirectory assignments,
        ITeacherDirectory teachers,
        Guid studentId,
        DateTime nowUtc,
        CancellationToken cancellationToken)
    {
        var rows = await assignments.GetForParentAsync(studentId, nowUtc, Take, cancellationToken);
        if (rows.Count == 0)
        {
            return [];
        }

        var teacherIds = rows.Select(row => row.TeacherUserId).Distinct().ToArray();
        var cards = (await teachers.GetCardsAsync(teacherIds, cancellationToken))
            .GroupBy(card => card.UserId)
            .ToDictionary(group => group.Key, group => group.First());

        return rows.Select(row =>
        {
            var card = cards.GetValueOrDefault(row.TeacherUserId);
            return new ChildAssignmentItemResponse(
                row.Id,
                row.Title,
                row.Description,
                Blank(card?.FullName),
                Blank(card?.Subject),
                row.CreatedOnUtc,
                row.DueDateUtc,
                row.Status,
                row.SubmittedOnUtc,
                row.IsLate,
                row.Score,
                row.GradedOnUtc,
                row.TeacherFeedback);
        }).ToArray();
    }

    private static string? Blank(string? value) => string.IsNullOrWhiteSpace(value) ? null : value.Trim();
}

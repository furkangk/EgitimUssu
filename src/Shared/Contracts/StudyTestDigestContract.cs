namespace EgitimUssu.Shared.Contracts;

public sealed record StudyTestDigestItem(string Title, decimal Net, DateTime TakenOnUtc);

public interface IStudyTestDigestDirectory
{
    // studentId için son deneme/test sonuçları (yeniden eskiye, en çok `take` kayıt). Genel denemeler tek satırdır.
    Task<IReadOnlyList<StudyTestDigestItem>> GetRecentAsync(Guid studentId, int take, CancellationToken cancellationToken);
}

using EgitimUssu.Modules.Study.Application;
using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Study.Infrastructure;

/// <summary>
/// Veli paneli için son deneme/test sonuçları. Her kaynaktan en yeni <c>take</c> kayıt okunur, birleşim
/// <see cref="StudyTestDigestComposer"/> ile sıralanıp kırpılır.
/// </summary>
internal sealed class StudyTestDigestDirectory : IStudyTestDigestDirectory
{
    private readonly StudyDbContext _dbContext;

    public StudyTestDigestDirectory(StudyDbContext dbContext) => _dbContext = dbContext;

    public async Task<IReadOnlyList<StudyTestDigestItem>> GetRecentAsync(Guid studentId, int take, CancellationToken cancellationToken)
    {
        var tests = await _dbContext.TestResults
            .AsNoTracking()
            .Where(t => t.StudentId == studentId && t.MockExamId == null)
            .OrderByDescending(t => t.TakenOnUtc)
            .Take(take)
            .ToArrayAsync(cancellationToken);
        var exams = await _dbContext.MockExams
            .AsNoTracking()
            .Where(e => e.StudentId == studentId)
            .OrderByDescending(e => e.TakenOnUtc)
            .Take(take)
            .ToArrayAsync(cancellationToken);

        return StudyTestDigestComposer.Compose(tests, exams, take);
    }
}

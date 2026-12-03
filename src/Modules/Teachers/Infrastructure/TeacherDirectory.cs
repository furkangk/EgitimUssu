using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Teachers.Infrastructure;

// M14-4: Teachers, öğretmen profilinin otoritesidir. ITeacherDirectory sözleşmesiyle Reporting
// (PDF rapor başlığı) öğretmen adını TeachersDbContext'e dokunmadan okur.
internal sealed class TeacherDirectory : ITeacherDirectory, ICancellationPolicyDirectory
{
    private readonly TeachersDbContext _dbContext;

    public TeacherDirectory(TeachersDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public async Task<TeacherCancellationPolicy> GetCancellationPolicyAsync(Guid teacherUserId, CancellationToken cancellationToken)
        => await _dbContext.TeacherProfiles.AsNoTracking().Where(p => p.UserId == teacherUserId)
            .Select(p => new TeacherCancellationPolicy(p.CancellationNoticeHours, p.CancellationChargePercent))
            .SingleOrDefaultAsync(cancellationToken) ?? TeacherCancellationPolicy.Disabled;

    public async Task<string?> GetDisplayNameAsync(Guid teacherUserId, CancellationToken cancellationToken)
    {
        return await _dbContext.TeacherProfiles
            .AsNoTracking()
            .Where(profile => profile.UserId == teacherUserId)
            .Select(profile => profile.FullName)
            .FirstOrDefaultAsync(cancellationToken);
    }

    // Veli Ödevler VÖ1: ödev satırlarındaki öğretmen adı + ders (ana branş) tek sorguda.
    public async Task<IReadOnlyCollection<TeacherCard>> GetCardsAsync(
        IReadOnlyCollection<Guid> teacherUserIds, CancellationToken cancellationToken)
    {
        if (teacherUserIds.Count == 0)
        {
            return [];
        }

        var ids = teacherUserIds.Distinct().ToArray();
        return await _dbContext.TeacherProfiles
            .AsNoTracking()
            .Where(profile => ids.Contains(profile.UserId))
            .Select(profile => new TeacherCard(profile.UserId, profile.FullName, profile.Subject))
            .ToArrayAsync(cancellationToken);
    }
}

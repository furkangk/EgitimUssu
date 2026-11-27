using EgitimUssu.Modules.Parents.Application;
using EgitimUssu.Modules.Parents.Domain;
using EgitimUssu.Shared.Kernel;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace EgitimUssu.Modules.Parents.Infrastructure;

internal sealed class ParentRepository : IParentRepository
{
        public async Task<IReadOnlyCollection<ParentChildLink>> ListLinksForStudentAsync(Guid studentId, CancellationToken cancellationToken)
        => await _dbContext.ParentChildLinks.AsNoTracking().Where(link => link.StudentId == studentId)
            .OrderByDescending(link => link.RequestedOnUtc).ToArrayAsync(cancellationToken);
    private readonly ParentsDbContext _dbContext;

    public ParentRepository(ParentsDbContext dbContext)
    {
        _dbContext = dbContext;
    }

    public Task<ParentProfile?> GetProfileByUserIdAsync(Guid userId, CancellationToken cancellationToken)
    {
        return _dbContext.ParentProfiles.FirstOrDefaultAsync(profile => profile.UserId == userId, cancellationToken);
    }

    public Task<ParentChildLink?> GetLinkByIdAsync(Guid linkId, CancellationToken cancellationToken)
    {
        return _dbContext.ParentChildLinks.FindAsync(new object?[] { linkId }, cancellationToken).AsTask();
    }

    public Task<ParentChildLink?> GetActiveLinkAsync(Guid parentUserId, Guid studentId, CancellationToken cancellationToken)
    {
        // Aktif = iptal/reddedilmemiş; en güncel talebi döndürür (Pending veya Approved öncelikli).
        return _dbContext.ParentChildLinks
            .Where(link => link.ParentUserId == parentUserId
                && link.StudentId == studentId
                && (link.Status == ParentChildLinkStatus.Pending || link.Status == ParentChildLinkStatus.Approved))
            .OrderByDescending(link => link.Status == ParentChildLinkStatus.Approved)
            .ThenByDescending(link => link.RequestedOnUtc)
            .FirstOrDefaultAsync(cancellationToken);
    }

    public async Task<IReadOnlyCollection<ParentChildLink>> ListLinksByParentAsync(Guid parentUserId, CancellationToken cancellationToken)
    {
        return await _dbContext.ParentChildLinks
            .Where(link => link.ParentUserId == parentUserId)
            .OrderByDescending(link => link.RequestedOnUtc)
            .ToArrayAsync(cancellationToken);
    }

    public async Task<IReadOnlyCollection<ParentChildLink>> ListApprovedLinksForStudentAsync(Guid studentId, CancellationToken cancellationToken)
        => await _dbContext.ParentChildLinks
            .Where(l => l.StudentId == studentId && l.Status == ParentChildLinkStatus.Approved)
            .ToArrayAsync(cancellationToken);

    public Task<ChildProgressSnapshot?> GetSnapshotAsync(Guid studentId, CancellationToken cancellationToken)
    {
        return _dbContext.ChildProgressSnapshots.FirstOrDefaultAsync(snapshot => snapshot.StudentId == studentId, cancellationToken);
    }

    public Task<KnownStudent?> GetKnownStudentAsync(Guid studentId, CancellationToken cancellationToken)
    {
        return _dbContext.KnownStudents.FirstOrDefaultAsync(student => student.StudentId == studentId, cancellationToken);
    }

    public Task AddProfileAsync(ParentProfile profile, CancellationToken cancellationToken)
    {
        return _dbContext.ParentProfiles.AddAsync(profile, cancellationToken).AsTask();
    }

    public Task AddLinkAsync(ParentChildLink link, CancellationToken cancellationToken)
    {
        return _dbContext.ParentChildLinks.AddAsync(link, cancellationToken).AsTask();
    }

    public Task SaveChangesAsync(CancellationToken cancellationToken)
    {
        return _dbContext.SaveChangesAsync(cancellationToken);
    }

    /// <summary>
    /// P15 / N-32: "Öğrenci başına tek onaylı birincil veli" kısmi benzersiz indeksinin ihlalini
    /// <c>parents.primary_exists</c>'e çevirir (Application katmanı Npgsql'i göremez). Başka her hata olduğu gibi yükselir.
    /// </summary>
    public async Task<Result> SaveLinkChangesAsync(CancellationToken cancellationToken)
    {
        try
        {
            await _dbContext.SaveChangesAsync(cancellationToken);
            return Result.Success();
        }
        catch (DbUpdateException exception) when (exception.InnerException is PostgresException
        {
            SqlState: PostgresErrorCodes.UniqueViolation,
            ConstraintName: ParentChildLinkConfiguration.PrimaryContactIndexName,
        })
        {
            return Result.Failure(ParentErrors.PrimaryExists);
        }
    }
}

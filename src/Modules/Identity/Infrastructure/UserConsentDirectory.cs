using EgitimUssu.Modules.Identity.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using Microsoft.EntityFrameworkCore;
namespace EgitimUssu.Modules.Identity.Infrastructure;
internal sealed class UserConsentDirectory(IdentityDbContext db, IIdGenerator ids, IClock clock) : IUserConsentDirectory
{
    public async Task<StudyConsent> GetStudyAsync(Guid userId, CancellationToken cancellationToken)
    {
        var rows = await db.ConsentRecords.AsNoTracking().Where(c => c.UserId == userId && (c.Purpose == ConsentDocuments.Teacher || c.Purpose == ConsentDocuments.Parent)).OrderByDescending(c => c.Sequence).ToArrayAsync(cancellationToken);
        bool Granted(string purpose) => rows.FirstOrDefault(c => c.Purpose == purpose) is { Decision: "granted", Version: ConsentDocuments.Version, DocumentType: ConsentDocuments.Sharing };
        return new(Granted(ConsentDocuments.Teacher), Granted(ConsentDocuments.Parent));
    }
    public async Task RecordStudyAsync(Guid userId, bool teacher, bool parent, string version, CancellationToken cancellationToken)
    {
        if (version != ConsentDocuments.Version) throw new ArgumentException("Unknown consent version.", nameof(version));
        var teacherId = ids.New(); var parentId = ids.New();
        await db.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = db.Database.IsRelational() ? await db.Database.BeginTransactionAsync(cancellationToken) : null;
            if (db.Database.IsNpgsql()) await db.Database.ExecuteSqlInterpolatedAsync($"SELECT pg_advisory_xact_lock(hashtextextended({"consent:" + userId}, 0))", cancellationToken);
            if (!await db.ConsentRecords.AnyAsync(c => c.Id == teacherId, cancellationToken))
            {
                var now = clock.UtcNow;
                db.ConsentRecords.AddRange(new ConsentRecord(teacherId, userId, ConsentDocuments.Sharing, ConsentDocuments.Teacher, version, teacher ? "granted" : "withdrawn", "mobile", now), new ConsentRecord(parentId, userId, ConsentDocuments.Sharing, ConsentDocuments.Parent, version, parent ? "granted" : "withdrawn", "mobile", now));
                await db.SaveChangesAsync(cancellationToken);
            }
            if (tx is not null) await tx.CommitAsync(cancellationToken);
        });
    }
}

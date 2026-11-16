using EgitimUssu.Modules.Identity.Application;
using EgitimUssu.Modules.Identity.Domain;
using Microsoft.EntityFrameworkCore;
namespace EgitimUssu.Modules.Identity.Infrastructure;
internal sealed class ConsentRepository(IdentityDbContext db) : IConsentRepository
{
    public async Task<IReadOnlyCollection<ConsentRecord>> ListAsync(Guid userId, CancellationToken ct) => await db.ConsentRecords.Where(c => c.UserId == userId).OrderByDescending(c => c.Sequence).ToArrayAsync(ct);
    public Task AppendAsync(ConsentRecord record, CancellationToken ct)
        => db.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = db.Database.IsRelational() ? await db.Database.BeginTransactionAsync(ct) : null;
            if (db.Database.IsNpgsql()) await db.Database.ExecuteSqlInterpolatedAsync($"SELECT pg_advisory_xact_lock(hashtextextended({"consent:" + record.UserId}, 0))", ct);
            if (!await db.ConsentRecords.AnyAsync(c => c.Id == record.Id, ct))
            {
                db.ConsentRecords.Add(record);
                await db.SaveChangesAsync(ct);
            }
            if (tx is not null) await tx.CommitAsync(ct);
        });
}

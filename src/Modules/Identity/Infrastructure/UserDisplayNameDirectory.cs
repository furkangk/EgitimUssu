using EgitimUssu.Shared.Contracts;
using EgitimUssu.Modules.Identity.Domain;
using Microsoft.EntityFrameworkCore;
namespace EgitimUssu.Modules.Identity.Infrastructure;
internal sealed class UserDisplayNameDirectory(IdentityDbContext db) : IUserDisplayNameDirectory
{
    public async Task<IReadOnlyDictionary<Guid, string>> GetManyAsync(IReadOnlyCollection<Guid> userIds, CancellationToken cancellationToken)
        => await db.UserAccounts.AsNoTracking().Where(x => userIds.Contains(x.Id) && x.Status != UserAccountStatus.Closed)
            .ToDictionaryAsync(x => x.Id, x => (x.FirstName + " " + x.LastName).Trim(), cancellationToken);
}

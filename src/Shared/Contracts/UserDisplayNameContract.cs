namespace EgitimUssu.Shared.Contracts;

/// <summary>Yetki kontrolünden sonra toplu görünen ad okuması; silinmiş hesaplar dönmez.</summary>
public interface IUserDisplayNameDirectory
{
    Task<IReadOnlyDictionary<Guid, string>> GetManyAsync(IReadOnlyCollection<Guid> userIds, CancellationToken cancellationToken);
}

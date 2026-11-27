using EgitimUssu.Modules.Identity.Domain;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Identity.Application;

public sealed record RecordConsentCommand(Guid UserId, string DocumentType, string Purpose, string Version, string Decision, string Channel) : ICommand<Result<ConsentResponse>>;
public sealed record ListConsentsQuery(Guid UserId) : IQuery<Result<IReadOnlyCollection<ConsentResponse>>>;
public sealed record ConsentResponse(Guid Id, string DocumentType, string Purpose, string Version, string Decision, string Channel, DateTime RecordedOnUtc);
public interface IConsentRepository
{
    Task<IReadOnlyCollection<ConsentRecord>> ListAsync(Guid userId, CancellationToken ct);
    Task AppendAsync(ConsentRecord record, CancellationToken ct);
}
public static class ConsentRules
{
    public static bool Valid(string document, string purpose, string version, string decision, string channel)
        => version == ConsentDocuments.Version && channel is "mobile" or "api" &&
            ((document == ConsentDocuments.Notice && purpose == ConsentDocuments.Account && decision == "acknowledged") ||
             (document == ConsentDocuments.Sharing && purpose is ConsentDocuments.Teacher or ConsentDocuments.Parent && decision is "granted" or "withdrawn"));
    public static ConsentResponse Response(ConsentRecord c) => new(c.Id, c.DocumentType, c.Purpose, c.Version, c.Decision, c.Channel, c.RecordedOnUtc);
    public static readonly Error Invalid = new("identity.invalid_consent", "Metin, sürüm, amaç veya karar geçersiz.");
}
public sealed class RecordConsentHandler(IConsentRepository repository, IIdGenerator ids, IClock clock) : ICommandHandler<RecordConsentCommand, Result<ConsentResponse>>
{
    public async Task<Result<ConsentResponse>> Handle(RecordConsentCommand command, CancellationToken cancellationToken)
    {
        if (!ConsentRules.Valid(command.DocumentType, command.Purpose, command.Version, command.Decision, command.Channel)) return Result<ConsentResponse>.Failure(ConsentRules.Invalid);
        var record = new ConsentRecord(ids.New(), command.UserId, command.DocumentType, command.Purpose, command.Version, command.Decision, command.Channel, clock.UtcNow);
        await repository.AppendAsync(record, cancellationToken);
        return Result<ConsentResponse>.Success(ConsentRules.Response(record));
    }
}
public sealed class ListConsentsHandler(IConsentRepository repository) : IQueryHandler<ListConsentsQuery, Result<IReadOnlyCollection<ConsentResponse>>>
{
    public async Task<Result<IReadOnlyCollection<ConsentResponse>>> Handle(ListConsentsQuery query, CancellationToken cancellationToken)
        => Result<IReadOnlyCollection<ConsentResponse>>.Success((await repository.ListAsync(query.UserId, cancellationToken)).Select(ConsentRules.Response).ToArray());
}
public sealed class ConsentAuthorizer(ICurrentUser current) : ICommandAuthorizer<RecordConsentCommand>, IQueryAuthorizer<ListConsentsQuery>
{
    private Result Check(Guid id) => current.IsAuthenticated && Guid.TryParse(current.UserId, out var own) && own == id ? Result.Success() : Result.Failure(new("shared.forbidden", "Yalnız kendi rıza kayıtlarınıza erişebilirsiniz."));
    public Task<Result> Authorize(RecordConsentCommand command, CancellationToken cancellationToken) => Task.FromResult(Check(command.UserId));
    public Task<Result> Authorize(ListConsentsQuery query, CancellationToken cancellationToken) => Task.FromResult(Check(query.UserId));
}
public sealed class DuplicateEmailException : Exception;

using EgitimUssu.Modules.Students.Domain;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Students.Application;

public interface IStudentParentInviteRepository
{
    Task AddAsync(StudentParentInvite invite, CancellationToken cancellationToken);

    Task ReplacePendingAsync(StudentParentInvite invite, CancellationToken cancellationToken);
    Task<bool> TryCancelAsync(Guid inviteId, CancellationToken cancellationToken);
    Task<IReadOnlyCollection<StudentParentInvite>> ListByTeacherAsync(Guid teacherUserId, CancellationToken cancellationToken);

    Task<StudentParentInvite?> GetByInviteCodeAsync(string inviteCode, CancellationToken cancellationToken);

    Task<StudentParentInvite?> GetByIdAsync(Guid inviteId, CancellationToken cancellationToken);

    /// <summary>P15 / N-28: Bir profilin bekleyen veli davetleri — birleşmede kanonik profile taşınır.</summary>
    Task<IReadOnlyCollection<StudentParentInvite>> ListPendingByStudentAsync(Guid studentId, CancellationToken cancellationToken);

    Task SaveChangesAsync(CancellationToken cancellationToken);
}

public sealed record CreateParentInviteCommand(Guid StudentId, Guid TeacherUserId, string? ChildDisplayName)
    : ICommand<Result<ParentInviteResponse>>;

public sealed record ParentInviteResponse(Guid Id, string InviteCode, DateTime ExpiresOnUtc);

public sealed class CreateParentInviteCommandValidator : ICommandValidator<CreateParentInviteCommand>
{
    private static readonly Error Invalid = new("students.invalid_request", "Davet bilgileri eksik veya hatalı.");

    public Task<Result> Validate(CreateParentInviteCommand command, CancellationToken cancellationToken)
        => Task.FromResult(
            command.StudentId == Guid.Empty || command.TeacherUserId == Guid.Empty
                ? Result.Failure(Invalid)
                : Result.Success());
}

public sealed class CreateParentInviteCommandHandler : ICommandHandler<CreateParentInviteCommand, Result<ParentInviteResponse>>
{
    private static readonly Error StudentNotFound = new("students.student_not_found", "Öğrenci bulunamadı.");
    private readonly IStudentParentInviteRepository _repository;
    private readonly IStudentProfileRepository _profileRepository;
    private readonly ISecureCodeGenerator _codes;
    private readonly IIdGenerator _idGenerator;
    private readonly IClock _clock;

    public CreateParentInviteCommandHandler(
        IStudentParentInviteRepository repository,
        IStudentProfileRepository profileRepository,
        ISecureCodeGenerator codes,
        IIdGenerator idGenerator,
        IClock clock)
    {
        _repository = repository;
        _profileRepository = profileRepository;
        _codes = codes;
        _idGenerator = idGenerator;
        _clock = clock;
    }

    public async Task<Result<ParentInviteResponse>> Handle(CreateParentInviteCommand command, CancellationToken cancellationToken)
    {
        var profile = await _profileRepository.GetByIdAsync(command.StudentId, cancellationToken);
        if (profile is null)
        {
            return Result<ParentInviteResponse>.Failure(StudentNotFound);
        }

        var inviteCode = _codes.NewCode();
        var now = _clock.UtcNow;
        var invite = new StudentParentInvite(
            _idGenerator.New(),
            command.StudentId,
            command.TeacherUserId,
            inviteCode,
            command.ChildDisplayName ?? profile.FullName,
            now,
            now.AddDays(InvitePolicy.ExpiryDays));

        await _repository.ReplacePendingAsync(invite, cancellationToken);

        return Result<ParentInviteResponse>.Success(new ParentInviteResponse(invite.Id, inviteCode, invite.ExpiresOnUtc));
    }
}

/// <summary>
/// P15 T2 / N-21: Veli daveti yalnız öğrenciyle yaşayan özel ders bağı olan öğretmen tarafından üretilir.
/// Eskiden öğrenci kimliğini bilen herhangi bir öğretmen hesabı davet üretip ikinci bir hesapla kendisi
/// kullanabiliyor ve çocuğun birincil velisi oluyordu.
/// </summary>
public sealed class CreateParentInviteCommandAuthorizer : ICommandAuthorizer<CreateParentInviteCommand>
{
    private static readonly Error Forbidden = new("shared.forbidden", "Bu öğrenci için veli daveti oluşturma yetkiniz yok.");
    private readonly ICurrentUser _currentUser;
    private readonly ITeacherStudentAccess _access;

    public CreateParentInviteCommandAuthorizer(ICurrentUser currentUser, ITeacherStudentAccess access)
    {
        _currentUser = currentUser;
        _access = access;
    }

    public async Task<Result> Authorize(CreateParentInviteCommand command, CancellationToken cancellationToken)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return Result.Failure(Forbidden);
        }

        if (_currentUser.Roles.Contains("Admin"))
        {
            return Result.Success();
        }

        var isSelf = _currentUser.Roles.Contains("Teacher")
            && Guid.TryParse(_currentUser.UserId, out var id)
            && id == command.TeacherUserId;
        if (!isSelf)
        {
            return Result.Failure(Forbidden);
        }

        var scope = await _access.GetScopeAsync(command.TeacherUserId, command.StudentId, cancellationToken);
        return scope == TeacherAccessScope.Private ? Result.Success() : Result.Failure(Forbidden);
    }
}

public sealed record StudentInvitationResponse(Guid Id, Guid StudentId, string Kind, string Status, string? InviteCode, DateTime? ExpiresOnUtc);
public sealed record ListStudentInvitationsQuery(Guid TeacherUserId) : IQuery<Result<IReadOnlyCollection<StudentInvitationResponse>>>;
public sealed record CancelStudentInviteCommand(Guid LinkId) : ICommand<Result>;
public sealed record CancelParentInviteCommand(Guid InviteId) : ICommand<Result>;

public sealed class StudentInvitationHandlers(
    ITeacherStudentLinkRepository links, IStudentParentInviteRepository parents, IClock clock) :
    IQueryHandler<ListStudentInvitationsQuery, Result<IReadOnlyCollection<StudentInvitationResponse>>>,
    ICommandHandler<CancelStudentInviteCommand, Result>,
    ICommandHandler<CancelParentInviteCommand, Result>
{
    public async Task<Result<IReadOnlyCollection<StudentInvitationResponse>>> Handle(ListStudentInvitationsQuery query, CancellationToken ct)
    {
        var active = await links.ListByTeacherAsync(query.TeacherUserId, false, ct);
        var studentIds = active.Select(l => l.StudentId).ToHashSet();
        var result = active.Where(l => l.InviteCode is not null).Select(l => new StudentInvitationResponse(
            l.Id, l.StudentId, "Student", l.IsInviteExpired(clock.UtcNow) && l.Status == TeacherStudentLinkStatus.InviteSent ? "Expired" : l.Status.ToString(),
            l.Status == TeacherStudentLinkStatus.InviteSent && !l.IsInviteExpired(clock.UtcNow) ? l.InviteCode : null, l.InviteExpiresOnUtc)).ToList();
        result.AddRange((await parents.ListByTeacherAsync(query.TeacherUserId, ct)).Where(i => studentIds.Contains(i.StudentId)).Select(i => new StudentInvitationResponse(
            i.Id, i.StudentId, "Parent", i.Status == ParentInviteStatus.Pending && i.IsExpired(clock.UtcNow) ? "Expired" : i.Status.ToString(),
            i.Status == ParentInviteStatus.Pending && !i.IsExpired(clock.UtcNow) ? i.InviteCode : null, i.ExpiresOnUtc)));
        return Result<IReadOnlyCollection<StudentInvitationResponse>>.Success(result);
    }

    public async Task<Result> Handle(CancelStudentInviteCommand command, CancellationToken ct)
    {
        var link = await links.GetByIdAsync(command.LinkId, ct);
        if (link is null) return Result.Failure(new("students.link_not_found", "Davet bulunamadı."));
        var result = link.CancelInvite(clock.UtcNow);
        if (result.IsSuccess) await links.SaveChangesAsync(ct);
        return result;
    }

    public async Task<Result> Handle(CancelParentInviteCommand command, CancellationToken ct)
        => await parents.TryCancelAsync(command.InviteId, ct) ? Result.Success()
            : Result.Failure(new("students.invalid_link_transition", "Davet artık beklemiyor."));
}

public sealed class StudentInvitationAuthorizer(
    ICurrentUser user, ITeacherStudentLinkRepository links, IStudentParentInviteRepository parents) :
    IQueryAuthorizer<ListStudentInvitationsQuery>,
    ICommandAuthorizer<CancelStudentInviteCommand>,
    ICommandAuthorizer<CancelParentInviteCommand>
{
    private Result ForTeacher(Guid? teacher) => user.IsAuthenticated &&
        (user.Roles.Contains("Admin") || (user.Roles.Contains("Teacher") && Guid.TryParse(user.UserId, out var id) && id == teacher))
        ? Result.Success() : Result.Failure(new("shared.forbidden", "Bu davete erişiminiz yok."));

    public Task<Result> Authorize(ListStudentInvitationsQuery query, CancellationToken ct) => Task.FromResult(ForTeacher(query.TeacherUserId));
    public async Task<Result> Authorize(CancelStudentInviteCommand command, CancellationToken ct)
        => ForTeacher((await links.GetByIdAsync(command.LinkId, ct))?.TeacherUserId);
    public async Task<Result> Authorize(CancelParentInviteCommand command, CancellationToken ct)
        => ForTeacher((await parents.GetByIdAsync(command.InviteId, ct))?.InviterUserId);
}

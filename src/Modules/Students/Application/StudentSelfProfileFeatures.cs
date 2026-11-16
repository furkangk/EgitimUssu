using EgitimUssu.Modules.Students.Domain;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Students.Application;

public sealed record UpdateOwnStudentProfileCommand(Guid StudentId, string FullName, string GradeLevel,
    string? ContactEmail, string? ContactPhone, string? GoalSummary, TargetExam TargetExam = TargetExam.None,
    DateTime? DateOfBirth = null) : ICommand<Result<StudentProfileResponse>>;
public sealed record CreateSelfParentInviteCommand(Guid StudentId) : ICommand<Result<ParentInviteResponse>>;

public sealed class StudentSelfProfileHandler(IStudentProfileRepository profiles, IStudentParentInviteRepository invites,
    ISecureCodeGenerator codes, IIdGenerator ids, IClock clock) : ICommandHandler<UpdateOwnStudentProfileCommand, Result<StudentProfileResponse>>,
    ICommandHandler<CreateSelfParentInviteCommand, Result<ParentInviteResponse>>
{
    public async Task<Result<StudentProfileResponse>> Handle(UpdateOwnStudentProfileCommand command, CancellationToken ct)
    {
        var profile = await profiles.GetByIdAsync(command.StudentId, ct);
        if (profile is null) return Result<StudentProfileResponse>.Failure(new("students.profile_not_found", "Öğrenci profili bulunamadı."));
        profile.Update(command.FullName, command.GradeLevel, command.ContactEmail, command.ContactPhone,
            command.GoalSummary, profile.LevelNotes, profile.IsActive, clock.UtcNow, command.TargetExam, command.DateOfBirth);
        await profiles.SaveChangesAsync(ct);
        return Result<StudentProfileResponse>.Success(profile.ToResponse());
    }
    public async Task<Result<ParentInviteResponse>> Handle(CreateSelfParentInviteCommand command, CancellationToken ct)
    {
        var profile = await profiles.GetByIdAsync(command.StudentId, ct);
        if (profile?.UserId is not { } owner) return Result<ParentInviteResponse>.Failure(new("students.profile_not_found", "Öğrenci profili bulunamadı."));
        var now = clock.UtcNow;
        var invite = new StudentParentInvite(ids.New(), profile.Id, owner, codes.NewCode(), profile.FullName,
            now, now.AddDays(InvitePolicy.ExpiryDays));
        await invites.ReplacePendingAsync(invite, ct);
        return Result<ParentInviteResponse>.Success(new(invite.Id, invite.InviteCode, invite.ExpiresOnUtc));
    }
}

public sealed class StudentSelfProfileAuthorizer(ICurrentUser user, IStudentProfileRepository profiles) : ICommandAuthorizer<UpdateOwnStudentProfileCommand>, ICommandAuthorizer<CreateSelfParentInviteCommand>
{
    public Task<Result> Authorize(UpdateOwnStudentProfileCommand command, CancellationToken ct) => ForOwner(command.StudentId, ct);
    public Task<Result> Authorize(CreateSelfParentInviteCommand command, CancellationToken ct) => ForOwner(command.StudentId, ct);
    private async Task<Result> ForOwner(Guid studentId, CancellationToken ct)
    {
        if (user.IsAuthenticated && user.Roles.Contains("Student") && Guid.TryParse(user.UserId, out var id) &&
            (await profiles.GetByIdAsync(studentId, ct))?.UserId == id) return Result.Success();
        return Result.Failure(new("shared.forbidden", "Yalnız kendi öğrenci profilinizi yönetebilirsiniz."));
    }
}

public sealed class UpdateOwnStudentProfileValidator : ICommandValidator<UpdateOwnStudentProfileCommand>
{
    public Task<Result> Validate(UpdateOwnStudentProfileCommand command, CancellationToken ct) => Task.FromResult(
        !string.IsNullOrWhiteSpace(command.FullName) && command.FullName.Trim().Length <= 200 &&
        !string.IsNullOrWhiteSpace(command.GradeLevel) && command.GradeLevel.Trim().Length <= 64 &&
        (command.ContactEmail?.Length ?? 0) <= 320 && (command.ContactPhone?.Length ?? 0) <= 32 &&
        (command.GoalSummary?.Length ?? 0) <= 1000 && Enum.IsDefined(command.TargetExam)
            ? Result.Success() : Result.Failure(new("students.invalid_request", "Profil bilgilerini kontrol edin.")));
}

using EgitimUssu.Modules.Assignments.Domain;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Assignments.Application;

/// <summary>Liste ve indirme aynı profil, rol ve gerçek ders oturumu kapsamını kullanır.</summary>
public sealed class LessonResourceAuthorizer(
    ICurrentUser currentUser,
    ILessonResourceRepository repository,
    IStudentDirectory students,
    ITeacherStudentAccess access,
    ILessonSessionAccessService sessions) :
    ICommandAuthorizer<CreateLessonResourceCommand>,
    ICommandAuthorizer<ArchiveLessonResourceCommand>,
    IQueryAuthorizer<ListLessonResourcesQuery>,
    IQueryAuthorizer<GetLessonResourceFileQuery>
{
    private static readonly Error Forbidden = new("shared.forbidden", "Bu kaynağa erişim yetkiniz yok.");
    private bool IsAdmin => currentUser.IsAuthenticated && currentUser.Roles.Contains("Admin");
    private bool IsTeacher(Guid teacher) => currentUser.IsAuthenticated && currentUser.Roles.Contains("Teacher") && Guid.TryParse(currentUser.UserId, out var user) && user == teacher;
    private bool IsStudent => currentUser.IsAuthenticated && currentUser.Roles.Contains("Student");

    public Task<Result> Authorize(CreateLessonResourceCommand command, CancellationToken cancellationToken)
        => Task.FromResult(IsAdmin || IsTeacher(command.TeacherUserId) ? Result.Success() : Result.Failure(Forbidden));

    public async Task<Result> Authorize(ArchiveLessonResourceCommand command, CancellationToken cancellationToken)
    {
        if (!currentUser.IsAuthenticated) return Result.Failure(Forbidden);
        if (IsAdmin) return Result.Success();
        var resource = await repository.GetByIdAsync(command.ResourceId, cancellationToken);
        return resource is null || IsTeacher(resource.TeacherUserId) ? Result.Success() : Result.Failure(Forbidden);
    }

    public async Task<Result> Authorize(ListLessonResourcesQuery query, CancellationToken cancellationToken)
    {
        if (!currentUser.IsAuthenticated) return Result.Failure(Forbidden);
        if (IsAdmin) return Result.Success();
        if (query.TeacherUserId is { } teacher && IsTeacher(teacher)) return Result.Success();
        if (!IsStudent || query.StudentId is not { } student || !Guid.TryParse(currentUser.UserId, out var user)
            || await students.GetOwnerUserIdAsync(student, cancellationToken) != user) return Result.Failure(Forbidden);
        if (query.LessonSessionId is { } sessionId)
        {
            var session = await sessions.GetByIdAsync(sessionId, cancellationToken);
            if (session is null || session.StudentId != student || (query.TeacherUserId is { } requestedTeacher && session.TeacherUserId != requestedTeacher))
                return Result.Failure(Forbidden);
        }
        return Result.Success();
    }

    public async Task<Result> Authorize(GetLessonResourceFileQuery query, CancellationToken cancellationToken)
    {
        if (!currentUser.IsAuthenticated) return Result.Failure(Forbidden);
        if (IsAdmin) return Result.Success();
        var resource = await repository.GetByIdAsync(query.ResourceId, cancellationToken);
        if (resource is null) return Result.Success();
        return await CanReadAsync(resource, null, cancellationToken) ? Result.Success() : Result.Failure(Forbidden);
    }

    /// <summary>Öğretmen filtresi olmayan listede yabancı öğretmenlerin genel kaynakları bu kapıdan geçemez.</summary>
    public async Task<bool> CanReadAsync(LessonResource resource, Guid? requestedStudent, CancellationToken cancellationToken)
    {
        if (IsAdmin || IsTeacher(resource.TeacherUserId)) return true;
        if (!IsStudent || !resource.IsActive || !Guid.TryParse(currentUser.UserId, out var user)) return false;
        IReadOnlyCollection<Guid> owned = requestedStudent is { } id
            ? await students.GetOwnerUserIdAsync(id, cancellationToken) == user ? [id] : []
            : await students.GetStudentIdsForUserAsync(user, cancellationToken);
        foreach (var student in owned)
        {
            if (resource.StudentId is { } specific && specific != student) continue;
            if (resource.LessonSessionId is { } sessionId)
            {
                var session = await sessions.GetByIdAsync(sessionId, cancellationToken);
                if (session?.StudentId == student && session.TeacherUserId == resource.TeacherUserId) return true;
                continue;
            }
            if (resource.StudentId == student || await access.GetScopeAsync(resource.TeacherUserId, student, cancellationToken) == TeacherAccessScope.Private) return true;
        }
        return false;
    }
}

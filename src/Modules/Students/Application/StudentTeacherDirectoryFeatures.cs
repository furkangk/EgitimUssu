using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
namespace EgitimUssu.Modules.Students.Application;
public sealed record StudentTeacherResponse(Guid TeacherUserId, string? DisplayName);
public sealed record ListStudentTeachersQuery(Guid StudentId) : IQuery<Result<IReadOnlyList<StudentTeacherResponse>>>;
public interface IStudentTeacherListReader
{
    Task<IReadOnlyCollection<Guid>> ListAsync(Guid studentId, CancellationToken cancellationToken);
}
public sealed class ListStudentTeachersQueryHandler(IStudentTeacherListReader reader, IUserDisplayNameDirectory directory) : IQueryHandler<ListStudentTeachersQuery, Result<IReadOnlyList<StudentTeacherResponse>>>
{
    public async Task<Result<IReadOnlyList<StudentTeacherResponse>>> Handle(ListStudentTeachersQuery query, CancellationToken cancellationToken)
    {
        var ids = await reader.ListAsync(query.StudentId, cancellationToken);
        var names = await directory.GetManyAsync(ids, cancellationToken);
        return Result<IReadOnlyList<StudentTeacherResponse>>.Success(ids.Select(id => new StudentTeacherResponse(id, names.GetValueOrDefault(id))).OrderBy(x => x.DisplayName).ThenBy(x => x.TeacherUserId).ToArray());
    }
}
public sealed class ListStudentTeachersAuthorizer(ICurrentUser current, IStudentDirectory students, IParentAccessDirectory parents) : IQueryAuthorizer<ListStudentTeachersQuery>
{
    public async Task<Result> Authorize(ListStudentTeachersQuery query, CancellationToken cancellationToken)
    {
        if (!current.IsAuthenticated || !Guid.TryParse(current.UserId, out var id)) return Result.Failure(new Error("shared.forbidden", "Erişim yok."));
        if (current.Roles.Contains("Admin") || await students.GetOwnerUserIdAsync(query.StudentId, cancellationToken) == id ||
            await parents.IsApprovedParentOfStudentAsync(id, query.StudentId, cancellationToken)) return Result.Success();
        return Result.Failure(new Error("shared.forbidden", "Erişim yok."));
    }
}

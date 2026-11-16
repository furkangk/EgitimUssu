using EgitimUssu.Modules.Assignments.Application;
using EgitimUssu.Modules.Assignments.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

public sealed class AssignmentStudentOwnershipTests
{
    [Theory]
    [InlineData("Student", true, true)]
    [InlineData("Student", false, false)]
    [InlineData("Parent", true, false)]
    public async Task List_uses_profile_ownership_and_role(string role, bool owns, bool allowed)
    {
        var user = new User(Guid.NewGuid(), role);
        var profile = Guid.NewGuid();
        var directory = new Directory(profile, owns ? Guid.Parse(user.UserId) : Guid.NewGuid());
        var repository = new Repository(profile);
        var query = new ListAssignmentsQuery(null, profile, null);
        var authorizer = new AssignmentFollowUpAuthorizer(user, null!, repository, directory);
        var authorized = await authorizer.Authorize(query, default);
        Assert.Equal(allowed, authorized.IsSuccess);
        var result = await new ListAssignmentsQueryHandler(repository, user, directory).Handle(query, default);
        Assert.Equal(allowed, result.IsSuccess);
        Assert.Equal(allowed ? profile : null, repository.Filter);
    }

    [Theory]
    [InlineData("Student", true, true)]
    [InlineData("Student", false, false)]
    [InlineData("Parent", true, false)]
    public async Task Student_actions_use_profile_ownership_and_role(string role, bool owns, bool allowed)
    {
        var user = new User(Guid.NewGuid(), role);
        var profile = Guid.NewGuid();
        var repository = new Repository(profile);
        var directory = new Directory(profile, owns ? Guid.Parse(user.UserId) : Guid.NewGuid());
        var authorizer = new AssignmentStudentActionAuthorizer(user, repository, directory);
        var result = await authorizer.Authorize(new MarkAssignmentCompletedCommand(repository.Item.Id), default);
        Assert.Equal(allowed, result.IsSuccess);
    }

    private sealed record User(Guid Id, string Role) : ICurrentUser
    {
        public string UserId => Id.ToString();
        public string? Email => null;
        public bool IsAuthenticated => true;
        public IReadOnlyCollection<string> Roles => [Role];
    }

    private sealed record Directory(Guid Profile, Guid Owner) : IStudentDirectory
    {
        public Task<Guid?> GetOwnerUserIdAsync(Guid id, CancellationToken ct) => Task.FromResult<Guid?>(id == Profile ? Owner : null);
        public Task<IReadOnlyCollection<Guid>> GetStudentIdsForUserAsync(Guid id, CancellationToken ct) => throw new NotImplementedException();
        public Task<AgreedLessonRate?> GetAgreedLessonRateAsync(Guid t, Guid s, CancellationToken ct) => throw new NotImplementedException();
        public Task<bool> IsLinkedTeacherOfStudentAsync(Guid t, Guid s, CancellationToken ct) => throw new NotImplementedException();
        public Task<string?> GetDisplayNameAsync(Guid id, CancellationToken ct) => throw new NotImplementedException();
    }

    private sealed class Repository(Guid profile) : IAssignmentRepository
    {
        public Assignment Item { get; } = new(Guid.NewGuid(), profile, Guid.NewGuid(), null, "Ödev", null, null, AssignmentStatus.Pending, null, DateTime.UtcNow, null);
        public Guid? Filter { get; private set; }
        public Task<Assignment?> GetAssignmentByIdAsync(Guid id, CancellationToken ct) => Task.FromResult<Assignment?>(Item);
        public Task<IReadOnlyCollection<Assignment>> ListAsync(Guid? t, Guid? s, Guid? l, CancellationToken ct, KeysetPage? page = null) { Filter = s; return Task.FromResult<IReadOnlyCollection<Assignment>>([Item]); }
        public Task<LessonNote?> GetLessonNoteByLessonSessionIdAsync(Guid id, CancellationToken ct) => throw new NotImplementedException();
        public Task<IReadOnlyCollection<Assignment>> ListByLessonSessionIdAsync(Guid id, CancellationToken ct) => throw new NotImplementedException();
        public Task AddLessonNoteAsync(LessonNote n, CancellationToken ct) => throw new NotImplementedException();
        public Task AddAssignmentsAsync(IEnumerable<Assignment> a, CancellationToken ct) => throw new NotImplementedException();
        public Task SaveChangesAsync(CancellationToken ct) => Task.CompletedTask;
    }
}

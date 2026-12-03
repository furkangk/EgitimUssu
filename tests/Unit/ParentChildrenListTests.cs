using EgitimUssu.Modules.Parents.Application;
using EgitimUssu.Modules.Parents.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

/// <summary>
/// Veli Çocuklarım ÇK1: liste ucunun "son 7 gün" süresi canlı çalışma özetinden gelir ve öğrencinin
/// veliyle çalışma paylaşımı ayarına uyar (çocuk detayı ile aynı kural, P15/N-27 fail-closed).
/// </summary>
public sealed class ParentChildrenListTests
{
    private static readonly DateTime Now = new(2026, 12, 2, 9, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task List_StudyShared_UsesLiveDigestMinutes()
    {
        var parentUserId = Guid.NewGuid();
        var link = Approved(parentUserId, Guid.NewGuid());
        var digest = new CountingDigest(180);
        var handler = Handler(new ListRepository([link], studentUserId: Guid.NewGuid()), new StudentPrivacy(true, false), digest);

        var result = await handler.Handle(new ListChildrenQuery(parentUserId), default);

        var progress = Assert.Single(result.Value!).Progress!;
        Assert.Equal(180, progress.WeeklyStudyMinutes);
        Assert.True(progress.IsStudyShared);
        Assert.Equal(1, digest.Calls);
    }

    [Fact]
    public async Task List_StudyNotShared_MasksMinutes_AndSkipsDigest()
    {
        var parentUserId = Guid.NewGuid();
        var link = Approved(parentUserId, Guid.NewGuid());
        var digest = new CountingDigest(180);
        var handler = Handler(new ListRepository([link], studentUserId: Guid.NewGuid()), new StudentPrivacy(false, true), digest);

        var result = await handler.Handle(new ListChildrenQuery(parentUserId), default);

        var progress = Assert.Single(result.Value!).Progress!;
        Assert.Equal(0, progress.WeeklyStudyMinutes);
        Assert.False(progress.IsStudyShared);
        Assert.Equal(0, digest.Calls);
    }

    [Fact]
    public async Task List_UnknownStudentUser_FailsClosed()
    {
        var parentUserId = Guid.NewGuid();
        var link = Approved(parentUserId, Guid.NewGuid());
        var digest = new CountingDigest(180);
        var handler = Handler(new ListRepository([link], studentUserId: null), new StudentPrivacy(true, true), digest);

        var result = await handler.Handle(new ListChildrenQuery(parentUserId), default);

        var progress = Assert.Single(result.Value!).Progress!;
        Assert.Equal(0, progress.WeeklyStudyMinutes);
        Assert.False(progress.IsStudyShared);
        Assert.Equal(0, digest.Calls);
    }

    [Fact]
    public async Task List_PendingLink_HasNoProgress()
    {
        var parentUserId = Guid.NewGuid();
        var pending = new ParentChildLink(Guid.NewGuid(), parentUserId, Guid.NewGuid(), "Deniz", "anne", null, false, Now);
        var digest = new CountingDigest(180);
        var handler = Handler(new ListRepository([pending], studentUserId: Guid.NewGuid()), new StudentPrivacy(true, true), digest);

        var result = await handler.Handle(new ListChildrenQuery(parentUserId), default);

        Assert.Null(Assert.Single(result.Value!).Progress);
        Assert.Equal(0, digest.Calls);
    }

    [Fact]
    public async Task List_SharedChild_KeepsSnapshotLessonAndAssignmentCounts()
    {
        var parentUserId = Guid.NewGuid();
        var studentId = Guid.NewGuid();
        var link = Approved(parentUserId, studentId);
        var snapshot = new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now);
        snapshot.RegisterCompletedLesson(Now.AddDays(-3), Now);
        snapshot.RegisterCompletedLesson(Now.AddDays(-1), Now);
        snapshot.SetAssignmentCounts(3, 1, 2, Now);
        var handler = Handler(new ListRepository([link], Guid.NewGuid(), snapshot), new StudentPrivacy(true, false), new CountingDigest(45));

        var result = await handler.Handle(new ListChildrenQuery(parentUserId), default);

        var progress = Assert.Single(result.Value!).Progress!;
        Assert.Equal(2, progress.CompletedLessonCount);
        Assert.Equal(1, progress.OpenAssignmentCount);
        Assert.Equal(45, progress.WeeklyStudyMinutes);
    }

    private static ListChildrenQueryHandler Handler(IParentRepository repo, StudentPrivacy privacy, IStudyDigestDirectory digest)
        => new(repo, new FixedPrivacy(privacy), digest, new FixedClock(Now));

    private static ParentChildLink Approved(Guid parentUserId, Guid studentId)
    {
        var link = new ParentChildLink(Guid.NewGuid(), parentUserId, studentId, "Elif", "anne", null, true, Now);
        link.Approve(Guid.NewGuid(), null, Now);
        return link;
    }

    private sealed class CountingDigest(int minutes) : IStudyDigestDirectory
    {
        public int Calls { get; private set; }

        public Task<StudyDigest> GetWeeklyDigestAsync(Guid studentId, DateTime nowUtc, CancellationToken ct)
        {
            Calls++;
            return Task.FromResult(new StudyDigest(minutes, 2, Array.Empty<StudySubjectMinutes>()));
        }
    }

    private sealed class FixedPrivacy(StudentPrivacy value) : IStudentPrivacyDirectory
    {
        public Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken ct) => Task.FromResult(value);
    }

    private sealed class FixedClock(DateTime utcNow) : IClock
    {
        public DateTime UtcNow { get; } = utcNow;
    }

    private sealed class ListRepository(IReadOnlyCollection<ParentChildLink> links, Guid? studentUserId, ChildProgressSnapshot? snapshot = null) : IParentRepository
    {
        public Task<IReadOnlyCollection<ParentChildLink>> ListLinksByParentAsync(Guid parentUserId, CancellationToken ct) => Task.FromResult(links);
        public Task<ChildProgressSnapshot?> GetSnapshotAsync(Guid studentId, CancellationToken ct)
            => Task.FromResult<ChildProgressSnapshot?>(snapshot ?? new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now));
        public Task<KnownStudent?> GetKnownStudentAsync(Guid studentId, CancellationToken ct)
            => Task.FromResult<KnownStudent?>(new KnownStudent(Guid.NewGuid(), studentId, studentUserId, Now));
        public Task<IReadOnlyCollection<ParentChildLink>> ListLinksForStudentAsync(Guid studentId, CancellationToken ct) => throw new NotImplementedException();
        public Task<ParentProfile?> GetProfileByUserIdAsync(Guid userId, CancellationToken ct) => Task.FromResult<ParentProfile?>(null);
        public Task<ParentChildLink?> GetLinkByIdAsync(Guid linkId, CancellationToken ct) => Task.FromResult<ParentChildLink?>(null);
        public Task<ParentChildLink?> GetActiveLinkAsync(Guid parentUserId, Guid studentId, CancellationToken ct) => Task.FromResult<ParentChildLink?>(null);
        public Task<IReadOnlyCollection<ParentChildLink>> ListApprovedLinksForStudentAsync(Guid studentId, CancellationToken ct) => Task.FromResult(links);
        public Task AddProfileAsync(ParentProfile profile, CancellationToken ct) => Task.CompletedTask;
        public Task AddLinkAsync(ParentChildLink link, CancellationToken ct) => Task.CompletedTask;
        public Task SaveChangesAsync(CancellationToken ct) => Task.CompletedTask;
    }
}

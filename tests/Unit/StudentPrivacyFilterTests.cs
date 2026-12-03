using EgitimUssu.Modules.Parents.Application;
using EgitimUssu.Modules.Parents.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

public sealed class StudentPrivacyFilterTests
{
    private static readonly DateTime Now = new(2026, 7, 20, 9, 0, 0, DateTimeKind.Utc);

    private static GetChildDashboardQueryHandler Handler(IParentRepository repo, IStudentPrivacyDirectory privacy)
        => new(repo, privacy, new FakeStudyDigest(), new NoTestDigest(), new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));

    [Fact]
    public async Task Dashboard_WhenNotShared_MasksStudyFields()
    {
        var parentUserId = Guid.NewGuid();
        var studentId = Guid.NewGuid();
        var studentUserId = Guid.NewGuid();

        var link = new ParentChildLink(Guid.NewGuid(), parentUserId, studentId, "Ayşe", "anne", null, true, Now);
        link.Approve(Guid.NewGuid(), null, Now);
        var snapshot = new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now);
        // snapshot çalışma alanlarını doldurmak için mevcut mutator yoksa 0 kalır; test IsShared davranışını doğrular.

        var repo = new FakeParentRepository(link, snapshot, studentUserId);
        var privacy = new FakePrivacyDirectory(new StudentPrivacy(ShareStudyDataWithParent: false, ShareStudyDataWithTeacher: true));
        var handler = Handler(repo, privacy);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.True(result.IsSuccess);
        Assert.False(result.Value!.Study.IsShared);
        Assert.Equal(0, result.Value!.Study.WeeklyStudyMinutes);
    }

    [Fact]
    public async Task Dashboard_WhenShared_MarksIsSharedTrue()
    {
        var parentUserId = Guid.NewGuid();
        var studentId = Guid.NewGuid();
        var link = new ParentChildLink(Guid.NewGuid(), parentUserId, studentId, "Ayşe", "anne", null, true, Now);
        link.Approve(Guid.NewGuid(), null, Now);
        var repo = new FakeParentRepository(link, new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now), Guid.NewGuid());
        var privacy = new FakePrivacyDirectory(new StudentPrivacy(true, true));
        var handler = Handler(repo, privacy);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.True(result.Value!.Study.IsShared);
    }

    // --- Hedefler H1: yalnız çalışma bayrağı çalışma kartını belirler (düzey kavramı kalktı) ---

    [Fact]
    public async Task Dashboard_StudyShared_ShowsStreakAndSubjects()
    {
        var handler = HandlerWith(new StudentPrivacy(true, true), out var parentUserId, out var studentId);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        var study = result.Value!.Study;
        Assert.True(study.IsShared);
        Assert.Equal(180, study.WeeklyStudyMinutes);
        Assert.Equal(4, study.StreakDays);
        Assert.NotEmpty(study.SubjectBreakdown);
    }

    [Fact]
    public async Task Dashboard_StudyNotShared_MasksAllStudyData_EvenWhenTeacherAndTestsOn()
    {
        var handler = HandlerWith(new StudentPrivacy(false, true, true, true), out var parentUserId, out var studentId);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        var study = result.Value!.Study;
        Assert.False(study.IsShared);
        Assert.Equal(0, study.WeeklyStudyMinutes);
        Assert.Equal(0, study.StreakDays);
        Assert.Empty(study.SubjectBreakdown);
    }

    // --- Hedefler H1: deneme kartı ShareTestsWithParent'a bağlıdır; kapalıyken sözleşme çağrılmaz ---

    [Fact]
    public async Task Dashboard_TestsShared_ReturnsDigestItems()
    {
        var spy = new SpyTestDigest(new StudyTestDigestItem("TYT · Genel deneme", 78.5m, Now.AddDays(-1)), new StudyTestDigestItem("Matematik · Konu testi", 12m, Now.AddDays(-3)));
        var handler = HandlerWith(new StudentPrivacy(false, false, true, false), out var parentUserId, out var studentId, spy);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        var tests = result.Value!.Tests;
        Assert.True(tests.IsShared);
        Assert.Equal(2, tests.Items.Count);
        Assert.Equal("TYT · Genel deneme", tests.Items.First().Title);
        Assert.Equal(5, spy.LastTake);
        Assert.False(result.Value.Study.IsShared);
    }

    [Fact]
    public async Task Dashboard_TestsNotShared_DoesNotCallDigest()
    {
        var spy = new SpyTestDigest(new StudyTestDigestItem("TYT · Genel deneme", 78.5m, Now));
        var handler = HandlerWith(new StudentPrivacy(true, true, false, true), out var parentUserId, out var studentId, spy);

        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.Equal(0, spy.Calls);
        Assert.False(result.Value!.Tests.IsShared);
        Assert.Empty(result.Value.Tests.Items);
        Assert.True(result.Value.Study.IsShared);
    }

    private sealed class SpyTestDigest : IStudyTestDigestDirectory
    {
        private readonly IReadOnlyList<StudyTestDigestItem> _items;
        public SpyTestDigest(params StudyTestDigestItem[] items) => _items = items;
        public int Calls { get; private set; }
        public int LastTake { get; private set; }
        public Task<IReadOnlyList<StudyTestDigestItem>> GetRecentAsync(Guid studentId, int take, CancellationToken ct)
        {
            Calls++;
            LastTake = take;
            return Task.FromResult(_items);
        }
    }

    internal sealed class NoTestDigest : IStudyTestDigestDirectory
    {
        public Task<IReadOnlyList<StudyTestDigestItem>> GetRecentAsync(Guid studentId, int take, CancellationToken ct)
            => Task.FromResult<IReadOnlyList<StudyTestDigestItem>>(Array.Empty<StudyTestDigestItem>());
    }

    private static GetChildDashboardQueryHandler HandlerWith(StudentPrivacy privacy, out Guid parentUserId, out Guid studentId, IStudyTestDigestDirectory? testDigest = null)
    {
        parentUserId = Guid.NewGuid();
        studentId = Guid.NewGuid();
        var link = new ParentChildLink(Guid.NewGuid(), parentUserId, studentId, "Ayşe", "anne", null, true, Now);
        link.Approve(Guid.NewGuid(), null, Now);
        var repo = new FakeParentRepository(link, new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now), Guid.NewGuid());
        return new GetChildDashboardQueryHandler(
            repo, new FakePrivacyDirectory(privacy), new RichStudyDigest(), testDigest ?? new NoTestDigest(),
            new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
    }

    // Dolu bir digest: seviyeye göre hangi alanların kırpıldığını görebilmek için.
    private sealed class RichStudyDigest : IStudyDigestDirectory
    {
        public Task<StudyDigest> GetWeeklyDigestAsync(Guid studentId, DateTime nowUtc, CancellationToken ct)
            => Task.FromResult(new StudyDigest(180, 4, new[] { new StudySubjectMinutes("Matematik", 120) }));
    }

    private sealed class FakePrivacyDirectory : IStudentPrivacyDirectory
    {
        private readonly StudentPrivacy _value;
        public FakePrivacyDirectory(StudentPrivacy value) => _value = value;
        public Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken ct) => Task.FromResult(_value);
    }

    private sealed class FakeStudyDigest : IStudyDigestDirectory
    {
        public Task<StudyDigest> GetWeeklyDigestAsync(Guid studentId, DateTime nowUtc, CancellationToken ct)
            => Task.FromResult(new StudyDigest(0, 0, Array.Empty<StudySubjectMinutes>()));
    }

    private sealed class FakeUpcoming : IStudentUpcomingLessonsDirectory
    {
        public Task<IReadOnlyCollection<UpcomingLesson>> GetUpcomingAsync(Guid studentId, DateTime fromUtc, int take, CancellationToken ct)
            => Task.FromResult<IReadOnlyCollection<UpcomingLesson>>(Array.Empty<UpcomingLesson>());
    }

    private sealed class FakeLastLesson : IStudentLastLessonDirectory
    {
        public Task<LastLessonSummary?> GetLastCompletedAsync(Guid studentId, CancellationToken ct) => Task.FromResult<LastLessonSummary?>(null);
    }

    private sealed class FakeNotes : IStudentNotesDirectory
    {
        public Task<IReadOnlyCollection<ParentVisibleNote>> GetParentVisibleNotesAsync(Guid studentId, int take, CancellationToken ct)
            => Task.FromResult<IReadOnlyCollection<ParentVisibleNote>>(Array.Empty<ParentVisibleNote>());
    }

    private sealed class FakePayments : IStudentPaymentDigestDirectory
    {
        public Task<IReadOnlyCollection<ParentPaymentLine>> GetLinesAsync(Guid studentId, int take, CancellationToken ct)
            => Task.FromResult<IReadOnlyCollection<ParentPaymentLine>>(Array.Empty<ParentPaymentLine>());
    }

    private sealed class FixedClock(DateTime utcNow) : IClock
    {
        public DateTime UtcNow { get; } = utcNow;
    }

    private sealed class FakeParentRepository : IParentRepository
    {
        public Task<IReadOnlyCollection<ParentChildLink>> ListLinksForStudentAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        private readonly ParentChildLink _link;
        private readonly ChildProgressSnapshot _snapshot;
        private readonly Guid _studentUserId;
        public FakeParentRepository(ParentChildLink link, ChildProgressSnapshot snapshot, Guid studentUserId)
        { _link = link; _snapshot = snapshot; _studentUserId = studentUserId; }

        public Task<ParentChildLink?> GetActiveLinkAsync(Guid parentUserId, Guid studentId, CancellationToken ct) => Task.FromResult<ParentChildLink?>(_link);
        public Task<IReadOnlyCollection<ParentChildLink>> ListApprovedLinksForStudentAsync(Guid studentId, CancellationToken ct) => Task.FromResult<IReadOnlyCollection<ParentChildLink>>(new[] { _link });
        public Task<ChildProgressSnapshot?> GetSnapshotAsync(Guid studentId, CancellationToken ct) => Task.FromResult<ChildProgressSnapshot?>(_snapshot);
        public Task<KnownStudent?> GetKnownStudentAsync(Guid studentId, CancellationToken ct)
            => Task.FromResult<KnownStudent?>(new KnownStudent(Guid.NewGuid(), studentId, _studentUserId, Now));
        public Task<ParentProfile?> GetProfileByUserIdAsync(Guid userId, CancellationToken ct) => Task.FromResult<ParentProfile?>(null);
        public Task<ParentChildLink?> GetLinkByIdAsync(Guid linkId, CancellationToken ct) => Task.FromResult<ParentChildLink?>(null);
        public Task<IReadOnlyCollection<ParentChildLink>> ListLinksByParentAsync(Guid parentUserId, CancellationToken ct) => Task.FromResult<IReadOnlyCollection<ParentChildLink>>(new[] { _link });
        public Task AddProfileAsync(ParentProfile profile, CancellationToken ct) => Task.CompletedTask;
        public Task AddLinkAsync(ParentChildLink link, CancellationToken ct) => Task.CompletedTask;
        public Task SaveChangesAsync(CancellationToken ct) => Task.CompletedTask;
    }
    private sealed class NoPaymentSummaries : IStudentPaymentSummaryDirectory
    {
        public Task<IReadOnlyCollection<StudentPaymentCurrencySummary>> GetByCurrencyAsync(Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult<IReadOnlyCollection<StudentPaymentCurrencySummary>>([]);
    }
}

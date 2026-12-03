using EgitimUssu.Modules.Parents.Application;
using EgitimUssu.Modules.Parents.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

public sealed class ChildDashboardEnrichmentTests
{
    private static readonly DateTime Now = new(2026, 7, 20, 9, 0, 0, DateTimeKind.Utc);

    [Fact]
    public async Task Dashboard_WhenShared_FillsStudyFromDigest()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var repo = ApprovedRepo(parentUserId, studentId, studentUserId: Guid.NewGuid());
        var privacy = new FakePrivacy(new StudentPrivacy(ShareStudyDataWithParent: true, ShareStudyDataWithTeacher: true));
        var digest = new FakeStudyDigest(new StudyDigest(120, 5, new[]
        {
            new StudySubjectMinutes("Matematik", 80),
            new StudySubjectMinutes("Fizik", 40)
        }));

        var handler = new GetChildDashboardQueryHandler(repo, privacy, digest, new StudentPrivacyFilterTests.NoTestDigest(), new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.True(result.IsSuccess);
        Assert.True(result.Value!.Study.IsShared);
        Assert.Equal(120, result.Value!.Study.WeeklyStudyMinutes);
        Assert.Equal(5, result.Value!.Study.StreakDays);
        Assert.True(result.Value!.Study.HasData);
        Assert.Equal(2, result.Value!.Study.SubjectBreakdown.Count);
    }

    [Fact]
    public async Task Dashboard_WhenNotShared_MasksStudyAndSkipsDigest()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var repo = ApprovedRepo(parentUserId, studentId, studentUserId: Guid.NewGuid());
        var privacy = new FakePrivacy(new StudentPrivacy(ShareStudyDataWithParent: false, ShareStudyDataWithTeacher: true));
        var digest = new FakeStudyDigest(new StudyDigest(120, 5, new[] { new StudySubjectMinutes("Matematik", 120) }));

        var handler = new GetChildDashboardQueryHandler(repo, privacy, digest, new StudentPrivacyFilterTests.NoTestDigest(), new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.False(result.Value!.Study.IsShared);
        Assert.Equal(0, result.Value!.Study.WeeklyStudyMinutes);
        Assert.Empty(result.Value!.Study.SubjectBreakdown);
        Assert.False(digest.Called);
    }

    private static FakeParentRepository ApprovedRepo(Guid parentUserId, Guid studentId, Guid? studentUserId)
    {
        var link = new ParentChildLink(Guid.NewGuid(), parentUserId, studentId, "Ayşe", "anne", null, true, Now);
        link.Approve(Guid.NewGuid(), null, Now);
        return new FakeParentRepository(link, new ChildProgressSnapshot(Guid.NewGuid(), studentId, Now), studentUserId);
    }

    [Fact]
    public async Task Dashboard_FillsUpcomingLessonsAndLastLesson()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var repo = ApprovedRepo(parentUserId, studentId, studentUserId: Guid.NewGuid());
        var privacy = new FakePrivacy(new StudentPrivacy(true, true));
        var upcoming = new FakeUpcoming(new[]
        {
            new UpcomingLesson(Guid.NewGuid(), "Matematik", Now.AddDays(1), Now.AddDays(1).AddHours(1))
        });
        var lastLesson = new FakeLastLesson(new LastLessonSummary(Guid.NewGuid(), "Türev", null, Now.AddDays(-1)));

        var handler = new GetChildDashboardQueryHandler(repo, privacy, new FakeStudyDigest(new StudyDigest(0, 0, Array.Empty<StudySubjectMinutes>())), new StudentPrivacyFilterTests.NoTestDigest(), upcoming, lastLesson, new FakeNotes(), new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.Single(result.Value!.UpcomingLessons);
        Assert.Equal("Matematik", result.Value!.UpcomingLessons.First().Subject);
        Assert.NotNull(result.Value!.LastLesson);
        Assert.Equal("Türev", result.Value!.LastLesson!.TopicTitle);
        Assert.Null(result.Value!.LastLesson.TeacherNotes); // veli-görünürlük garantisi olmadan not sızmaz
    }

    [Fact]
    public async Task Dashboard_FillsParentVisibleTeacherNotes()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var repo = ApprovedRepo(parentUserId, studentId, studentUserId: Guid.NewGuid());
        var notes = new FakeNotes(new[] { new ParentVisibleNote(Guid.NewGuid(), "Bugün türev işledik", Now.AddDays(-1)) });

        var handler = new GetChildDashboardQueryHandler(
            repo, new FakePrivacy(new StudentPrivacy(true, true)),
            new FakeStudyDigest(new StudyDigest(0, 0, Array.Empty<StudySubjectMinutes>())),
            new StudentPrivacyFilterTests.NoTestDigest(),
            new FakeUpcoming(), new FakeLastLesson(), notes, new FakePayments(), new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.Single(result.Value!.TeacherNotes);
        Assert.Equal("Bugün türev işledik", result.Value!.TeacherNotes.First().Content);
    }

    [Fact]
    public async Task Dashboard_FillsPaymentLines()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var repo = ApprovedRepo(parentUserId, studentId, studentUserId: Guid.NewGuid());
        var payments = new FakePayments(new[]
        {
            new ParentPaymentLine(Guid.NewGuid(), "Temmuz dersleri", "TRY", 1000m, 500m, Now.AddDays(-2), "PartiallyPaid")
        });

        var handler = new GetChildDashboardQueryHandler(
            repo, new FakePrivacy(new StudentPrivacy(true, true)),
            new FakeStudyDigest(new StudyDigest(0, 0, Array.Empty<StudySubjectMinutes>())),
            new StudentPrivacyFilterTests.NoTestDigest(),
            new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), payments, new NoPaymentSummaries(), new FakeParentAssignments(), new FakeTeacherCards(), new FixedClock(Now));
        var result = await handler.Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.Single(result.Value!.PaymentLines);
        Assert.Equal("Temmuz dersleri", result.Value!.PaymentLines.First().Description);
        Assert.Equal("PartiallyPaid", result.Value!.PaymentLines.First().Status);
    }

    // Veli Ödevler VÖ1: ödev satırları + öğretmen kartı birleşir; profilsiz öğretmen uydurulmaz.
    [Fact]
    public async Task Dashboard_FillsAssignmentItemsWithTeacherCard()
    {
        var (parentUserId, studentId, studentUserId) = (Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid());
        var (ayse, unknown) = (Guid.NewGuid(), Guid.NewGuid());
        var due = Now.AddDays(1);
        var assignments = new FakeParentAssignments(
            new ParentVisibleAssignment(Guid.NewGuid(), ayse, "Türev alıştırmaları", "20 soru", Now.AddDays(-2), due,
                "ReturnedForRevision", Now.AddDays(-1), false, null, null, "3. soruyu ekle"),
            new ParentVisibleAssignment(Guid.NewGuid(), ayse, "Limit tekrarı", null, Now.AddDays(-3), null,
                "Pending", null, false, null, null, null),
            new ParentVisibleAssignment(Guid.NewGuid(), unknown, "Okuma", null, Now.AddDays(-4), null,
                "Approved", Now.AddDays(-3), true, 85, Now.AddDays(-2), "Aferin"));
        var teachers = new FakeTeacherCards(new TeacherCard(ayse, "Ayşe Kaya", "Matematik"));

        var result = await AssignmentHandler(ApprovedRepo(parentUserId, studentId, studentUserId), assignments, teachers)
            .Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.True(result.IsSuccess);
        // Assignments öğrenciyi profil kimliğiyle tutar (kullanıcı kimliği değil).
        Assert.Equal((studentId, Now, 60), assignments.LastCall);
        Assert.Equal(new[] { ayse, unknown }.Order(), Assert.Single(teachers.Requests).Order());
        var items = result.Value!.AssignmentItems.ToArray();
        Assert.Equal(3, items.Length);
        Assert.Equal("Türev alıştırmaları", items[0].Title);
        Assert.Equal("20 soru", items[0].Description);
        Assert.Equal("Ayşe Kaya", items[0].TeacherName);
        Assert.Equal("Matematik", items[0].Subject);
        Assert.Equal("ReturnedForRevision", items[0].Status);
        Assert.Equal(due, items[0].DueDateUtc);
        Assert.Equal("3. soruyu ekle", items[0].TeacherFeedback);
        Assert.Null(items[2].TeacherName);
        Assert.Null(items[2].Subject);
        Assert.Equal(85, items[2].Score);
        Assert.True(items[2].IsLate);
        Assert.Equal(Now.AddDays(-2), items[2].GradedOnUtc);
        // Mevcut sayılar (Ana sayfa) değişmeden kalır.
        Assert.NotNull(result.Value!.Assignments);
    }

    [Fact]
    public async Task Dashboard_AssignmentItemsIgnoreStudySharing()
    {
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var assignments = new FakeParentAssignments(
            new ParentVisibleAssignment(Guid.NewGuid(), Guid.NewGuid(), "Ödev", null, Now, null, "Pending", null, false, null, null, null));

        var result = await AssignmentHandler(ApprovedRepo(parentUserId, studentId, Guid.NewGuid()), assignments, new FakeTeacherCards(),
                new FakePrivacy(new StudentPrivacy(ShareStudyDataWithParent: false, ShareStudyDataWithTeacher: false)))
            .Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.Single(result.Value!.AssignmentItems);
    }

    [Fact]
    public async Task Dashboard_WhenStudentUserUnknown_StillReadsAssignmentsByProfileId()
    {
        // Ödevler öğretmen verisidir ve profil kimliğine bağlıdır; öğrencinin hesabı çözülmese de görünür.
        var (parentUserId, studentId) = (Guid.NewGuid(), Guid.NewGuid());
        var assignments = new FakeParentAssignments(
            new ParentVisibleAssignment(Guid.NewGuid(), Guid.NewGuid(), "Ödev", null, Now, null, "Pending", null, false, null, null, null));

        var result = await AssignmentHandler(ApprovedRepo(parentUserId, studentId, studentUserId: null), assignments, new FakeTeacherCards())
            .Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        Assert.True(result.IsSuccess);
        Assert.Single(result.Value!.AssignmentItems);
        Assert.Equal(studentId, assignments.LastCall?.StudentId);
    }

    [Fact]
    public async Task Dashboard_BlankTeacherSubjectBecomesNull()
    {
        var (parentUserId, studentId, teacher) = (Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid());
        var assignments = new FakeParentAssignments(
            new ParentVisibleAssignment(Guid.NewGuid(), teacher, "Ödev", "  ", Now, null, "Pending", null, false, null, null, " "));

        var result = await AssignmentHandler(ApprovedRepo(parentUserId, studentId, Guid.NewGuid()), assignments,
                new FakeTeacherCards(new TeacherCard(teacher, "Ayşe Kaya", " ")))
            .Handle(new GetChildDashboardQuery(parentUserId, studentId), default);

        var item = Assert.Single(result.Value!.AssignmentItems);
        Assert.Equal("Ayşe Kaya", item.TeacherName);
        Assert.Null(item.Subject);
    }

    private static GetChildDashboardQueryHandler AssignmentHandler(
        FakeParentRepository repo, FakeParentAssignments assignments, FakeTeacherCards teachers, FakePrivacy? privacy = null)
        => new(repo, privacy ?? new FakePrivacy(new StudentPrivacy(true, true)),
            new FakeStudyDigest(new StudyDigest(0, 0, Array.Empty<StudySubjectMinutes>())), new StudentPrivacyFilterTests.NoTestDigest(),
            new FakeUpcoming(), new FakeLastLesson(), new FakeNotes(), new FakePayments(), new NoPaymentSummaries(),
            assignments, teachers, new FixedClock(Now));

    private sealed class FakeUpcoming : IStudentUpcomingLessonsDirectory
    {
        private readonly IReadOnlyCollection<UpcomingLesson> _items;
        public FakeUpcoming(IReadOnlyCollection<UpcomingLesson>? items = null) => _items = items ?? Array.Empty<UpcomingLesson>();
        public Task<IReadOnlyCollection<UpcomingLesson>> GetUpcomingAsync(Guid studentId, DateTime fromUtc, int take, CancellationToken ct)
            => Task.FromResult(_items);
    }

    private sealed class FakeLastLesson : IStudentLastLessonDirectory
    {
        private readonly LastLessonSummary? _last;
        public FakeLastLesson(LastLessonSummary? last = null) => _last = last;
        public Task<LastLessonSummary?> GetLastCompletedAsync(Guid studentId, CancellationToken ct) => Task.FromResult(_last);
    }

    private sealed class FakeNotes : IStudentNotesDirectory
    {
        private readonly IReadOnlyCollection<ParentVisibleNote> _notes;
        public FakeNotes(IReadOnlyCollection<ParentVisibleNote>? notes = null) => _notes = notes ?? Array.Empty<ParentVisibleNote>();
        public Task<IReadOnlyCollection<ParentVisibleNote>> GetParentVisibleNotesAsync(Guid studentId, int take, CancellationToken ct)
            => Task.FromResult(_notes);
    }

    private sealed class FakePayments : IStudentPaymentDigestDirectory
    {
        private readonly IReadOnlyCollection<ParentPaymentLine> _lines;
        public FakePayments(IReadOnlyCollection<ParentPaymentLine>? lines = null) => _lines = lines ?? Array.Empty<ParentPaymentLine>();
        public Task<IReadOnlyCollection<ParentPaymentLine>> GetLinesAsync(Guid studentId, int take, CancellationToken ct)
            => Task.FromResult(_lines);
    }

    private sealed class FakeStudyDigest : IStudyDigestDirectory
    {
        private readonly StudyDigest _digest;
        public bool Called { get; private set; }
        public FakeStudyDigest(StudyDigest digest) => _digest = digest;
        public Task<StudyDigest> GetWeeklyDigestAsync(Guid studentId, DateTime nowUtc, CancellationToken ct)
        {
            Called = true;
            return Task.FromResult(_digest);
        }
    }

    private sealed class FakePrivacy : IStudentPrivacyDirectory
    {
        private readonly StudentPrivacy _value;
        public FakePrivacy(StudentPrivacy value) => _value = value;
        public Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken ct) => Task.FromResult(_value);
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
        private readonly Guid? _studentUserId;
        public FakeParentRepository(ParentChildLink link, ChildProgressSnapshot snapshot, Guid? studentUserId)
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

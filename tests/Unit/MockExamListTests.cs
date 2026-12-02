using EgitimUssu.Modules.Study.Application;
using EgitimUssu.Modules.Study.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using EgitimUssu.Tests.Unit.TestDoubles;

namespace EgitimUssu.Tests.Unit;

public sealed class MockExamListTests
{
    private static readonly DateTime Now = new(2026, 11, 28, 12, 0, 0, DateTimeKind.Utc);
    private static readonly Guid StudentId = Guid.NewGuid();
    private static readonly Guid UserId = Guid.NewGuid();

    [Fact]
    public async Task List_ReturnsNewestFirst_FilteredByExamTypeCaseInsensitive()
    {
        var repo = new FakeRepo(
            Exam("TYT", new DateTime(2026, 11, 1, 0, 0, 0, DateTimeKind.Utc)),
            Exam("TYT", new DateTime(2026, 11, 20, 0, 0, 0, DateTimeKind.Utc)),
            Exam("LGS", new DateTime(2026, 11, 25, 0, 0, 0, DateTimeKind.Utc)));

        var result = await Handler(repo, MembershipTier.Premium)
            .Handle(new ListMockExamsQuery(StudentId, "tyt", null), CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Equal(2, result.Value!.Count);
        Assert.Equal(new DateTime(2026, 11, 20, 0, 0, 0, DateTimeKind.Utc), result.Value[0].TakenOnUtc);
        Assert.All(result.Value, x => Assert.Equal("TYT", x.ExamType));
    }

    [Theory]
    [InlineData(0, 1)]
    [InlineData(500, 100)]
    [InlineData(null, 20)]
    public async Task List_ClampsLimit(int? limit, int expected)
    {
        var exams = Enumerable.Range(0, 150).Select(i => Exam("TYT", Now.AddMinutes(-i))).ToArray();
        var repo = new FakeRepo(exams);

        var result = await Handler(repo, MembershipTier.Premium)
            .Handle(new ListMockExamsQuery(StudentId, null, limit), CancellationToken.None);

        Assert.Equal(expected, result.Value!.Count);
    }

    [Fact]
    public async Task List_FreeTier_ClampsTo30Days()
    {
        var repo = new FakeRepo(Exam("TYT", Now.AddDays(-40)), Exam("TYT", Now.AddDays(-5)));

        var free = await Handler(repo, MembershipTier.Free)
            .Handle(new ListMockExamsQuery(StudentId, null, null), CancellationToken.None);
        var premium = await Handler(repo, MembershipTier.Premium)
            .Handle(new ListMockExamsQuery(StudentId, null, null), CancellationToken.None);

        Assert.Single(free.Value!);
        Assert.Equal(2, premium.Value!.Count);
    }

    private static MockExam Exam(string type, DateTime takenOn) => new(Guid.NewGuid(), StudentId, type, takenOn, takenOn);

    private static ListMockExamsQueryHandler Handler(FakeRepo repo, MembershipTier tier) =>
        new(repo, new StudyMembershipResolver(new FakeCurrentUser(), new FakeEntitlementDirectory(tier)), new FakeClock());

    private sealed class FakeClock : IClock
    {
        public DateTime UtcNow => Now;
    }

    private sealed class FakeCurrentUser : ICurrentUser
    {
        public string? UserId { get; } = MockExamListTests.UserId.ToString();
        public string? Email => null;
        public IReadOnlyCollection<string> Roles { get; } = Array.Empty<string>();
        public bool IsAuthenticated => true;
    }

    /// <summary>Yalnızca ListMockExamsAsync'i gerçekçi (süzme + sıralama + limit) uygulayan fake; gerisi kullanılmaz.</summary>
    private sealed class FakeRepo : IStudyRepository
    {
        private readonly MockExam[] _exams;
        public FakeRepo(params MockExam[] exams) => _exams = exams;

        public Task<IReadOnlyList<MockExam>> ListMockExamsAsync(Guid studentId, string? examType, DateTime? fromUtc, int limit, CancellationToken cancellationToken)
        {
            var q = _exams.Where(x => x.StudentId == studentId);
            if (!string.IsNullOrWhiteSpace(examType)) q = q.Where(x => x.ExamType.ToUpperInvariant() == examType.Trim().ToUpperInvariant());
            if (fromUtc is not null) q = q.Where(x => x.TakenOnUtc >= fromUtc);
            return Task.FromResult<IReadOnlyList<MockExam>>(q.OrderByDescending(x => x.TakenOnUtc).Take(limit).ToArray());
        }
        public Task<IReadOnlyList<StudySession>> ListSessionsAsync(Guid studentId, DateTime? fromUtc, DateTime? toUtc, string? subject, CancellationToken cancellationToken, KeysetPage? page = null) => throw new NotImplementedException();
        public Task<IReadOnlyList<TestResult>> ListTestsAsync(Guid studentId, string? subject, string? topic, DateTime? fromUtc, DateTime? toUtc, CancellationToken cancellationToken, KeysetPage? page = null) => throw new NotImplementedException();
        public Task<StudyStudent?> GetLinkAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddLinkAsync(StudyStudent link, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudySession?> GetSessionAsync(Guid sessionId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudySession?> GetActiveSessionAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudySession>> ListCompletedSessionsAsync(Guid studentId, DateTime fromUtc, DateTime toUtc, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<int> CountCompletedSessionsAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<int> SumEffectiveMinutesAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddSessionAsync(StudySession session, CancellationToken cancellationToken) => throw new NotImplementedException();
        public void RemoveSession(StudySession session) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudySession>> ListCompletedSessionsByTopicAsync(Guid studentId, string subject, string topic, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<TestResult?> GetTestAsync(Guid testResultId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<int> CountTestsAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddTestAsync(TestResult testResult, CancellationToken cancellationToken) => throw new NotImplementedException();
        public void RemoveTest(TestResult testResult) => throw new NotImplementedException();
        public Task AddMockExamAsync(MockExam mockExam, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudyGoal?> GetActiveGoalAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddGoalAsync(StudyGoal goal, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudyStreak?> GetStreakAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddStreakAsync(StudyStreak streak, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudyTopic?> GetTopicAsync(Guid studentId, string subject, string topic, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddTopicAsync(StudyTopic topic, CancellationToken cancellationToken) => throw new NotImplementedException();
        public void RemoveTopic(StudyTopic topic) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudentSubjectCatalog>> ListCatalogSubjectsAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudentSubjectCatalog?> GetCatalogSubjectAsync(Guid subjectId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddCatalogSubjectAsync(StudentSubjectCatalog subject, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task RemoveCatalogSubjectAsync(StudentSubjectCatalog subject, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudentTopicCatalog>> ListCatalogTopicsAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudentTopicCatalog>> ListCatalogTopicsBySubjectAsync(Guid subjectId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudentTopicCatalog?> GetCatalogTopicAsync(Guid topicId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddCatalogTopicAsync(StudentTopicCatalog topic, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task RemoveCatalogTopicAsync(StudentTopicCatalog topic, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudyNote>> ListNotesAsync(Guid studentId, CancellationToken cancellationToken, EgitimUssu.Shared.Kernel.KeysetPage? page = null) => throw new NotImplementedException();
        public Task<StudyNote?> GetNoteAsync(Guid noteId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddNoteAsync(StudyNote note, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task RemoveNoteAsync(StudyNote note, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<Achievement>> ListCatalogAsync(CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<IReadOnlyList<StudentAchievement>> ListEarnedAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task AddEarnedAsync(StudentAchievement earned, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task SaveChangesAsync(CancellationToken cancellationToken) => throw new NotImplementedException();
    }
}

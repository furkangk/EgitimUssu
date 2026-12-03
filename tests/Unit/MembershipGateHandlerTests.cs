using EgitimUssu.Modules.Study.Application;
using EgitimUssu.Modules.Study.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Tests.Unit.TestDoubles;
using EgitimUssu.Shared.Infrastructure;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

public sealed class MembershipGateHandlerTests
{
    private static readonly DateTime Now = new(2026, 7, 20, 12, 0, 0, DateTimeKind.Utc);
    private static readonly Guid StudentId = Guid.NewGuid();
    private static readonly Guid UserId = Guid.NewGuid();

    [Fact]
    public async Task ListSessions_Free_ClampsFromToLast30Days()
    {
        var repo = new CapturingStudyRepository();
        var handler = new ListStudySessionsQueryHandler(repo, Resolver(MembershipTier.Free), new FakeClock());

        await handler.Handle(new ListStudySessionsQuery(StudentId, FromUtc: null, ToUtc: null, Subject: null), CancellationToken.None);

        Assert.Equal(Now.AddDays(-30), repo.CapturedSessionsFrom);
    }

    [Fact]
    public async Task ListSessions_Free_KeepsTighterRequestedFrom()
    {
        var repo = new CapturingStudyRepository();
        var handler = new ListStudySessionsQueryHandler(repo, Resolver(MembershipTier.Free), new FakeClock());
        var requested = Now.AddDays(-10);

        await handler.Handle(new ListStudySessionsQuery(StudentId, requested, ToUtc: null, Subject: null), CancellationToken.None);

        Assert.Equal(requested, repo.CapturedSessionsFrom);
    }

    [Fact]
    public async Task ListSessions_Premium_KeepsUnlimited()
    {
        var repo = new CapturingStudyRepository();
        var handler = new ListStudySessionsQueryHandler(repo, Resolver(MembershipTier.Premium), new FakeClock());

        await handler.Handle(new ListStudySessionsQuery(StudentId, FromUtc: null, ToUtc: null, Subject: null), CancellationToken.None);

        Assert.Null(repo.CapturedSessionsFrom);
    }

    // Karar 2A (2026-12-03): haftalık özet de Free geçmiş penceresine (son 30 gün) uyar; eskiden herhangi bir
    // eski haftanın ders ders dakikası istenebiliyordu. Now = 20 Temmuz 2026 Pzt 12:00Z, sınır = 20 Haziran 12:00Z.
    [Fact]
    public async Task WeeklySummary_Free_OldWeek_IsEmpty_And_Never_Reads()
    {
        var repo = new CapturingStudyRepository();

        var result = await WeeklyHandler(repo, MembershipTier.Free)
            .Handle(new WeeklySummaryQuery(StudentId, new DateOnly(2026, 5, 4)), CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Null(repo.CapturedCompletedRange);
        Assert.Equal(0, result.Value!.TotalEffectiveMinutes);
        Assert.Equal(7, result.Value.PerDay.Count);
        Assert.Equal(new DateOnly(2026, 5, 4), result.Value.WeekStartDate);
    }

    [Fact]
    public async Task WeeklySummary_Free_CurrentWeek_IsUnchanged()
    {
        var repo = new CapturingStudyRepository();

        await WeeklyHandler(repo, MembershipTier.Free).Handle(new WeeklySummaryQuery(StudentId, null), CancellationToken.None);

        // 20 Temmuz 00:00 TR = 19 Temmuz 21:00Z.
        Assert.Equal(
            (new DateTime(2026, 7, 19, 21, 0, 0, DateTimeKind.Utc), new DateTime(2026, 7, 26, 21, 0, 0, DateTimeKind.Utc)),
            repo.CapturedCompletedRange);
    }

    [Fact]
    public async Task WeeklySummary_Free_StraddlingWeek_IsClampedToTheWindow()
    {
        var repo = new CapturingStudyRepository();

        await WeeklyHandler(repo, MembershipTier.Free)
            .Handle(new WeeklySummaryQuery(StudentId, new DateOnly(2026, 6, 15)), CancellationToken.None);

        Assert.Equal(
            (Now.AddDays(-30), new DateTime(2026, 6, 21, 21, 0, 0, DateTimeKind.Utc)),
            repo.CapturedCompletedRange);
    }

    [Fact]
    public async Task WeeklySummary_Premium_OldWeek_IsUnchanged()
    {
        var repo = new CapturingStudyRepository();

        await WeeklyHandler(repo, MembershipTier.Premium)
            .Handle(new WeeklySummaryQuery(StudentId, new DateOnly(2026, 5, 4)), CancellationToken.None);

        Assert.Equal(
            (new DateTime(2026, 5, 3, 21, 0, 0, DateTimeKind.Utc), new DateTime(2026, 5, 10, 21, 0, 0, DateTimeKind.Utc)),
            repo.CapturedCompletedRange);
    }

    private static WeeklySummaryQueryHandler WeeklyHandler(CapturingStudyRepository repo, MembershipTier tier) =>
        new(repo, Resolver(tier), new FakeClock(), new LocalCalendar("Europe/Istanbul", new FakeClock()));

    [Fact]
    public async Task UpdateGoals_Free_WithTargetNet_ReturnsPremiumRequired()
    {
        var handler = new UpdateStudyGoalsCommandHandler(
            new CapturingStudyRepository(), NoopLinkResolver(), Resolver(MembershipTier.Free), new FakeIds(), new FakeClock());

        var result = await handler.Handle(
            new UpdateStudyGoalsCommand(StudentId, DailyGoalMinutes: 60, WeeklyGoalMinutes: null,
                TargetNet: 90m, TargetScore: null, Subject: null, StreakThresholdPercent: null),
            CancellationToken.None);

        Assert.False(result.IsSuccess);
        Assert.Equal("study.premium_required", result.Error.Code);
    }

    [Fact]
    public async Task UpdateGoals_NullThreshold_KeepsStoredThreshold()
    {
        var repo = new CapturingStudyRepository { ActiveGoal = StoredGoal(targetNet: null, threshold: 75) };
        var handler = new UpdateStudyGoalsCommandHandler(
            repo, NoopLinkResolver(), Resolver(MembershipTier.Free), new FakeIds(), new FakeClock());

        var result = await handler.Handle(
            new UpdateStudyGoalsCommand(StudentId, DailyGoalMinutes: 90, WeeklyGoalMinutes: null,
                TargetNet: null, TargetScore: null, Subject: null, StreakThresholdPercent: null),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Equal(75, result.Value!.StreakThresholdPercent);
        Assert.Equal(75, repo.ActiveGoal!.StreakThresholdPercent);
    }

    [Fact]
    public async Task UpdateGoals_Free_UnchangedStoredTargetNet_Succeeds()
    {
        var repo = new CapturingStudyRepository { ActiveGoal = StoredGoal(targetNet: 30m, threshold: 60) };
        var handler = new UpdateStudyGoalsCommandHandler(
            repo, NoopLinkResolver(), Resolver(MembershipTier.Free), new FakeIds(), new FakeClock());

        var result = await handler.Handle(
            new UpdateStudyGoalsCommand(StudentId, DailyGoalMinutes: 90, WeeklyGoalMinutes: 300,
                TargetNet: 30m, TargetScore: null, Subject: null, StreakThresholdPercent: null),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Equal(30m, result.Value!.TargetNet);
        Assert.Equal(30m, repo.ActiveGoal!.TargetNet);
    }

    [Fact]
    public async Task UpdateGoals_Free_ChangedTargetNet_ReturnsPremiumRequired()
    {
        var repo = new CapturingStudyRepository { ActiveGoal = StoredGoal(targetNet: 30m, threshold: 60) };
        var handler = new UpdateStudyGoalsCommandHandler(
            repo, NoopLinkResolver(), Resolver(MembershipTier.Free), new FakeIds(), new FakeClock());

        var result = await handler.Handle(
            new UpdateStudyGoalsCommand(StudentId, DailyGoalMinutes: 90, WeeklyGoalMinutes: null,
                TargetNet: 35m, TargetScore: null, Subject: null, StreakThresholdPercent: null),
            CancellationToken.None);

        Assert.False(result.IsSuccess);
        Assert.Equal("study.premium_required", result.Error.Code);
        Assert.Equal(30m, repo.ActiveGoal!.TargetNet);
    }

    private static StudyGoal StoredGoal(decimal? targetNet, int threshold) =>
        new(Guid.NewGuid(), StudentId, 60, null, targetNet, null, null, threshold, Now);

    // ---- Fakes ----

    private sealed class FakeClock : IClock
    {
        public DateTime UtcNow => Now;
    }

    private sealed class FakeIds : IIdGenerator
    {
        public Guid New() => Guid.NewGuid();
    }

    private sealed class FakeCurrentUser : ICurrentUser
    {
        public string? UserId { get; init; }
        public string? Email => null;
        public IReadOnlyCollection<string> Roles { get; init; } = Array.Empty<string>();
        public bool IsAuthenticated => true;
    }

    private static StudyMembershipResolver Resolver(MembershipTier tier) =>
        new(new FakeCurrentUser { UserId = UserId.ToString() }, new FakeEntitlementDirectory(tier));

    private static StudyLinkResolver NoopLinkResolver() =>
        new(new CapturingStudyRepository(), new FakeStudentDirectory(), new FakeClock());

    /// <summary>Yalnızca geçmiş-listeleme metotlarının argümanlarını yakalayan fake repository.</summary>
    private sealed class CapturingStudyRepository : IStudyRepository
    {
        public DateTime? CapturedSessionsFrom { get; private set; }
        public DateTime? CapturedTestsFrom { get; private set; }
        public StudyGoal? ActiveGoal { get; set; }

        public Task<IReadOnlyList<StudySession>> ListSessionsAsync(
            Guid studentId, DateTime? fromUtc, DateTime? toUtc, string? subject, CancellationToken cancellationToken, EgitimUssu.Shared.Kernel.KeysetPage? page = null)
        {
            CapturedSessionsFrom = fromUtc;
            return Task.FromResult<IReadOnlyList<StudySession>>(Array.Empty<StudySession>());
        }

        public Task<IReadOnlyList<TestResult>> ListTestsAsync(
            Guid studentId, string? subject, string? topic, DateTime? fromUtc, DateTime? toUtc, CancellationToken cancellationToken, EgitimUssu.Shared.Kernel.KeysetPage? page = null)
        {
            CapturedTestsFrom = fromUtc;
            return Task.FromResult<IReadOnlyList<TestResult>>(Array.Empty<TestResult>());
        }

        public Task<StudyStudent?> GetLinkAsync(Guid studentId, CancellationToken cancellationToken) => Task.FromResult<StudyStudent?>(new StudyStudent(studentId, UserId, Now));
        public Task AddLinkAsync(StudyStudent link, CancellationToken cancellationToken) => Task.CompletedTask;
        public Task<StudySession?> GetSessionAsync(Guid sessionId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public Task<StudySession?> GetActiveSessionAsync(Guid studentId, CancellationToken cancellationToken) => throw new NotImplementedException();
        public (DateTime From, DateTime To)? CapturedCompletedRange { get; private set; }

        public Task<IReadOnlyList<StudySession>> ListCompletedSessionsAsync(Guid studentId, DateTime fromUtc, DateTime toUtc, CancellationToken cancellationToken)
        {
            CapturedCompletedRange = (fromUtc, toUtc);
            return Task.FromResult<IReadOnlyList<StudySession>>(Array.Empty<StudySession>());
        }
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
        public Task<IReadOnlyList<MockExam>> ListMockExamsAsync(Guid studentId, string? examType, DateTime? fromUtc, int limit, CancellationToken cancellationToken) => Task.FromResult<IReadOnlyList<MockExam>>(Array.Empty<MockExam>());
        public Task<StudyGoal?> GetActiveGoalAsync(Guid studentId, CancellationToken cancellationToken) => Task.FromResult(ActiveGoal);
        public Task AddGoalAsync(StudyGoal goal, CancellationToken cancellationToken) { ActiveGoal = goal; return Task.CompletedTask; }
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
        public Task SaveChangesAsync(CancellationToken cancellationToken) => Task.CompletedTask;
    }
}

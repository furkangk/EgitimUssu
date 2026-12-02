using EgitimUssu.Modules.Reporting.Application;
using EgitimUssu.Modules.Reporting.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using Xunit;

namespace EgitimUssu.Tests.Unit;

/// <summary>
/// Hedefler H1 Task 2 — rapor okuyucuları paylaşımı veri türüne göre uygular: çalışma verisi (süre, seans)
/// çalışma bayrağına, deneme verisi (test sayısı, aylık performans) deneme bayrağına bağlıdır (spec §6.1d).
/// </summary>
public sealed class StudentReportSharingTests
{
    private static readonly Guid StudentId = Guid.Parse("bbbbbbbb-0000-0000-0000-000000000001");
    private static readonly Guid StudentUserId = Guid.Parse("cccccccc-0000-0000-0000-000000000001");
    private static readonly Guid TeacherUserId = Guid.Parse("aaaaaaaa-0000-0000-0000-000000000001");
    private static readonly Guid ParentUserId = Guid.Parse("dddddddd-0000-0000-0000-000000000001");

    [Fact]
    public async Task Gate_Parent_StudyOnTestsOff_ReturnsFullHidden()
    {
        var gate = Gate(ParentUserId, "Parent", new StudentPrivacy(true, false, false, false));

        var visibility = await gate.ResolveAsync(StudentId, CancellationToken.None);

        Assert.Equal(new StudentReportVisibility(ReportVisibility.Full, ReportVisibility.Hidden), visibility);
    }

    [Fact]
    public async Task Gate_Teacher_BothOff_ReturnsHiddenHidden()
    {
        // Veli bayrakları açık olsa da öğretmen kendi bayraklarına bakılır.
        var gate = Gate(TeacherUserId, "Teacher", new StudentPrivacy(true, false, true, false));

        var visibility = await gate.ResolveAsync(StudentId, CancellationToken.None);

        Assert.Equal(new StudentReportVisibility(ReportVisibility.Hidden, ReportVisibility.Hidden), visibility);
    }

    [Fact]
    public async Task Gate_StudentSelf_ReturnsFullFull()
    {
        var gate = Gate(StudentUserId, "Student", new StudentPrivacy(false, false, false, false));

        var visibility = await gate.ResolveAsync(StudentId, CancellationToken.None);

        Assert.Equal(new StudentReportVisibility(ReportVisibility.Full, ReportVisibility.Full), visibility);
    }

    [Fact]
    public async Task StudyAnalysis_TestsHidden_ZeroesTestCount_KeepsMinutes()
    {
        var handler = StudyHandler(new StudentPrivacy(true, true, false, false));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        var response = result.Value!;
        Assert.True(response.IsStudyShared);
        Assert.False(response.IsTestsShared);
        var week = Assert.Single(response.Weeks);
        Assert.Equal(120, week.StudyMinutes);
        Assert.Equal(3, week.SessionCount);
        Assert.Equal(0, week.TestCount);
    }

    [Fact]
    public async Task StudyAnalysis_StudyHidden_ZeroesMinutesAndSessions()
    {
        var handler = StudyHandler(new StudentPrivacy(false, false, true, true));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        var response = result.Value!;
        Assert.False(response.IsStudyShared);
        Assert.True(response.IsTestsShared);
        var week = Assert.Single(response.Weeks);
        Assert.Equal(0, week.StudyMinutes);
        Assert.Equal(0, week.SessionCount);
        Assert.Equal(2, week.TestCount);
    }

    [Fact]
    public async Task StudyAnalysis_TestsHidden_DropsTestOnlyWeek()
    {
        var handler = new GetStudentStudyAnalysisQueryHandler(
            new FakeReader(splitWeeks: true),
            Gate(TeacherUserId, "Teacher", new StudentPrivacy(true, true, false, false)));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        // Yalnız deneme olan hafta (33) satır olarak bile görünmemeli: deneme etkinliği sızar.
        var week = Assert.Single(result.Value!.Weeks);
        Assert.Equal(32, week.WeekOfYear);
        Assert.Equal(60, week.StudyMinutes);
    }

    [Fact]
    public async Task StudyAnalysis_StudyHidden_DropsStudyOnlyWeek()
    {
        var handler = new GetStudentStudyAnalysisQueryHandler(
            new FakeReader(splitWeeks: true),
            Gate(TeacherUserId, "Teacher", new StudentPrivacy(false, false, true, true)));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        var week = Assert.Single(result.Value!.Weeks);
        Assert.Equal(33, week.WeekOfYear);
        Assert.Equal(1, week.TestCount);
    }

    [Fact]
    public async Task StudyAnalysis_BothShared_KeepsAllWeeks()
    {
        var handler = new GetStudentStudyAnalysisQueryHandler(
            new FakeReader(splitWeeks: true),
            Gate(StudentUserId, "Student", new StudentPrivacy(false, false, false, false)));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        Assert.Equal(2, result.Value!.Weeks.Count);
    }

    [Fact]
    public async Task StudyAnalysis_BothHidden_EmptyWeeks()
    {
        var handler = StudyHandler(new StudentPrivacy(false, false, false, false));

        var result = await handler.Handle(new GetStudentStudyAnalysisQuery(StudentId, null, null), CancellationToken.None);

        var response = result.Value!;
        Assert.False(response.IsStudyShared);
        Assert.False(response.IsTestsShared);
        Assert.Empty(response.Weeks);
    }

    [Fact]
    public async Task Performance_TestsHidden_EmptyAndNotShared()
    {
        var handler = new GetStudentPerformanceQueryHandler(
            new FakeReader(), Gate(TeacherUserId, "Teacher", new StudentPrivacy(true, true, false, false)));

        var result = await handler.Handle(new GetStudentPerformanceQuery(StudentId, null, null, null), CancellationToken.None);

        Assert.False(result.Value!.IsShared);
        Assert.Empty(result.Value.Months);
    }

    private static GetStudentStudyAnalysisQueryHandler StudyHandler(StudentPrivacy privacy)
        => new(new FakeReader(), Gate(TeacherUserId, "Teacher", privacy));

    private static StudentReportPrivacyGate Gate(Guid userId, string role, StudentPrivacy privacy)
        => new(new FakeCurrentUser(userId, role), new FakeStudents(), new FakePrivacy(privacy));

    private sealed class FakeReader(bool splitWeeks = false) : IReportingProjectionReader
    {
        public Task<TeacherMonthlyProjection?> GetTeacherMonthlyAsync(
            Guid teacherUserId, int year, int month, CancellationToken cancellationToken)
            => Task.FromResult<TeacherMonthlyProjection?>(null);

        public Task<IReadOnlyList<StudentStudyProjection>> ListStudentStudyAsync(
            Guid studentId, (int Year, int Week)? from, (int Year, int Week)? to, CancellationToken cancellationToken)
        {
            if (splitWeeks)
            {
                // Hafta 32 yalnız seans, hafta 33 yalnız deneme.
                var studyOnly = new StudentStudyProjection(studentId, 2026, 32);
                studyOnly.TrackSession(Guid.NewGuid(), 60);
                var testOnly = new StudentStudyProjection(studentId, 2026, 33);
                testOnly.TrackTest(Guid.NewGuid());
                return Task.FromResult<IReadOnlyList<StudentStudyProjection>>([studyOnly, testOnly]);
            }

            var week = new StudentStudyProjection(studentId, 2026, 32);
            week.TrackSession(Guid.NewGuid(), 50);
            week.TrackSession(Guid.NewGuid(), 40);
            week.TrackSession(Guid.NewGuid(), 30);
            week.TrackTest(Guid.NewGuid());
            week.TrackTest(Guid.NewGuid());
            return Task.FromResult<IReadOnlyList<StudentStudyProjection>>([week]);
        }

        public Task<IReadOnlyList<StudentPerformanceProjection>> ListStudentPerformanceAsync(
            Guid studentId, string? subject, (int Year, int Month)? from, (int Year, int Month)? to, CancellationToken cancellationToken)
        {
            var row = new StudentPerformanceProjection(studentId, "Matematik", 2026, 8);
            row.TrackTestNet(Guid.NewGuid(), 0.65m);
            return Task.FromResult<IReadOnlyList<StudentPerformanceProjection>>([row]);
        }

        public Task<int> CountStudentCompletedLessonsAsync(
            Guid studentId, (int Year, int Month) from, (int Year, int Month) to, CancellationToken cancellationToken)
            => Task.FromResult(0);
    }

    private sealed class FakeStudents : IStudentDirectory
    {
        public Task<IReadOnlyCollection<Guid>> GetStudentIdsForUserAsync(Guid userId, CancellationToken cancellationToken)
            => Task.FromResult<IReadOnlyCollection<Guid>>([]);

        public Task<Guid?> GetOwnerUserIdAsync(Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult<Guid?>(StudentUserId);

        public Task<AgreedLessonRate?> GetAgreedLessonRateAsync(
            Guid teacherUserId, Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult<AgreedLessonRate?>(null);

        public Task<bool> IsLinkedTeacherOfStudentAsync(
            Guid teacherUserId, Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult(true);

        public Task<string?> GetDisplayNameAsync(Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult<string?>(null);
    }

    private sealed class FakePrivacy(StudentPrivacy privacy) : IStudentPrivacyDirectory
    {
        public Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken cancellationToken)
            => Task.FromResult(privacy);
    }

    private sealed class FakeCurrentUser(Guid userId, params string[] roles) : ICurrentUser
    {
        public string? UserId { get; } = userId.ToString();

        public string? Email => "test@example.com";

        public IReadOnlyCollection<string> Roles { get; } = roles;

        public bool IsAuthenticated => true;
    }
}

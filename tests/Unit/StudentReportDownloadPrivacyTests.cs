using EgitimUssu.Modules.Reporting.Application;
using EgitimUssu.Modules.Reporting.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using Xunit;

namespace EgitimUssu.Tests.Unit;

/// <summary>
/// Hedefler H1 Task 6 — PDF indirmede güncel paylaşım denetimi: bir paylaşım anahtarı kapatılınca
/// daha önce üretilmiş PDF'in o bölümü içeren kopyası da indirilemez (spec §6.1d).
/// </summary>
public sealed class StudentReportDownloadPrivacyTests
{
    private static readonly DateTime Now = new(2026, 11, 28, 6, 0, 0, DateTimeKind.Utc);
    private static readonly Guid ReportId = Guid.Parse("eeeeeeee-0000-0000-0000-000000000001");
    private static readonly Guid StudentId = Guid.Parse("bbbbbbbb-0000-0000-0000-000000000001");
    private static readonly Guid StudentUserId = Guid.Parse("cccccccc-0000-0000-0000-000000000001");
    private static readonly Guid TeacherUserId = Guid.Parse("aaaaaaaa-0000-0000-0000-000000000001");
    private static readonly Guid ParentUserId = Guid.Parse("dddddddd-0000-0000-0000-000000000001");

    [Fact]
    public async Task Download_StudySectionNowHidden_Refused()
    {
        var result = await Authorize(
            TeacherUserId, "Teacher", new StudentPrivacy(true, false, true, true), includesStudy: true, includesTests: true);

        Assert.True(result.IsFailure);
        Assert.Equal("reporting.report_not_shared", result.Error.Code);
    }

    [Fact]
    public async Task Download_SectionsStillShared_Allowed()
    {
        var result = await Authorize(
            TeacherUserId, "Teacher", new StudentPrivacy(true, true, true, true), includesStudy: true, includesTests: true);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Download_TestsHidden_ButReportHasNoTestSection_Allowed()
    {
        var result = await Authorize(
            TeacherUserId, "Teacher", new StudentPrivacy(true, true, true, false), includesStudy: true, includesTests: false);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Download_TestsNowHidden_ReportIncludesTests_Refused()
    {
        var result = await Authorize(
            TeacherUserId, "Teacher", new StudentPrivacy(true, true, true, false), includesStudy: false, includesTests: true);

        Assert.True(result.IsFailure);
        Assert.Equal("reporting.report_not_shared", result.Error.Code);
    }

    [Fact]
    public async Task Download_ByParent_UsesParentFlags_NotTeacherFlags()
    {
        // Veli deneme bayrağı kapalı, öğretmen deneme bayrağı açık: veli için rapor reddedilmeli.
        var privacy = new StudentPrivacy(
            ShareStudyDataWithParent: true, ShareStudyDataWithTeacher: true,
            ShareTestsWithParent: false, ShareTestsWithTeacher: true);

        var asParent = await Authorize(ParentUserId, "Parent", privacy, includesStudy: true, includesTests: true);
        var asTeacher = await Authorize(TeacherUserId, "Teacher", privacy, includesStudy: true, includesTests: true);

        Assert.True(asParent.IsFailure);
        Assert.Equal("reporting.report_not_shared", asParent.Error.Code);
        Assert.True(asTeacher.IsSuccess);
    }

    [Fact]
    public async Task Download_ByStudentSelf_Allowed()
    {
        var result = await Authorize(
            StudentUserId, "Student", new StudentPrivacy(false, false, false, false), includesStudy: true, includesTests: true);

        Assert.True(result.IsSuccess);
    }

    private static Task<Result> Authorize(
        Guid userId, string role, StudentPrivacy privacy, bool includesStudy, bool includesTests)
    {
        var report = new StudentReport(
            ReportId, StudentId, TeacherUserId,
            new DateOnly(2026, 11, 1), new DateOnly(2026, 11, 28),
            "reporting/key.pdf", "rapor.pdf", "application/pdf", 2048, Now, includesStudy, includesTests);
        var currentUser = new FakeCurrentUser(userId, role);
        var students = new FakeStudents();
        var authorizer = new StudentReportFileAuthorizer(
            new FakeRepository(report),
            new StudentReportAccessChecker(currentUser, students, new FakeParents()),
            new StudentReportPrivacyGate(currentUser, students, new FakePrivacy(privacy)));

        return authorizer.Authorize(new GetStudentReportFileQuery(ReportId), CancellationToken.None);
    }

    private sealed class FakeRepository(StudentReport report) : IStudentReportRepository
    {
        public Task AddAsync(StudentReport value, CancellationToken cancellationToken) => Task.CompletedTask;

        public Task<StudentReport?> GetByIdAsync(Guid reportId, CancellationToken cancellationToken)
            => Task.FromResult<StudentReport?>(report);

        public Task SaveChangesAsync(CancellationToken cancellationToken) => Task.CompletedTask;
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
            => Task.FromResult(teacherUserId == TeacherUserId && studentId == StudentId);

        public Task<string?> GetDisplayNameAsync(Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult<string?>(null);
    }

    private sealed class FakeParents : IParentAccessDirectory
    {
        public Task<bool> IsApprovedParentOfStudentAsync(
            Guid parentUserId, Guid studentId, CancellationToken cancellationToken)
            => Task.FromResult(parentUserId == ParentUserId && studentId == StudentId);

        public Task<IReadOnlyCollection<Guid>> ListApprovedStudentIdsAsync(
            Guid parentUserId, CancellationToken cancellationToken)
            => Task.FromResult<IReadOnlyCollection<Guid>>(parentUserId == ParentUserId ? [StudentId] : []);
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

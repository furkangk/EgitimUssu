using EgitimUssu.Modules.Settings.Application;
using EgitimUssu.Modules.Settings.Domain;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Tests.Unit;

public sealed class UserSettingTests
{
    private static readonly DateTime Now = new(2026, 7, 20, 9, 0, 0, DateTimeKind.Utc);

    private static UserSetting New()
        => new(Guid.NewGuid(), Guid.NewGuid(),
            pushNotificationsEnabled: true, emailNotificationsEnabled: true,
            upcomingLessonReminderEnabled: true, homeworkReminderEnabled: true,
            paymentReminderEnabled: true, weeklySummaryEnabled: true,
            shareStudyDataWithTeacher: true, shareStudyDataWithParent: true,
            shareTestsWithTeacher: true, shareTestsWithParent: true,
            sessionTerminationPolicy: SessionTerminationPolicy.KeepLatest,
            lastUpdatedOnUtc: Now);

    [Fact]
    public void SetStudySharing_SetsFourFlagsAndTimestamp()
    {
        var s = New();
        var later = Now.AddMinutes(5);

        s.SetStudySharing(studyTeacher: true, testsTeacher: false, studyParent: false, testsParent: true, later);

        Assert.True(s.ShareStudyDataWithTeacher);
        Assert.False(s.ShareTestsWithTeacher);
        Assert.False(s.ShareStudyDataWithParent);
        Assert.True(s.ShareTestsWithParent);
        Assert.Equal(later, s.LastUpdatedOnUtc);
    }

    [Fact]
    public async Task SetStudySharing_RecordsConsent_AnyFlagGrantsAudience()
    {
        var repository = new FakeUserSettingRepository();
        var consents = new CapturingConsentDirectory();
        var handler = new SetStudySharingCommandHandler(repository, new FakeIdGenerator(), new FakeClock(Now), consents);

        var result = await handler.Handle(
            new SetStudySharingCommand(Guid.NewGuid(), false, true, false, false, ConsentDocuments.Version),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Equal((true, false), consents.Recorded);
        var stored = Assert.Single(repository.Settings);
        Assert.False(stored.ShareStudyDataWithTeacher);
        Assert.True(stored.ShareTestsWithTeacher);
    }

    [Fact]
    public async Task GetUserSettings_AndsTestFlagsWithConsent()
    {
        var userId = Guid.NewGuid();
        var repository = new FakeUserSettingRepository();
        repository.Settings.Add(new UserSetting(
            Guid.NewGuid(), userId, true, true, true, true, true, true,
            shareStudyDataWithTeacher: false, shareStudyDataWithParent: false,
            shareTestsWithTeacher: true, shareTestsWithParent: true,
            SessionTerminationPolicy.KeepLatest, Now));
        var consents = new CapturingConsentDirectory { Grants = new StudyConsent(Teacher: false, Parent: true) };
        var handler = new GetUserSettingsQueryHandler(repository, new FakeClock(Now), consents);

        var result = await handler.Handle(new GetUserSettingsQuery(userId), CancellationToken.None);

        Assert.NotNull(result.Value);
        Assert.False(result.Value.ShareTestsWithTeacher);
        Assert.True(result.Value.ShareTestsWithParent);
    }

    [Fact]
    public void UpdatePreferences_Should_Change_Flags_And_Timestamp()
    {
        var setting = new UserSetting(
            Guid.NewGuid(), Guid.NewGuid(), true, true, true, true, true, true, false, false,
            false, false, SessionTerminationPolicy.KeepLatest, new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc));

        setting.UpdatePreferences(
            pushNotificationsEnabled: false,
            emailNotificationsEnabled: true,
            upcomingLessonReminderEnabled: false,
            homeworkReminderEnabled: true,
            paymentReminderEnabled: false,
            weeklySummaryEnabled: true,
            sessionTerminationPolicy: SessionTerminationPolicy.TerminateOtherSessions,
            updatedOnUtc: new DateTime(2026, 2, 1, 0, 0, 0, DateTimeKind.Utc));

        Assert.False(setting.PushNotificationsEnabled);
        Assert.False(setting.UpcomingLessonReminderEnabled);
        Assert.Equal(SessionTerminationPolicy.TerminateOtherSessions, setting.SessionTerminationPolicy);
        Assert.Equal(new DateTime(2026, 2, 1, 0, 0, 0, DateTimeKind.Utc), setting.LastUpdatedOnUtc);
        // Çalışma paylaşımı bu komutla değişmez (ayrı uç):
        Assert.False(setting.ShareStudyDataWithTeacher);
    }

    [Fact]
    public void Default_Should_Return_All_Enabled_Standard_Preferences()
    {
        var userId = Guid.NewGuid();

        var setting = UserSetting.Default(userId, Now);

        Assert.Equal(userId, setting.UserId);
        Assert.True(setting.PushNotificationsEnabled);
        Assert.True(setting.EmailNotificationsEnabled);
        Assert.True(setting.UpcomingLessonReminderEnabled);
        Assert.True(setting.HomeworkReminderEnabled);
        Assert.True(setting.PaymentReminderEnabled);
        Assert.True(setting.WeeklySummaryEnabled);
        Assert.False(setting.ShareStudyDataWithTeacher);
        Assert.False(setting.ShareStudyDataWithParent);
        Assert.False(setting.ShareTestsWithTeacher);
        Assert.False(setting.ShareTestsWithParent);
        Assert.Equal(SessionTerminationPolicy.KeepLatest, setting.SessionTerminationPolicy);
    }

    // --- Handler'lar ---

    [Fact]
    public async Task GetUserSettings_Should_Return_Defaults_When_No_Record()
    {
        var userId = Guid.NewGuid();
        var repository = new FakeUserSettingRepository();
        var handler = new GetUserSettingsQueryHandler(repository, new FakeClock(Now), new EgitimUssu.Tests.Unit.TestDoubles.FakeUserConsentDirectory());

        var result = await handler.Handle(new GetUserSettingsQuery(userId), CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.NotNull(result.Value);
        var response = result.Value;
        Assert.Equal(userId, response.UserId);
        Assert.True(response.HomeworkReminderEnabled);
        Assert.False(response.ShareStudyDataWithTeacher);
        Assert.False(response.ShareStudyDataWithParent);
        Assert.False(response.ShareTestsWithTeacher);
        Assert.False(response.ShareTestsWithParent);
        Assert.Equal("KeepLatest", response.SessionTerminationPolicy);
    }

    [Fact]
    public async Task UpdateUserSettings_Should_Create_Record_When_Missing_And_Preserve_Sharing()
    {
        var userId = Guid.NewGuid();
        var repository = new FakeUserSettingRepository();
        var handler = new UpdateUserSettingsCommandHandler(repository, new FakeIdGenerator(), new FakeClock(Now), new EgitimUssu.Tests.Unit.TestDoubles.FakeUserConsentDirectory());

        var result = await handler.Handle(
            new UpdateUserSettingsCommand(userId, false, true, false, true, false, true,
                SessionTerminationPolicy.TerminateOtherSessions),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
        var stored = Assert.Single(repository.Settings);
        Assert.False(stored.PushNotificationsEnabled);
        Assert.False(stored.ShareStudyDataWithTeacher);
        Assert.NotNull(result.Value);
        Assert.Equal("TerminateOtherSessions", result.Value.SessionTerminationPolicy);
        Assert.Equal(1, repository.SaveCount);
    }

    [Fact]
    public async Task UpdateUserSettings_Should_Update_Existing_Without_Touching_Study_Sharing()
    {
        var userId = Guid.NewGuid();
        var existing = new UserSetting(
            Guid.NewGuid(), userId, true, true, true, true, true, true,
            shareStudyDataWithTeacher: true, shareStudyDataWithParent: true,
            shareTestsWithTeacher: true, shareTestsWithParent: true,
            SessionTerminationPolicy.KeepLatest, Now.AddDays(-1));
        var repository = new FakeUserSettingRepository();
        repository.Settings.Add(existing);
        var handler = new UpdateUserSettingsCommandHandler(repository, new FakeIdGenerator(), new FakeClock(Now), new EgitimUssu.Tests.Unit.TestDoubles.FakeUserConsentDirectory());

        var result = await handler.Handle(
            new UpdateUserSettingsCommand(userId, true, false, true, false, true, false,
                SessionTerminationPolicy.KeepLatest),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
        Assert.Single(repository.Settings);
        Assert.False(existing.EmailNotificationsEnabled);
        Assert.True(existing.ShareTestsWithTeacher);
        Assert.True(existing.ShareTestsWithParent);
        Assert.True(existing.ShareStudyDataWithTeacher);
        Assert.True(existing.ShareStudyDataWithParent);
        Assert.Equal(Now, existing.LastUpdatedOnUtc);
    }

    // --- Authorizer'lar (M15-2) ---

    [Fact]
    public async Task Get_Authorizer_Should_Allow_Owner()
    {
        var userId = Guid.NewGuid();
        var authorizer = new GetUserSettingsQueryAuthorizer(new FakeCurrentUser(userId.ToString()));

        var result = await authorizer.Authorize(new GetUserSettingsQuery(userId), CancellationToken.None);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Get_Authorizer_Should_Forbid_Other_User()
    {
        var authorizer = new GetUserSettingsQueryAuthorizer(new FakeCurrentUser(Guid.NewGuid().ToString()));

        var result = await authorizer.Authorize(new GetUserSettingsQuery(Guid.NewGuid()), CancellationToken.None);

        Assert.True(result.IsFailure);
        Assert.Equal("shared.forbidden", result.Error.Code);
    }

    [Fact]
    public async Task Get_Authorizer_Should_Allow_Admin()
    {
        var authorizer = new GetUserSettingsQueryAuthorizer(new FakeCurrentUser(Guid.NewGuid().ToString(), "Admin"));

        var result = await authorizer.Authorize(new GetUserSettingsQuery(Guid.NewGuid()), CancellationToken.None);

        Assert.True(result.IsSuccess);
    }

    [Fact]
    public async Task Get_Authorizer_Should_Forbid_Anonymous()
    {
        var authorizer = new GetUserSettingsQueryAuthorizer(new FakeCurrentUser(null));

        var result = await authorizer.Authorize(new GetUserSettingsQuery(Guid.NewGuid()), CancellationToken.None);

        Assert.True(result.IsFailure);
        Assert.Equal("shared.forbidden", result.Error.Code);
    }

    [Fact]
    public async Task Update_Authorizer_Should_Forbid_Other_User()
    {
        var authorizer = new UpdateUserSettingsCommandAuthorizer(new FakeCurrentUser(Guid.NewGuid().ToString()));

        var result = await authorizer.Authorize(
            new UpdateUserSettingsCommand(Guid.NewGuid(), true, true, true, true, true, true,
                SessionTerminationPolicy.KeepLatest),
            CancellationToken.None);

        Assert.True(result.IsFailure);
        Assert.Equal("shared.forbidden", result.Error.Code);
    }

    [Fact]
    public async Task Update_Authorizer_Should_Allow_Owner()
    {
        var userId = Guid.NewGuid();
        var authorizer = new UpdateUserSettingsCommandAuthorizer(new FakeCurrentUser(userId.ToString()));

        var result = await authorizer.Authorize(
            new UpdateUserSettingsCommand(userId, true, true, true, true, true, true,
                SessionTerminationPolicy.KeepLatest),
            CancellationToken.None);

        Assert.True(result.IsSuccess);
    }

    private sealed class FakeUserSettingRepository : IUserSettingRepository
    {
        public List<UserSetting> Settings { get; } = [];
        public int SaveCount { get; private set; }

        public Task<UserSetting?> GetByUserIdAsync(Guid userId, CancellationToken cancellationToken)
            => Task.FromResult(Settings.FirstOrDefault(s => s.UserId == userId));

        public Task AddAsync(UserSetting setting, CancellationToken cancellationToken)
        {
            Settings.Add(setting);
            return Task.CompletedTask;
        }

        public Task SaveChangesAsync(CancellationToken cancellationToken)
        {
            SaveCount++;
            return Task.CompletedTask;
        }
    }

    private sealed class CapturingConsentDirectory : IUserConsentDirectory
    {
        public (bool Teacher, bool Parent)? Recorded { get; private set; }
        public StudyConsent Grants { get; init; } = new(Teacher: true, Parent: true);

        public Task RecordStudyAsync(Guid userId, bool teacher, bool parent, string version, CancellationToken cancellationToken)
        {
            Recorded = (teacher, parent);
            return Task.CompletedTask;
        }

        public Task<StudyConsent> GetStudyAsync(Guid userId, CancellationToken cancellationToken) => Task.FromResult(Grants);
    }

    private sealed class FakeClock(DateTime now) : IClock
    {
        public DateTime UtcNow { get; } = now;
    }

    private sealed class FakeIdGenerator : IIdGenerator
    {
        public Guid New() => Guid.NewGuid();
    }

    private sealed class FakeCurrentUser(string? userId, params string[] roles) : ICurrentUser
    {
        public string? UserId { get; } = userId;
        public string? Email => null;
        public IReadOnlyCollection<string> Roles { get; } = roles;
        public bool IsAuthenticated => UserId is not null;
    }
}

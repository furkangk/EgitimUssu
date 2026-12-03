using EgitimUssu.Modules.Study.Domain;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Study.Application;

/// <summary>
/// Study'nin yerel gün kuralları. P16 T1 / K-19: sabit UTC+3 yerine <see cref="ILocalCalendar"/>
/// üzerine kurulur — istatistik ve haftalık özet yerel gece yarısıyla, seri günü yerel 04:00 ile döner.
/// Kullanıcı başına saat dilimi P24'te gelir; o zamana kadar takvimin dilimi (varsayılan Türkiye) geçerlidir.
/// </summary>
public static class StudyLocalTime
{
    /// <summary>Seri günü bu yerel saatte döner (gece geç çalışan öğrenci dünü korur).</summary>
    public const int StudyDayStartHour = 4;

    /// <summary>Anın sayıldığı seri günü: yerel saat 04:00'ten önceyse bir önceki gün.</summary>
    public static DateOnly StudyDay(this ILocalCalendar calendar, DateTime utc)
    {
        var date = calendar.ToLocalDate(utc);
        return calendar.ToLocal(utc).Hour < StudyDayStartHour ? date.AddDays(-1) : date;
    }

    /// <summary>Seri gününün UTC penceresi: yerel [04:00, ertesi gün 04:00).</summary>
    public static (DateTime StartUtc, DateTime EndUtc) StudyDayRangeUtc(this ILocalCalendar calendar, DateOnly day)
        => (calendar.ToUtc(day, new TimeOnly(StudyDayStartHour, 0)),
            calendar.ToUtc(day.AddDays(1), new TimeOnly(StudyDayStartHour, 0)));
}

/// <summary>Streak (seri) kuralları — birim testli saf mantık.</summary>
public static class StreakRules
{
    public const int MinFixedThresholdMinutes = 20;

    public static int EffectiveThresholdMinutes(int dailyGoalMinutes, int thresholdPercent)
        => dailyGoalMinutes > 0
            ? (int)Math.Ceiling(dailyGoalMinutes * (thresholdPercent / 100.0))
            : MinFixedThresholdMinutes;

    public static bool DayCounts(int dayTotalMinutes, int dailyGoalMinutes, int thresholdPercent)
        => dayTotalMinutes >= EffectiveThresholdMinutes(dailyGoalMinutes, thresholdPercent);
}

/// <summary>
/// Öğrenci-kapsamlı tüm komutları koruyan açık-generik yetkilendirici.
/// Admin her zaman; aksi halde StudyStudent bağı oturum açan kullanıcıya ait olmalı.
/// Bağ henüz yoksa (öğrencinin ilk yazımı) izin verilir; handler bağı oturum kullanıcısına oluşturur.
/// </summary>
public sealed class StudyOwnershipCommandAuthorizer<TCommand> : ICommandAuthorizer<TCommand>
    where TCommand : IStudentScopedRequest
{
    private readonly StudyOwnershipGuard _guard;

    public StudyOwnershipCommandAuthorizer(StudyOwnershipGuard guard)
    {
        _guard = guard;
    }

    public Task<Result> Authorize(TCommand command, CancellationToken cancellationToken) =>
        _guard.AuthorizeAsync(command.StudentId, cancellationToken);
}

/// <summary>Öğrenci-kapsamlı sorguları koruyan açık-generik yetkilendirici.</summary>
public sealed class StudyOwnershipQueryAuthorizer<TQuery> : IQueryAuthorizer<TQuery>
    where TQuery : IStudentScopedRequest
{
    private readonly StudyOwnershipGuard _guard;

    public StudyOwnershipQueryAuthorizer(StudyOwnershipGuard guard)
    {
        _guard = guard;
    }

    public Task<Result> Authorize(TQuery query, CancellationToken cancellationToken) =>
        _guard.AuthorizeAsync(query.StudentId, cancellationToken);
}

public sealed class StudyOwnershipGuard
{
    private static readonly Error Forbidden = new("shared.forbidden", "Bu çalışma verisine erişim yetkiniz yok.");
    private readonly ICurrentUser _currentUser;
    private readonly IStudyRepository _repository;
    private readonly IStudentDirectory _students;

    public StudyOwnershipGuard(ICurrentUser currentUser, IStudyRepository repository, IStudentDirectory students)
    {
        _currentUser = currentUser;
        _repository = repository;
        _students = students;
    }

    public async Task<Result> AuthorizeAsync(Guid studentId, CancellationToken cancellationToken)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return Result.Failure(Forbidden);
        }

        var isAdmin = _currentUser.Roles.Contains("Admin");
        var hasUserId = Guid.TryParse(_currentUser.UserId, out var userId);
        if (!isAdmin && !hasUserId)
        {
            return Result.Failure(Forbidden);
        }

        var link = await _repository.GetLinkAsync(studentId, cancellationToken);
        if (link is not null)
        {
            return isAdmin || link.UserId == userId ? Result.Success() : Result.Failure(Forbidden);
        }

        // Henüz bağ yok (öğrenci Çalışma'yı hiç kullanmadı). Eskiden ilk gelen girişli kullanıcı sahip oluyordu;
        // bağlı öğretmen/veli öğrencinin yerine geçebiliyordu (2026-12-03, karar 1A). Artık yalnız profilin
        // hesabı geçer; hesabı olmayan profile Admin dahil kimse çalışma verisi bağlayamaz (fail-closed).
        var ownerUserId = await _students.GetOwnerUserIdAsync(studentId, cancellationToken);
        if (ownerUserId is null)
        {
            return Result.Failure(Forbidden);
        }

        return isAdmin || ownerUserId == userId ? Result.Success() : Result.Failure(Forbidden);
    }
}

/// <summary>
/// Yazım handler'larının çağırdığı yardımcı: bağ yoksa öğrenci profilinin hesabına StudyStudent oluşturur,
/// varsa döndürür. Paylaşım bayrakları bu bağda tutulmaz; Settings'ten okunur (`IStudentPrivacyDirectory`).
/// </summary>
public sealed class StudyLinkResolver
{
    private readonly IStudyRepository _repository;
    private readonly IStudentDirectory _students;
    private readonly IClock _clock;

    public StudyLinkResolver(IStudyRepository repository, IStudentDirectory students, IClock clock)
    {
        _repository = repository;
        _students = students;
        _clock = clock;
    }

    public async Task<StudyStudent> EnsureAsync(Guid studentId, CancellationToken cancellationToken)
    {
        var link = await _repository.GetLinkAsync(studentId, cancellationToken);
        if (link is not null)
        {
            return link;
        }

        // Sahip isteği yapan değil öğrenci profilinin hesabıdır: Admin ilk kaydı yazsa bile öğrenci kilitlenmez.
        // Hesabı olmayan profili StudyOwnershipGuard zaten reddeder; buraya gelmesi bir programlama hatasıdır.
        var ownerUserId = await _students.GetOwnerUserIdAsync(studentId, cancellationToken)
            ?? throw new InvalidOperationException(
                $"Hesabı olmayan öğrenci profiline ({studentId}) çalışma bağı kurulamaz.");
        link = new StudyStudent(studentId, ownerUserId, _clock.UtcNow);
        await _repository.AddLinkAsync(link, cancellationToken);
        return link;
    }
}

/// <summary>
/// Free/Premium kapıları için oturum açan kullanıcının üyelik seviyesini çözer (Ö-D).
/// Bu Study endpoint'lerine (sahiplik kapısıyla) yalnızca öğrencinin kendisi veya Admin eriştiğinden,
/// oturum kullanıcısının tier'ı = öğrencinin tier'ıdır. Admin daima Premium (tam erişim) sayılır.
/// </summary>
public sealed class StudyMembershipResolver
{
    private readonly ICurrentUser _currentUser;
    private readonly IEntitlementDirectory _entitlements;

    public StudyMembershipResolver(ICurrentUser currentUser, IEntitlementDirectory entitlements)
    {
        _currentUser = currentUser;
        _entitlements = entitlements;
    }

    public async Task<MembershipTier> CurrentTierAsync(CancellationToken cancellationToken)
    {
        if (_currentUser.Roles.Contains("Admin"))
        {
            return MembershipTier.Premium;
        }

        // K-09: seviye artık Study'nin bildiği bir alandan değil, tek kaynaktan (Membership) okunur.
        return Guid.TryParse(_currentUser.UserId, out var userId)
            ? (await _entitlements.GetAsync(userId, cancellationToken)).Tier
            : MembershipTier.Free;
    }
}

/// <summary>
/// Tamamlanan seans/test sonrası eşik-tabanlı başarım kazanımını değerlendirir.
/// </summary>
public sealed class AchievementEvaluator
{
    private readonly IStudyRepository _repository;
    private readonly IIdGenerator _idGenerator;
    private readonly IClock _clock;

    public AchievementEvaluator(IStudyRepository repository, IIdGenerator idGenerator, IClock clock)
    {
        _repository = repository;
        _idGenerator = idGenerator;
        _clock = clock;
    }

    public async Task EvaluateAsync(Guid studentId, StudyMetrics metrics, CancellationToken cancellationToken)
    {
        var catalog = await _repository.ListCatalogAsync(cancellationToken);
        if (catalog.Count == 0)
        {
            return;
        }

        var earned = await _repository.ListEarnedAsync(studentId, cancellationToken);
        var earnedCodes = earned.Select(e => e.AchievementCode).ToHashSet(StringComparer.OrdinalIgnoreCase);
        var now = _clock.UtcNow;

        foreach (var achievement in catalog)
        {
            if (earnedCodes.Contains(achievement.Code))
            {
                continue;
            }

            var currentValue = metrics.ValueFor(achievement.Category);
            if (currentValue >= achievement.Threshold && achievement.Threshold > 0)
            {
                await _repository.AddEarnedAsync(
                    new StudentAchievement(_idGenerator.New(), studentId, achievement.Id, achievement.Code, currentValue, now),
                    cancellationToken);
                earnedCodes.Add(achievement.Code);
            }
        }
    }
}

public readonly record struct StudyMetrics(
    int CurrentStreakDays,
    int TotalStudyMinutes,
    int CompletedSessionCount,
    int TestCount)
{
    public int ValueFor(AchievementCategory category) => category switch
    {
        AchievementCategory.Streak => CurrentStreakDays,
        AchievementCategory.StudyTime => TotalStudyMinutes,
        AchievementCategory.Consistency => CompletedSessionCount,
        AchievementCategory.TestPerformance => TestCount,
        _ => 0
    };
}

public sealed class StartStudySessionCommandValidator : ICommandValidator<StartStudySessionCommand>
{
    public Task<Result> Validate(StartStudySessionCommand command, CancellationToken cancellationToken) =>
        Task.FromResult(string.IsNullOrWhiteSpace(command.Subject)
            ? Result.Failure(StudyErrors.InvalidRequest)
            : Result.Success());
}

public sealed class CreateManualStudySessionCommandValidator : ICommandValidator<CreateManualStudySessionCommand>
{
    public Task<Result> Validate(CreateManualStudySessionCommand command, CancellationToken cancellationToken) =>
        Task.FromResult(string.IsNullOrWhiteSpace(command.Subject) || command.EffectiveMinutes <= 0
            ? Result.Failure(StudyErrors.InvalidRequest)
            : Result.Success());
}

public sealed class RecordTestResultCommandValidator : ICommandValidator<RecordTestResultCommand>
{
    public Task<Result> Validate(RecordTestResultCommand command, CancellationToken cancellationToken) =>
        Task.FromResult(string.IsNullOrWhiteSpace(command.Subject)
            ? Result.Failure(StudyErrors.InvalidRequest)
            : Result.Success());
}

internal static class StudyMappings
{
    public static StudySessionResponse ToResponse(this StudySession s) => new(
        s.Id, s.StudentId, s.Subject, s.Topic, s.StartedAtUtc, s.EndedAtUtc,
        s.EffectiveMinutes, s.BreakMinutes, s.Status.ToString(), s.Source.ToString(),
        s.PersonalNote, s.CreatedOnUtc);

    public static TestResultResponse ToResponse(this TestResult t) => new(
        t.Id, t.StudentId, t.Subject, t.Topic, t.TestName, t.TestType.ToString(),
        t.TotalQuestions, t.Correct, t.Wrong, t.Blank, t.Net, t.PenaltyDivisor,
        t.DurationMinutes, t.TakenOnUtc, t.CreatedOnUtc);

    public static StudyGoalResponse ToResponse(this StudyGoal g) => new(
        g.Id, g.StudentId, g.DailyGoalMinutes, g.WeeklyGoalMinutes, g.TargetNet, g.TargetScore,
        g.Subject, g.StreakThresholdPercent, g.IsActive, g.UpdatedOnUtc);
}

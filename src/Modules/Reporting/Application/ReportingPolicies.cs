using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;

namespace EgitimUssu.Modules.Reporting.Application;

/// <summary>M14: Bir veri türünün izleyiciye açılıp açılmadığı. Veri türü başına ya tam ya gizli (Limited kalktı).</summary>
public enum ReportVisibility
{
    /// <summary>Tam veri (öğrencinin kendisi, Admin ya da ilgili paylaşım bayrağı açık).</summary>
    Full = 1,

    /// <summary>Bu veri türü paylaşılmaz.</summary>
    Hidden = 3
}

/// <summary>M14: Çalışma verisi (süre, seans) ve deneme verisi (test, performans) için ayrı görünürlük.</summary>
public sealed record StudentReportVisibility(ReportVisibility Study, ReportVisibility Tests)
{
    public static StudentReportVisibility FullAccess { get; } = new(ReportVisibility.Full, ReportVisibility.Full);

    public bool IsStudyShared => Study == ReportVisibility.Full;

    public bool IsTestsShared => Tests == ReportVisibility.Full;

    /// <summary>İki tür de gizliyse rapor üretilecek bir şey yoktur.</summary>
    public bool IsAllHidden => !IsStudyShared && !IsTestsShared;
}

/// <summary>
/// M14 öğrenci raporlarının gizlilik kapısı. Yetkilendirici "bu kişi bakabilir mi?" sorusunu (403) yanıtlar;
/// bu kapı "ne kadarını görebilir?" sorusunu yanıtlar — gizlilik kapalıyken 403 değil <b>boş sonuç</b> döner
/// (P08 Task 2'deki <c>ProgressPrivacyFilter</c> ile aynı ayrım, Öğrenilenler #106).
/// <para>
/// Öğrencinin kendisi ve Admin filtreden geçmez. Diğerleri için M15-4 <see cref="StudentPrivacy"/> okunur;
/// veli ve öğretmen bayrakları ayrıdır (izleyicinin hangisi olduğu rolünden belirlenir) ve her biri
/// çalışma / deneme veri türü için ayrı bir bayraktır.
/// </para>
/// </summary>
public sealed class StudentReportPrivacyGate
{
    private readonly ICurrentUser _currentUser;
    private readonly IStudentDirectory _students;
    private readonly IStudentPrivacyDirectory _privacy;

    public StudentReportPrivacyGate(
        ICurrentUser currentUser, IStudentDirectory students, IStudentPrivacyDirectory privacy)
    {
        _currentUser = currentUser;
        _students = students;
        _privacy = privacy;
    }

    public async Task<StudentReportVisibility> ResolveAsync(Guid studentId, CancellationToken cancellationToken)
    {
        if (_currentUser.Roles.Contains("Admin"))
        {
            return StudentReportVisibility.FullAccess;
        }

        var ownerUserId = await _students.GetOwnerUserIdAsync(studentId, cancellationToken);
        if (ownerUserId is not { } studentUserId)
        {
            // Bağlı kullanıcı yok → ayar kaydı da yok; sözleşme gereği paylaşım açık.
            return StudentReportVisibility.FullAccess;
        }

        if (Guid.TryParse(_currentUser.UserId, out var userId) && userId == studentUserId)
        {
            return StudentReportVisibility.FullAccess;   // öğrenci kendi verisini her zaman tam görür
        }

        var privacy = await _privacy.GetForUserAsync(studentUserId, cancellationToken);
        var isParent = _currentUser.Roles.Contains("Parent");
        var study = isParent ? privacy.ShareStudyDataWithParent : privacy.ShareStudyDataWithTeacher;
        var tests = isParent ? privacy.ShareTestsWithParent : privacy.ShareTestsWithTeacher;

        return new StudentReportVisibility(
            study ? ReportVisibility.Full : ReportVisibility.Hidden,
            tests ? ReportVisibility.Full : ReportVisibility.Hidden);
    }
}

/// <summary>M14: Öğretmen-kapsamlı raporu yalnız öğretmenin kendisi veya Admin okuyabilir.</summary>
public sealed class TeacherScopedReportAuthorizer<TQuery> : IQueryAuthorizer<TQuery>
    where TQuery : ITeacherScopedReportRequest
{
    private readonly ICurrentUser _currentUser;

    public TeacherScopedReportAuthorizer(ICurrentUser currentUser) => _currentUser = currentUser;

    public Task<Result> Authorize(TQuery query, CancellationToken cancellationToken)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return Task.FromResult(Result.Failure(ReportingErrors.Forbidden));
        }

        if (_currentUser.Roles.Contains("Admin"))
        {
            return Task.FromResult(Result.Success());
        }

        var isOwner = Guid.TryParse(_currentUser.UserId, out var userId) && userId == query.TeacherUserId;
        return Task.FromResult(isOwner ? Result.Success() : Result.Failure(ReportingErrors.Forbidden));
    }
}

/// <summary>
/// M14: "Bu kullanıcı bu öğrencinin raporunu görebilir mi?" sorusunun tek cevabı — öğrencinin kendisi,
/// <b>bağlı</b> öğretmeni, <b>onaylı</b> velisi ya da Admin. Sorgu, komut ve dosya indirme uçları aynı
/// kuralı kullanır; üç ayrı kopya yerine tek sınıf.
/// <para>
/// Bağ doğrulaması modül sınırını korur: <see cref="IStudentDirectory"/> ve <see cref="IParentAccessDirectory"/>
/// sözleşmeleri kullanılır, Reporting başka bir modülün DbContext'ine bakmaz.
/// </para>
/// </summary>
public sealed class StudentReportAccessChecker
{
    private readonly ICurrentUser _currentUser;
    private readonly IStudentDirectory _students;
    private readonly IParentAccessDirectory _parents;

    public StudentReportAccessChecker(
        ICurrentUser currentUser, IStudentDirectory students, IParentAccessDirectory parents)
    {
        _currentUser = currentUser;
        _students = students;
        _parents = parents;
    }

    public async Task<Result> CheckAsync(Guid studentId, CancellationToken cancellationToken)
    {
        if (!_currentUser.IsAuthenticated)
        {
            return Result.Failure(ReportingErrors.Forbidden);
        }

        if (_currentUser.Roles.Contains("Admin"))
        {
            return Result.Success();
        }

        if (!Guid.TryParse(_currentUser.UserId, out var userId))
        {
            return Result.Failure(ReportingErrors.Forbidden);
        }

        var ownerUserId = await _students.GetOwnerUserIdAsync(studentId, cancellationToken);
        if (ownerUserId == userId)
        {
            return Result.Success();
        }

        if (await _students.IsLinkedTeacherOfStudentAsync(userId, studentId, cancellationToken))
        {
            return Result.Success();
        }

        return await _parents.IsApprovedParentOfStudentAsync(userId, studentId, cancellationToken)
            ? Result.Success()
            : Result.Failure(ReportingErrors.Forbidden);
    }
}

/// <summary>M14: Öğrenci-kapsamlı <b>sorgu</b> yetkisi (kural <see cref="StudentReportAccessChecker"/>'da).</summary>
public sealed class StudentScopedReportAuthorizer<TQuery> : IQueryAuthorizer<TQuery>
    where TQuery : IStudentScopedReportRequest
{
    private readonly StudentReportAccessChecker _access;

    public StudentScopedReportAuthorizer(StudentReportAccessChecker access) => _access = access;

    public Task<Result> Authorize(TQuery query, CancellationToken cancellationToken)
        => _access.CheckAsync(query.StudentId, cancellationToken);
}

/// <summary>M14-4: Öğrenci-kapsamlı <b>komut</b> yetkisi (rapor üretimi) — sorguyla aynı kural.</summary>
public sealed class StudentScopedReportCommandAuthorizer<TCommand> : ICommandAuthorizer<TCommand>
    where TCommand : IStudentScopedReportRequest
{
    private readonly StudentReportAccessChecker _access;

    public StudentScopedReportCommandAuthorizer(StudentReportAccessChecker access) => _access = access;

    public Task<Result> Authorize(TCommand command, CancellationToken cancellationToken)
        => _access.CheckAsync(command.StudentId, cancellationToken);
}

/// <summary>
/// M14-4: PDF indirme yetkisi. Rota yalnız <c>reportId</c> taşır; raporun hangi öğrenciye ait olduğu
/// ancak kayıttan bilinir — yetkilendirici bu yüzden kaydı okur (bulunamazsa 404 hatası döner ki
/// var olmayan bir rapor "yetkisiz" gibi görünmesin). Erişim denetiminden sonra güncel paylaşım da denetlenir.
/// </summary>
public sealed class StudentReportFileAuthorizer : IQueryAuthorizer<GetStudentReportFileQuery>
{
    private readonly IStudentReportRepository _repository;
    private readonly StudentReportAccessChecker _access;
    private readonly StudentReportPrivacyGate _privacy;

    public StudentReportFileAuthorizer(
        IStudentReportRepository repository, StudentReportAccessChecker access, StudentReportPrivacyGate privacy)
    {
        _repository = repository;
        _access = access;
        _privacy = privacy;
    }

    public async Task<Result> Authorize(GetStudentReportFileQuery query, CancellationToken cancellationToken)
    {
        var report = await _repository.GetByIdAsync(query.ReportId, cancellationToken);
        if (report is null)
        {
            return Result.Failure(ReportingErrors.ReportNotFound);
        }

        var access = await _access.CheckAsync(report.StudentId, cancellationToken);
        if (access.IsFailure)
        {
            return access;
        }

        // PDF üretildiği andaki paylaşımla değil, indirenin ŞİMDİKİ görünürlüğüyle denetlenir: bir anahtar
        // kapatılınca o bölümü içeren eski PDF de kapanır (spec §6.1d). Bölümü içermeyen PDF etkilenmez.
        var visibility = await _privacy.ResolveAsync(report.StudentId, cancellationToken);
        return (report.IncludesStudy && !visibility.IsStudyShared) || (report.IncludesTests && !visibility.IsTestsShared)
            ? Result.Failure(ReportingErrors.ReportNoLongerShared)
            : Result.Success();
    }
}

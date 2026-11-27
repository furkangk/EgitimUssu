using EgitimUssu.Modules.Students.Application;
using EgitimUssu.Modules.Students.Domain;
using EgitimUssu.Modules.Students.Infrastructure;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Infrastructure.Http;
using EgitimUssu.Shared.Infrastructure.Modules;
using EgitimUssu.Shared.Kernel;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Modules.Students.API;

public sealed class StudentsModule : ModuleDefinition
{
    public override string Name => "Students";

    public override string RoutePrefix => "/api/students";

    public override void RegisterServices(IServiceCollection services, IConfiguration configuration)
    {
        services.AddStudentsModule(configuration);
    }

    public override void MapEndpoints(IEndpointRouteBuilder endpoints)
    {
        var group = CreateModuleGroup(endpoints);
        group.RequireAuthorization("AuthenticatedUser");

        group.MapGet("/profiles/{studentId:guid}/teachers", async (HttpContext context, Guid studentId, IQueryDispatcher dispatcher, CancellationToken ct) =>
            ToHttpResult(context, await dispatcher.Dispatch(new ListStudentTeachersQuery(studentId), ct)));
        group.MapPatch("/profiles/{studentId:guid}/self", async (HttpContext context, Guid studentId, UpdateOwnStudentProfileRequest request, ICommandDispatcher dispatcher, CancellationToken ct) =>
            ToHttpResult(context, await dispatcher.Dispatch(new UpdateOwnStudentProfileCommand(studentId, request.FullName, request.GradeLevel,
                request.ContactEmail, request.ContactPhone, request.GoalSummary, request.TargetExam, request.DateOfBirth), ct)));
        group.MapPost("/profiles/{studentId:guid}/self-parent-invite", async (HttpContext context, Guid studentId, ICommandDispatcher dispatcher, CancellationToken ct) =>
            ToHttpResult(context, await dispatcher.Dispatch(new CreateSelfParentInviteCommand(studentId), ct)));
        group.MapPost("/profiles", CreateStudentProfileAsync)
        .WithSummary("Öğrenci profili oluşturur");

        group.MapGet("/profiles/{studentId:guid}", GetStudentProfileByIdAsync)
        .WithSummary("Öğrenci profilini getirir");

        group.MapGet("/profiles/by-user/{userId:guid}", GetStudentProfileByUserIdAsync)
        .WithSummary("Kullanıcıya ait öğrenci profilini getirir");

        group.MapGet("/profiles/by-teacher/{teacherUserId:guid}", ListStudentsByTeacherAsync)
        .WithSummary("Öğretmene bağlı öğrencileri listeler");

        group.MapPut("/profiles/{studentId:guid}", UpdateStudentProfileAsync)
        .WithSummary("Öğrenci profilini günceller veya pasifleştirir");

        group.MapPost("/teachers/{teacherUserId:guid}/students/{studentId:guid}/archive", ArchiveStudentAsync)
        .WithSummary("Öğretmen-öğrenci bağlantısını arşivler");

        group.MapPost("/teachers/{teacherUserId:guid}/students/{studentId:guid}/unarchive", UnarchiveStudentAsync)
        .WithSummary("Öğretmen-öğrenci bağlantısını arşivden çıkarır");

        group.MapPut("/teachers/{teacherUserId:guid}/students/{studentId:guid}/rate", SetStudentRateAsync)
        .WithSummary("Öğrenci bazlı anlaşılan ücreti günceller");

        group.MapPost("/teachers/{teacherUserId:guid}/students/{studentId:guid}/invite", InviteStudentAsync)
        .WithSummary("Öğrenciyi gerçek kullanıcı hesabına bağlanmaya davet eder");

        group.MapGet("/teachers/{teacherUserId:guid}/invitations", async (HttpContext context, Guid teacherUserId, IQueryDispatcher dispatcher, CancellationToken ct) =>
            ToHttpResult(context, await dispatcher.Dispatch(new ListStudentInvitationsQuery(teacherUserId), ct)));
        group.MapPost("/links/{linkId:guid}/cancel-invite", async (HttpContext context, Guid linkId, ICommandDispatcher dispatcher, CancellationToken ct) =>
        {
            var result = await dispatcher.Dispatch(new CancelStudentInviteCommand(linkId), ct);
            return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
        });
        group.MapPost("/parent-invites/{inviteId:guid}/cancel", async (HttpContext context, Guid inviteId, ICommandDispatcher dispatcher, CancellationToken ct) =>
        {
            var result = await dispatcher.Dispatch(new CancelParentInviteCommand(inviteId), ct);
            return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
        });

        group.MapPost("/links/{linkId:guid}/accept", AcceptLinkAsync)
        .WithSummary("Öğretmen davetini kabul eder (öğrenci)");

        group.MapPost("/links/{linkId:guid}/reject", RejectLinkAsync)
        .WithSummary("Öğretmen davetini reddeder (öğrenci)");

        group.MapPost("/links/claim", ClaimLinkAsync)
        .WithSummary("Davet kodu ile öğretmen profilini devralır (öğrenci)");

        group.MapPost("/profiles/{studentId:guid}/parent-invite", CreateParentInviteAsync)
        .WithSummary("Öğrenci için veli davet kodu üretir (öğretmen) (Veli V-D)");

        group.MapPost("/profiles/{studentId:guid}/link-parent", LinkStudentParentAsync)
        .WithSummary("Mevcut bir veli kullanıcısını öğrenciye bağlama talebi açar (M03-1)");

        group.MapPost("/profiles/{studentId:guid}/subjects", AddStudentSubjectAsync)
        .WithSummary("Öğrenciye branş ekler (M03-2)");

        group.MapDelete("/profiles/{studentId:guid}/subjects/{subjectId:guid}", RemoveStudentSubjectAsync)
        .WithSummary("Öğrencinin branşını siler (M03-2)");

        group.MapGet("/profiles/by-parent/{parentUserId:guid}", ListStudentsByParentAsync)
        .WithSummary("Velinin onaylı çocuklarını listeler (M03-3)");
    }

    /// <summary>
    /// Öğretmen, bir öğrenci için veli davet kodu üretir; veli bu kodu girerek çocuğuna bağlanır (Veli V-D).
    /// </summary>
    private static async Task<IResult> CreateParentInviteAsync(
        HttpContext context,
        Guid studentId,
        CreateParentInviteRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new CreateParentInviteCommand(studentId, request.TeacherUserId, request.ChildDisplayName),
            cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// M03-1: Öğretmen (veya Admin / öğrencinin kendisi) mevcut bir veli kullanıcısını öğrenciye bağlar.
    /// Bağ <c>Pending</c> açılır; onay Parents tarafındaki <c>children/{linkId}/approve</c> ucundadır.
    /// </summary>
    private static async Task<IResult> LinkStudentParentAsync(
        HttpContext context,
        Guid studentId,
        LinkStudentParentRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new LinkStudentParentCommand(studentId, request.ParentUserId),
            cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>M03-2: Öğrenciye tek bir branş ekler (profili baştan güncellemeden).</summary>
    private static async Task<IResult> AddStudentSubjectAsync(
        HttpContext context,
        Guid studentId,
        AddStudentSubjectRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new AddStudentSubjectCommand(studentId, request.Subject, request.TargetLevel),
            cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>M03-2: Öğrencinin tek bir branşını siler.</summary>
    private static async Task<IResult> RemoveStudentSubjectAsync(
        HttpContext context,
        Guid studentId,
        Guid subjectId,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new RemoveStudentSubjectCommand(studentId, subjectId),
            cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapStudentError(context, result);
    }

    /// <summary>M03-3: Velinin onaylı bağa sahip olduğu çocukları listeler.</summary>
    private static async Task<IResult> ListStudentsByParentAsync(
        HttpContext context,
        Guid parentUserId,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new ListStudentsByParentQuery(parentUserId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Öğrenciye ait temel profil, hedef, seviye ve ders alanı bilgilerini oluşturur.
    /// </summary>
    private static async Task<IResult> CreateStudentProfileAsync(
        HttpContext context,
        CreateStudentProfileRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(request.ToCommand(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Öğrenci profilini öğrenci profil kimliği üzerinden getirir.
    /// </summary>
    private static async Task<IResult> GetStudentProfileByIdAsync(
        HttpContext context,
        Guid studentId,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetStudentProfileByIdQuery(studentId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Uygulama kullanıcısına bağlı öğrenci profilini getirir.
    /// </summary>
    private static async Task<IResult> GetStudentProfileByUserIdAsync(
        HttpContext context,
        Guid userId,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetStudentProfileByUserIdQuery(userId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Belirli bir öğretmen tarafından oluşturulan veya yönetilen öğrenci profillerini listeler.
    /// </summary>
    private static async Task<IResult> ListStudentsByTeacherAsync(
        HttpContext context,
        Guid teacherUserId,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken,
        bool includeArchived = false)
    {
        var result = await dispatcher.Dispatch(new ListStudentsByTeacherQuery(teacherUserId, includeArchived), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Mevcut öğrenci profilinin bilgilerini ve aktiflik durumunu günceller.
    /// </summary>
    private static async Task<IResult> UpdateStudentProfileAsync(
        HttpContext context,
        Guid studentId,
        UpdateStudentProfileRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(request.ToCommand(studentId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Öğretmen-öğrenci bağlantısını arşivler (öğrenci listeden gizlenir, limit sayımını etkilemez).
    /// </summary>
    private static async Task<IResult> ArchiveStudentAsync(
        HttpContext context,
        Guid teacherUserId,
        Guid studentId,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new ArchiveTeacherStudentLinkCommand(teacherUserId, studentId, true), cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>
    /// Öğretmen-öğrenci bağlantısını arşivden çıkarır.
    /// </summary>
    private static async Task<IResult> UnarchiveStudentAsync(
        HttpContext context,
        Guid teacherUserId,
        Guid studentId,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new ArchiveTeacherStudentLinkCommand(teacherUserId, studentId, false), cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>
    /// Öğretmenin belirli bir öğrenci için anlaştığı ders ücretini günceller (B-07).
    /// </summary>
    private static async Task<IResult> SetStudentRateAsync(
        HttpContext context,
        Guid teacherUserId,
        Guid studentId,
        SetStudentRateRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new SetTeacherStudentRateCommand(teacherUserId, studentId, request.AgreedRateAmount, request.Currency),
            cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>
    /// Öğrenciyi gerçek kullanıcı hesabına bağlanmaya davet eder (B-06). İsteğe bağlı hedef kullanıcı belirtilir.
    /// </summary>
    private static async Task<IResult> InviteStudentAsync(
        HttpContext context,
        Guid teacherUserId,
        Guid studentId,
        InviteStudentRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new InviteStudentCommand(teacherUserId, studentId, request.TargetUserId),
            cancellationToken);
        return result.IsSuccess ? Results.Ok(result.Value) : MapLinkError(context, result);
    }

    /// <summary>
    /// Oturum açmış öğrenci kullanıcısı öğretmen davetini kabul eder ve profiline bağlanır. P15 / N-22: gövdede
    /// davet kodu zorunludur — link kimliği tek başına kanıt değildir. Kullanıcının zaten bir profili varsa
    /// claim'deki gibi birleştirme uygulanır.
    /// </summary>
    private static async Task<IResult> AcceptLinkAsync(
        HttpContext context,
        Guid linkId,
        RespondToStudentInviteRequest request,
        ICurrentUser currentUser,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        if (!Guid.TryParse(currentUser.UserId, out var acceptingUserId))
        {
            return ApiErrorHttpResults.Unauthorized(context, "Daveti yanıtlayan kullanıcı belirlenemedi.");
        }

        var result = await dispatcher.Dispatch(
            new AcceptTeacherStudentLinkCommand(linkId, acceptingUserId, request.InviteCode), cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>
    /// Oturum açmış öğrenci kullanıcısı öğretmen davetini reddeder. P15 / N-22: yalnız bekleyen davet, yalnız kodla.
    /// </summary>
    private static async Task<IResult> RejectLinkAsync(
        HttpContext context,
        Guid linkId,
        RespondToStudentInviteRequest request,
        ICurrentUser currentUser,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        if (!Guid.TryParse(currentUser.UserId, out var rejectingUserId))
        {
            return ApiErrorHttpResults.Unauthorized(context, "Daveti yanıtlayan kullanıcı belirlenemedi.");
        }

        var result = await dispatcher.Dispatch(
            new RejectTeacherStudentLinkCommand(linkId, rejectingUserId, request.InviteCode), cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>
    /// Oturum açmış öğrenci kullanıcısı 8 karakterli davet kodunu girerek öğretmenin oluşturduğu profili
    /// kendi hesabına devralır (Ö-C). Kullanıcının zaten bir profili varsa birleştirme (merge) uygulanır.
    /// </summary>
    private static async Task<IResult> ClaimLinkAsync(
        HttpContext context,
        ClaimLinkRequest request,
        ICurrentUser currentUser,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        if (!Guid.TryParse(currentUser.UserId, out var claimingUserId))
        {
            return ApiErrorHttpResults.Unauthorized(context, "Daveti devralan kullanıcı belirlenemedi.");
        }

        var result = await dispatcher.Dispatch(new ClaimStudentLinkCommand(request.InviteCode, claimingUserId), cancellationToken);
        return result.IsSuccess ? Results.NoContent() : MapLinkError(context, result);
    }

    /// <summary>Gövdesiz (204) uçların hata eşlemesi; <see cref="ToHttpResult{T}"/> ile aynı kodları kullanır.</summary>
    private static IResult MapStudentError(HttpContext context, Result result)
        => result.Error.Code switch
        {
            "students.profile_not_found" or "students.subject_not_found"
                => ApiErrorHttpResults.FromError(context, StatusCodes.Status404NotFound, result.Error),
            "shared.forbidden" => ApiErrorHttpResults.Forbidden(context, result.Error.Message),
            _ => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error)
        };

    private static IResult MapLinkError(HttpContext context, Result result)
        => result.Error.Code switch
        {
            "students.link_not_found" or "students.invite_not_found" or "students.profile_not_found"
                => ApiErrorHttpResults.FromError(context, StatusCodes.Status404NotFound, result.Error),
            "students.invite_invalid" or "students.invite_code_mismatch"
                => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error),
            "students.invite_expired" => ApiErrorHttpResults.FromError(context, StatusCodes.Status410Gone, result.Error),
            // P15 / N-22: kurulmuş bağa tekrar davet, bitmiş daveti yanıtlama, başkasına ait profili devralma.
            "students.invalid_link_transition" or "students.link_already_active" or "students.profile_already_claimed"
                => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "students.cannot_claim_own_invite" or "students.claim_requires_student_role" or "students.invite_not_for_user"
                => ApiErrorHttpResults.FromError(context, StatusCodes.Status403Forbidden, result.Error),
            "shared.too_many_attempts" => ApiErrorHttpResults.FromError(context, StatusCodes.Status429TooManyRequests, result.Error),
            "shared.forbidden" => ApiErrorHttpResults.Forbidden(context, result.Error.Message),
            _ => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error)
        };

    private static IResult ToHttpResult<T>(HttpContext context, Result<T> result)
    {
        if (result.IsSuccess)
        {
            return Results.Ok(result.Value);
        }

        return result.Error.Code switch
        {
            "students.user_profile_exists" => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "students.free_limit_reached" => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "students.duplicate_subject" or "students.parent_link_exists" => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "students.profile_not_found" or "students.student_not_found" or "students.subject_not_found" => ApiErrorHttpResults.FromError(context, StatusCodes.Status404NotFound, result.Error),
            // P15 / N-23: profilin sahibini gövdeden belirleme girişimi.
            "students.field_not_allowed" => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error),
            "shared.forbidden" => ApiErrorHttpResults.Forbidden(context, result.Error.Message),
            _ => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error)
        };
    }
}

/// <summary>
/// Öğrencinin takip ettiği ders alanını ve hedef seviyesini belirtir.
/// </summary>
public sealed record StudentSubjectItem(string Subject, string? TargetLevel);

/// <summary>
/// Öğretmen-öğrenci bağlantısı için anlaşılan ders ücretini taşır (B-07).
/// </summary>
public sealed record SetStudentRateRequest(decimal AgreedRateAmount, string Currency);

/// <summary>
/// Öğrenci davetini taşır (B-06). Hedef kullanıcı isteğe bağlı; belirtilmezse açık davet olur.
/// </summary>
public sealed record InviteStudentRequest(Guid? TargetUserId);

/// <summary>
/// Öğrencinin öğretmen profilini devralmak için girdiği davet kodunu taşır (Ö-C; P15 / N-20: 8 karakter).
/// </summary>
public sealed record ClaimLinkRequest(string InviteCode);

/// <summary>
/// P15 / N-22: Link kimliğiyle davet kabulü/reddi — öğretmenin verdiği davet kodu kanıt olarak zorunludur.
/// </summary>
public sealed record RespondToStudentInviteRequest(string InviteCode);

/// <summary>
/// Öğretmenin bir öğrenci için veli davet kodu üretmesini taşır (Veli V-D). Çocuğun görünen adı opsiyonel.
/// </summary>
public sealed record CreateParentInviteRequest(Guid TeacherUserId, string? ChildDisplayName);

/// <summary>M03-1: Öğrenciye bağlanacak <b>kayıtlı</b> veli kullanıcısının kimliğini taşır.</summary>
public sealed record LinkStudentParentRequest(Guid ParentUserId);

/// <summary>M03-2: Öğrenciye eklenecek tek branşı ve hedef seviyesini taşır.</summary>
public sealed record AddStudentSubjectRequest(string Subject, string? TargetLevel);

/// <summary>
/// Mevcut öğrenci profilini güncellemek için gerekli alanları ve aktiflik durumunu taşır.
/// </summary>
public sealed record UpdateStudentProfileRequest(
    string FullName,
    string GradeLevel,
    string? ContactEmail,
    string? ContactPhone,
    string? GoalSummary,
    string? LevelNotes,
    bool IsActive,
    IReadOnlyCollection<StudentSubjectItem> Subjects,
    TargetExam TargetExam = TargetExam.None,
    DateTime? DateOfBirth = null)
{
    public UpdateStudentProfileCommand ToCommand(Guid studentId)
    {
        return new UpdateStudentProfileCommand(
            studentId,
            FullName,
            GradeLevel,
            ContactEmail,
            ContactPhone,
            GoalSummary,
            LevelNotes,
            IsActive,
            Subjects.Select(s => new StudentSubjectRequest(s.Subject, s.TargetLevel)).ToArray(),
            TargetExam,
            DateOfBirth);
    }
}

/// <summary>
/// Öğrenci profili oluşturmak için gerekli kimlik, iletişim, hedef ve ders bilgilerini taşır.
/// <para>
/// P15 / N-23: <c>ParentUserId</c> her zaman boş olmalı; <c>UserId</c> yalnız öğrencinin kendi açtığı
/// profilde (kendi kimliği), <c>CreatedByTeacherUserId</c> yalnız öğretmenin açtığında dolu gelir. Aksi
/// <c>400 students.field_not_allowed</c>. Alanlar geriye uyumluluk için sözleşmede durur (mobil <c>null</c>
/// gönderiyor); hesaba bağlama davet koduyla yapılır.
/// </para>
/// </summary>
public sealed record CreateStudentProfileRequest(
    Guid? UserId,
    Guid? CreatedByTeacherUserId,
    Guid? ParentUserId,
    string FullName,
    string GradeLevel,
    string? ContactEmail,
    string? ContactPhone,
    string? GoalSummary,
    string? LevelNotes,
    StudentOrigin Origin,
    IReadOnlyCollection<StudentSubjectItem> Subjects,
    TargetExam TargetExam = TargetExam.None,
    DateTime? DateOfBirth = null)
{
    public CreateStudentProfileCommand ToCommand()
    {
        return new CreateStudentProfileCommand(
            UserId,
            CreatedByTeacherUserId,
            ParentUserId,
            FullName,
            GradeLevel,
            ContactEmail,
            ContactPhone,
            GoalSummary,
            LevelNotes,
            Origin,
            Subjects.Select(subject => new StudentSubjectRequest(subject.Subject, subject.TargetLevel)).ToArray(),
            TargetExam,
            DateOfBirth);
    }
}

public sealed record UpdateOwnStudentProfileRequest(string FullName, string GradeLevel, string? ContactEmail,
    string? ContactPhone, string? GoalSummary, TargetExam TargetExam = TargetExam.None, DateTime? DateOfBirth = null);

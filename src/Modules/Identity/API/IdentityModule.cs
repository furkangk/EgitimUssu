using System.IdentityModel.Tokens.Jwt;
using EgitimUssu.Modules.Identity.Application;
using EgitimUssu.Modules.Identity.Domain;
using EgitimUssu.Modules.Identity.Infrastructure;
using EgitimUssu.Shared.Application;
using EgitimUssu.Shared.Infrastructure.Caching;
using EgitimUssu.Shared.Infrastructure.Http;
using EgitimUssu.Shared.Infrastructure.Modules;
using EgitimUssu.Shared.Kernel;
using Microsoft.AspNetCore.Builder;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Routing;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Modules.Identity.API;

public sealed class IdentityModule : ModuleDefinition
{
    public override string Name => "Identity";

    public override string RoutePrefix => "/api/identity";

    public override void RegisterServices(IServiceCollection services, IConfiguration configuration)
    {
        services.AddIdentityModule(configuration);
    }

    public override void MapEndpoints(IEndpointRouteBuilder endpoints)
    {
        // Y4: Rate limiting artık yol tabanlı (DistributedRateLimitMiddleware); /api/identity/* otomatik "auth" politikasına tabi.
        // A-13: Grup varsayılan olarak kimlik doğrulaması ister; giriş öncesi çalışması gereken
        // uçlar bunu tek tek `AllowAnonymous` ile söyler (varsayılan-deny).
        var group = CreateModuleGroup(endpoints);
        var authorizedGroup = group.MapGroup(string.Empty);

        group.MapPost("/register", RegisterAsync)
        .AllowAnonymous()
        .WithSummary("Yeni kullanıcı kaydı oluşturur");

        group.MapPost("/login", LoginAsync)
        .AllowAnonymous()
        .WithSummary("Kullanıcı girişi yapar");

        group.MapPost("/refresh", RefreshTokenAsync)
        .AllowAnonymous()
        .WithSummary("Erişim tokenını yeniler");

        group.MapPost("/password-reset/request", RequestPasswordResetAsync)
        .AllowAnonymous()
        .WithSummary("Şifre sıfırlama isteği başlatır");

        group.MapPost("/password-reset/confirm", ConfirmPasswordResetAsync)
        .AllowAnonymous()
        .WithSummary("Şifre sıfırlama işlemini onaylar");

        group.MapPost("/email-verification/request", RequestEmailVerificationAsync)
        .AllowAnonymous()
        .WithSummary("E-posta doğrulama isteği başlatır");

        group.MapPost("/email-verification/confirm", ConfirmEmailVerificationAsync)
        .AllowAnonymous()
        .WithSummary("E-posta doğrulama işlemini onaylar");

        authorizedGroup.MapPost("/logout", LogoutAsync)
        .WithSummary("Kullanıcı oturumunu kapatır");

        authorizedGroup.MapGet("/consents", ListConsentsAsync);
        authorizedGroup.MapPost("/consents", RecordConsentAsync);
        authorizedGroup.MapGet("/me", GetCurrentUserAsync)
        .WithSummary("Oturum acmis kullanicinin bilgilerini dondurur");

        authorizedGroup.MapGet("/users/{userId:guid}", GetUserByIdAsync)
        .WithSummary("Kullanıcı bilgilerini getirir");

        authorizedGroup.MapPost("/users/{userId:guid}/roles", AssignRolesAsync)
        .WithSummary("Kullanıcıya rol atar (yalnızca yönetici)");

        // E-07 (KVKK): Hesap silme. Talep anında hiçbir veri değişmez — 30 günlük bekleme başlar.
        authorizedGroup.MapPost("/account/deletion-request", RequestAccountDeletionAsync)
        .WithSummary("Hesap silme talebi açar (30 gün sonra uygulanır)");

        authorizedGroup.MapDelete("/account/deletion-request", CancelAccountDeletionAsync)
        .WithSummary("Bekleyen hesap silme talebini iptal eder");

        authorizedGroup.MapGet("/account/deletion-request", GetAccountDeletionAsync)
        .WithSummary("Bekleyen hesap silme talebini döndürür");

        // M01-4 (D-03): Cihaz oturumları — hangi cihazlarda açığım, birini/hepsini kapat.
        authorizedGroup.MapGet("/sessions", GetDeviceSessionsAsync)
        .WithSummary("Açık cihaz oturumlarını listeler");

        authorizedGroup.MapPost("/sessions/revoke-all", RevokeAllDeviceSessionsAsync)
        .WithSummary("Mevcut oturum hariç tüm oturumları kapatır");

        authorizedGroup.MapPost("/sessions/{sessionId:guid}/revoke", RevokeDeviceSessionAsync)
        .WithSummary("Belirtilen cihaz oturumunu kapatır (yalnız kendi oturumu)");
    }

    /// <summary>
    /// Yeni kullanıcı kaydı oluşturur.
    /// </summary>
    private static async Task<IResult> ListConsentsAsync(HttpContext context, Guid? userId, ICurrentUser current, IQueryDispatcher dispatcher, CancellationToken ct)
    {
        if (!Guid.TryParse(current.UserId, out var own)) return Results.Unauthorized();
        return ToHttpResult(context, await dispatcher.Dispatch<Result<IReadOnlyCollection<ConsentResponse>>>(new ListConsentsQuery(userId ?? own), ct));
    }
    private static async Task<IResult> RecordConsentAsync(HttpContext context, ConsentRequest request, ICurrentUser current, ICommandDispatcher dispatcher, CancellationToken ct)
    {
        if (!Guid.TryParse(current.UserId, out var own)) return Results.Unauthorized();
        return ToHttpResult(context, await dispatcher.Dispatch(new RecordConsentCommand(request.UserId ?? own, request.DocumentType, request.Purpose, request.Version, request.Decision, request.Channel), ct));
    }

    private static async Task<IResult> RegisterAsync(
        HttpContext context,
        RegisterUserRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new RegisterUserCommand(
                request.Email,
                request.Password,
                request.FirstName,
                request.LastName,
                request.PhoneNumber,
                request.Roles, request.NoticeVersion, request.ShareWithTeacher, request.ShareWithParent, request.Channel),
            cancellationToken);

        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Oturum açmış kullanıcının kendi bilgilerini döndürür (M01-1).
    /// </summary>
    private static async Task<IResult> GetCurrentUserAsync(
        HttpContext context,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetCurrentUserQuery(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Kullanıcı girişi yapar.
    /// </summary>
    private static async Task<IResult> LoginAsync(
        HttpContext context,
        LoginUserRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(
            new LoginUserCommand(request.Email, request.Password, request.DeviceName),
            cancellationToken);

        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Erişim tokenını yeniler.
    /// </summary>
    private static async Task<IResult> RefreshTokenAsync(
        HttpContext context,
        RefreshTokenRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RefreshTokenCommand(request.RefreshToken, request.DeviceName), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Şifre sıfırlama isteği başlatır.
    /// </summary>
    private static async Task<IResult> RequestPasswordResetAsync(
        HttpContext context,
        PasswordResetRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RequestPasswordResetCommand(request.Email), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Şifre sıfırlama işlemini onaylar.
    /// </summary>
    private static async Task<IResult> ConfirmPasswordResetAsync(
        HttpContext context,
        PasswordResetConfirmRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new ResetPasswordCommand(request.Email, request.Token, request.NewPassword), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// E-posta doğrulama isteği başlatır.
    /// </summary>
    private static async Task<IResult> RequestEmailVerificationAsync(
        HttpContext context,
        EmailVerificationRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RequestEmailVerificationCommand(request.Email), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// E-posta doğrulama işlemini onaylar.
    /// </summary>
    private static async Task<IResult> ConfirmEmailVerificationAsync(
        HttpContext context,
        EmailVerificationConfirmRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new ConfirmEmailVerificationCommand(request.Email, request.Token), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Kullanıcı oturumunu kapatır.
    /// </summary>
    private static async Task<IResult> LogoutAsync(
        HttpContext context,
        LogoutRequest request,
        ICommandDispatcher dispatcher,
        ITokenBlacklist tokenBlacklist,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new LogoutCommand(request.RefreshToken), cancellationToken);
        if (result.IsSuccess)
        {
            // Y4: Refresh iptaline ek olarak, mevcut erişim token'ını kalan ömrü boyunca kara listeye al (anlık iptal).
            await BlacklistCurrentAccessTokenAsync(context, tokenBlacklist, cancellationToken);
        }

        return ToHttpResult(context, result);
    }

    private static async Task BlacklistCurrentAccessTokenAsync(
        HttpContext context,
        ITokenBlacklist tokenBlacklist,
        CancellationToken cancellationToken)
    {
        var jti = context.User.FindFirst(JwtRegisteredClaimNames.Jti)?.Value;
        if (string.IsNullOrEmpty(jti))
        {
            return;
        }

        // Kalan ömrü exp claim'inden hesapla; yoksa kısa güvenli bir üst sınır kullan.
        var timeToLive = TimeSpan.FromHours(1);
        if (long.TryParse(context.User.FindFirst(JwtRegisteredClaimNames.Exp)?.Value, out var expUnixSeconds))
        {
            var remaining = DateTimeOffset.FromUnixTimeSeconds(expUnixSeconds) - DateTimeOffset.UtcNow;
            if (remaining > TimeSpan.Zero)
            {
                timeToLive = remaining;
            }
        }

        await tokenBlacklist.BlacklistAsync(jti, timeToLive, cancellationToken);
    }

    /// <summary>
    /// Kullanıcı bilgilerini getirir.
    /// </summary>
    private static async Task<IResult> GetUserByIdAsync(
        HttpContext context,
        Guid userId,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetUserByIdQuery(userId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// Kullanıcıya rol atar. Yükseltilmiş rollerin (ör. Admin) atanabildiği tek yol; yalnızca yönetici çağırabilir.
    /// </summary>
    private static async Task<IResult> AssignRolesAsync(
        HttpContext context,
        Guid userId,
        AssignRolesRequest request,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new AssignRolesCommand(userId, request.Roles), cancellationToken);
        return ToHttpResult(context, result);
    }

    private static IResult ToHttpResult<T>(HttpContext context, Result<T> result)
    {
        if (result.IsSuccess)
        {
            return Results.Ok(result.Value);
        }

        return result.Error.Code switch
        {
            "identity.duplicate_email" => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "identity.user_not_found" => ApiErrorHttpResults.FromError(context, StatusCodes.Status404NotFound, result.Error),
            "identity.invalid_refresh_token" => ApiErrorHttpResults.FromError(context, StatusCodes.Status401Unauthorized, result.Error),
            "identity.too_many_attempts" => ApiErrorHttpResults.FromError(context, StatusCodes.Status429TooManyRequests, result.Error),
            "shared.forbidden" => ApiErrorHttpResults.Forbidden(context, result.Error.Message),
            _ => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error)
        };
    }

    /// <summary>
    /// E-07: Hesap silme talebi açar. Talep <b>30 gün</b> sonra uygulanır; o ana kadar hiçbir veri
    /// değişmez ve talep iptal edilebilir. Aynı talebi ikinci kez açmak bekleme süresini sıfırlamaz.
    /// </summary>
    private static async Task<IResult> RequestAccountDeletionAsync(
        HttpContext context,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RequestAccountDeletionCommand(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>E-07: Bekleyen hesap silme talebini iptal eder.</summary>
    private static async Task<IResult> CancelAccountDeletionAsync(
        HttpContext context,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new CancelAccountDeletionCommand(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>E-07: Bekleyen hesap silme talebini döndürür (yoksa <c>pending=false</c>).</summary>
    private static async Task<IResult> GetAccountDeletionAsync(
        HttpContext context,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetAccountDeletionQuery(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>M01-4: Kullanıcının açık cihaz oturumları; "bu cihaz" rozeti <c>isCurrent</c> ile gelir.</summary>
    private static async Task<IResult> GetDeviceSessionsAsync(
        HttpContext context,
        IQueryDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new GetDeviceSessionsQuery(), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>M01-4: Tek bir cihaz oturumunu kapatır.</summary>
    private static async Task<IResult> RevokeDeviceSessionAsync(
        HttpContext context,
        Guid sessionId,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RevokeDeviceSessionCommand(sessionId), cancellationToken);
        return ToHttpResult(context, result);
    }

    /// <summary>
    /// M01-4: Mevcut oturum hariç hepsini kapatır.
    /// <para>
    /// Yanıt <b>nesne</b> döner (<c>{ "revokedCount": N }</c>), çıplak sayı değil: çıplak bir skaler
    /// gövde istemci tarafında JSON nesnesi bekleyen çözümleyicilerle çalışmaz ve ileride alan
    /// eklenemez.
    /// </para>
    /// </summary>
    private static async Task<IResult> RevokeAllDeviceSessionsAsync(
        HttpContext context,
        ICommandDispatcher dispatcher,
        CancellationToken cancellationToken)
    {
        var result = await dispatcher.Dispatch(new RevokeAllDeviceSessionsCommand(), cancellationToken);
        return result.IsSuccess
            ? Results.Ok(new { revokedCount = result.Value })
            : ToHttpResult(context, Result.Failure(result.Error));
    }

    private static IResult ToHttpResult(HttpContext context, Result result)
    {
        if (result.IsSuccess)
        {
            return Results.Ok();
        }

        return result.Error.Code switch
        {
            "identity.invalid_refresh_token" => ApiErrorHttpResults.FromError(context, StatusCodes.Status401Unauthorized, result.Error),
            "identity.deletion_request_not_found" => ApiErrorHttpResults.FromError(context, StatusCodes.Status404NotFound, result.Error),
            "identity.unknown_session" => ApiErrorHttpResults.FromError(context, StatusCodes.Status409Conflict, result.Error),
            "shared.forbidden" => ApiErrorHttpResults.Forbidden(context, result.Error.Message),
            _ => ApiErrorHttpResults.FromError(context, StatusCodes.Status400BadRequest, result.Error)
        };
    }
}

/// <summary>
/// Yeni kullanıcı oluşturmak için kimlik, iletişim ve rol bilgilerini taşır.
/// </summary>
public sealed record RegisterUserRequest(
    string Email,
    string Password,
    string FirstName,
    string LastName,
    string? PhoneNumber,
    IReadOnlyCollection<UserRole> Roles, string? NoticeVersion = null, bool ShareWithTeacher = false, bool ShareWithParent = false, string Channel = "api");

/// <summary>
/// Bir kullanıcıya atanacak rolleri taşır (yönetici işlemi).
/// </summary>
public sealed record AssignRolesRequest(IReadOnlyCollection<UserRole> Roles);

/// <summary>
/// Kullanıcı girişi için e-posta, parola ve isteğe bağlı cihaz adını taşır.
/// </summary>
public sealed record LoginUserRequest(string Email, string Password, string? DeviceName);

/// <summary>
/// Süresi dolan erişim tokenını yenilemek için refresh token ve cihaz adını taşır.
/// </summary>
public sealed record RefreshTokenRequest(string RefreshToken, string? DeviceName);

/// <summary>
/// Kullanıcı oturumunu sonlandırmak için iptal edilecek refresh tokenı taşır.
/// </summary>
public sealed record LogoutRequest(string RefreshToken);

/// <summary>
/// Şifre sıfırlama akışını başlatmak için kullanıcının e-posta adresini taşır.
/// </summary>
public sealed record PasswordResetRequest(string Email);

/// <summary>
/// Şifre sıfırlama akışını tamamlamak için e-posta, doğrulama tokenı ve yeni parolayı taşır.
/// </summary>
public sealed record PasswordResetConfirmRequest(string Email, string Token, string NewPassword);

/// <summary>
/// E-posta doğrulama akışını başlatmak için kullanıcının e-posta adresini taşır.
/// </summary>
public sealed record EmailVerificationRequest(string Email);

/// <summary>
/// E-posta doğrulama akışını tamamlamak için e-posta ve doğrulama tokenını taşır.
/// </summary>
public sealed record EmailVerificationConfirmRequest(string Email, string Token);

public sealed record ConsentRequest(string DocumentType, string Purpose, string Version, string Decision, string Channel = "api", Guid? UserId = null);

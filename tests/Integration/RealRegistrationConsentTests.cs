using Npgsql;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using EgitimUssu.Shared.Infrastructure.Messaging;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Identity.Domain;
using EgitimUssu.Modules.Identity.Infrastructure;
using EgitimUssu.Shared.Contracts;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealRegistrationConsentTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Registration_Without_Optional_Consent_Succeeds_And_Notice_Is_Not_A_Grant()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>(); using var client = Client(app);
        var user = await Register(client);
        var rows = await Json(await client.GetAsync("/api/identity/consents"));
        var notice = Assert.Single(rows.EnumerateArray()); Assert.Equal("acknowledged", notice.GetProperty("decision").GetString()); Assert.Equal(ConsentDocuments.Notice, notice.GetProperty("documentType").GetString());
        await using var scope = app.Services.CreateAsyncScope(); var consent = await scope.ServiceProvider.GetRequiredService<IUserConsentDirectory>().GetStudyAsync(user, default); Assert.False(consent.Teacher); Assert.False(consent.Parent);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/identity/consents", new { documentType = "study_sharing", purpose = "study_teacher", version = "unknown", decision = "granted" })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.GetAsync($"/api/identity/consents?userId={Guid.NewGuid()}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await client.PostAsJsonAsync("/api/identity/consents", new { userId = Guid.NewGuid(), documentType = "study_sharing", purpose = "study_teacher", version = ConsentDocuments.Version, decision = "granted" })).StatusCode);
        var grant = await Json(await client.PostAsJsonAsync("/api/identity/consents", new { documentType = "study_sharing", purpose = "study_teacher", version = ConsentDocuments.Version, decision = "granted", channel = "mobile" }));
        Assert.Equal("granted", grant.GetProperty("decision").GetString());
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/identity/consents", new { documentType = "privacy_notice", purpose = "account_notice", version = ConsentDocuments.Version, decision = "granted" })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PostAsJsonAsync("/api/identity/consents", new { documentType = "study_sharing", purpose = "study_parent", version = ConsentDocuments.Version, decision = "granted", channel = "forged" })).StatusCode);
    }

    [SkippableFact]
    public async Task Registration_Consent_And_Mail_Roll_Back_Together()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture);
        var failure = new ConsentFailure(); await using var app = new WebApplicationFactory<Program>().WithWebHostBuilder(b => b.ConfigureServices(s => s.ConfigureDbContext<IdentityDbContext>((_, o) => o.AddInterceptors(failure))));
        using var client = Client(app); var email = $"rollback-{Guid.NewGuid():N}@test.com"; failure.Enabled = true;
        Assert.Equal(HttpStatusCode.InternalServerError, (await client.PostAsJsonAsync("/api/identity/register", Payload(email, true))).StatusCode);
        failure.Enabled = false; await using var scope = app.Services.CreateAsyncScope(); var db = scope.ServiceProvider.GetRequiredService<IdentityDbContext>();
        Assert.False(await db.UserAccounts.AnyAsync(u => u.Email == email));
        Assert.False(await db.OutgoingEmails.AnyAsync(e => e.ToEmail == email));
        await Register(client, email, true); var rows = await Json(await client.GetAsync("/api/identity/consents")); Assert.Equal(2, rows.GetArrayLength());
    }

    [SkippableFact]
    public async Task Concurrent_Normalized_Email_Returns_One_Account_And_Duplicate_Instead_Of_500()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture);
        var race = new RegistrationBarrier(); await using var app = new WebApplicationFactory<Program>().WithWebHostBuilder(b => b.ConfigureServices(s => s.ConfigureDbContext<IdentityDbContext>((_, o) => o.AddInterceptors(race))));
        using var a = Client(app); using var b = Client(app); var email = $"race-{Guid.NewGuid():N}@test.com"; race.Enabled = true;
        var replies = await Task.WhenAll(a.PostAsJsonAsync("/api/identity/register", Payload(email)), b.PostAsJsonAsync("/api/identity/register", Payload(email.ToUpperInvariant())));
        Assert.Single(replies, r => r.StatusCode == HttpStatusCode.OK); Assert.Single(replies, r => r.StatusCode == HttpStatusCode.Conflict);
        Assert.Contains("identity.duplicate_email", await replies.Single(r => r.StatusCode == HttpStatusCode.Conflict).Content.ReadAsStringAsync());
        await using var scope = app.Services.CreateAsyncScope(); var db = scope.ServiceProvider.GetRequiredService<IdentityDbContext>(); var user = await db.UserAccounts.SingleAsync(u => u.NormalizedEmail == email.ToUpperInvariant()); Assert.Single(await db.ConsentRecords.Where(c => c.UserId == user.Id).ToArrayAsync());
    }

    [SkippableFact]
    public async Task Consent_Migration_Up_Down_Up_Preserves_Existing_Accounts_Without_Inventing_Consent()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        var name="consent_"+Guid.NewGuid().ToString("N");
        await using var admin=new NpgsqlConnection(fixture.PostgresConnectionString);await admin.OpenAsync();
        await using(var create=new NpgsqlCommand($"CREATE DATABASE {name}",admin))await create.ExecuteNonQueryAsync();
        try{
            var cs=new NpgsqlConnectionStringBuilder(fixture.PostgresConnectionString){Database=name,Pooling=false}.ConnectionString;
            await using var db=new IdentityDbContext(new DbContextOptionsBuilder<IdentityDbContext>().UseNpgsql(cs).Options,new NoOpDomainEventMapper());
            var migrations=db.Database.GetMigrations().ToArray();var index=Array.FindIndex(migrations,m=>m.EndsWith("_AddConsentRecords",StringComparison.Ordinal));Assert.True(index>0);
            var migrator=db.GetService<IMigrator>();await migrator.MigrateAsync(migrations[index-1]);
            var id=Guid.NewGuid();
            await db.Database.ExecuteSqlInterpolatedAsync($"INSERT INTO identity.user_accounts (\"Id\",\"Email\",\"NormalizedEmail\",\"PasswordHash\",\"FirstName\",\"LastName\",\"Status\",\"IsEmailConfirmed\",\"IsProfileVerified\",\"CreatedOnUtc\",\"UpdatedOnUtc\") VALUES ({id},'old@test.com','OLD@TEST.COM','hash','Old','User','Active',false,false,{DateTime.UtcNow},{DateTime.UtcNow})");
            await migrator.MigrateAsync();Assert.Empty(await db.ConsentRecords.ToArrayAsync());
            db.ConsentRecords.Add(new ConsentRecord(Guid.NewGuid(),id,ConsentDocuments.Notice,ConsentDocuments.Account,ConsentDocuments.Version,"acknowledged","mobile",DateTime.UtcNow));await db.SaveChangesAsync();
            Assert.True((await db.ConsentRecords.AsNoTracking().SingleAsync()).Sequence>0);
            await migrator.MigrateAsync(migrations[index-1]);await migrator.MigrateAsync();Assert.Empty(await db.ConsentRecords.AsNoTracking().ToArrayAsync());Assert.Equal(id,(await db.UserAccounts.AsNoTracking().SingleAsync()).Id);
        }finally{await using var drop=new NpgsqlCommand($"DROP DATABASE {name} WITH (FORCE)",admin);await drop.ExecuteNonQueryAsync();}
    }

    [SkippableTheory]
    [InlineData(2)] [InlineData(3)] [InlineData(4)]
    public async Task Real_Account_Deletion_Retry_Cancel_And_Reopen_Preserve_Server_Dates(int role)
    {
        Skip.IfNot(fixture.Available,"Docker gerekli.");using var env=RealInfrastructure.Use(fixture);await using var app=new WebApplicationFactory<Program>();using var client=Client(app);
        var registered=await Json(await client.PostAsJsonAsync("/api/identity/register",new {email=$"account-{Guid.NewGuid():N}@test.com",password="Passw0rd!",firstName="Hesap",lastName="Test",roles=new[]{role},noticeVersion=ConsentDocuments.Version}));
        client.DefaultRequestHeaders.Authorization=new AuthenticationHeaderValue("Bearer",registered.GetProperty("accessToken").GetString());
        var me=await Json(await client.GetAsync("/api/identity/me"));Assert.Equal("Hesap Test",me.GetProperty("fullName").GetString());Assert.True(me.GetProperty("createdOnUtc").GetDateTime()<=DateTime.UtcNow);
        Assert.Single((await Json(await client.GetAsync("/api/identity/sessions"))).EnumerateArray());
        const string path="/api/identity/account/deletion-request";
        var requests=await Task.WhenAll(client.PostAsync(path,null),client.PostAsync(path,null));var a=await Json(requests[0]);var b=await Json(requests[1]);Assert.Equal(a.GetProperty("scheduledForUtc").GetDateTime(),b.GetProperty("scheduledForUtc").GetDateTime());Assert.Equal(TimeSpan.FromDays(30),a.GetProperty("scheduledForUtc").GetDateTime()-a.GetProperty("requestedOnUtc").GetDateTime());
        Assert.True((await Json(await client.GetAsync(path))).GetProperty("pending").GetBoolean());Assert.Equal(HttpStatusCode.OK,(await client.DeleteAsync(path)).StatusCode);Assert.False((await Json(await client.GetAsync(path))).GetProperty("pending").GetBoolean());Assert.True((await Json(await client.PostAsync(path,null))).GetProperty("pending").GetBoolean());
        Assert.Equal(HttpStatusCode.OK,(await client.DeleteAsync(path)).StatusCode);
    }

    internal static object Payload(string email, bool teacher = false) => new { email, password = "Passw0rd!", firstName = "Rıza", lastName = "Test", roles = new[] { 3 }, noticeVersion = ConsentDocuments.Version, shareWithTeacher = teacher, shareWithParent = false, channel = "mobile" };
    private static int _ip;
    internal static HttpClient Client(WebApplicationFactory<Program> app) { var c = app.CreateClient(); c.DefaultRequestHeaders.Add("X-Forwarded-For", $"10.219.1.{Interlocked.Increment(ref _ip)}"); return c; }
    internal static async Task<Guid> Register(HttpClient client, string? email = null, bool teacher = false)
    { var j = await Json(await client.PostAsJsonAsync("/api/identity/register", Payload(email ?? $"consent-{Guid.NewGuid():N}@test.com", teacher))); client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", j.GetProperty("accessToken").GetString()); return j.GetProperty("userId").GetGuid(); }
    internal static async Task<JsonElement> Json(HttpResponseMessage response)
    { var body = await response.Content.ReadAsStringAsync(); Assert.True(response.StatusCode == HttpStatusCode.OK, $"{(int)response.StatusCode}: {body}"); using var doc = JsonDocument.Parse(body); return doc.RootElement.Clone(); }
    private sealed class ConsentFailure : SaveChangesInterceptor
    {
        public bool Enabled;
        public override ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData data, InterceptionResult<int> result, CancellationToken ct = default)
        { if (Enabled && data.Context!.ChangeTracker.Entries<ConsentRecord>().Any(e => e.State == EntityState.Added)) throw new InvalidOperationException("Consent failure"); return base.SavingChangesAsync(data, result, ct); }
    }
    private sealed class RegistrationBarrier : SaveChangesInterceptor
    {
        public bool Enabled; private int _arrived; private readonly TaskCompletionSource _ready = new(TaskCreationOptions.RunContinuationsAsynchronously);
        public override async ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData data, InterceptionResult<int> result, CancellationToken ct = default)
        { if (Enabled && data.Context!.ChangeTracker.Entries<UserAccount>().Any(e => e.State == EntityState.Added)) { if (Interlocked.Increment(ref _arrived) == 2) _ready.TrySetResult(); await _ready.Task.WaitAsync(TimeSpan.FromSeconds(15), ct); } return result; }
    }
}

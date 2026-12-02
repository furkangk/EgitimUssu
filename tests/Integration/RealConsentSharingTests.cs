using System.Net;
using System.Net.Http.Json;
using EgitimUssu.Modules.Settings.Infrastructure;
using EgitimUssu.Shared.Contracts;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.Extensions.DependencyInjection;
using static EgitimUssu.Tests.Integration.RealRegistrationConsentTests;
namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealConsentSharingTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Missing_Settings_And_Legacy_Flags_Are_Closed_Grant_And_Withdrawal_Control_Reads()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>(); using var client = Client(app); var id = await Register(client);
        Assert.False((await Privacy(app, id)).ShareStudyDataWithTeacher);
        var path = $"/api/settings/users/{id}/study-sharing";
        Assert.Equal(HttpStatusCode.BadRequest, (await client.PutAsJsonAsync(path, new { shareWithTeacher = true, shareWithParent=true,shareTestsWithTeacher=false,shareTestsWithParent=false, consentVersion = "unknown" })).StatusCode);
        await Json(await client.PutAsJsonAsync(path, new { shareWithTeacher = true, shareWithParent=false,shareTestsWithTeacher=false,shareTestsWithParent=false, consentVersion = ConsentDocuments.Version }));
        Assert.True((await Privacy(app, id)).ShareStudyDataWithTeacher); Assert.False((await Privacy(app, id)).ShareStudyDataWithParent);
        await Json(await client.PostAsJsonAsync("/api/identity/consents", new { documentType = "study_sharing", purpose = "study_teacher", version = ConsentDocuments.Version, decision = "withdrawn" }));
        Assert.False((await Privacy(app, id)).ShareStudyDataWithTeacher);
        var settings = await Json(await client.GetAsync($"/api/settings/users/{id}")); Assert.False(settings.GetProperty("shareStudyDataWithTeacher").GetBoolean());
        await using var scope = app.Services.CreateAsyncScope(); var db = scope.ServiceProvider.GetRequiredService<SettingsDbContext>(); var row = await db.UserSettings.SingleAsync(s => s.UserId == id); row.SetStudySharing(true, true, true, true, DateTime.UtcNow); await db.SaveChangesAsync();
        Assert.False((await Privacy(app, id)).ShareStudyDataWithParent);
    }
    [SkippableFact]
    public async Task Withdrawal_Closes_Access_Even_If_Settings_Write_Fails_Then_Retry_Converges()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture); var failure = new SettingsFailure(); await using var app = new WebApplicationFactory<Program>().WithWebHostBuilder(b => b.ConfigureServices(s => s.ConfigureDbContext<SettingsDbContext>((_, o) => o.AddInterceptors(failure)))); using var client = Client(app); var id = await Register(client); var path = $"/api/settings/users/{id}/study-sharing";
        await Json(await client.PutAsJsonAsync(path, new { shareWithTeacher = true, shareWithParent=true,shareTestsWithTeacher=false,shareTestsWithParent=false, consentVersion = ConsentDocuments.Version }));
        failure.Enabled = true;
        Assert.Equal(HttpStatusCode.InternalServerError, (await client.PutAsJsonAsync(path, new { shareWithTeacher = false, shareWithParent=false,shareTestsWithTeacher=false,shareTestsWithParent=false, consentVersion = ConsentDocuments.Version })).StatusCode);
        var privacy = await Privacy(app, id); Assert.False(privacy.ShareStudyDataWithTeacher); Assert.False(privacy.ShareStudyDataWithParent);
        failure.Enabled = false; await Json(await client.PutAsJsonAsync(path, new { shareWithTeacher = false, shareWithParent=false,shareTestsWithTeacher=false,shareTestsWithParent=false, consentVersion = ConsentDocuments.Version }));
        Assert.False((await Privacy(app, id)).ShareStudyDataWithTeacher);
    }
    [SkippableFact]
    public async Task Late_Settings_Grant_Cannot_Reopen_A_Subsequent_Withdrawal()
    {
        Skip.IfNot(fixture.Available,"Docker gerekli.");using var env=RealInfrastructure.Use(fixture);
        var barrier=new SettingsBarrier();await using var app=new WebApplicationFactory<Program>().WithWebHostBuilder(b=>b.ConfigureServices(s=>s.ConfigureDbContext<SettingsDbContext>((_,o)=>o.AddInterceptors(barrier))));using var client=Client(app);var id=await Register(client);
        barrier.Enabled=true;
        var pending=client.PutAsJsonAsync($"/api/settings/users/{id}/study-sharing",new {shareWithTeacher=true,shareWithParent=false,shareTestsWithTeacher=false,shareTestsWithParent=false,consentVersion=ConsentDocuments.Version});
        await barrier.Entered.Task.WaitAsync(TimeSpan.FromSeconds(15));
        await Json(await client.PostAsJsonAsync("/api/identity/consents",new {documentType="study_sharing",purpose="study_teacher",version=ConsentDocuments.Version,decision="withdrawn"}));
        barrier.Resume.TrySetResult();await Json(await pending);
        Assert.False((await Privacy(app,id)).ShareStudyDataWithTeacher);
        Assert.False((await Json(await client.GetAsync($"/api/settings/users/{id}"))).GetProperty("shareStudyDataWithTeacher").GetBoolean());
    }
    [SkippableFact]
    public async Task Put_Missing_TestFlag_Returns400()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>(); using var client = Client(app); var id = await Register(client);
        var response = await client.PutAsJsonAsync($"/api/settings/users/{id}/study-sharing", new { shareWithTeacher = true, shareWithParent = true, shareTestsWithTeacher = true, consentVersion = ConsentDocuments.Version });
        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
        Assert.Contains("settings.invalid_request", await response.Content.ReadAsStringAsync());
        var settings = await Json(await client.GetAsync($"/api/settings/users/{id}"));
        Assert.False(settings.GetProperty("shareStudyDataWithTeacher").GetBoolean());
        Assert.False(settings.GetProperty("shareTestsWithTeacher").GetBoolean());
    }
    [SkippableFact]
    public async Task Get_Returns_Four_Flags_And_No_PrivacyLevel()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>(); using var client = Client(app); var id = await Register(client);
        var empty = await Json(await client.GetAsync($"/api/settings/users/{id}"));
        foreach (var name in new[] { "shareStudyDataWithTeacher", "shareStudyDataWithParent", "shareTestsWithTeacher", "shareTestsWithParent" }) Assert.False(empty.GetProperty(name).GetBoolean());
        await Json(await client.PutAsJsonAsync($"/api/settings/users/{id}/study-sharing", new { shareWithTeacher = false, shareWithParent = true, shareTestsWithTeacher = true, shareTestsWithParent = false, consentVersion = ConsentDocuments.Version }));
        var settings = await Json(await client.GetAsync($"/api/settings/users/{id}"));
        Assert.False(settings.TryGetProperty("privacyLevel", out _));
        Assert.False(settings.GetProperty("shareStudyDataWithTeacher").GetBoolean());
        Assert.True(settings.GetProperty("shareStudyDataWithParent").GetBoolean());
        Assert.True(settings.GetProperty("shareTestsWithTeacher").GetBoolean());
        Assert.False(settings.GetProperty("shareTestsWithParent").GetBoolean());
        var privacy = await Privacy(app, id);
        Assert.True(privacy.ShareTestsWithTeacher); Assert.False(privacy.ShareTestsWithParent); Assert.True(privacy.ShareStudyDataWithParent);
    }
    [SkippableFact]
    public async Task Legacy_Study_Sharing_Endpoint_Is_Gone()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli."); using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>(); using var client = Client(app); var id = await Register(client);
        var path = $"/api/study/students/{id}/sharing";
        Assert.Equal(HttpStatusCode.NotFound, (await client.GetAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.NotFound, (await client.PutAsJsonAsync(path, new { shareStudyWithParent = true, shareTestsWithParent = true, shareStudyWithTeacher = true, shareTestsWithTeacher = true })).StatusCode);
    }
    private sealed class SettingsBarrier:SaveChangesInterceptor
    {
        public bool Enabled;public TaskCompletionSource Entered{get;}=new(TaskCreationOptions.RunContinuationsAsynchronously);public TaskCompletionSource Resume{get;}=new(TaskCreationOptions.RunContinuationsAsynchronously);
        public override async ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData data,InterceptionResult<int> result,CancellationToken ct=default){if(Enabled){Entered.TrySetResult();await Resume.Task.WaitAsync(TimeSpan.FromSeconds(15),ct);}return result;}
    }
    private static async Task<StudentPrivacy> Privacy(WebApplicationFactory<Program> app, Guid id) { await using var s = app.Services.CreateAsyncScope(); return await s.ServiceProvider.GetRequiredService<IStudentPrivacyDirectory>().GetForUserAsync(id, default); }
    private sealed class SettingsFailure : SaveChangesInterceptor
    {
        public bool Enabled;
        public override ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData data, InterceptionResult<int> result, CancellationToken ct = default) { if (Enabled) throw new InvalidOperationException("Settings unavailable"); return base.SavingChangesAsync(data, result, ct); }
    }
}

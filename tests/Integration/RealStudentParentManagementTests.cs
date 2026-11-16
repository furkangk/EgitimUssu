using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Npgsql;
using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Students.Infrastructure;
using EgitimUssu.Shared.Infrastructure.Messaging;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealStudentParentManagementTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Owner_Lists_Approves_Rejects_And_Revokes_Parents_With_Different_Profile_And_User_Ids()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var student = NewClient(factory, "10.222.1.1");
        var parent = NewClient(factory, "10.222.1.2");
        var foreign = NewClient(factory, "10.222.1.3");
        var teacher = NewClient(factory, "10.222.1.4");
        var user = await RegisterAsync(student, 3, "Student");
        var parentUser = await RegisterAsync(parent, 4, "Parent");
        await RegisterAsync(foreign, 3, "Foreign");
        await RegisterAsync(teacher, 2, "Teacher");
        var created = await CreateProfileAsync(student, user, null, null, 2);
        created.EnsureSuccessStatusCode();
        var id = (await created.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        Assert.NotEqual(user, id);
        (await parent.PostAsJsonAsync("/api/parents/profiles", new { userId = parentUser, fullName = "Veli Adi" })).EnsureSuccessStatusCode();
        await Drain(factory);
        (await student.PostAsJsonAsync($"/api/students/profiles/{id}/link-parent", new { parentUserId = parentUser })).EnsureSuccessStatusCode();
        var path = $"/api/parents/students/{id}/links";
        var response = await student.GetAsync(path);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var link = (await response.Content.ReadFromJsonAsync<JsonElement>()).EnumerateArray().Single();
        Assert.Equal("Pending", link.GetProperty("status").GetString());
        Assert.Equal("Veli Adi", link.GetProperty("parentDisplayName").GetString());
        foreach (var denied in new[] { foreign, parent, teacher })
            Assert.Equal(HttpStatusCode.Forbidden, (await denied.GetAsync(path)).StatusCode);
        var linkId = link.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.PostAsync($"/api/parents/children/{linkId}/approve", null)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await student.PostAsync($"/api/parents/children/{linkId}/approve", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await student.PostAsync($"/api/parents/children/{linkId}/approve", null)).StatusCode);
        var dashboard = $"/api/parents/{parentUser}/children/{id}/dashboard";
        Assert.Equal(HttpStatusCode.OK, (await parent.GetAsync(dashboard)).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await student.PostAsync($"/api/parents/children/{linkId}/revoke", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await parent.GetAsync(dashboard)).StatusCode);
        var history = await student.GetFromJsonAsync<JsonElement>(path);
        Assert.Equal("Revoked", history[0].GetProperty("status").GetString());
        (await student.PostAsJsonAsync($"/api/students/profiles/{id}/link-parent", new { parentUserId = parentUser })).EnsureSuccessStatusCode();
        var pending = (await student.GetFromJsonAsync<JsonElement>(path)).EnumerateArray().Single(x => x.GetProperty("status").GetString() == "Pending");
        Assert.Equal(HttpStatusCode.OK, (await student.PostAsync($"/api/parents/children/{pending.GetProperty("id").GetGuid()}/reject", null)).StatusCode);
    }

    [SkippableFact]
    public async Task Teacherless_Owner_Creates_Single_Use_Parent_Code_And_Updates_Only_Own_Profile_Fields()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var student = NewClient(factory, "10.222.2.1");
        var parent = NewClient(factory, "10.222.2.2");
        var foreign = NewClient(factory, "10.222.2.3");
        var teacher = NewClient(factory, "10.222.2.4");
        var user = await RegisterAsync(student, 3, "Student");
        await RegisterAsync(parent, 4, "Parent");
        await RegisterAsync(foreign, 3, "Foreign");
        await RegisterAsync(teacher, 2, "Teacher");
        var created = await CreateProfileAsync(student, user, null, null, 2);
        created.EnsureSuccessStatusCode();
        var id = (await created.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("id").GetGuid();
        var invitePath = $"/api/students/profiles/{id}/self-parent-invite";
        var response = await student.PostAsync(invitePath, null);
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var invite = await response.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal(8, invite.GetProperty("inviteCode").GetString()!.Length);
        Assert.True(invite.GetProperty("expiresOnUtc").GetDateTime() > DateTime.UtcNow.AddDays(6));
        foreach (var denied in new[] { foreign, parent, teacher })
            Assert.Equal(HttpStatusCode.Forbidden, (await denied.PostAsync(invitePath, null)).StatusCode);
        var claim = new { inviteCode = invite.GetProperty("inviteCode").GetString() };
        Assert.Equal(HttpStatusCode.OK, (await parent.PostAsJsonAsync("/api/parents/children/claim-invite", claim)).StatusCode);
        Assert.False((await parent.PostAsJsonAsync("/api/parents/children/claim-invite", claim)).IsSuccessStatusCode);
        await using (var scope = factory.Services.CreateAsyncScope())
        {
            var db = scope.ServiceProvider.GetRequiredService<StudentsDbContext>();
            var profile = await db.StudentProfiles.SingleAsync(p => p.Id == id);
            profile.Update(profile.FullName, profile.GradeLevel, null, null, null, "Teacher note", false, DateTime.UtcNow);
            await db.SaveChangesAsync();
        }
        var patch = new { fullName = "Yeni Ad", gradeLevel = "9", contactEmail = "new@test.com", contactPhone = "555", goalSummary = "Hedef", targetExam = 1, dateOfBirth = "2010-01-02", levelNotes = "Overwrite", isActive = true, subjects = new[] { new { subject = "Fake" } }, userId = Guid.NewGuid() };
        var editPath = $"/api/students/profiles/{id}/self";
        foreach (var denied in new[] { foreign, parent, teacher })
            Assert.Equal(HttpStatusCode.Forbidden, (await denied.PatchAsJsonAsync(editPath, patch)).StatusCode);
        var edited = await student.PatchAsJsonAsync(editPath, patch);
        Assert.Equal(HttpStatusCode.OK, edited.StatusCode);
        var result = await edited.Content.ReadFromJsonAsync<JsonElement>();
        Assert.Equal("Yeni Ad", result.GetProperty("fullName").GetString());
        Assert.Equal("Teacher note", result.GetProperty("levelNotes").GetString());
        Assert.False(result.GetProperty("isActive").GetBoolean());
        Assert.Equal(user, result.GetProperty("userId").GetGuid());
        Assert.Empty(result.GetProperty("subjects").EnumerateArray());
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PatchAsJsonAsync(editPath, new { fullName = "", gradeLevel = "9" })).StatusCode);
    }


    [SkippableFact]
    public async Task Issuer_Migration_Preserves_Old_Code_Up_Down_Up_And_Anonymizer_Finds_Issuer()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        await using var scope = factory.Services.CreateAsyncScope();
        var database = "p21_issuer_" + Guid.NewGuid().ToString("N");
        await using var admin = new NpgsqlConnection(fixture.PostgresConnectionString);
        await admin.OpenAsync();
        await using (var create = new NpgsqlCommand($"CREATE DATABASE {database}", admin)) await create.ExecuteNonQueryAsync();
        try
        {
            var cs = new NpgsqlConnectionStringBuilder(fixture.PostgresConnectionString) { Database = database };
            var options = new DbContextOptionsBuilder<StudentsDbContext>().UseNpgsql(cs.ConnectionString,
                o => o.MigrationsHistoryTable("__EFMigrationsHistory", "students")).Options;
            await using var db = new StudentsDbContext(options, scope.ServiceProvider.GetRequiredService<IDomainEventMapper>());
            var migrator = db.GetService<IMigrator>();
            var migrations = db.Database.GetMigrations().ToArray();
            var previous = migrations[^2];
            await migrator.MigrateAsync(previous);
            var issuer = Guid.NewGuid(); var id = Guid.NewGuid(); var student = Guid.NewGuid();
            await db.Database.ExecuteSqlInterpolatedAsync($"""
                INSERT INTO students.student_parent_invites ("Id", "StudentId", "TeacherUserId", "InviteCode", "ChildDisplayName", "Status", "CreatedOnUtc", "ExpiresOnUtc")
                VALUES ({id}, {student}, {issuer}, 'ABCD2345', 'Legacy child', 'Pending', {DateTime.UtcNow}, {DateTime.UtcNow.AddDays(7)})
                """);
            await migrator.MigrateAsync();
            var row = await db.StudentParentInvites.AsNoTracking().SingleAsync();
            Assert.Equal(issuer, row.InviterUserId); Assert.Equal("ABCD2345", row.InviteCode);
            await migrator.MigrateAsync(previous);
            await migrator.MigrateAsync();
            row = await db.StudentParentInvites.AsNoTracking().SingleAsync();
            Assert.Equal(issuer, row.InviterUserId); Assert.Equal("ABCD2345", row.InviteCode);
            var anonymizer = new StudentsPersonalDataAnonymizer(db, scope.ServiceProvider.GetRequiredService<IClock>());
            Assert.Equal(1, await anonymizer.AnonymizeAsync(new PersonalDataSubject(issuer, []), default));
            Assert.Null((await db.StudentParentInvites.AsNoTracking().SingleAsync()).ChildDisplayName);
        }
        finally
        {
            NpgsqlConnection.ClearAllPools();
            await using var drop = new NpgsqlCommand($"DROP DATABASE {database} WITH (FORCE)", admin);
            await drop.ExecuteNonQueryAsync();
        }
    }

    private static async Task Drain(WebApplicationFactory<Program> factory)
    {
        for (var i = 0; i < 30; i++)
        {
            await using var scope = factory.Services.CreateAsyncScope();
            if (await scope.ServiceProvider.GetRequiredService<IOutboxProcessor>().DispatchPendingAsync() == 0) return;
        }
    }
    private static HttpClient NewClient(WebApplicationFactory<Program> factory, string forwardedFor)
    {
        var client = factory.CreateClient();
        client.DefaultRequestHeaders.Add("X-Forwarded-For", forwardedFor);
        return client;
    }

    private static async Task<Guid> RegisterAsync(HttpClient client, int role, string label)
    {
        var register = await client.PostAsJsonAsync("/api/identity/register", new
        {
            email = $"davet-{Guid.NewGuid():N}@test.com",
            password = "Passw0rd!",
            firstName = label,
            lastName = "Test",
            phoneNumber = (string?)null,
            roles = new[] { role },
        });
        Assert.Equal(HttpStatusCode.OK, register.StatusCode);

        using var payload = JsonDocument.Parse(await register.Content.ReadAsStringAsync());
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer", payload.RootElement.GetProperty("accessToken").GetString());
        return payload.RootElement.GetProperty("userId").GetGuid();
    }

    private static Task<HttpResponseMessage> CreateProfileAsync(
        HttpClient client, Guid? userId, Guid? createdByTeacherUserId, Guid? parentUserId, int origin)
        => client.PostAsJsonAsync("/api/students/profiles", new
        {
            userId,
            createdByTeacherUserId,
            parentUserId,
            fullName = "Kural Ogrencisi",
            gradeLevel = "8. Sınıf",
            contactEmail = (string?)null,
            contactPhone = (string?)null,
            goalSummary = (string?)null,
            levelNotes = (string?)null,
            origin,
            subjects = Array.Empty<object>(),
        });

}

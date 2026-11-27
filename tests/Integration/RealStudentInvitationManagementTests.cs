using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Students.Domain;
using EgitimUssu.Modules.Students.Infrastructure;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealStudentInvitationManagementTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Student_Invite_Returns_Code_Renews_Cancels_And_Claims_Only_Once()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infrastructure = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var teacher = NewClient(factory, "10.221.1.1");
        var student = NewClient(factory, "10.221.1.2");
        var foreign = NewClient(factory, "10.221.1.3");
        var teacherId = await RegisterAsync(teacher, 2, "Teacher");
        await RegisterAsync(student, 3, "Student");
        await RegisterAsync(foreign, 2, "Foreign");
        var id = await ReadIdAsync(await CreateProfileAsync(teacher, null, teacherId, null, 1));
        var path = $"/api/students/teachers/{teacherId}/students/{id}/invite";
        var listPath = $"/api/students/teachers/{teacherId}/invitations";
        var first = await Invite(teacher, path);
        Assert.Equal(id, first.GetProperty("studentId").GetGuid());
        Assert.True(first.GetProperty("expiresOnUtc").GetDateTime() > DateTime.UtcNow.AddDays(6));
        var code = first.GetProperty("inviteCode").GetString();
        Assert.Equal(8, code!.Length);
        var second = await Invite(teacher, path);
        Assert.NotEqual(code, second.GetProperty("inviteCode").GetString());
        Assert.False((await student.PostAsJsonAsync("/api/students/links/claim", new { inviteCode = code })).IsSuccessStatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.GetAsync(listPath)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync(listPath)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.PostAsJsonAsync(path, new { })).StatusCode);
        var listed = await teacher.GetFromJsonAsync<JsonElement>(listPath);
        Assert.Single(listed.EnumerateArray());
        var cancelPath = $"/api/students/links/{first.GetProperty("linkId").GetGuid()}/cancel-invite";
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.PostAsJsonAsync(cancelPath, new { })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsJsonAsync(cancelPath, new { })).StatusCode);
        Assert.False((await student.PostAsJsonAsync("/api/students/links/claim", new { inviteCode = second.GetProperty("inviteCode").GetString() })).IsSuccessStatusCode);
        var third = await Invite(teacher, path);
        var claim = new { inviteCode = third.GetProperty("inviteCode").GetString() };
        Assert.Equal(HttpStatusCode.NoContent, (await student.PostAsJsonAsync("/api/students/links/claim", claim)).StatusCode);
        Assert.False((await student.PostAsJsonAsync("/api/students/links/claim", claim)).IsSuccessStatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await teacher.PostAsJsonAsync(cancelPath, new { })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsJsonAsync($"/api/students/teachers/{teacherId}/students/{id}/archive", new { })).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.PostAsJsonAsync(path, new { })).StatusCode);
    }

    [SkippableFact]
    public async Task Parent_Renewal_Invalidates_Previous_Code_And_Cancel_Races_With_Claim()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infrastructure = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var teacher = NewClient(factory, "10.221.2.1");
        var parent = NewClient(factory, "10.221.2.2");
        var foreign = NewClient(factory, "10.221.2.3");
        var teacherId = await RegisterAsync(teacher, 2, "Teacher");
        await RegisterAsync(parent, 4, "Parent");
        await RegisterAsync(foreign, 2, "Foreign");
        var id = await ReadIdAsync(await CreateProfileAsync(teacher, null, teacherId, null, 1));
        var path = $"/api/students/profiles/{id}/parent-invite";
        var request = new { teacherUserId = teacherId, childDisplayName = "Child" };
        var firstResponse = await teacher.PostAsJsonAsync(path, request);
        Assert.Equal(HttpStatusCode.OK, firstResponse.StatusCode);
        var first = await firstResponse.Content.ReadFromJsonAsync<JsonElement>();
        Assert.True(first.GetProperty("expiresOnUtc").GetDateTime() > DateTime.UtcNow.AddDays(6));
        var secondResponse = await teacher.PostAsJsonAsync(path, request);
        Assert.Equal(HttpStatusCode.OK, secondResponse.StatusCode);
        var second = await secondResponse.Content.ReadFromJsonAsync<JsonElement>();
        Assert.False((await parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = first.GetProperty("inviteCode").GetString() })).IsSuccessStatusCode);
        var cancel = $"/api/students/parent-invites/{second.GetProperty("id").GetGuid()}/cancel";
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.PostAsJsonAsync(cancel, new { })).StatusCode);
        var results = await Task.WhenAll(
            teacher.PostAsJsonAsync(cancel, new { }),
            parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = second.GetProperty("inviteCode").GetString() }));
        Assert.Single(results, r => r.IsSuccessStatusCode);
        Assert.DoesNotContain(results, r => r.StatusCode == HttpStatusCode.InternalServerError);
        Assert.False((await parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = second.GetProperty("inviteCode").GetString() })).IsSuccessStatusCode);
    }

    [SkippableFact]
    public async Task Concurrent_Student_Claim_And_Cancel_Have_One_Winner()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infrastructure = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var teacher = NewClient(factory, "10.221.3.1");
        var teacherId = await RegisterAsync(teacher, 2, "Teacher");
        for (var round = 0; round < 3; round++)
        {
            var student = NewClient(factory, $"10.221.3.{round + 2}");
            await RegisterAsync(student, 3, "Student");
            var id = await ReadIdAsync(await CreateProfileAsync(teacher, null, teacherId, null, 1));
            var invite = await Invite(teacher, $"/api/students/teachers/{teacherId}/students/{id}/invite");
            var responses = await Task.WhenAll(
                teacher.PostAsJsonAsync($"/api/students/links/{invite.GetProperty("linkId").GetGuid()}/cancel-invite", new { }),
                student.PostAsJsonAsync("/api/students/links/claim", new { inviteCode = invite.GetProperty("inviteCode").GetString() }));
            Assert.Single(responses, r => r.IsSuccessStatusCode);
            Assert.DoesNotContain(responses, r => r.StatusCode == HttpStatusCode.InternalServerError);
        }
    }

    private static async Task<JsonElement> Invite(HttpClient teacher, string path)
    {
        var response = await teacher.PostAsJsonAsync(path, new { });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        return await response.Content.ReadFromJsonAsync<JsonElement>();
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

    private static Task<HttpResponseMessage> InviteAsync(HttpClient teacher, Guid teacherId, Guid studentId, Guid? target)
        => teacher.PostAsJsonAsync($"/api/students/teachers/{teacherId}/students/{studentId}/invite", new { targetUserId = target });

    private static async Task<Guid> ReadIdAsync(HttpResponseMessage response)
    {
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var document = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return document.RootElement.GetProperty("id").GetGuid();
    }

    private static async Task<string?> ReadCodeAsync(HttpResponseMessage response)
    {
        using var document = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return document.RootElement.GetProperty("code").GetString();
    }
}

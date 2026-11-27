using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Identity.Infrastructure;
using EgitimUssu.Shared.Contracts;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;
[Collection("containers")]
public sealed class RealConversationDisplayTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Names_Are_Relative_And_Revocation_Closes_Writing_Not_History()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        using var teacher = Client(factory, 1); using var student = Client(factory, 2); using var parent = Client(factory, 3); using var foreign = Client(factory, 4);
        var tid = await Register(teacher, 2, "Deniz"); var sid = await Register(student, 3, "Ada"); var pid = await Register(parent, 4, "Ece"); await Register(foreign, 4, "Yabanci");
        var child = await Profile(teacher, tid);
        await StudentLinkTestHelper.LinkStudentAccountAsync(factory, teacher, student, tid, child, sid);
        var studentChat = await Json(await teacher.PostAsJsonAsync("/api/messaging/conversations", new { counterpartUserId = sid, counterpartRole = "Student", studentId = child }));
        Assert.Equal("Deniz Test", studentChat.GetProperty("teacherDisplayName").GetString());
        Assert.Equal("Ada Test", studentChat.GetProperty("counterpartDisplayName").GetString());
        var studentInbox = await Json(await student.GetAsync("/api/messaging/conversations"));
        Assert.Equal("Deniz Test", Assert.Single(studentInbox.EnumerateArray()).GetProperty("counterpartDisplayName").GetString());
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.GetAsync($"/api/students/profiles/{child}/teachers")).StatusCode);
        var code = await Json(await teacher.PostAsJsonAsync($"/api/students/profiles/{child}/parent-invite", new { teacherUserId = tid, childDisplayName = "Ada" }));
        var link = await Json(await parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = code.GetProperty("inviteCode").GetString() }));
        var teachers = await Json(await parent.GetAsync($"/api/students/profiles/{child}/teachers"));
        Assert.Equal("Deniz Test", Assert.Single(teachers.EnumerateArray()).GetProperty("displayName").GetString());
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.GetAsync($"/api/students/profiles/{child}/teachers")).StatusCode);
        Assert.Single((await Json(await student.GetAsync($"/api/students/profiles/{child}/teachers"))).EnumerateArray());
        var chat = await Json(await parent.PostAsJsonAsync("/api/messaging/conversations", new { counterpartUserId = tid, counterpartRole = "Teacher", studentId = child }));
        var id = chat.GetProperty("id").GetGuid();
        foreach (var (client, name, role) in new[] { (teacher, "Ece Test", "Parent"), (parent, "Deniz Test", "Teacher") })
        {
            var row = (await Json(await client.GetAsync("/api/messaging/conversations"))).EnumerateArray().Single(x => x.GetProperty("id").GetGuid() == id);
            Assert.Equal(name, row.GetProperty("counterpartDisplayName").GetString()); Assert.Equal(role, row.GetProperty("counterpartRole").GetString());
        }
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.GetAsync($"/api/messaging/conversations/{id}")).StatusCode);
        var second = await Profile(teacher, tid);
        var secondCode = await Json(await teacher.PostAsJsonAsync($"/api/students/profiles/{second}/parent-invite", new { teacherUserId = tid, childDisplayName = "Bora" }));
        await Json(await parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = secondCode.GetProperty("inviteCode").GetString() }));
        var secondChat = await Json(await parent.PostAsJsonAsync("/api/messaging/conversations", new { counterpartUserId = tid, counterpartRole = "Teacher", studentId = second }));
        Assert.NotEqual(id, secondChat.GetProperty("id").GetGuid());
        Assert.Equal(HttpStatusCode.OK, (await parent.PostAsync($"/api/parents/children/{link.GetProperty("id").GetGuid()}/revoke", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await parent.GetAsync($"/api/students/profiles/{child}/teachers")).StatusCode);
        var ended = await Json(await parent.GetAsync($"/api/messaging/conversations/{id}")); Assert.True(ended.GetProperty("isReadOnly").GetBoolean());
        var denied = await parent.PostAsJsonAsync($"/api/messaging/conversations/{id}/messages", new { body = "yasak" });
        Assert.Equal(HttpStatusCode.Forbidden, denied.StatusCode); Assert.Equal("messaging.relationship_ended", (await denied.Content.ReadFromJsonAsync<JsonElement>()).GetProperty("code").GetString());
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsync($"/api/students/teachers/{tid}/students/{second}/archive", null)).StatusCode);
        Assert.Empty((await Json(await parent.GetAsync($"/api/students/profiles/{second}/teachers"))).EnumerateArray());
        Assert.True((await Json(await parent.GetAsync($"/api/messaging/conversations/{secondChat.GetProperty("id").GetGuid()}"))).GetProperty("isReadOnly").GetBoolean());
        var forbiddenOpen = await foreign.PostAsJsonAsync("/api/messaging/conversations", new { counterpartUserId = tid, counterpartRole = "Teacher", studentId = second });
        Assert.False(forbiddenOpen.IsSuccessStatusCode);
        await using var scope = factory.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<IdentityDbContext>(); var account = await db.UserAccounts.SingleAsync(x => x.Id == pid);
        account.Anonymize($"closed-{pid}@invalid.test", "unusable", DateTime.UtcNow); await db.SaveChangesAsync();
        var closed = await Json(await teacher.GetAsync($"/api/messaging/conversations/{id}")); Assert.Equal(JsonValueKind.Null, closed.GetProperty("counterpartDisplayName").ValueKind);
        Assert.DoesNotContain("email", closed.ToString(), StringComparison.OrdinalIgnoreCase);
        var names = await scope.ServiceProvider.GetRequiredService<IUserDisplayNameDirectory>().GetManyAsync([tid, sid, pid], default);
        Assert.Equal(2, names.Count); Assert.DoesNotContain(pid, names.Keys);
    }
    private static HttpClient Client(WebApplicationFactory<Program> f, int n) { var c=f.CreateClient();c.DefaultRequestHeaders.Add("X-Forwarded-For", $"10.218.0.{n}");return c; }
    private static async Task<Guid> Register(HttpClient c,int role,string name) { var j=await Json(await c.PostAsJsonAsync("/api/identity/register",new { email=$"display-{Guid.NewGuid():N}@test.com",password="Passw0rd!",firstName=name,lastName="Test",roles=new[]{role} }));c.DefaultRequestHeaders.Authorization=new AuthenticationHeaderValue("Bearer",j.GetProperty("accessToken").GetString());return j.GetProperty("userId").GetGuid(); }
    private static async Task<Guid> Profile(HttpClient c,Guid tid) => (await Json(await c.PostAsJsonAsync("/api/students/profiles",new { createdByTeacherUserId=tid,fullName="Cocuk",gradeLevel="8",origin=1,subjects=Array.Empty<object>() }))).GetProperty("id").GetGuid();
    private static async Task<JsonElement> Json(HttpResponseMessage r) { Assert.True(r.IsSuccessStatusCode, $"{r.StatusCode}: {await r.Content.ReadAsStringAsync()}");return await r.Content.ReadFromJsonAsync<JsonElement>(); }
}

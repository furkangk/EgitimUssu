using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Payments.Infrastructure;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealMobilePaymentReconciliationTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Parent_Reads_Only_Own_Declaration_After_Restart_And_Confirmation_Collects_Once()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); var teacherId = await Login(teacher, 2, "10.217.1.1");
        using var parent = app.CreateClient(); var parentId = await Login(parent, 4, "10.217.1.2");
        using var other = app.CreateClient(); await Login(other, 4, "10.217.1.3");
        using var stranger = app.CreateClient(); await Login(stranger, 4, "10.217.1.4");
        var student = await Student(teacher, teacherId);
        var link = await Link(teacher, teacherId, parent, student);
        await Link(teacher, teacherId, other, student);
        var payment = await Payment(teacher, teacherId, student, "EUR", 1500.25m);
        var path = $"/api/payments/records/{payment}/my-declaration";
        Assert.Equal(HttpStatusCode.Forbidden, (await stranger.GetAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.GetAsync(path)).StatusCode);
        Assert.Equal(JsonValueKind.Null, (await Json(await parent.GetAsync(path))).ValueKind);
        using var declare = await parent.PostAsJsonAsync($"/api/payments/records/{payment}/declare-paid", new { declaredAmount = 1500.25m, note = "Private parent note" });
        Assert.Equal(HttpStatusCode.OK, declare.StatusCode);
        var declaration = (await Json(declare)).GetProperty("id").GetGuid();
        using var reopened = app.CreateClient(); reopened.DefaultRequestHeaders.Authorization = parent.DefaultRequestHeaders.Authorization;
        var state = await Json(await reopened.GetAsync(path));
        Assert.Equal("Declared", state.GetProperty("status").GetString());
        Assert.Equal("Private parent note", state.GetProperty("note").GetString());
        Assert.Equal(JsonValueKind.Null, (await Json(await other.GetAsync(path))).ValueKind);
        Assert.Equal(HttpStatusCode.Conflict, (await other.PostAsJsonAsync($"/api/payments/records/{payment}/declare-paid", new { declaredAmount = 1500.25m })).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await teacher.PostAsync($"/api/payments/payment-declarations/{declaration}/confirm", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Conflict, (await teacher.PostAsync($"/api/payments/payment-declarations/{declaration}/confirm", null)).StatusCode);
        Assert.Equal("Confirmed", (await Json(await parent.GetAsync(path))).GetProperty("status").GetString());
        await using (var scope = app.Services.CreateAsyncScope())
        {
            var row = await scope.ServiceProvider.GetRequiredService<PaymentsDbContext>().PaymentRecords.SingleAsync(p => p.Id == payment);
            Assert.Equal(1500.25m, row.CollectedAmount); Assert.Single(row.Transactions);
        }
        Assert.Equal(HttpStatusCode.OK, (await parent.PostAsync($"/api/parents/children/{link}/revoke", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await parent.GetAsync(path)).StatusCode);
        Assert.NotEqual(Guid.Empty, parentId);
    }

    [SkippableFact]
    public async Task Dashboard_Summaries_Use_All_Records_By_Currency_Not_Last_Twenty_Or_Cancelled_Debt()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); var teacherId = await Login(teacher, 2, "10.217.2.1");
        using var parent = app.CreateClient(); var parentId = await Login(parent, 4, "10.217.2.2");
        var student = await Student(teacher, teacherId); await Link(teacher, teacherId, parent, student);
        for (var i = 0; i < 21; i++) await Payment(teacher, teacherId, student, "TRY", 10.25m);
        await Payment(teacher, teacherId, student, "EUR", 1500.25m);
        var cancelled = await Payment(teacher, teacherId, student, "EUR", 999m);
        Assert.Equal(HttpStatusCode.OK, (await teacher.PostAsync($"/api/payments/records/{cancelled}/cancel", null)).StatusCode);
        var dashboard = await Json(await parent.GetAsync($"/api/parents/{parentId}/children/{student}/dashboard"));
        Assert.Equal(20, dashboard.GetProperty("paymentLines").GetArrayLength());
        var rows = dashboard.GetProperty("paymentSummaries").EnumerateArray().ToArray();
        Assert.Equal(2, rows.Length);
        Assert.Equal(215.25m, rows.Single(r => r.GetProperty("currency").GetString() == "TRY").GetProperty("outstandingTotal").GetDecimal());
        Assert.Equal(1500.25m, rows.Single(r => r.GetProperty("currency").GetString() == "EUR").GetProperty("outstandingTotal").GetDecimal());
    }

    // Ödemeler ÖM5 (2026-12-02): panel satırı kaydın EN SON beyanını (hangi veli verdiyse) taşır.
    [SkippableFact]
    public async Task Dashboard_Lines_Carry_Latest_Declaration_Of_Any_Parent()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); var teacherId = await Login(teacher, 2, "10.217.4.1");
        using var parent = app.CreateClient(); var parentId = await Login(parent, 4, "10.217.4.2");
        using var other = app.CreateClient(); await Login(other, 4, "10.217.4.3");
        var student = await Student(teacher, teacherId);
        await Link(teacher, teacherId, parent, student); await Link(teacher, teacherId, other, student);
        var none = await Payment(teacher, teacherId, student, "TRY", 750m);
        var byOther = await Payment(teacher, teacherId, student, "TRY", 600m);
        var redeclared = await Payment(teacher, teacherId, student, "TRY", 900m);
        Assert.Equal(HttpStatusCode.OK, (await other.PostAsJsonAsync($"/api/payments/records/{byOther}/declare-paid", new { declaredAmount = 600m })).StatusCode);
        var first = (await Json(await parent.PostAsJsonAsync($"/api/payments/records/{redeclared}/declare-paid", new { declaredAmount = 900m }))).GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.OK, (await teacher.PostAsync($"/api/payments/payment-declarations/{first}/reject", null)).StatusCode);
        var rejected = await Line(parent, parentId, student, redeclared);
        Assert.Equal("Rejected", rejected.GetProperty("declarationStatus").GetString());
        Assert.Equal(HttpStatusCode.OK, (await parent.PostAsJsonAsync($"/api/payments/records/{redeclared}/declare-paid", new { declaredAmount = 900m })).StatusCode);

        var empty = await Line(parent, parentId, student, none);
        Assert.Equal(JsonValueKind.Null, empty.GetProperty("declarationStatus").ValueKind);
        Assert.Equal(JsonValueKind.Null, empty.GetProperty("declaredOnUtc").ValueKind);
        var fromOther = await Line(parent, parentId, student, byOther);
        Assert.Equal("Declared", fromOther.GetProperty("declarationStatus").GetString());
        Assert.NotEqual(JsonValueKind.Null, fromOther.GetProperty("declaredOnUtc").ValueKind);
        // Mobil gün hesabı UTC işaretine dayanır (toLocal): iki tarih de bölge sonekiyle gelmeli.
        Assert.EndsWith("Z", fromOther.GetProperty("declaredOnUtc").GetString());
        Assert.EndsWith("Z", fromOther.GetProperty("dueDateUtc").GetString());
        Assert.Equal("Declared", (await Line(parent, parentId, student, redeclared)).GetProperty("declarationStatus").GetString());
    }

    private static async Task<JsonElement> Line(HttpClient parent, Guid parentId, Guid student, Guid payment)
    {
        var dashboard = await Json(await parent.GetAsync($"/api/parents/{parentId}/children/{student}/dashboard"));
        return dashboard.GetProperty("paymentLines").EnumerateArray().Single(l => l.GetProperty("id").GetGuid() == payment);
    }

    [SkippableFact]
    public async Task Teacher_Rate_Currency_Archive_And_Restore_Are_Visible_And_Owner_Scoped()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); var id = await Login(teacher, 2, "10.217.3.1");
        using var foreign = app.CreateClient(); await Login(foreign, 2, "10.217.3.2");
        var student = await Student(teacher, id); var prefix = $"/api/students/teachers/{id}/students"; var listPath = $"/api/students/profiles/by-teacher/{id}";
        Assert.Equal(HttpStatusCode.Forbidden, (await foreign.PutAsJsonAsync($"{prefix}/{student}/rate", new { agreedRateAmount = 1500.25m, currency = "EUR" })).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PutAsJsonAsync($"{prefix}/{student}/rate", new { agreedRateAmount = 1500.25m, currency = "EUR" })).StatusCode);
        var list = await Json(await teacher.GetAsync(listPath));
        Assert.Equal("EUR", list[0].GetProperty("currency").GetString());
        Assert.Equal(1500.25m, list[0].GetProperty("agreedRateAmount").GetDecimal());
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsync($"{prefix}/{student}/archive", null)).StatusCode);
        Assert.Empty((await Json(await teacher.GetAsync(listPath))).EnumerateArray());
        var archived = await Json(await teacher.GetAsync(listPath + "?includeArchived=true"));
        Assert.True(archived[0].GetProperty("isArchived").GetBoolean());
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsync($"{prefix}/{student}/unarchive", null)).StatusCode);
        Assert.Single((await Json(await teacher.GetAsync(listPath))).EnumerateArray());
    }

    private static async Task<Guid> Login(HttpClient client, int role, string ip)
    {
        client.DefaultRequestHeaders.Add("X-Forwarded-For", ip);
        var response = await client.PostAsJsonAsync("/api/identity/register", new { email = $"mobile-pay-{Guid.NewGuid():N}@test.com", password = "Passw0rd!", firstName = "Payment", lastName = "Test", roles = new[] { role } });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode); var json = await Json(response);
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", json.GetProperty("accessToken").GetString());
        return json.GetProperty("userId").GetGuid();
    }
    private static async Task<Guid> Student(HttpClient teacher, Guid id)
    {
        var response = await teacher.PostAsJsonAsync("/api/students/profiles", new { createdByTeacherUserId = id, fullName = "Payment Student", gradeLevel = "8", origin = 1, subjects = Array.Empty<object>() });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode); return (await Json(response)).GetProperty("id").GetGuid();
    }
    private static async Task<Guid> Payment(HttpClient teacher, Guid id, Guid student, string currency, decimal amount)
    {
        var response = await teacher.PostAsJsonAsync("/api/payments/records", new { teacherUserId = id, studentId = student, itemType = 1, description = "Lesson", currency, expectedAmount = amount, collectedAmount = 0m, status = 3, dueDateUtc = DateTime.UtcNow.AddDays(1) });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode); return (await Json(response)).GetProperty("id").GetGuid();
    }
    private static async Task<Guid> Link(HttpClient teacher, Guid id, HttpClient parent, Guid student)
    {
        var invite = await teacher.PostAsJsonAsync($"/api/students/profiles/{student}/parent-invite", new { teacherUserId = id, childDisplayName = "Payment Student" });
        Assert.Equal(HttpStatusCode.OK, invite.StatusCode);
        var claim = await parent.PostAsJsonAsync("/api/parents/children/claim-invite", new { inviteCode = (await Json(invite)).GetProperty("inviteCode").GetString() });
        Assert.Equal(HttpStatusCode.OK, claim.StatusCode); return (await Json(claim)).GetProperty("id").GetGuid();
    }
    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        response.EnsureSuccessStatusCode(); var text = await response.Content.ReadAsStringAsync();
        using var document = JsonDocument.Parse(string.IsNullOrWhiteSpace(text) ? "null" : text);
        return document.RootElement.Clone();
    }
}

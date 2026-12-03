using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Study.Infrastructure;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Kernel;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

/// <summary>
/// Çalışma verisinin sahipliği <b>gerçek HTTP + Postgres</b> üzerinde (2026-12-03, karar 1A).
/// Öğrenci Çalışma'yı hiç kullanmamışken bağlı öğretmen ilk kaydı yazıp sahip olabiliyordu; öğrenci
/// sonra kendi ekranlarından 403 alır, öğretmenin girdiği sahte süreler raporlara düşerdi.
/// </summary>
[Collection("containers")]
public sealed class RealStudyOwnershipTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Linked_teacher_cannot_claim_study_data_but_the_student_can()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        using var teacher = factory.CreateClient();
        teacher.DefaultRequestHeaders.Add("X-Forwarded-For", "10.61.0.1");
        using var student = factory.CreateClient();
        student.DefaultRequestHeaders.Add("X-Forwarded-For", "10.61.0.2");
        var teacherUserId = await RegisterAsync(teacher, role: 2, label: "Sahip-Ogretmen");
        var studentUserId = await RegisterAsync(student, role: 3, label: "Sahip-Ogrenci");
        var now = factory.Services.GetRequiredService<IClock>().UtcNow.AddMinutes(-5);

        // Hesapsız (öğretmenin açtığı) profile kimse çalışma verisi bağlayamaz.
        var studentId = await TeacherProfileAsync(teacher, teacherUserId);
        Assert.Equal(HttpStatusCode.Forbidden, (await ManualAsync(teacher, studentId, now)).StatusCode);

        // Öğrenci hesabı profile bağlandı ama Çalışma'yı henüz kullanmadı: bağlı öğretmen yine sahip olamaz.
        await StudentLinkTestHelper.LinkStudentAccountAsync(factory, teacher, student, teacherUserId, studentId, studentUserId);
        Assert.Equal(HttpStatusCode.Forbidden, (await ManualAsync(teacher, studentId, now)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.GetAsync($"/api/study/students/{studentId}/sessions")).StatusCode);
        Assert.Null(await LinkOwnerAsync(factory, studentId));

        // Öğrencinin kendi ilk kaydı geçer ve bağ öğrencinin hesabına kurulur.
        Assert.Equal(HttpStatusCode.OK, (await ManualAsync(student, studentId, now)).StatusCode);
        Assert.Equal(studentUserId, await LinkOwnerAsync(factory, studentId));
        Assert.Equal(HttpStatusCode.Forbidden, (await ManualAsync(teacher, studentId, now)).StatusCode);

        // Haftalık özet gerçek HTTP'de (2A: işleyici üyelik çözücüsüyle kurulur): sahibine açık, öğretmene kapalı.
        var localDay = factory.Services.GetRequiredService<ILocalCalendar>().ToLocalDate(now);
        var weekStart = localDay.AddDays(-(((int)localDay.DayOfWeek + 6) % 7));
        var summaryUrl = $"/api/study/students/{studentId}/weekly-summary?weekStart={weekStart:yyyy-MM-dd}";
        var summary = await student.GetFromJsonAsync<JsonElement>(summaryUrl);
        Assert.Equal(30, summary.GetProperty("totalEffectiveMinutes").GetInt32());
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.GetAsync(summaryUrl)).StatusCode);
    }

    [SkippableFact]
    public async Task Audit_sql_lists_links_owned_by_someone_other_than_the_profile_account()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        using var hijacked = factory.CreateClient();
        hijacked.DefaultRequestHeaders.Add("X-Forwarded-For", "10.61.1.1");
        using var healthy = factory.CreateClient();
        healthy.DefaultRequestHeaders.Add("X-Forwarded-For", "10.61.1.2");
        await RegisterAsync(hijacked, role: 3, label: "Denetim-A");
        await RegisterAsync(healthy, role: 3, label: "Denetim-B");
        var hijackedProfile = await StudyTestProfiles.CreateSelfAsync(hijacked);
        var healthyProfile = await StudyTestProfiles.CreateSelfAsync(healthy);
        var now = factory.Services.GetRequiredService<IClock>().UtcNow.AddMinutes(-5);
        Assert.Equal(HttpStatusCode.OK, (await ManualAsync(healthy, healthyProfile, now)).StatusCode);
        var squatter = Guid.NewGuid();
        await using (var scope = factory.Services.CreateAsyncScope())
        {
            // Eski kuralla oluşabilmiş durum: bağ, profilin hesabı olmayan birine ait.
            var study = scope.ServiceProvider.GetRequiredService<StudyDbContext>();
            study.StudyStudents.Add(new EgitimUssu.Modules.Study.Domain.StudyStudent(hijackedProfile, squatter, now));
            await study.SaveChangesAsync();
        }

        var rows = await RunAuditAsync(factory);

        Assert.Contains(rows, r => r.StudentId == hijackedProfile && r.Owner == squatter && r.Reason == "başka hesap");
        Assert.DoesNotContain(rows, r => r.StudentId == healthyProfile);
    }

    private static async Task<List<(Guid StudentId, Guid Owner, string Reason)>> RunAuditAsync(
        WebApplicationFactory<Program> factory)
    {
        var sql = await File.ReadAllTextAsync(Path.Combine(RepoRoot(), "scripts", "sql", "study_owner_mismatch.sql"));
        await using var scope = factory.Services.CreateAsyncScope();
        var connection = scope.ServiceProvider.GetRequiredService<StudyDbContext>().Database.GetDbConnection();
        await connection.OpenAsync();
        await using var command = connection.CreateCommand();
        command.CommandText = sql;
        await using var reader = await command.ExecuteReaderAsync();
        var rows = new List<(Guid, Guid, string)>();
        while (await reader.ReadAsync())
        {
            rows.Add((reader.GetGuid(0), reader.GetGuid(1), reader.GetString(3)));
        }

        return rows;
    }

    private static string RepoRoot()
    {
        var directory = new DirectoryInfo(AppContext.BaseDirectory);
        while (directory is not null && !File.Exists(Path.Combine(directory.FullName, "EgitimUssu.slnx")))
        {
            directory = directory.Parent;
        }

        return directory?.FullName ?? throw new InvalidOperationException("Depo kökü (EgitimUssu.slnx) bulunamadı.");
    }

    private static Task<HttpResponseMessage> ManualAsync(HttpClient client, Guid studentId, DateTime at) =>
        client.PostAsJsonAsync("/api/study/sessions/manual", new
        {
            studentId, subject = "Mat", effectiveMinutes = 30, studiedOnUtc = at
        });

    private static async Task<Guid?> LinkOwnerAsync(WebApplicationFactory<Program> factory, Guid studentId)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        var link = await scope.ServiceProvider.GetRequiredService<StudyDbContext>().StudyStudents
            .AsNoTracking().SingleOrDefaultAsync(x => x.Id == studentId);
        return link?.UserId;
    }

    private static async Task<Guid> TeacherProfileAsync(HttpClient teacher, Guid teacherUserId)
    {
        using var response = await teacher.PostAsJsonAsync("/api/students/profiles", new
        {
            createdByTeacherUserId = teacherUserId, fullName = "Sahiplik Öğrencisi", gradeLevel = "8. Sınıf", origin = 1,
            subjects = Array.Empty<object>()
        });
        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        using var json = JsonDocument.Parse(await response.Content.ReadAsStringAsync());
        return json.RootElement.GetProperty("id").GetGuid();
    }

    private static async Task<Guid> RegisterAsync(HttpClient client, int role, string label)
    {
        using var register = await client.PostAsJsonAsync("/api/identity/register", new
        {
            email = $"sahip-{Guid.NewGuid():N}@test.com", password = "Passw0rd!", firstName = label, lastName = "Test",
            phoneNumber = "05551112233", roles = new[] { role }, noticeVersion = ConsentDocuments.Version,
        });
        Assert.Equal(HttpStatusCode.OK, register.StatusCode);
        using var payload = JsonDocument.Parse(await register.Content.ReadAsStringAsync());
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue(
            "Bearer", payload.RootElement.GetProperty("accessToken").GetString());
        return payload.RootElement.GetProperty("userId").GetGuid();
    }
}

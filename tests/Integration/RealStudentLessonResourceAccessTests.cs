using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc.Testing;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealStudentLessonResourceAccessTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Student_Profile_Owner_Reads_Only_Own_And_Linked_General_Resources_With_Actual_Session()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); var teacherId = await Register(teacher, 2);
        using var otherTeacher = app.CreateClient(); var otherTeacherId = await Register(otherTeacher, 2);
        using var student = app.CreateClient(); var studentUser = await Register(student, 3);
        var studentId = await Student(teacher, teacherId); var otherId = await Student(otherTeacher, otherTeacherId);
        await StudentLinkTestHelper.LinkStudentAccountAsync(app, teacher, student, teacherId, studentId, studentUser);
        var general = await Resource(teacher, null, null); var own = await Resource(teacher, studentId, null);
        var foreign = await Resource(otherTeacher, null, null); var privateOther = await Resource(otherTeacher, otherId, null);
        var list = await Json(await student.GetAsync($"/api/assignments/lesson-resources?studentId={studentId}"));
        Assert.Equal(new[] { general, own }.Order(), list.EnumerateArray().Select(r => r.GetProperty("id").GetGuid()).Order());
        Assert.Equal(HttpStatusCode.OK, (await student.GetAsync($"/api/assignments/lesson-resources/{own}/file")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await student.GetAsync($"/api/assignments/lesson-resources/{general}/file")).StatusCode);
        foreach (var blocked in new[] { foreign, privateOther }) Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"/api/assignments/lesson-resources/{blocked}/file")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"/api/assignments/lesson-resources?studentId={studentUser}")).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"/api/assignments/lesson-resources?studentId={otherId}")).StatusCode);
        var start = DateTime.UtcNow.AddDays(3);
        var lesson = (await Json(await teacher.PostAsJsonAsync("/api/scheduling/lessons", new { teacherUserId = teacherId, studentId, subject = "Matematik", startAtUtc = start, endAtUtc = start.AddHours(1), timeZone = "Europe/Istanbul", lessonFormat = 2 }))).GetProperty("id").GetGuid();
        var session = (await Json(await teacher.PostAsJsonAsync("/api/lesson-sessions/from-schedule", new { lessonScheduleId = lesson, occurrenceStartAtUtc = start }))).GetProperty("id").GetGuid();
        var sessionResource = await Resource(teacher, null, session);
        var sessionList = await Json(await student.GetAsync($"/api/assignments/lesson-resources?studentId={studentId}&lessonSessionId={session}"));
        Assert.Equal(sessionResource, Assert.Single(sessionList.EnumerateArray()).GetProperty("id").GetGuid());
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"/api/assignments/lesson-resources?studentId={studentId}&lessonSessionId={lesson}")).StatusCode);
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsync($"/api/students/teachers/{teacherId}/students/{studentId}/archive", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.GetAsync($"/api/assignments/lesson-resources/{general}/file")).StatusCode);
        Assert.Equal(HttpStatusCode.OK, (await student.GetAsync($"/api/assignments/lesson-resources/{sessionResource}/file")).StatusCode);
    }

    [SkippableFact]
    public async Task Unrelated_Student_Parent_And_Teacher_Cannot_Download_General_Resource_Or_Impersonate_Teacher()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture); await using var app = new WebApplicationFactory<Program>();
        using var teacher = app.CreateClient(); await Register(teacher, 2); var resource = await Resource(teacher, null, null);
        foreach (var role in new[] { 3, 4, 2 })
        {
            using var stranger = app.CreateClient(); var id = await Register(stranger, role);
            Assert.Equal(HttpStatusCode.Forbidden, (await stranger.GetAsync($"/api/assignments/lesson-resources/{resource}/file")).StatusCode);
            if (role != 2)
            {
                Assert.Equal(HttpStatusCode.Forbidden, (await stranger.GetAsync($"/api/assignments/lesson-resources?teacherUserId={id}")).StatusCode);
                using var form = FileForm(null, null);
                Assert.Equal(HttpStatusCode.Forbidden, (await stranger.PostAsync("/api/assignments/lesson-resources", form)).StatusCode);
            }
        }
    }
    private static int _ip;
    private static async Task<Guid> Register(HttpClient client, int role)
    {
        client.DefaultRequestHeaders.Add("X-Forwarded-For", $"10.219.1.{Interlocked.Increment(ref _ip)}");
        var json = await Json(await client.PostAsJsonAsync("/api/identity/register", new { email = $"resource-{Guid.NewGuid():N}@test.com", password = "Passw0rd!", firstName = "Kaynak", lastName = "Test", roles = new[] { role } }));
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", json.GetProperty("accessToken").GetString()); return json.GetProperty("userId").GetGuid();
    }
    private static async Task<Guid> Student(HttpClient teacher, Guid teacherId) => (await Json(await teacher.PostAsJsonAsync("/api/students/profiles", new { createdByTeacherUserId = teacherId, fullName = "Kaynak Öğrencisi", gradeLevel = "9", origin = 1, subjects = Array.Empty<object>() }))).GetProperty("id").GetGuid();
    private static async Task<Guid> Resource(HttpClient teacher, Guid? student, Guid? session)
    {
        using var form = FileForm(student, session);
        return (await Json(await teacher.PostAsync("/api/assignments/lesson-resources", form))).GetProperty("id").GetGuid();
    }
    private static MultipartFormDataContent FileForm(Guid? student, Guid? session)
    {
        var form = new MultipartFormDataContent { { new StringContent("Ders kaynağı"), "title" } };
        if (student.HasValue) form.Add(new StringContent(student.Value.ToString()), "studentId");
        if (session.HasValue) form.Add(new StringContent(session.Value.ToString()), "lessonSessionId");
        var file = new ByteArrayContent(Encoding.UTF8.GetBytes("%PDF-1.4\nTest lesson content\n%%EOF")); file.Headers.ContentType = new MediaTypeHeaderValue("application/pdf"); form.Add(file, "file", "lesson.pdf"); return form;
    }
    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        var body = await response.Content.ReadAsStringAsync(); Assert.True(response.StatusCode == HttpStatusCode.OK, $"{(int)response.StatusCode}: {body}"); using var document = JsonDocument.Parse(body); return document.RootElement.Clone();
    }
}

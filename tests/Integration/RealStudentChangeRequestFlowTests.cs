using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;
using EgitimUssu.Modules.Payments.Domain;
using EgitimUssu.Modules.Payments.Infrastructure;
using EgitimUssu.Modules.Scheduling.Domain;
using EgitimUssu.Modules.Scheduling.Infrastructure;
using EgitimUssu.Shared.Infrastructure.Messaging;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.Hosting;
using Microsoft.EntityFrameworkCore.Diagnostics;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealStudentChangeRequestFlowTests(ContainerFixture fixture)
{
    [SkippableTheory]
    [InlineData(true, false, 100)]
    [InlineData(false, false, 0)]
    [InlineData(true, true, 0)]
    public async Task Cancel_Accept_Race_Changes_Only_Requested_Occurrence_And_Charges_Once(bool charge, bool archived, decimal expected)
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        var failure = new FailCancelAcceptance();
        await using var app = new WebApplicationFactory<Program>().WithWebHostBuilder(b => b.ConfigureServices(services => services.ConfigureDbContext<SchedulingDbContext>((_, options) => options.AddInterceptors(failure))));
        var (teacher, teacherId, student, studentId) = await Setup(app);
        using var teacherScope = teacher; using var studentScope = student;
        var start = Now.AddHours(3);
        var lesson = await Schedule(teacher, teacherId, studentId, start.AddDays(-7));
        var path = $"/api/scheduling/students/{studentId}/lesson-requests";
        var request = await Json(await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Sınav", kind = 2, occurrenceStartAtUtc = start }));
        Assert.Equal("Cancel", request.GetProperty("kind").GetString());
        var id = request.GetProperty("id").GetGuid();
        Assert.Equal(HttpStatusCode.Conflict, (await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Diğer", kind = 1, occurrenceStartAtUtc = start })).StatusCode);
        Assert.Equal("Pending", (await Json(await student.GetAsync(path)))[0].GetProperty("status").GetString());
        Assert.Equal(HttpStatusCode.Forbidden, (await teacher.GetAsync(path)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.PostAsync($"/api/scheduling/lesson-requests/{id}/accept", null)).StatusCode);
        Assert.Equal(HttpStatusCode.Forbidden, (await student.PostAsJsonAsync($"/api/scheduling/lessons/{lesson}/cancel", new { reason = 2, isChargeable = false, scope = 1, occurrenceStartAtUtc = start })).StatusCode);
        if (charge && !archived)
        {
            failure.Enabled = true;
            Assert.Equal(HttpStatusCode.InternalServerError, (await teacher.PostAsJsonAsync($"/api/scheduling/lesson-requests/{id}/accept", new { isChargeable = true })).StatusCode);
            failure.Enabled = false;
            await using var rollback = app.Services.CreateAsyncScope();
            var state = rollback.ServiceProvider.GetRequiredService<SchedulingDbContext>();
            Assert.Equal(LessonChangeRequestStatus.Pending, (await state.LessonChangeRequests.SingleAsync(r => r.Id == id)).Status);
            Assert.False(await state.LessonOccurrenceExceptions.AnyAsync(e => e.SeriesLessonScheduleId == lesson));
        }
        if (archived) Assert.Equal(HttpStatusCode.NoContent, (await teacher.PostAsync($"/api/students/teachers/{teacherId}/students/{studentId}/archive", null)).StatusCode);
        var accepted = await Task.WhenAll(teacher.PostAsJsonAsync($"/api/scheduling/lesson-requests/{id}/accept", new { isChargeable = charge }), teacher.PostAsJsonAsync($"/api/scheduling/lesson-requests/{id}/accept", new { isChargeable = charge }));
        Assert.Single(accepted, r => r.StatusCode == HttpStatusCode.OK);
        Assert.Single(accepted, r => r.StatusCode == HttpStatusCode.Conflict);
        await Drain(app); await Drain(app);
        Assert.Equal("Accepted", (await Json(await student.GetAsync(path)))[0].GetProperty("status").GetString());
        await using var scope = app.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<SchedulingDbContext>();
        var exception = Assert.Single(await db.LessonOccurrenceExceptions.Where(e => e.SeriesLessonScheduleId == lesson).ToArrayAsync());
        Assert.Equal(start, exception.OriginalStartAtUtc); Assert.Equal(OccurrenceExceptionAction.Cancelled, exception.Action);
        Assert.NotEqual(LessonScheduleStatus.Cancelled, (await db.LessonSchedules.SingleAsync(l => l.Id == lesson)).Status);
        var payments = await scope.ServiceProvider.GetRequiredService<PaymentsDbContext>().PaymentRecords.Where(p => p.StudentId == studentId && p.ItemType == BillingItemType.LateCancellation).ToArrayAsync();
        Assert.Equal(expected, payments.Sum(p => p.ExpectedAmount)); Assert.Equal(expected > 0 ? 1 : 0, payments.Length);
    }

    [SkippableFact]
    public async Task Moved_Week_Preserves_Original_Key_And_Rejected_Request_Does_Not_Change_Lesson()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var env = RealInfrastructure.Use(fixture);
        await using var app = new WebApplicationFactory<Program>();
        var (teacher, teacherId, student, studentId) = await Setup(app);
        using var teacherScope = teacher; using var studentScope = student;
        var first = Now.AddDays(3); var original = first.AddDays(7); var moved = original.AddHours(3);
        var lesson = await Schedule(teacher, teacherId, studentId, first);
        await Json(await teacher.PostAsJsonAsync($"/api/scheduling/lessons/{lesson}/reschedule", new { newStartAtUtc = moved, newEndAtUtc = moved.AddHours(1), scope = 1, occurrenceStartAtUtc = original }));
        var calendar = await Json(await student.GetAsync($"/api/scheduling/students/{studentId}/calendar?startAtUtc={first:O}&endAtUtc={first.AddDays(22):O}"));
        var occurrence = calendar.EnumerateArray().Single(o => o.GetProperty("startAtUtc").GetDateTime() == moved);
        Assert.Equal(original, occurrence.GetProperty("occurrenceStartAtUtc").GetDateTime());
        var path = $"/api/scheduling/students/{studentId}/lesson-requests";
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Hatalı", kind = 99, occurrenceStartAtUtc = original })).StatusCode);
        Assert.Equal(HttpStatusCode.BadRequest, (await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Hatalı", kind = 2, occurrenceStartAtUtc = original, proposedStartAtUtc = moved, proposedEndAtUtc = moved.AddHours(1) })).StatusCode);
        foreach (var role in new[] { 2, 3, 4 })
        {
            using var stranger = app.CreateClient(); await Register(stranger, role);
            Assert.Equal(HttpStatusCode.Forbidden, (await stranger.GetAsync(path)).StatusCode);
            Assert.Equal(HttpStatusCode.Forbidden, (await stranger.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Sınav", kind = 2, occurrenceStartAtUtc = original })).StatusCode);
        }
        var request = await Json(await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Sınav", kind = 2, occurrenceStartAtUtc = original }));
        await Json(await teacher.PostAsync($"/api/scheduling/lesson-requests/{request.GetProperty("id").GetGuid()}/reject", null));
        Assert.Equal("Rejected", (await Json(await student.GetAsync(path)))[0].GetProperty("status").GetString());
        var next = moved.AddHours(3);
        var reschedule = await Json(await student.PostAsJsonAsync(path, new { lessonScheduleId = lesson, reason = "Daha geç", occurrenceStartAtUtc = original, proposedStartAtUtc = next, proposedEndAtUtc = next.AddHours(1) }));
        Assert.Equal("Reschedule", reschedule.GetProperty("kind").GetString());
        await Json(await teacher.PostAsync($"/api/scheduling/lesson-requests/{reschedule.GetProperty("id").GetGuid()}/accept", null));
        await using var scope = app.Services.CreateAsyncScope(); var db = scope.ServiceProvider.GetRequiredService<SchedulingDbContext>();
        var changed = Assert.Single(await db.LessonOccurrenceExceptions.Where(e => e.SeriesLessonScheduleId == lesson).ToArrayAsync());
        Assert.Equal(original, changed.OriginalStartAtUtc); Assert.Equal(next, changed.OverrideStartAtUtc); Assert.Equal(OccurrenceExceptionAction.Rescheduled, changed.Action);
    }

    [SkippableFact]
    public async Task Kind_Migration_Backfills_Old_Request_And_Supports_Down_Up()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        var name = "request_kind_" + Guid.NewGuid().ToString("N");
        await using var admin = new NpgsqlConnection(fixture.PostgresConnectionString); await admin.OpenAsync();
        await using (var create = new NpgsqlCommand($"CREATE DATABASE {name}", admin)) await create.ExecuteNonQueryAsync();
        try
        {
            var cs = new NpgsqlConnectionStringBuilder(fixture.PostgresConnectionString) { Database = name, Pooling = false }.ConnectionString;
            await using var db = new SchedulingDbContext(new DbContextOptionsBuilder<SchedulingDbContext>().UseNpgsql(cs).Options, new NoOpDomainEventMapper());
            var migrations = db.Database.GetMigrations().ToArray(); var index = Array.FindIndex(migrations, m => m.EndsWith("_AddLessonChangeRequestKind", StringComparison.Ordinal)); Assert.True(index > 0);
            var migrator = db.GetService<IMigrator>(); await migrator.MigrateAsync(migrations[index - 1]);
            var id = Guid.NewGuid();
            await db.Database.ExecuteSqlInterpolatedAsync($"""
                INSERT INTO scheduling.lesson_change_requests ("Id","LessonScheduleId","StudentId","TeacherUserId","Reason","Status","CreatedOnUtc")
                VALUES ({id},{Guid.NewGuid()},{Guid.NewGuid()},{Guid.NewGuid()},'Old request','Pending',{Now})
                """);
            await migrator.MigrateAsync();
            Assert.Equal(LessonChangeRequestKind.Reschedule, (await db.LessonChangeRequests.AsNoTracking().SingleAsync()).Kind);
            await migrator.MigrateAsync(migrations[index - 1]);
            Assert.Equal(0, await db.Database.SqlQueryRaw<int>("SELECT COUNT(*)::int AS \"Value\" FROM information_schema.columns WHERE table_schema='scheduling' AND table_name='lesson_change_requests' AND column_name='Kind'").SingleAsync());
            await migrator.MigrateAsync(); Assert.Equal(id, (await db.LessonChangeRequests.AsNoTracking().SingleAsync()).Id);
        }
        finally { await using var drop = new NpgsqlCommand($"DROP DATABASE {name} WITH (FORCE)", admin); await drop.ExecuteNonQueryAsync(); }
    }

    private sealed class FailCancelAcceptance : SaveChangesInterceptor
    {
        public bool Enabled { get; set; }
        public override ValueTask<InterceptionResult<int>> SavingChangesAsync(DbContextEventData eventData, InterceptionResult<int> result, CancellationToken cancellationToken = default)
        {
            if (Enabled && eventData.Context!.ChangeTracker.Entries<LessonChangeRequest>().Any(e => e.Entity.Status == LessonChangeRequestStatus.Accepted)) throw new InvalidOperationException("Test: cancel acceptance save failed");
            return ValueTask.FromResult(result);
        }
    }
    private static int _ip;
    private static DateTime Now => new(DateTime.UtcNow.Ticks / TimeSpan.TicksPerSecond * TimeSpan.TicksPerSecond, DateTimeKind.Utc);
    private static async Task<(HttpClient Teacher, Guid TeacherId, HttpClient Student, Guid StudentId)> Setup(WebApplicationFactory<Program> app)
    {
        var teacher = app.CreateClient(); var teacherId = await Register(teacher, 2);
        var student = app.CreateClient(); var studentUser = await Register(student, 3);
        await Json(await teacher.PostAsJsonAsync("/api/teachers/profiles", new { userId = teacherId, fullName = "Talep Öğretmeni", subject = "Matematik", city = "İstanbul", district = "Kadıköy", lessonFormat = 2, experienceYears = 1, educationLevel = "Lisans", hourlyRateAmount = 100, currency = "TRY", availabilitySlots = Array.Empty<object>(), subjects = Array.Empty<string>(), certificates = Array.Empty<object>() }));
        await Json(await teacher.PutAsJsonAsync($"/api/teachers/profiles/{teacherId}/cancellation-policy", new { noticeHours = 24, chargePercent = 100 }));
        var profile = await Json(await teacher.PostAsJsonAsync("/api/students/profiles", new { createdByTeacherUserId = teacherId, fullName = "Talep Öğrencisi", gradeLevel = "8", origin = 1, subjects = Array.Empty<object>() }));
        var studentId = profile.GetProperty("id").GetGuid();
        await StudentLinkTestHelper.LinkStudentAccountAsync(app, teacher, student, teacherId, studentId, studentUser);
        Assert.Equal(HttpStatusCode.NoContent, (await teacher.PutAsJsonAsync($"/api/students/teachers/{teacherId}/students/{studentId}/rate", new { agreedRateAmount = 100, currency = "EUR" })).StatusCode);
        return (teacher, teacherId, student, studentId);
    }
    private static async Task<Guid> Register(HttpClient client, int role)
    {
        client.DefaultRequestHeaders.Add("X-Forwarded-For", $"10.218.1.{Interlocked.Increment(ref _ip)}");
        var json = await Json(await client.PostAsJsonAsync("/api/identity/register", new { email = $"requests-{Guid.NewGuid():N}@test.com", password = "Passw0rd!", firstName = "Talep", lastName = "Test", roles = new[] { role } }));
        client.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", json.GetProperty("accessToken").GetString()); return json.GetProperty("userId").GetGuid();
    }
    private static async Task<Guid> Schedule(HttpClient client, Guid teacher, Guid student, DateTime start)
        => (await Json(await client.PostAsJsonAsync("/api/scheduling/lessons", new { teacherUserId = teacher, studentId = student, subject = "Matematik", lessonFormat = 2, startAtUtc = start, endAtUtc = start.AddHours(1), timeZone = "Europe/Istanbul", recurrenceRule = "FREQ=WEEKLY;COUNT=3" }))).GetProperty("id").GetGuid();
    private static async Task<JsonElement> Json(HttpResponseMessage response)
    {
        var body = await response.Content.ReadAsStringAsync(); Assert.True(response.StatusCode == HttpStatusCode.OK, $"{(int)response.StatusCode}: {body}"); using var document = JsonDocument.Parse(body); return document.RootElement.Clone();
    }
    private static async Task Drain(WebApplicationFactory<Program> app)
    {
        for (var i = 0; i < 30; i++) { await using var scope = app.Services.CreateAsyncScope(); if (await scope.ServiceProvider.GetRequiredService<IOutboxProcessor>().DispatchPendingAsync() == 0) return; }
        Assert.Fail("Outbox boşalmadı.");
    }
}

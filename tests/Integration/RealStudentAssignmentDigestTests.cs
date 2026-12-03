using EgitimUssu.Modules.Assignments.Domain;
using EgitimUssu.Modules.Assignments.Infrastructure;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Infrastructure;
using EgitimUssu.Shared.Kernel;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

/// <summary>
/// PDF raporundaki ödev tamamlama oranı (<see cref="IStudentAssignmentDigestDirectory"/>) <b>gerçek Postgres'te</b>.
/// Ödev öğrenci <b>profil</b> kimliğiyle yazılır; özet de profil kimliğiyle sayar. 2026-12-03'e kadar Reporting
/// hesap kimliğini geçiriyordu ve oran her zaman %0 çıkıyordu.
/// </summary>
[Collection("containers")]
public sealed class RealStudentAssignmentDigestTests(ContainerFixture fixture)
{
    private static readonly DateTime Now = new(2026, 11, 26, 9, 0, 0, DateTimeKind.Utc);
    private static readonly ILocalCalendar Calendar = new LocalCalendar("Europe/Istanbul", new FixedClock(Now));

    [SkippableFact]
    public async Task Counts_by_student_profile_id_completed_and_approved_as_done()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (profile, account, teacher) = (Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid());

        var open = New(profile, teacher, "Açık", Now.AddDays(-3));
        var done = New(profile, teacher, "Biten", Now.AddDays(-2));
        Assert.True(done.MarkCompleted(Now.AddDays(-2).AddHours(-2), Calendar).IsSuccess);
        var approved = New(profile, teacher, "Onaylanan", Now.AddDays(-1));
        Assert.True(approved.SubmitWork("https://example.test/cozum", Now.AddDays(-1).AddHours(-3), Calendar).IsSuccess);
        Assert.True(approved.Approve("Aferin", Now.AddDays(-1).AddHours(-1)).IsSuccess);
        var outside = New(profile, teacher, "Dönem dışı", Now.AddDays(-60));
        await Seed(factory, open, done, approved, outside);

        await using var scope = factory.Services.CreateAsyncScope();
        var digest = scope.ServiceProvider.GetRequiredService<IStudentAssignmentDigestDirectory>();

        Assert.Equal(
            new AssignmentCompletionSummary(3, 2),
            await digest.GetCompletionAsync(profile, Now.AddDays(-30), Now, default));
        // Hesap kimliğiyle hiçbir ödev bulunmaz: çağıranın profil kimliği geçirmesi şarttır.
        Assert.Equal(
            new AssignmentCompletionSummary(0, 0),
            await digest.GetCompletionAsync(account, Now.AddDays(-30), Now, default));
    }

    private static Assignment New(Guid student, Guid teacher, string title, DateTime? dueDateUtc) =>
        new(Guid.NewGuid(), student, teacher, null, title, title + " açıklaması", dueDateUtc, AssignmentStatus.Pending, null,
            Now.AddDays(-70), null);

    private static async Task Seed(WebApplicationFactory<Program> factory, params Assignment[] assignments)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AssignmentsDbContext>();
        db.Assignments.AddRange(assignments);
        await db.SaveChangesAsync();
    }

    private sealed record FixedClock(DateTime UtcNow) : IClock;
}

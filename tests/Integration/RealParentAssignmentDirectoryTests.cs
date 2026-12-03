using EgitimUssu.Modules.Assignments.Domain;
using EgitimUssu.Modules.Assignments.Infrastructure;
using EgitimUssu.Modules.Teachers.Domain;
using EgitimUssu.Modules.Teachers.Infrastructure;
using EgitimUssu.Shared.Contracts;
using EgitimUssu.Shared.Infrastructure;
using EgitimUssu.Shared.Kernel;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;

namespace EgitimUssu.Tests.Integration;

/// <summary>
/// Veli Ödevler VÖ1: veliye görünür ödev satırları (<see cref="IParentAssignmentDirectory"/>) ve toplu öğretmen kartı
/// (<see cref="ITeacherDirectory.GetCardsAsync"/>) <b>gerçek Postgres'te</b>. InMemory sağlayıcısı çevrilemeyen sorguyu
/// istemcide çalıştırıp gizlediği için (bkz. <c>RealParentNotificationDirectoryTests</c>) burada gerçek SQL koşar.
/// </summary>
[Collection("containers")]
public sealed class RealParentAssignmentDirectoryTests(ContainerFixture fixture)
{
    private static readonly DateTime Now = new(2026, 11, 26, 9, 0, 0, DateTimeKind.Utc);
    private static readonly ILocalCalendar Calendar = new LocalCalendar("Europe/Istanbul", new FixedClock(Now));

    [SkippableFact]
    public async Task Returns_open_teacher_and_revision_but_never_cancelled()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (student, other, teacher) = (Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid());

        var pending = New(student, teacher, "Bekleyen", Now.AddDays(2));
        var submitted = New(student, teacher, "Teslim edilen", Now.AddDays(1));
        Assert.True(submitted.SubmitWork("https://example.test/cozum", Now.AddDays(-1), Calendar).IsSuccess);
        var completed = New(student, teacher, "Dosyasız biten", null);
        Assert.True(completed.MarkCompleted(Now.AddHours(-3), Calendar).IsSuccess);
        var returned = New(student, teacher, "Düzeltilecek", Now.AddDays(3));
        Assert.True(returned.SubmitWork("https://example.test/ilk", Now.AddDays(-2), Calendar).IsSuccess);
        Assert.True(returned.ReturnForRevision("3. soruyu yeniden çöz", Now.AddDays(-1)).IsSuccess);
        var cancelled = New(student, teacher, "İptal", Now.AddDays(1));
        Assert.True(cancelled.Cancel().IsSuccess);
        var foreign = New(other, teacher, "Başka öğrencinin", Now.AddDays(1));
        await Seed(factory, pending, submitted, completed, returned, cancelled, foreign);

        var rows = await Read(factory, student, take: 60);

        Assert.Equal(4, rows.Count);
        Assert.DoesNotContain(rows, r => r.Status == "Cancelled");
        Assert.DoesNotContain(rows, r => r.Id == foreign.Id);
        Assert.Equal("Pending", rows.Single(r => r.Id == pending.Id).Status);
        Assert.Equal("InProgress", rows.Single(r => r.Id == submitted.Id).Status);
        Assert.Equal("Completed", rows.Single(r => r.Id == completed.Id).Status);
        var revision = rows.Single(r => r.Id == returned.Id);
        Assert.Equal("ReturnedForRevision", revision.Status);
        Assert.Equal("3. soruyu yeniden çöz", revision.TeacherFeedback);
        Assert.Equal(teacher, revision.TeacherUserId);
        Assert.Equal(Now.AddDays(-2), revision.SubmittedOnUtc);
    }

    [SkippableFact]
    public async Task Approved_only_within_30_days_by_graded_or_submitted()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (student, teacher) = (Guid.NewGuid(), Guid.NewGuid());

        var recentGraded = Approved(student, teacher, "Yeni puanlı", submittedOn: Now.AddDays(-12), gradedOn: Now.AddDays(-10), score: 85);
        var oldGraded = Approved(student, teacher, "Eski puanlı", submittedOn: Now.AddDays(-40), gradedOn: Now.AddDays(-31), score: 70);
        var recentUngraded = Approved(student, teacher, "Puansız", submittedOn: Now.AddDays(-5), gradedOn: null, score: null);
        // Puanlama, teslimden çok sonra yapılmışsa pencere puanlama anına göre işler.
        var lateGraded = Approved(student, teacher, "Geç puanlanan", submittedOn: Now.AddDays(-45), gradedOn: Now.AddDays(-2), score: 90);
        await Seed(factory, recentGraded, oldGraded, recentUngraded, lateGraded);

        var rows = await Read(factory, student, take: 60);

        Assert.Equal(new[] { lateGraded.Id, recentUngraded.Id, recentGraded.Id }, rows.Select(r => r.Id).ToArray());
        var graded = rows.Single(r => r.Id == recentGraded.Id);
        Assert.Equal("Approved", graded.Status);
        Assert.Equal(85, graded.Score);
        Assert.Equal(Now.AddDays(-10), graded.GradedOnUtc);
        Assert.Equal("Aferin", graded.TeacherFeedback);
    }

    [SkippableFact]
    public async Task Approved_today_without_score_is_listed_even_if_submitted_long_ago()
    {
        // Karar 5A (2026-12-03): pencere onay anına göre işler. Teslimi 45 gün önce, bugün puansız onaylanan
        // ödev eskiden teslim tarihine düşüp listeden hemen kayboluyordu.
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (student, teacher) = (Guid.NewGuid(), Guid.NewGuid());

        var lateApproval = New(student, teacher, "Geç onaylanan", Now.AddDays(-44));
        Assert.True(lateApproval.SubmitWork("https://example.test/gec", Now.AddDays(-45), Calendar).IsSuccess);
        Assert.True(lateApproval.Approve(null, Now.AddHours(-1)).IsSuccess);
        var oldApproval = Approved(student, teacher, "Eski onay", submittedOn: Now.AddDays(-45), gradedOn: null, score: null);
        await Seed(factory, lateApproval, oldApproval);

        var rows = await Read(factory, student, take: 60);

        Assert.Equal(new[] { lateApproval.Id }, rows.Select(r => r.Id).ToArray());
    }

    [SkippableFact]
    public async Task Cap_keeps_open_first_and_drops_oldest_approved()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (student, teacher) = (Guid.NewGuid(), Guid.NewGuid());

        var undated = New(student, teacher, "Tarihsiz", null);
        var later = New(student, teacher, "Sonra", Now.AddDays(6));
        var overdue = New(student, teacher, "Gecikmiş", Now.AddDays(-2));
        var newest = Approved(student, teacher, "En yeni onay", Now.AddDays(-3), Now.AddDays(-1), 95);
        var middle = Approved(student, teacher, "Orta onay", Now.AddDays(-6), Now.AddDays(-4), 80);
        var oldest = Approved(student, teacher, "En eski onay", Now.AddDays(-9), Now.AddDays(-7), 60);
        await Seed(factory, undated, later, overdue, newest, middle, oldest);

        var rows = await Read(factory, student, take: 4);

        Assert.Equal(new[] { overdue.Id, later.Id, undated.Id, newest.Id }, rows.Select(r => r.Id).ToArray());
    }

    [SkippableFact]
    public async Task Teacher_cards_return_name_and_subject_only_for_existing_profiles()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli (Testcontainers).");
        using var _ = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        var (ayse, mehmet, missing) = (Guid.NewGuid(), Guid.NewGuid(), Guid.NewGuid());
        await using (var scope = factory.Services.CreateAsyncScope())
        {
            var teachers = scope.ServiceProvider.GetRequiredService<TeachersDbContext>();
            teachers.TeacherProfiles.Add(Profile(ayse, "Ayşe Kaya", "Matematik"));
            teachers.TeacherProfiles.Add(Profile(mehmet, "Mehmet Öztürk", "Fizik"));
            await teachers.SaveChangesAsync();
        }

        await using (var scope = factory.Services.CreateAsyncScope())
        {
            var directory = scope.ServiceProvider.GetRequiredService<ITeacherDirectory>();
            var cards = await directory.GetCardsAsync(new[] { ayse, mehmet, missing }, default);

            Assert.Equal(2, cards.Count);
            Assert.Equal(("Ayşe Kaya", "Matematik"), cards.Where(c => c.UserId == ayse).Select(c => (c.FullName, c.Subject)).Single());
            Assert.Equal(("Mehmet Öztürk", "Fizik"), cards.Where(c => c.UserId == mehmet).Select(c => (c.FullName, c.Subject)).Single());
            Assert.Empty(await directory.GetCardsAsync(Array.Empty<Guid>(), default));
        }
    }

    private static Assignment New(Guid student, Guid teacher, string title, DateTime? dueDateUtc) =>
        new(Guid.NewGuid(), student, teacher, null, title, title + " açıklaması", dueDateUtc, AssignmentStatus.Pending, null,
            Now.AddDays(-20), null);

    private static Assignment Approved(Guid student, Guid teacher, string title, DateTime submittedOn, DateTime? gradedOn, int? score)
    {
        var assignment = New(student, teacher, title, submittedOn.AddDays(1));
        Assert.True(assignment.SubmitWork("https://example.test/" + Guid.NewGuid(), submittedOn, Calendar).IsSuccess);
        Assert.True(assignment.Approve("Aferin", submittedOn.AddHours(1)).IsSuccess);
        if (score is { } value && gradedOn is { } at)
        {
            Assert.True(assignment.Grade(value, null, at).IsSuccess);
        }

        return assignment;
    }

    private static TeacherProfile Profile(Guid userId, string fullName, string subject) =>
        new(Guid.NewGuid(), userId, fullName, subject, "İstanbul", "Kadıköy", null, null, TeacherLessonFormat.Online, 5,
            "Lisans", 500m, "TRY", false, null, Now);

    private static async Task Seed(WebApplicationFactory<Program> factory, params Assignment[] assignments)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        var db = scope.ServiceProvider.GetRequiredService<AssignmentsDbContext>();
        db.Assignments.AddRange(assignments);
        await db.SaveChangesAsync();
    }

    private static async Task<IReadOnlyList<ParentVisibleAssignment>> Read(WebApplicationFactory<Program> factory, Guid student, int take)
    {
        await using var scope = factory.Services.CreateAsyncScope();
        var directory = scope.ServiceProvider.GetRequiredService<IParentAssignmentDirectory>();
        return (await directory.GetForParentAsync(student, Now, take, default)).ToList();
    }

    private sealed record FixedClock(DateTime UtcNow) : IClock;
}

using EgitimUssu.Modules.Assignments.Domain;
using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Assignments.Infrastructure;

/// <summary>
/// Veli Ödevler VÖ1: veliye görünür ödev satırları (desen: <see cref="StudentNotesDirectory"/>). Salt okunur.
/// Onaylı ödevin 30 gün penceresi ve sırası en son değerlendirme anına göre işler:
/// <c>GradedOnUtc ?? ApprovedOnUtc</c> (puan yalnız onaydan sonra verilir, yani puan anı hep daha yenidir).
/// <c>ApprovedOnUtc</c>'den (2026-12-03, karar 5A) önce onaylanmış eski kayıtlar
/// <c>SubmittedOnUtc ?? CompletedOnUtc ?? CreatedOnUtc</c>'ye düşer.
/// </summary>
internal sealed class ParentAssignmentDirectory : IParentAssignmentDirectory
{
    private const int ApprovedWindowDays = 30;

    private static readonly AssignmentStatus[] OpenStatuses =
    [
        AssignmentStatus.Pending,
        AssignmentStatus.InProgress,
        AssignmentStatus.Completed,
        AssignmentStatus.ReturnedForRevision,
    ];

    private readonly AssignmentsDbContext _dbContext;

    public ParentAssignmentDirectory(AssignmentsDbContext dbContext) => _dbContext = dbContext;

    public async Task<IReadOnlyCollection<ParentVisibleAssignment>> GetForParentAsync(
        Guid studentId, DateTime nowUtc, int take, CancellationToken cancellationToken)
    {
        if (take <= 0)
        {
            return [];
        }

        var mine = _dbContext.Assignments.AsNoTracking().Where(a => a.StudentId == studentId);

        var open = await mine
            .Where(a => OpenStatuses.Contains(a.Status))
            .OrderBy(a => a.DueDateUtc == null)
            .ThenBy(a => a.DueDateUtc)
            .ThenBy(a => a.CreatedOnUtc)
            .Take(take)
            .Select(a => new Row(a.Id, a.TeacherUserId, a.Title, a.Description, a.CreatedOnUtc, a.DueDateUtc, a.Status,
                a.SubmittedOnUtc, a.IsLate, a.Score, a.GradedOnUtc, a.TeacherFeedback))
            .ToListAsync(cancellationToken);

        var approved = new List<Row>();
        var room = take - open.Count;
        if (room > 0)
        {
            var since = nowUtc.AddDays(-ApprovedWindowDays);
            approved = await mine
                .Where(a => a.Status == AssignmentStatus.Approved
                    && (a.GradedOnUtc ?? a.ApprovedOnUtc ?? a.SubmittedOnUtc ?? a.CompletedOnUtc ?? a.CreatedOnUtc) >= since)
                .OrderByDescending(a => a.GradedOnUtc ?? a.ApprovedOnUtc ?? a.SubmittedOnUtc ?? a.CompletedOnUtc ?? a.CreatedOnUtc)
                .ThenBy(a => a.Id)
                .Take(room)
                .Select(a => new Row(a.Id, a.TeacherUserId, a.Title, a.Description, a.CreatedOnUtc, a.DueDateUtc, a.Status,
                    a.SubmittedOnUtc, a.IsLate, a.Score, a.GradedOnUtc, a.TeacherFeedback))
                .ToListAsync(cancellationToken);
        }

        // Enum adı materyalizasyondan sonra string'e çevrilir (sağlayıcıya ToString çevirisi bırakılmaz).
        return open.Concat(approved)
            .Select(r => new ParentVisibleAssignment(r.Id, r.TeacherUserId, r.Title, r.Description, r.CreatedOnUtc,
                r.DueDateUtc, r.Status.ToString(), r.SubmittedOnUtc, r.IsLate, r.Score, r.GradedOnUtc, r.TeacherFeedback))
            .ToArray();
    }

    private sealed record Row(
        Guid Id,
        Guid TeacherUserId,
        string Title,
        string? Description,
        DateTime CreatedOnUtc,
        DateTime? DueDateUtc,
        AssignmentStatus Status,
        DateTime? SubmittedOnUtc,
        bool IsLate,
        int? Score,
        DateTime? GradedOnUtc,
        string? TeacherFeedback);
}

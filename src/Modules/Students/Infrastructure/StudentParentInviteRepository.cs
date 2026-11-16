using EgitimUssu.Modules.Students.Application;
using EgitimUssu.Modules.Students.Domain;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Students.Infrastructure;

internal sealed class StudentParentInviteRepository : IStudentParentInviteRepository
{
    private readonly StudentsDbContext _dbContext;

    public StudentParentInviteRepository(StudentsDbContext dbContext) => _dbContext = dbContext;

    public Task AddAsync(StudentParentInvite invite, CancellationToken cancellationToken)
        => _dbContext.StudentParentInvites.AddAsync(invite, cancellationToken).AsTask();

    public Task<StudentParentInvite?> GetByInviteCodeAsync(string inviteCode, CancellationToken cancellationToken)
        => _dbContext.StudentParentInvites.FirstOrDefaultAsync(i => i.InviteCode == inviteCode, cancellationToken);

    public Task<StudentParentInvite?> GetByIdAsync(Guid inviteId, CancellationToken cancellationToken)
        => _dbContext.StudentParentInvites.FindAsync(new object?[] { inviteId }, cancellationToken).AsTask();

    public async Task<IReadOnlyCollection<StudentParentInvite>> ListPendingByStudentAsync(Guid studentId, CancellationToken cancellationToken)
        => await _dbContext.StudentParentInvites
            .Where(i => i.StudentId == studentId && i.Status == ParentInviteStatus.Pending)
            .ToArrayAsync(cancellationToken);

    public async Task<IReadOnlyCollection<StudentParentInvite>> ListByTeacherAsync(Guid teacherUserId, CancellationToken cancellationToken)
        => await _dbContext.StudentParentInvites.AsNoTracking().Where(i => i.TeacherUserId == teacherUserId).ToArrayAsync(cancellationToken);

    public async Task<bool> TryCancelAsync(Guid inviteId, CancellationToken cancellationToken)
    {
        if (_dbContext.Database.IsRelational())
            return await _dbContext.StudentParentInvites.Where(i => i.Id == inviteId && i.Status == ParentInviteStatus.Pending)
                .ExecuteUpdateAsync(s => s.SetProperty(i => i.Status, ParentInviteStatus.Cancelled), cancellationToken) == 1;
        var invite = await GetByIdAsync(inviteId, cancellationToken);
        if (invite is null || !invite.Cancel()) return false;
        await SaveChangesAsync(cancellationToken);
        return true;
    }

    public async Task ReplacePendingAsync(StudentParentInvite invite, CancellationToken cancellationToken)
    {
        if (!_dbContext.Database.IsRelational())
        {
            foreach (var old in await ListPendingByStudentAsync(invite.StudentId, cancellationToken))
                if (old.TeacherUserId == invite.TeacherUserId) old.Cancel();
            await AddAsync(invite, cancellationToken);
            await SaveChangesAsync(cancellationToken);
            return;
        }
        // Serialize renewals even when no previous invitation exists. The row lock and
        // conditional cancellation also serialize against atomic parent-code consumption.
        await _dbContext.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
        {
            _dbContext.ChangeTracker.Clear();
            await using var transaction = await _dbContext.Database.BeginTransactionAsync(cancellationToken);
            await _dbContext.Database.ExecuteSqlInterpolatedAsync(
                $"SELECT 1 FROM students.student_profiles WHERE \"Id\" = {invite.StudentId} FOR UPDATE", cancellationToken);
            await _dbContext.StudentParentInvites
                .Where(i => i.StudentId == invite.StudentId && i.TeacherUserId == invite.TeacherUserId && i.Status == ParentInviteStatus.Pending)
                .ExecuteUpdateAsync(s => s.SetProperty(i => i.Status, ParentInviteStatus.Cancelled), cancellationToken);
            await AddAsync(invite, cancellationToken);
            await SaveChangesAsync(cancellationToken);
            await transaction.CommitAsync(cancellationToken);
        });
    }

    public Task SaveChangesAsync(CancellationToken cancellationToken)
        => _dbContext.SaveChangesAsync(cancellationToken);
}

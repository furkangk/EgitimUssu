using EgitimUssu.Shared.Contracts;

namespace EgitimUssu.Tests.Unit;

/// <summary>Veli Ödevler VÖ1: çocuk paneli testlerinin ödev dizini sahtesi (çağrıyı kaydeder).</summary>
internal sealed class FakeParentAssignments(params ParentVisibleAssignment[] rows) : IParentAssignmentDirectory
{
    public (Guid StudentId, DateTime NowUtc, int Take)? LastCall { get; private set; }

    public Task<IReadOnlyCollection<ParentVisibleAssignment>> GetForParentAsync(
        Guid studentId, DateTime nowUtc, int take, CancellationToken cancellationToken)
    {
        LastCall = (studentId, nowUtc, take);
        return Task.FromResult<IReadOnlyCollection<ParentVisibleAssignment>>(rows);
    }
}

/// <summary>Veli Ödevler VÖ1: toplu öğretmen kartı sahtesi; yalnız verilen kartları, istenen kimliklerle döner.</summary>
internal sealed class FakeTeacherCards(params TeacherCard[] cards) : ITeacherDirectory
{
    public List<IReadOnlyCollection<Guid>> Requests { get; } = [];

    public Task<string?> GetDisplayNameAsync(Guid teacherUserId, CancellationToken cancellationToken)
        => Task.FromResult(cards.FirstOrDefault(c => c.UserId == teacherUserId)?.FullName);

    public Task<IReadOnlyCollection<TeacherCard>> GetCardsAsync(
        IReadOnlyCollection<Guid> teacherUserIds, CancellationToken cancellationToken)
    {
        Requests.Add(teacherUserIds);
        return Task.FromResult<IReadOnlyCollection<TeacherCard>>(
            cards.Where(c => teacherUserIds.Contains(c.UserId)).ToArray());
    }
}

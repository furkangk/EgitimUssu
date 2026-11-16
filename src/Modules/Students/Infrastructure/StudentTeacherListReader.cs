using EgitimUssu.Modules.Students.Application;
using EgitimUssu.Modules.Students.Domain;
using Microsoft.EntityFrameworkCore;
namespace EgitimUssu.Modules.Students.Infrastructure;
internal sealed class StudentTeacherListReader(StudentsDbContext db) : IStudentTeacherListReader
{
    public async Task<IReadOnlyCollection<Guid>> ListAsync(Guid studentId, CancellationToken cancellationToken)
        => await db.TeacherStudentLinks.AsNoTracking().Where(link => link.StudentId == studentId && !link.IsArchived &&
            (link.Status == TeacherStudentLinkStatus.Linked ||
             ((link.Status == TeacherStudentLinkStatus.Manual || link.Status == TeacherStudentLinkStatus.InviteSent) &&
              db.StudentProfiles.Any(profile => profile.Id == studentId && profile.Origin == StudentOrigin.TeacherManaged && profile.CreatedByTeacherUserId == link.TeacherUserId))))
            .Select(link => link.TeacherUserId).Distinct().ToArrayAsync(cancellationToken);
}

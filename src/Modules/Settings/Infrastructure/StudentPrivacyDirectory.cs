using EgitimUssu.Modules.Settings.Domain;
using EgitimUssu.Shared.Contracts;
using Microsoft.EntityFrameworkCore;

namespace EgitimUssu.Modules.Settings.Infrastructure;

internal sealed class StudentPrivacyDirectory : IStudentPrivacyDirectory
{
    private readonly SettingsDbContext _dbContext;

    private readonly IUserConsentDirectory _consents;
    public StudentPrivacyDirectory(SettingsDbContext dbContext, IUserConsentDirectory consents) { _dbContext = dbContext; _consents = consents; }

    public async Task<StudentPrivacy> GetForUserAsync(Guid userId, CancellationToken cancellationToken)
    {
        var row = await _dbContext.UserSettings
            .Where(s => s.UserId == userId)
            .Select(s => new { s.ShareStudyDataWithParent, s.ShareStudyDataWithTeacher, s.ShareTestsWithParent, s.ShareTestsWithTeacher })
            .FirstOrDefaultAsync(cancellationToken);

        var consent = await _consents.GetStudyAsync(userId, cancellationToken);
        return row is null
            ? new StudentPrivacy(ShareStudyDataWithParent: false, ShareStudyDataWithTeacher: false, ShareTestsWithParent: false, ShareTestsWithTeacher: false)
            : new StudentPrivacy(
                ShareStudyDataWithParent: row.ShareStudyDataWithParent && consent.Parent,
                ShareStudyDataWithTeacher: row.ShareStudyDataWithTeacher && consent.Teacher,
                ShareTestsWithParent: row.ShareTestsWithParent && consent.Parent,
                ShareTestsWithTeacher: row.ShareTestsWithTeacher && consent.Teacher);
    }
}

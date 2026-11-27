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
            .Select(s => new { s.ShareStudyDataWithParent, s.ShareStudyDataWithTeacher, s.PrivacyLevel })
            .FirstOrDefaultAsync(cancellationToken);

        var consent = await _consents.GetStudyAsync(userId, cancellationToken);
        return row is null
            ? new StudentPrivacy(false, false, StudyPrivacyLevel.Standard)
            : new StudentPrivacy(row.ShareStudyDataWithParent && consent.Parent, row.ShareStudyDataWithTeacher && consent.Teacher, ToContract(row.PrivacyLevel));
    }

    // M15-4: Settings.Domain enum'u → Shared.Contracts enum'u (modül sınırı).
    private static StudyPrivacyLevel ToContract(PrivacyLevel level)
        => level switch
        {
            PrivacyLevel.Limited => StudyPrivacyLevel.Limited,
            PrivacyLevel.Hidden => StudyPrivacyLevel.Hidden,
            _ => StudyPrivacyLevel.Standard
        };
}

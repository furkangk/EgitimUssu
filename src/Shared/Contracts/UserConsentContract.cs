namespace EgitimUssu.Shared.Contracts;

public static class ConsentDocuments
{
    public const string Version = "v0-taslak";
    public const string Notice = "privacy_notice";
    public const string Sharing = "study_sharing";
    public const string Account = "account_notice";
    public const string Teacher = "study_teacher";
    public const string Parent = "study_parent";
}

public sealed record StudyConsent(bool Teacher, bool Parent);
public interface IUserConsentDirectory
{
    Task<StudyConsent> GetStudyAsync(Guid userId, CancellationToken cancellationToken);
    Task RecordStudyAsync(Guid userId, bool teacher, bool parent, string version, CancellationToken cancellationToken);
}

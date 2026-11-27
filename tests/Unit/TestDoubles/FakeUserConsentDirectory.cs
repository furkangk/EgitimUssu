using EgitimUssu.Shared.Contracts;
namespace EgitimUssu.Tests.Unit.TestDoubles;
internal sealed class FakeUserConsentDirectory : IUserConsentDirectory
{
    public StudyConsent Value { get; set; } = new(false, false);
    public Task<StudyConsent> GetStudyAsync(Guid userId, CancellationToken cancellationToken) => Task.FromResult(Value);
    public Task RecordStudyAsync(Guid userId, bool teacher, bool parent, string version, CancellationToken cancellationToken) { Value = new(teacher, parent); return Task.CompletedTask; }
}

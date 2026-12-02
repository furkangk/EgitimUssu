using EgitimUssu.Modules.Study.Application;
using EgitimUssu.Modules.Study.Domain;

namespace EgitimUssu.Tests.Unit;

public sealed class StudyTestDigestComposerTests
{
    private static readonly DateTime Now = new(2026, 11, 28, 9, 0, 0, DateTimeKind.Utc);
    private static readonly Guid StudentId = Guid.NewGuid();

    private static TestResult Test(string subject, TestType type, DateTime takenOnUtc, int correct = 10, int wrong = 0)
        => new(Guid.NewGuid(), StudentId, subject, null, null, type, correct + wrong, correct, wrong, 0, 4, null, takenOnUtc, Now);

    [Fact]
    public void Compose_MockExam_IsOneRow_SectionsHidden()
    {
        var exam = new MockExam(Guid.NewGuid(), StudentId, "TYT", Now.AddDays(-1), Now);
        var sections = new[]
        {
            Test("Matematik", TestType.Subject, Now.AddDays(-1), correct: 30, wrong: 4),
            Test("Türkçe", TestType.Subject, Now.AddDays(-1), correct: 40, wrong: 2)
        };
        foreach (var s in sections)
        {
            exam.AddSubject(s);
        }
        exam.RecalculateTotalNet(new[] { 78.5m });

        var items = StudyTestDigestComposer.Compose(sections, new[] { exam }, 5);

        var item = Assert.Single(items);
        Assert.Equal("TYT · Genel deneme", item.Title);
        Assert.Equal(78.5m, item.Net);
    }

    [Theory]
    [InlineData(TestType.Topic, "Matematik · Konu testi")]
    [InlineData(TestType.Branch, "Matematik · Branş denemesi")]
    [InlineData(TestType.General, "Matematik · Genel deneme")]
    [InlineData(TestType.Subject, "Matematik · Ders denemesi")]
    public void Compose_SingleTest_TitleUsesTypeLabel(TestType type, string expected)
    {
        var items = StudyTestDigestComposer.Compose(new[] { Test("Matematik", type, Now) }, Array.Empty<MockExam>(), 5);

        Assert.Equal(expected, Assert.Single(items).Title);
    }

    [Fact]
    public void Compose_NewestFirst_TakesFive()
    {
        var tests = Enumerable.Range(0, 7).Select(i => Test("Fizik", TestType.Topic, Now.AddDays(-i))).Reverse().ToArray();

        var items = StudyTestDigestComposer.Compose(tests, Array.Empty<MockExam>(), 5);

        Assert.Equal(5, items.Count);
        Assert.Equal(items.OrderByDescending(i => i.TakenOnUtc).Select(i => i.TakenOnUtc), items.Select(i => i.TakenOnUtc));
        Assert.Equal(Now, items[0].TakenOnUtc);
    }
}

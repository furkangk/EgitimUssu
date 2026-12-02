using EgitimUssu.Modules.Study.Domain;
using EgitimUssu.Shared.Contracts;

namespace EgitimUssu.Modules.Study.Application;

/// <summary>
/// Veli paneli "Deneme sonuçları" satırlarını kurar: genel deneme (MockExam) tek satırdır ("TYT · Genel deneme"),
/// ona bağlı ders sonuçları ayrıca listelenmez; tekil testler "{Ders} · {tür}" başlığıyla gelir.
/// </summary>
public static class StudyTestDigestComposer
{
    public static IReadOnlyList<StudyTestDigestItem> Compose(IEnumerable<TestResult> tests, IEnumerable<MockExam> exams, int take)
    {
        var singles = tests
            .Where(t => t.MockExamId is null)
            .Select(t => new StudyTestDigestItem($"{t.Subject} · {Label(t.TestType)}", t.Net, t.TakenOnUtc));
        var mocks = exams
            .Select(e => new StudyTestDigestItem($"{e.ExamType} · Genel deneme", e.TotalNet, e.TakenOnUtc));

        return singles.Concat(mocks)
            .OrderByDescending(i => i.TakenOnUtc)
            .Take(take)
            .ToArray();
    }

    private static string Label(TestType type) => type switch
    {
        TestType.Branch => "Branş denemesi",
        TestType.General => "Genel deneme",
        TestType.Subject => "Ders denemesi",
        _ => "Konu testi"
    };
}

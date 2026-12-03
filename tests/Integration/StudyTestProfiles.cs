using System.Net.Http.Json;
using System.Text.Json;

namespace EgitimUssu.Tests.Integration;

/// <summary>
/// Çalışma (Study) uçları için öğrencinin <b>kendi</b> profili — mobilin <c>createSelfProfile</c> çağrısıyla aynı.
/// 2026-12-03 (karar 1A): çalışma verisinin ilk sahibi öğrenci profilinin hesabıdır; uydurma bir <c>Guid</c>
/// (profili olmayan kimlik) artık 403 alır, bu yüzden testler gerçek profil kurar.
/// </summary>
internal static class StudyTestProfiles
{
    public static async Task<Guid> CreateSelfAsync(HttpClient client)
    {
        using var meResponse = await client.GetAsync("/api/identity/me");
        meResponse.EnsureSuccessStatusCode();
        using var me = JsonDocument.Parse(await meResponse.Content.ReadAsStringAsync());
        var userId = me.RootElement.GetProperty("userId").GetGuid();

        using var created = await client.PostAsJsonAsync("/api/students/profiles", new
        {
            userId, fullName = "Çalışma Öğrencisi", gradeLevel = "Belirtilmedi", origin = 2,
            subjects = Array.Empty<object>()
        });
        var body = await created.Content.ReadAsStringAsync();
        if (!created.IsSuccessStatusCode)
        {
            throw new InvalidOperationException($"Öğrenci profili açılamadı: {(int)created.StatusCode} {body}");
        }

        using var profile = JsonDocument.Parse(body);
        return profile.RootElement.GetProperty("id").GetGuid();
    }
}

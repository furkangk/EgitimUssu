using EgitimUssu.Modules.Settings.Infrastructure;
using EgitimUssu.Shared.Infrastructure.Messaging;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
using Microsoft.Extensions.DependencyInjection;
using Npgsql;

namespace EgitimUssu.Tests.Integration;

[Collection("containers")]
public sealed class RealStudySharingMigrationTests(ContainerFixture fixture)
{
    [SkippableFact]
    public async Task Migration_MapsLevelsToFourFlags()
    {
        Skip.IfNot(fixture.Available, "Docker gerekli.");
        using var infra = RealInfrastructure.Use(fixture);
        await using var factory = new WebApplicationFactory<Program>();
        await using var scope = factory.Services.CreateAsyncScope();
        var database = "h1_sharing_" + Guid.NewGuid().ToString("N");
        await using var admin = new NpgsqlConnection(fixture.PostgresConnectionString);
        await admin.OpenAsync();
        await using (var create = new NpgsqlCommand($"CREATE DATABASE {database}", admin)) await create.ExecuteNonQueryAsync();
        try
        {
            var cs = new NpgsqlConnectionStringBuilder(fixture.PostgresConnectionString) { Database = database };
            var options = new DbContextOptionsBuilder<SettingsDbContext>().UseNpgsql(cs.ConnectionString,
                o => o.MigrationsHistoryTable("__EFMigrationsHistory", "settings")).Options;
            await using var db = new SettingsDbContext(options, scope.ServiceProvider.GetRequiredService<IDomainEventMapper>());
            var migrator = db.GetService<IMigrator>();
            var migrations = db.Database.GetMigrations().ToArray();
            var splitIndex = Array.FindIndex(migrations, m => m.EndsWith("_SplitStudySharingDropPrivacyLevel", StringComparison.Ordinal));
            Assert.True(splitIndex > 0, "SplitStudySharingDropPrivacyLevel migration'i bulunamadi.");
            await migrator.MigrateAsync(migrations[splitIndex - 1]);

            var standard = Guid.NewGuid(); var limited = Guid.NewGuid(); var hidden = Guid.NewGuid();
            foreach (var (user, level) in new[] { (standard, "Standard"), (limited, "Limited"), (hidden, "Hidden") })
            {
                await db.Database.ExecuteSqlInterpolatedAsync($"""
                    INSERT INTO settings.user_settings ("Id", "UserId", "PushNotificationsEnabled", "EmailNotificationsEnabled", "UpcomingLessonReminderEnabled", "HomeworkReminderEnabled", "PaymentReminderEnabled", "WeeklySummaryEnabled", "ShareStudyDataWithTeacher", "ShareStudyDataWithParent", "PrivacyLevel", "SessionTerminationPolicy", "LastUpdatedOnUtc")
                    VALUES ({Guid.NewGuid()}, {user}, true, true, true, true, true, true, true, true, {level}, 'KeepLatest', {DateTime.UtcNow})
                    """);
            }

            await migrator.MigrateAsync();

            var rows = await db.UserSettings.AsNoTracking().ToDictionaryAsync(s => s.UserId);
            AssertFlags(rows[standard], true, true, true, true);
            AssertFlags(rows[limited], true, true, false, false);
            AssertFlags(rows[hidden], false, false, false, false);

            // Down görünürlüğü genişletmemeli: Limited/Hidden düzeyleri geri gelir.
            await migrator.MigrateAsync(migrations[splitIndex - 1]);
            var levels = new Dictionary<Guid, string>();
            await using (var conn = new NpgsqlConnection(cs.ConnectionString))
            {
                await conn.OpenAsync();
                await using var cmd = new NpgsqlCommand("""SELECT "UserId", "PrivacyLevel" FROM settings.user_settings""", conn);
                await using var reader = await cmd.ExecuteReaderAsync();
                while (await reader.ReadAsync()) levels[reader.GetGuid(0)] = reader.GetString(1);
            }
            Assert.Equal("Standard", levels[standard]);
            Assert.Equal("Limited", levels[limited]);
            Assert.Equal("Hidden", levels[hidden]);
        }
        finally
        {
            NpgsqlConnection.ClearAllPools();
            await using var drop = new NpgsqlCommand($"DROP DATABASE {database} WITH (FORCE)", admin);
            await drop.ExecuteNonQueryAsync();
        }
    }

    private static void AssertFlags(EgitimUssu.Modules.Settings.Domain.UserSetting row, bool studyTeacher, bool studyParent, bool testsTeacher, bool testsParent)
    {
        Assert.Equal(studyTeacher, row.ShareStudyDataWithTeacher);
        Assert.Equal(studyParent, row.ShareStudyDataWithParent);
        Assert.Equal(testsTeacher, row.ShareTestsWithTeacher);
        Assert.Equal(testsParent, row.ShareTestsWithParent);
    }
}

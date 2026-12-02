using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace EgitimUssu.Modules.Settings.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class SplitStudySharingDropPrivacyLevel : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "ShareTestsWithParent",
                schema: "settings",
                table: "user_settings",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "ShareTestsWithTeacher",
                schema: "settings",
                table: "user_settings",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            // Eski çalışma bayrakları hem çalışma hem deneme anlamına geliyordu: denemeye kopyala,
            // sonra düzeyi bayraklara çevir (Hidden → hepsi kapalı, Limited → deneme kapalı).
            migrationBuilder.Sql("""UPDATE settings.user_settings SET "ShareTestsWithTeacher" = "ShareStudyDataWithTeacher", "ShareTestsWithParent" = "ShareStudyDataWithParent";""");
            migrationBuilder.Sql("""UPDATE settings.user_settings SET "ShareStudyDataWithTeacher" = false, "ShareStudyDataWithParent" = false, "ShareTestsWithTeacher" = false, "ShareTestsWithParent" = false WHERE "PrivacyLevel" = 'Hidden';""");
            migrationBuilder.Sql("""UPDATE settings.user_settings SET "ShareTestsWithTeacher" = false, "ShareTestsWithParent" = false WHERE "PrivacyLevel" = 'Limited';""");

            migrationBuilder.DropColumn(
                name: "PrivacyLevel",
                schema: "settings",
                table: "user_settings");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "PrivacyLevel",
                schema: "settings",
                table: "user_settings",
                type: "character varying(32)",
                maxLength: 32,
                nullable: false,
                defaultValue: "Standard");

            // Geri alırken görünürlüğü genişletme: çalışma açık + deneme kapalı → Limited, hepsi kapalı → Hidden.
            migrationBuilder.Sql("""UPDATE settings.user_settings SET "PrivacyLevel" = 'Limited' WHERE ("ShareStudyDataWithTeacher" OR "ShareStudyDataWithParent") AND NOT "ShareTestsWithTeacher" AND NOT "ShareTestsWithParent";""");
            migrationBuilder.Sql("""UPDATE settings.user_settings SET "PrivacyLevel" = 'Hidden' WHERE NOT "ShareStudyDataWithTeacher" AND NOT "ShareStudyDataWithParent" AND NOT "ShareTestsWithTeacher" AND NOT "ShareTestsWithParent";""");

            migrationBuilder.DropColumn(
                name: "ShareTestsWithParent",
                schema: "settings",
                table: "user_settings");

            migrationBuilder.DropColumn(
                name: "ShareTestsWithTeacher",
                schema: "settings",
                table: "user_settings");
        }
    }
}

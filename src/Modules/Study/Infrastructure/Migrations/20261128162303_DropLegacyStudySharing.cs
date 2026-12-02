using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace EgitimUssu.Modules.Study.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class DropLegacyStudySharing : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsSharedWithParent",
                schema: "study",
                table: "test_results");

            migrationBuilder.DropColumn(
                name: "IsSharedWithTeacher",
                schema: "study",
                table: "test_results");

            migrationBuilder.DropColumn(
                name: "ShareStudyWithParent",
                schema: "study",
                table: "study_students");

            migrationBuilder.DropColumn(
                name: "ShareStudyWithTeacher",
                schema: "study",
                table: "study_students");

            migrationBuilder.DropColumn(
                name: "ShareTestsWithParent",
                schema: "study",
                table: "study_students");

            migrationBuilder.DropColumn(
                name: "ShareTestsWithTeacher",
                schema: "study",
                table: "study_students");

            migrationBuilder.DropColumn(
                name: "IsSharedWithParent",
                schema: "study",
                table: "study_sessions");

            migrationBuilder.DropColumn(
                name: "IsSharedWithTeacher",
                schema: "study",
                table: "study_sessions");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsSharedWithParent",
                schema: "study",
                table: "test_results",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsSharedWithTeacher",
                schema: "study",
                table: "test_results",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "ShareStudyWithParent",
                schema: "study",
                table: "study_students",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "ShareStudyWithTeacher",
                schema: "study",
                table: "study_students",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "ShareTestsWithParent",
                schema: "study",
                table: "study_students",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "ShareTestsWithTeacher",
                schema: "study",
                table: "study_students",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsSharedWithParent",
                schema: "study",
                table: "study_sessions",
                type: "boolean",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsSharedWithTeacher",
                schema: "study",
                table: "study_sessions",
                type: "boolean",
                nullable: false,
                defaultValue: false);
        }
    }
}

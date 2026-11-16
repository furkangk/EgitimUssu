using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace EgitimUssu.Modules.Students.Infrastructure.Migrations
{
    /// <inheritdoc />
    public partial class ParentInviteIssuer : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "TeacherUserId",
                schema: "students",
                table: "student_parent_invites",
                newName: "InviterUserId");

            migrationBuilder.RenameIndex(
                name: "IX_student_parent_invites_TeacherUserId",
                schema: "students",
                table: "student_parent_invites",
                newName: "IX_student_parent_invites_InviterUserId");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "InviterUserId",
                schema: "students",
                table: "student_parent_invites",
                newName: "TeacherUserId");

            migrationBuilder.RenameIndex(
                name: "IX_student_parent_invites_InviterUserId",
                schema: "students",
                table: "student_parent_invites",
                newName: "IX_student_parent_invites_TeacherUserId");
        }
    }
}

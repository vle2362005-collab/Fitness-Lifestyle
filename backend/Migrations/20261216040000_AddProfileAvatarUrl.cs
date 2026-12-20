using FitnessLifestyle.API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace FitnessLifestyle.API.Migrations;

[DbContext(typeof(ApplicationDbContext))]
[Migration("20261216040000_AddProfileAvatarUrl")]
public sealed class AddProfileAvatarUrl : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            IF OBJECT_ID(N'[MedicalProfiles]', N'U') IS NOT NULL
               AND COL_LENGTH('MedicalProfiles', 'AvatarUrl') IS NULL
            BEGIN
                ALTER TABLE [MedicalProfiles] ADD [AvatarUrl] nvarchar(500) NULL;
            END
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            IF OBJECT_ID(N'[MedicalProfiles]', N'U') IS NOT NULL
               AND COL_LENGTH('MedicalProfiles', 'AvatarUrl') IS NOT NULL
            BEGIN
                ALTER TABLE [MedicalProfiles] DROP COLUMN [AvatarUrl];
            END
            """);
    }
}

using FitnessLifestyle.API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace FitnessLifestyle.API.Migrations;

[DbContext(typeof(ApplicationDbContext))]
[Migration("20261216020000_AddCommunityPostImage")]
public sealed class AddCommunityPostImage : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            IF OBJECT_ID(N'[CommunityPosts]', N'U') IS NOT NULL
               AND COL_LENGTH('CommunityPosts', 'ImageUrl') IS NULL
            BEGIN
                ALTER TABLE [CommunityPosts] ADD [ImageUrl] nvarchar(500) NULL;
            END
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            IF OBJECT_ID(N'[CommunityPosts]', N'U') IS NOT NULL
               AND COL_LENGTH('CommunityPosts', 'ImageUrl') IS NOT NULL
            BEGIN
                ALTER TABLE [CommunityPosts] DROP COLUMN [ImageUrl];
            END
            """);
    }
}

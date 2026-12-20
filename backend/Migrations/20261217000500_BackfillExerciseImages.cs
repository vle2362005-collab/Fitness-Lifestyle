using FitnessLifestyle.API.Data;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace FitnessLifestyle.API.Migrations;

[DbContext(typeof(ApplicationDbContext))]
[Migration("20261217000500_BackfillExerciseImages")]
public sealed class BackfillExerciseImages : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        migrationBuilder.Sql("""
            IF OBJECT_ID(N'[Exercises]', N'U') IS NOT NULL
            BEGIN
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/a3b78db5a2a0485aafd2a28cf93436f8.png' WHERE [Name] = N'Squat' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/ec3d079bf9a6435fb26e768444da8a70.png' WHERE [Name] = N'Push-up' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/f25245c248d34c779c18ed689eebeb80.png' WHERE [Name] = N'Plank' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/bird_dog.png' WHERE [Name] = N'Bird Dog' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/prone_w_raise.png' WHERE [Name] = N'Prone W Raise' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/wall_pushup.png' WHERE [Name] = N'Chống đẩy tường' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/knee_pushup.png' WHERE [Name] = N'Chống đẩy gối' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/bicep_curl.png' WHERE [Name] = N'Cuốn tay trước' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/tricep_extension.png' WHERE [Name] = N'Duỗi tay sau' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/lateral_raise.png' WHERE [Name] = N'Nâng tay ngang' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/a4137cda5f914b24b3fe44cf73c60b17.png' WHERE [Name] = N'Trượt tay trên tường' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/sit_to_stand.png' WHERE [Name] LIKE N'Đứng lên%ngồi xuống' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/glute_bridge.png' WHERE [Name] = N'Nâng hông' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/dead_bug.png' WHERE [Name] = N'Dead Bug' AND ISNULL([ImageUrl], N'') = N'';
                UPDATE [Exercises] SET [ImageUrl] = N'/uploads/exercises/knee_plank.png' WHERE [Name] = N'Plank gối' AND ISNULL([ImageUrl], N'') = N'';
            END
            """);
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
    }
}

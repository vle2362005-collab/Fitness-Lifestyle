using FitnessLifestyle.API.Data;
using FitnessLifestyle.API.Services.PoseCoach;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;

namespace FitnessLifestyle.API.Migrations;

[DbContext(typeof(ApplicationDbContext))]
[Migration("20261216030000_BackfillExerciseAiCoachMetadata")]
public sealed class BackfillExerciseAiCoachMetadata : Migration
{
    protected override void Up(MigrationBuilder migrationBuilder)
    {
        var mappings = new (string Name, string CoachKey)[]
        {
            ("Squat", "squat"),
            ("Push-up", "pushup"),
            ("Plank", "plank"),
            ("Bird Dog", "bird_dog"),
            ("Prone W Raise", "prone_w_raise"),
            ("Chống đẩy tường", "wall_pushup"),
            ("Chống đẩy gối", "knee_pushup"),
            ("Cuốn tay trước", "bicep_curl"),
            ("Duỗi tay sau", "tricep_extension"),
            ("Nâng tay ngang", "lateral_raise"),
            ("Trượt tay trên tường", "wall_slide"),
            ("Đứng lên – ngồi xuống", "sit_to_stand"),
            ("Nâng hông", "glute_bridge"),
            ("Dead Bug", "dead_bug"),
            ("Plank gối", "knee_plank")
        };

        foreach (var (name, key) in mappings)
        {
            var meta = ExerciseAiCatalog.ByCoachKey[key];
            var sqlName = name.Replace("'", "''");
            var sqlVideo = meta.VideoUrl.Replace("'", "''");
            var sqlPose = meta.PoseAngles.Replace("'", "''");
            var sqlAi = meta.AiConfig.Replace("'", "''");

            migrationBuilder.Sql($"""
                UPDATE [Exercises]
                SET
                    [VideoUrl] = CASE WHEN [VideoUrl] IS NULL OR LTRIM(RTRIM([VideoUrl])) = N'' THEN N'{sqlVideo}' ELSE [VideoUrl] END,
                    [PoseAngles] = CASE WHEN [PoseAngles] IS NULL OR LTRIM(RTRIM([PoseAngles])) = N'' THEN N'{sqlPose}' ELSE [PoseAngles] END,
                    [AiConfig] = N'{sqlAi}'
                WHERE [Name] = N'{sqlName}';
                """);
        }
    }

    protected override void Down(MigrationBuilder migrationBuilder)
    {
        // Giữ nguyên dữ liệu cấu hình AI Coach đã điền để không làm mất cấu hình bài tập.
    }
}

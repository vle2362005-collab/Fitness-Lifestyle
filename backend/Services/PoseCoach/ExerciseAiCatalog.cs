using FitnessLifestyle.API.Models;
using FitnessLifestyle.Coach;

namespace FitnessLifestyle.API.Services.PoseCoach;

public sealed record ExerciseAiMetadata(
    string CoachKey,
    string ImageUrl,
    string VideoUrl,
    string PoseAngles,
    string AiConfig
);

public static class ExerciseAiCatalog
{
    public static readonly IReadOnlyDictionary<string, ExerciseAiMetadata> ByCoachKey =
        new Dictionary<string, ExerciseAiMetadata>(StringComparer.OrdinalIgnoreCase)
        {
            ["squat"] = new(
                "squat",
                "/uploads/exercises/a3b78db5a2a0485aafd2a28cf93436f8.png",
                "squat_tutorial.mp4",
                """{"primaryJoint":"knee","metric":"Góc đầu gối (Hông - Gối - Cổ chân)","points":["hip","knee","ankle"],"readyAngle":155,"targetAngle":105,"alignment":"Góc nghiêng thân trên <= 55°","view":"side"}""",
                """{"coachKey":"squat","mode":"squat","movement":"flexion","metricName":"Góc đầu gối","points":["hip","knee","ankle"],"readyAngle":155,"targetAngle":105,"alignmentMax":55,"minScore":0.36,"minRepMs":450,"instruction":"Đặt camera ngang thân người, thấy đủ vai - hông - gối - cổ chân. Hạ hông đến khi góc gối <= 105° rồi đứng thẳng >= 155°."}"""
            ),
            ["pushup"] = new(
                "pushup",
                "/uploads/exercises/ec3d079bf9a6435fb26e768444da8a70.png",
                "pushup_tutorial.mp4",
                """{"primaryJoint":"elbow","metric":"Góc khuỷu tay (Vai - Khuỷu - Cổ tay)","points":["shoulder","elbow","wrist"],"readyAngle":155,"targetAngle":105,"alignment":"Thẳng vai - hông - cổ chân >= 150°","view":"side"}""",
                """{"coachKey":"pushup","mode":"pushup","movement":"flexion","metricName":"Góc khuỷu tay","points":["shoulder","elbow","wrist"],"readyAngle":155,"targetAngle":105,"alignmentMin":150,"minScore":0.36,"minRepMs":450,"instruction":"Đặt camera ngang thân người. Giữ vai - hông - cổ chân thẳng >= 150°, hạ khuỷu <= 105° rồi đẩy thẳng >= 155°."}"""
            ),
            ["plank"] = new(
                "plank",
                "/uploads/exercises/f25245c248d34c779c18ed689eebeb80.png",
                "plank_tutorial.mp4",
                """{"trackingMode":"time","primaryJoint":"hip","metric":"Độ thẳng thân (Vai - Hông - Cổ chân)","points":["shoulder","hip","ankle"],"readyAngle":148,"targetAngle":148,"alignment":"Giữ thẳng trục vai - hông - cổ chân >= 148° (tính thời gian & calo)","view":"side"}""",
                """{"coachKey":"plank","trackingMode":"time","mode":"plank","movement":"isometric_hold","metricName":"Độ thẳng vai - hông - cổ chân","points":["shoulder","hip","ankle"],"readyAngle":148,"targetAngle":148,"minScore":0.26,"instruction":"Bài tập tính theo thời gian giữ (không đếm reps). Đặt camera ngang thân người, giữ vai - hông - cổ chân thẳng >= 148° — Calo được tính trực tiếp theo thời gian giữ tư thế."}"""
            ),
            ["bird_dog"] = new(
                "bird_dog",
                "/uploads/exercises/bird_dog.png",
                "bird_dog_tutorial.mp4",
                """{"primaryJoint":"hip","metric":"Góc duỗi hông (Vai - Hông - Gối)","points":["shoulder","hip","knee"],"readyAngle":112,"targetAngle":148,"alignment":"Thân ngang mặt sàn <= 38°","view":"side"}""",
                """{"coachKey":"bird_dog","mode":"bird_dog","movement":"extension","metricName":"Góc duỗi hông chân sau","points":["shoulder","hip","knee"],"readyAngle":112,"targetAngle":148,"alignmentMax":38,"minScore":0.36,"minRepMs":450,"instruction":"Chống 4 điểm nhìn ngang camera. Giữ lưng phẳng, duỗi chân sau cho góc vai-hông-gối >= 148° rồi thu về <= 112°."}"""
            ),
            ["prone_w_raise"] = new(
                "prone_w_raise",
                "/uploads/exercises/prone_w_raise.png",
                "prone_w_raise_tutorial.mp4",
                """{"primaryJoint":"shoulder","metric":"Góc mở vai chữ W (Hông - Vai - Khuỷu)","points":["hip","shoulder","elbow"],"readyAngle":42,"targetAngle":75,"alignment":"Thân nằm ngang ổn định <= 35°","view":"side"}""",
                """{"coachKey":"prone_w_raise","mode":"prone_w_raise","movement":"extension","metricName":"Góc mở vai chữ W","points":["hip","shoulder","elbow"],"readyAngle":42,"targetAngle":75,"alignmentMax":35,"minScore":0.36,"minRepMs":400,"instruction":"Nằm sấp, gập khuỷu chữ W. Nâng khuỷu mở góc hông-vai-khuỷu >= 75° để siết bả vai rồi hạ chậm về <= 42°."}"""
            ),
            ["wall_pushup"] = new(
                "wall_pushup",
                "/uploads/exercises/wall_pushup.png",
                "wall_pushup_tutorial.mp4",
                """{"primaryJoint":"elbow","metric":"Góc khuỷu tay (Vai - Khuỷu - Cổ tay)","points":["shoulder","elbow","wrist"],"readyAngle":152,"targetAngle":105,"alignment":"Thẳng vai - hông - cổ chân >= 148°","view":"side"}""",
                """{"coachKey":"wall_pushup","mode":"wall_pushup","movement":"flexion","metricName":"Góc khuỷu tay","points":["shoulder","elbow","wrist"],"readyAngle":152,"targetAngle":105,"alignmentMin":148,"minScore":0.36,"minRepMs":450,"instruction":"Đứng nghiêng người chống tay vào tường, camera quay ngang. Gập khuỷu <= 105° rồi đẩy thẳng >= 152°, giữ thân thẳng."}"""
            ),
            ["knee_pushup"] = new(
                "knee_pushup",
                "/uploads/exercises/knee_pushup.png",
                "knee_pushup_tutorial.mp4",
                """{"primaryJoint":"elbow","metric":"Góc khuỷu tay (Vai - Khuỷu - Cổ tay)","points":["shoulder","elbow","wrist"],"readyAngle":152,"targetAngle":102,"alignment":"Thẳng vai - hông - gối >= 146°","view":"side"}""",
                """{"coachKey":"knee_pushup","mode":"knee_pushup","movement":"flexion","metricName":"Góc khuỷu tay","points":["shoulder","elbow","wrist"],"readyAngle":152,"targetAngle":102,"alignmentMin":146,"minScore":0.36,"minRepMs":450,"instruction":"Quỳ gối trên thảm, camera quay ngang. Giữ thẳng trục vai-hông-gối >= 146°, hạ khuỷu <= 102° rồi đẩy thẳng >= 152°."}"""
            ),
            ["bicep_curl"] = new(
                "bicep_curl",
                "/uploads/exercises/bicep_curl.png",
                "bicep_curl_tutorial.mp4",
                """{"primaryJoint":"elbow","metric":"Góc gập khuỷu tay (Vai - Khuỷu - Cổ tay)","points":["shoulder","elbow","wrist"],"readyAngle":146,"targetAngle":68,"alignment":"Cánh tay trên áp thân <= 45°","view":"side"}""",
                """{"coachKey":"bicep_curl","mode":"bicep_curl","movement":"flexion","metricName":"Góc gập khuỷu tay","points":["shoulder","elbow","wrist"],"readyAngle":146,"targetAngle":68,"alignmentMax":45,"minScore":0.36,"minRepMs":450,"instruction":"Đứng ngang hoặc chếch camera, giữ khuỷu gần thân (hông-vai-khuỷu <= 45°). Gập cẳng tay <= 68° rồi hạ duỗi >= 146°."}"""
            ),
            ["tricep_extension"] = new(
                "tricep_extension",
                "/uploads/exercises/tricep_extension.png",
                "tricep_extension_tutorial.mp4",
                """{"primaryJoint":"elbow","metric":"Góc duỗi khuỷu tay (Vai - Khuỷu - Cổ tay)","points":["shoulder","elbow","wrist"],"readyAngle":95,"targetAngle":148,"alignment":"Giữ thân trên ổn định <= 45°","view":"side"}""",
                """{"coachKey":"tricep_extension","mode":"tricep_extension","movement":"extension","metricName":"Góc duỗi khuỷu tay","points":["shoulder","elbow","wrist"],"readyAngle":95,"targetAngle":148,"alignmentMax":45,"minScore":0.36,"minRepMs":400,"instruction":"Cố định cánh tay trên, camera quay ngang. Bắt đầu từ khuỷu gập <= 95°, duỗi thẳng tay sau >= 148° rồi thu chậm về."}"""
            ),
            ["lateral_raise"] = new(
                "lateral_raise",
                "/uploads/exercises/lateral_raise.png",
                "lateral_raise_tutorial.mp4",
                """{"primaryJoint":"shoulder","metric":"Góc dạng vai (Hông - Vai - Khuỷu)","points":["hip","shoulder","elbow"],"readyAngle":32,"targetAngle":75,"alignment":"Thân trên đứng thẳng <= 28°","view":"front"}""",
                """{"coachKey":"lateral_raise","mode":"lateral_raise","movement":"extension","metricName":"Góc dạng khớp vai","points":["hip","shoulder","elbow"],"readyAngle":32,"targetAngle":75,"alignmentMax":28,"minScore":0.36,"minRepMs":450,"instruction":"Đứng chính diện camera, giữ lưng thẳng. Nâng tay sang ngang đến góc vai >= 75° rồi hạ có kiểm soát về <= 32°."}"""
            ),
            ["wall_slide"] = new(
                "wall_slide",
                "/uploads/exercises/a4137cda5f914b24b3fe44cf73c60b17.png",
                "wall_slide_tutorial.mp4",
                """{"primaryJoint":"shoulder","metric":"Góc nâng vai trượt tường (Hông - Vai - Khuỷu)","points":["hip","shoulder","elbow"],"readyAngle":88,"targetAngle":136,"alignment":"Lưng áp tường thẳng <= 28°","view":"front"}""",
                """{"coachKey":"wall_slide","mode":"wall_slide","movement":"extension","metricName":"Góc nâng khớp vai","points":["hip","shoulder","elbow"],"readyAngle":88,"targetAngle":136,"alignmentMax":28,"minScore":0.36,"minRepMs":500,"instruction":"Đứng tựa lưng vào tường, camera chính diện hoặc chếch. Trượt tay lên cao đạt góc vai >= 136° rồi hạ về ngang vai <= 88°."}"""
            ),
            ["sit_to_stand"] = new(
                "sit_to_stand",
                "/uploads/exercises/sit_to_stand.png",
                "sit_to_stand_tutorial.mp4",
                """{"primaryJoint":"knee","metric":"Góc đầu gối (Hông - Gối - Cổ chân)","points":["hip","knee","ankle"],"readyAngle":155,"targetAngle":105,"alignment":"Thân nghiêng trước <= 52°","view":"side"}""",
                """{"coachKey":"sit_to_stand","mode":"sit_to_stand","movement":"flexion","metricName":"Góc đầu gối","points":["hip","knee","ankle"],"readyAngle":155,"targetAngle":105,"alignmentMax":52,"minScore":0.36,"minRepMs":450,"instruction":"Đặt camera ngang cạnh ghế. Ngồi chạm ghế đến góc gối <= 105° rồi đứng thẳng hoàn toàn >= 155°, giữ lưng kiểm soát."}"""
            ),
            ["glute_bridge"] = new(
                "glute_bridge",
                "/uploads/exercises/glute_bridge.png",
                "glute_bridge_tutorial.mp4",
                """{"primaryJoint":"hip","metric":"Góc mở khớp hông (Vai - Hông - Gối)","points":["shoulder","hip","knee"],"readyAngle":128,"targetAngle":158,"alignment":"Giữ gối gập ổn định <= 135°","view":"side"}""",
                """{"coachKey":"glute_bridge","mode":"glute_bridge","movement":"extension","metricName":"Góc mở khớp hông","points":["shoulder","hip","knee"],"readyAngle":128,"targetAngle":158,"alignmentMax":135,"minScore":0.36,"minRepMs":450,"instruction":"Nằm ngửa co gối, camera quay ngang. Đẩy hông lên thẳng trục vai-hông-gối >= 158° rồi hạ nhẹ về <= 128°."}"""
            ),
            ["dead_bug"] = new(
                "dead_bug",
                "/uploads/exercises/dead_bug.png",
                "dead_bug_tutorial.mp4",
                """{"primaryJoint":"hip","metric":"Góc mở hông chân duỗi (Vai - Hông - Gối)","points":["shoulder","hip","knee"],"readyAngle":108,"targetAngle":146,"alignment":"Lưng áp sát sàn <= 32°","view":"side"}""",
                """{"coachKey":"dead_bug","mode":"dead_bug","movement":"extension","metricName":"Góc duỗi chân kiểm soát core","points":["shoulder","hip","knee"],"readyAngle":108,"targetAngle":146,"alignmentMax":32,"minScore":0.36,"minRepMs":450,"instruction":"Nằm ngửa co gối 90°, camera quay ngang. Giữ lưng áp sàn, duỗi chân mở góc hông >= 146° rồi thu về <= 108°."}"""
            ),
            ["knee_plank"] = new(
                "knee_plank",
                "/uploads/exercises/knee_plank.png",
                "knee_plank_tutorial.mp4",
                """{"trackingMode":"time","primaryJoint":"hip","metric":"Độ thẳng thân trên (Vai - Hông - Gối)","points":["shoulder","hip","knee"],"readyAngle":144,"targetAngle":144,"alignment":"Giữ thẳng trục vai - hông - gối >= 144° (tính thời gian & calo)","view":"side"}""",
                """{"coachKey":"knee_plank","trackingMode":"time","mode":"knee_plank","movement":"isometric_hold","metricName":"Độ thẳng vai - hông - gối","points":["shoulder","hip","knee"],"readyAngle":144,"targetAngle":144,"minScore":0.26,"instruction":"Bài tập tính theo thời gian giữ (không đếm reps). Chống khuỷu và quỳ gối, camera quay ngang giữ thẳng vai - hông - gối >= 144° — Calo tính trực tiếp theo thời gian giữ."}"""
            )
        };

    public static bool ApplyTo(Exercise exercise)
    {
        var key = PoseReplay.ResolveExerciseKey(exercise.Name);
        if (key is null || !ByCoachKey.TryGetValue(key, out var meta)) return false;

        var changed = false;
        if (string.IsNullOrWhiteSpace(exercise.ImageUrl))
        {
            exercise.ImageUrl = meta.ImageUrl;
            changed = true;
        }
        if (string.IsNullOrWhiteSpace(exercise.VideoUrl))
        {
            exercise.VideoUrl = meta.VideoUrl;
            changed = true;
        }
        if (string.IsNullOrWhiteSpace(exercise.PoseAngles) || exercise.PoseAngles.Contains("mỗi 3s", StringComparison.OrdinalIgnoreCase))
        {
            exercise.PoseAngles = meta.PoseAngles;
            changed = true;
        }
        if (string.IsNullOrWhiteSpace(exercise.AiConfig)
            || !exercise.AiConfig.Contains("\"coachKey\"", StringComparison.Ordinal)
            || exercise.AiConfig.Contains("holdBlockMs", StringComparison.Ordinal))
        {
            exercise.AiConfig = meta.AiConfig;
            changed = true;
        }
        return changed;
    }
}

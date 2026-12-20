namespace FitnessLifestyle.Coach;

// x/y in [0,1] in the same oriented camera image (after undoing model padding).
public sealed record PosePoint(double X, double Y, double Score);
public sealed record PoseFrame(
    int Sequence, long TimestampMs, int Width, int Height,
    Dictionary<string, PosePoint?>? Points);
public sealed record PoseReplayRequest(string? Exercise, List<PoseFrame?>? Frames);

/// <summary>Cảnh báo chi tiết cho từng rep chưa chuẩn kỹ thuật sau khi đã đếm rep.</summary>
public sealed record RepAlert(
    int RepNumber,
    string IssueCode,
    double PeakAngle,
    double TargetAngle,
    string Message);

public sealed record PoseStep(
    int Sequence,
    long TimestampMs,
    string Phase,
    bool Tracking,
    double? AngleDegrees,
    int CompletedReps,
    int FormOkReps,
    int PartialAttempts,
    string? FeedbackCode,
    string TrackingMode = "reps",
    double HoldSeconds = 0,
    double GoodHoldSeconds = 0,
    IReadOnlyList<RepAlert>? RepAlerts = null);

public sealed record PoseReplayResult(
    string Exercise, string EngineVersion, int TrackedFrames,
    PoseStep Summary, List<PoseStep> Timeline);

/// <summary>
/// Deterministic biomechanics pose engine supporting all 15 catalog exercises.
/// - Time-based holds (Plank, Plank gối): track hold duration & posture quality (no fake reps).
/// - Rep-based exercises (13 exercises): two-tier detection — count every real rep accurately first,
///   then flag exact rep numbers (#1, #2, ...) that missed strict depth or alignment standards.
/// </summary>
public static class PoseReplay
{
    public const string EngineVersion = "coach-csharp-04";
    public const int MaxFrames = 1200;

    private enum MovementMode { Flexion, Extension, IsometricHold }
    private enum AngleMetric { Knee, Elbow, ShoulderAbduction, HipExtension }
    private enum AlignmentMetric { TorsoLeanVertical, BodyLineAnkle, BodyLineKnee, UpperArmStable, TorsoHorizontal, KneeStable }

    private sealed record Rule(
        string Id,
        MovementMode Mode,
        AngleMetric PrimaryMetric,
        AlignmentMetric Alignment,
        double CountReadyAngle,
        double CountTargetAngle,
        double StrictTargetAngle,
        double HysteresisDeg,
        double AlignmentThreshold,
        bool AlignmentMustBeLessOrEqual,
        long MinRepMs,
        string PrimaryJointLabel,
        string AlignmentWarningText,
        string[] Joints);

    private static readonly Dictionary<string, Rule> Rules = new(StringComparer.OrdinalIgnoreCase)
    {
        // 1. Squat: Đếm rep khi gập gối <= 136° rồi đứng lên >= 146°; chuẩn kỹ thuật <= 105°, lưng nghiêng <= 55°
        ["squat"] = new("squat", MovementMode.Flexion, AngleMetric.Knee, AlignmentMetric.TorsoLeanVertical,
            CountReadyAngle: 146, CountTargetAngle: 136, StrictTargetAngle: 105, HysteresisDeg: 6,
            AlignmentThreshold: 55, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc gối", AlignmentWarningText: "thân trên nghiêng quá mức (cần giữ lưng thẳng hơn)",
            Joints: ["shoulder", "hip", "knee", "ankle"]),

        // 2. Push-up: Đếm rep khi hạ khuỷu <= 130° rồi đẩy lên >= 142°; chuẩn kỹ thuật <= 105°, thẳng trục >= 150°
        ["pushup"] = new("pushup", MovementMode.Flexion, AngleMetric.Elbow, AlignmentMetric.BodyLineAnkle,
            CountReadyAngle: 142, CountTargetAngle: 130, StrictTargetAngle: 105, HysteresisDeg: 6,
            AlignmentThreshold: 150, AlignmentMustBeLessOrEqual: false, MinRepMs: 280,
            PrimaryJointLabel: "Góc khuỷu tay", AlignmentWarningText: "trục vai – hông – cổ chân bị võng hoặc nhô mông",
            Joints: ["shoulder", "elbow", "wrist", "hip", "ankle"]),

        // 3. Plank (GIỮ THỜI GIAN — KHÔNG ĐẾM REPS): Giữ thẳng vai-hông-cổ chân >= 148°, thân gần ngang sàn <= 40°
        ["plank"] = new("plank", MovementMode.IsometricHold, AngleMetric.HipExtension, AlignmentMetric.TorsoHorizontal,
            CountReadyAngle: 148, CountTargetAngle: 148, StrictTargetAngle: 148, HysteresisDeg: 6,
            AlignmentThreshold: 40, AlignmentMustBeLessOrEqual: true, MinRepMs: 0,
            PrimaryJointLabel: "Độ thẳng thân", AlignmentWarningText: "lưng bị võng hoặc mông đẩy quá cao",
            Joints: ["shoulder", "hip", "ankle"]),

        // 4. Bird Dog: Đếm rep khi mở hông >= 132° rồi thu về <= 122°; chuẩn kỹ thuật >= 148°, lưng ngang <= 40°
        ["bird_dog"] = new("bird_dog", MovementMode.Extension, AngleMetric.HipExtension, AlignmentMetric.TorsoHorizontal,
            CountReadyAngle: 122, CountTargetAngle: 132, StrictTargetAngle: 148, HysteresisDeg: 5,
            AlignmentThreshold: 40, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc duỗi hông", AlignmentWarningText: "lưng bị lệch khỏi mặt phẳng ngang",
            Joints: ["shoulder", "hip", "knee"]),

        // 5. Prone W Raise: Đếm rep khi mở vai >= 60° rồi hạ <= 50°; chuẩn kỹ thuật >= 75°, nằm ngang <= 38°
        ["prone_w_raise"] = new("prone_w_raise", MovementMode.Extension, AngleMetric.ShoulderAbduction, AlignmentMetric.TorsoHorizontal,
            CountReadyAngle: 50, CountTargetAngle: 60, StrictTargetAngle: 75, HysteresisDeg: 5,
            AlignmentThreshold: 38, AlignmentMustBeLessOrEqual: true, MinRepMs: 260,
            PrimaryJointLabel: "Góc mở vai", AlignmentWarningText: "thân trên nhấc quá cao khỏi thảm",
            Joints: ["hip", "shoulder", "elbow", "wrist"]),

        // 6. Chống đẩy tường: Đếm rep khi gập khuỷu <= 128° rồi đẩy >= 140°; chuẩn kỹ thuật <= 105°, thẳng trục >= 148°
        ["wall_pushup"] = new("wall_pushup", MovementMode.Flexion, AngleMetric.Elbow, AlignmentMetric.BodyLineAnkle,
            CountReadyAngle: 140, CountTargetAngle: 128, StrictTargetAngle: 105, HysteresisDeg: 6,
            AlignmentThreshold: 148, AlignmentMustBeLessOrEqual: false, MinRepMs: 280,
            PrimaryJointLabel: "Góc khuỷu tay", AlignmentWarningText: "trục vai – hông – cổ chân chưa thẳng",
            Joints: ["shoulder", "elbow", "wrist", "hip", "ankle"]),

        // 7. Chống đẩy gối: Đếm rep khi gập khuỷu <= 128° rồi đẩy >= 140°; chuẩn kỹ thuật <= 102°, trục vai-hông-gối >= 146°
        ["knee_pushup"] = new("knee_pushup", MovementMode.Flexion, AngleMetric.Elbow, AlignmentMetric.BodyLineKnee,
            CountReadyAngle: 140, CountTargetAngle: 128, StrictTargetAngle: 102, HysteresisDeg: 6,
            AlignmentThreshold: 146, AlignmentMustBeLessOrEqual: false, MinRepMs: 280,
            PrimaryJointLabel: "Góc khuỷu tay", AlignmentWarningText: "trục vai – hông – gối bị võng lưng",
            Joints: ["shoulder", "elbow", "wrist", "hip", "knee"]),

        // 8. Cuốn tay trước: Đếm rep khi gập khuỷu <= 112° rồi duỗi >= 134°; chuẩn kỹ thuật <= 68°, giữ cánh tay sát thân <= 48°
        ["bicep_curl"] = new("bicep_curl", MovementMode.Flexion, AngleMetric.Elbow, AlignmentMetric.UpperArmStable,
            CountReadyAngle: 134, CountTargetAngle: 112, StrictTargetAngle: 68, HysteresisDeg: 6,
            AlignmentThreshold: 48, AlignmentMustBeLessOrEqual: true, MinRepMs: 260,
            PrimaryJointLabel: "Góc gập khuỷu", AlignmentWarningText: "khuỷu tay vung ra trước quá nhiều",
            Joints: ["hip", "shoulder", "elbow", "wrist"]),

        // 9. Duỗi tay sau: Đếm rep khi duỗi khuỷu >= 126° rồi thu <= 108°; chuẩn kỹ thuật >= 148°, thân ổn định <= 48°
        ["tricep_extension"] = new("tricep_extension", MovementMode.Extension, AngleMetric.Elbow, AlignmentMetric.TorsoLeanVertical,
            CountReadyAngle: 108, CountTargetAngle: 126, StrictTargetAngle: 148, HysteresisDeg: 6,
            AlignmentThreshold: 48, AlignmentMustBeLessOrEqual: true, MinRepMs: 260,
            PrimaryJointLabel: "Góc duỗi khuỷu", AlignmentWarningText: "thân trên lắc quá nhiều khi duỗi tay",
            Joints: ["hip", "shoulder", "elbow", "wrist"]),

        // 10. Nâng tay ngang: Đếm rep khi nâng vai >= 56° rồi hạ <= 42°; chuẩn kỹ thuật >= 75°, thân thẳng <= 30°
        ["lateral_raise"] = new("lateral_raise", MovementMode.Extension, AngleMetric.ShoulderAbduction, AlignmentMetric.TorsoLeanVertical,
            CountReadyAngle: 42, CountTargetAngle: 56, StrictTargetAngle: 75, HysteresisDeg: 5,
            AlignmentThreshold: 30, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc nâng vai", AlignmentWarningText: "thân người bị nghiêng lấy đà",
            Joints: ["hip", "shoulder", "elbow"]),

        // 11. Trượt tay trên tường: Đếm rep khi nâng vai >= 114° rồi hạ <= 98°; chuẩn kỹ thuật >= 136°, lưng thẳng <= 30°
        ["wall_slide"] = new("wall_slide", MovementMode.Extension, AngleMetric.ShoulderAbduction, AlignmentMetric.TorsoLeanVertical,
            CountReadyAngle: 98, CountTargetAngle: 114, StrictTargetAngle: 136, HysteresisDeg: 6,
            AlignmentThreshold: 30, AlignmentMustBeLessOrEqual: true, MinRepMs: 300,
            PrimaryJointLabel: "Góc nâng vai", AlignmentWarningText: "lưng rời tường hoặc nghiêng thân",
            Joints: ["hip", "shoulder", "elbow", "wrist"]),

        // 12. Đứng lên – ngồi xuống: Đếm rep khi gập gối <= 134° rồi đứng >= 146°; chuẩn kỹ thuật <= 105°, thân nghiêng <= 52°
        ["sit_to_stand"] = new("sit_to_stand", MovementMode.Flexion, AngleMetric.Knee, AlignmentMetric.TorsoLeanVertical,
            CountReadyAngle: 146, CountTargetAngle: 134, StrictTargetAngle: 105, HysteresisDeg: 6,
            AlignmentThreshold: 52, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc gối", AlignmentWarningText: "thân gập về trước quá nhiều khi đứng lên",
            Joints: ["shoulder", "hip", "knee", "ankle"]),

        // 13. Nâng hông: Đếm rep khi mở hông >= 144° rồi hạ <= 136°; chuẩn kỹ thuật >= 158°, gối ổn định <= 140°
        ["glute_bridge"] = new("glute_bridge", MovementMode.Extension, AngleMetric.HipExtension, AlignmentMetric.KneeStable,
            CountReadyAngle: 136, CountTargetAngle: 144, StrictTargetAngle: 158, HysteresisDeg: 4,
            AlignmentThreshold: 140, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc mở hông", AlignmentWarningText: "góc gối chưa giữ ổn định khi đẩy hông",
            Joints: ["shoulder", "hip", "knee", "ankle"]),

        // 14. Dead Bug: Đếm rep khi duỗi hông >= 130° rồi thu <= 118°; chuẩn kỹ thuật >= 146°, lưng áp sàn <= 35°
        ["dead_bug"] = new("dead_bug", MovementMode.Extension, AngleMetric.HipExtension, AlignmentMetric.TorsoHorizontal,
            CountReadyAngle: 118, CountTargetAngle: 130, StrictTargetAngle: 146, HysteresisDeg: 5,
            AlignmentThreshold: 35, AlignmentMustBeLessOrEqual: true, MinRepMs: 280,
            PrimaryJointLabel: "Góc duỗi chân", AlignmentWarningText: "lưng dưới bị võng khỏi sàn",
            Joints: ["shoulder", "hip", "knee"]),

        // 15. Plank gối (GIỮ THỜI GIAN — KHÔNG ĐẾM REPS): Giữ thẳng vai-hông-gối >= 144°, thân gần ngang <= 44°
        ["knee_plank"] = new("knee_plank", MovementMode.IsometricHold, AngleMetric.HipExtension, AlignmentMetric.TorsoHorizontal,
            CountReadyAngle: 144, CountTargetAngle: 144, StrictTargetAngle: 144, HysteresisDeg: 6,
            AlignmentThreshold: 44, AlignmentMustBeLessOrEqual: true, MinRepMs: 0,
            PrimaryJointLabel: "Độ thẳng thân", AlignmentWarningText: "trục vai – hông – gối bị võng hoặc nhô cao",
            Joints: ["shoulder", "hip", "knee"])
    };

    public static bool IsSupported(string? exerciseKey) =>
        !string.IsNullOrWhiteSpace(exerciseKey) && Rules.ContainsKey(exerciseKey.Trim());

    public static bool IsTimeBased(string? nameOrKey)
    {
        var key = ResolveExerciseKey(nameOrKey);
        return key is not null && Rules.TryGetValue(key, out var rule) && rule.Mode == MovementMode.IsometricHold;
    }

    public static string? ResolveExerciseKey(string? nameOrKey)
    {
        if (string.IsNullOrWhiteSpace(nameOrKey)) return null;
        var trimmed = nameOrKey.Trim();
        if (Rules.ContainsKey(trimmed)) return Rules[trimmed].Id;

        var norm = NormalizeVietnamese(trimmed);
        return norm switch
        {
            "squat" => "squat",
            "push-up" or "pushup" or "push up" or "hit dat" => "pushup",
            "plank" => "plank",
            "bird dog" or "birddog" => "bird_dog",
            "prone w raise" or "prone w" => "prone_w_raise",
            "chong day tuong" or "wall pushup" or "wall push-up" => "wall_pushup",
            "chong day goi" or "knee pushup" or "knee push-up" => "knee_pushup",
            "cuon tay truoc" or "bicep curl" or "biceps curl" => "bicep_curl",
            "duoi tay sau" or "tricep extension" or "triceps extension" => "tricep_extension",
            "nang tay ngang" or "lateral raise" => "lateral_raise",
            "truot tay tren tuong" or "wall slide" or "wall slides" => "wall_slide",
            "dung len ngoi xuong" or "sit to stand" or "chair squat" => "sit_to_stand",
            "nang hong" or "glute bridge" or "hip thrust" => "glute_bridge",
            "dead bug" or "deadbug" => "dead_bug",
            "plank goi" or "knee plank" => "knee_plank",
            _ => null
        };
    }

    private static string NormalizeVietnamese(string input)
    {
        var decomposed = input.ToLowerInvariant().Normalize(System.Text.NormalizationForm.FormD);
        var sb = new System.Text.StringBuilder(decomposed.Length);
        var lastWasSpace = false;
        foreach (var ch in decomposed)
        {
            var cat = System.Globalization.CharUnicodeInfo.GetUnicodeCategory(ch);
            if (cat == System.Globalization.UnicodeCategory.NonSpacingMark) continue;
            var mapped = ch == 'đ' ? 'd' : ch;
            if (char.IsLetterOrDigit(mapped) || mapped == '-')
            {
                if (mapped == '-')
                {
                    if (!lastWasSpace && sb.Length > 0) { sb.Append(' '); lastWasSpace = true; }
                }
                else
                {
                    sb.Append(mapped);
                    lastWasSpace = false;
                }
            }
            else if (!lastWasSpace && sb.Length > 0)
            {
                sb.Append(' ');
                lastWasSpace = true;
            }
        }
        return sb.ToString().Trim();
    }

    public static PoseReplayResult Analyze(PoseReplayRequest? request)
    {
        if (request?.Frames is not { Count: > 0 and <= MaxFrames } frames)
            throw new ArgumentException($"Cần từ 1 đến {MaxFrames} mẫu điểm khớp.");
        var tracker = new Tracker(request.Exercise);
        var timeline = tracker.Append(frames).ToList();
        return new(tracker.Exercise, EngineVersion, tracker.TrackedFrames, timeline[^1], timeline);
    }

    public sealed class Tracker
    {
        private readonly Engine engine;
        private int lastSequence = -1;
        private long lastTimestamp = -1;
        public string Exercise { get; }
        public bool IsTimeBased { get; }
        public int TrackedFrames { get; private set; }
        public int TotalFrames { get; private set; }
        public long? FirstTimestampMs { get; private set; }
        public PoseStep? Latest { get; private set; }

        public Tracker(string? exercise)
        {
            var resolved = ResolveExerciseKey(exercise);
            if (resolved is null || !Rules.TryGetValue(resolved, out var rule))
                throw new ArgumentException("Bài tập chưa có luật chấm AI Coach hợp lệ.");
            Exercise = rule.Id;
            IsTimeBased = rule.Mode == MovementMode.IsometricHold;
            engine = new Engine(rule);
        }

        public IReadOnlyList<PoseStep> Append(IReadOnlyList<PoseFrame?> samples, bool acceptRetries = false)
        {
            // Validate the entire batch before mutating the tracking state.
            var newFrames = new List<PoseFrame>(samples.Count);
            var previousSequence = -1;
            long previousTime = -1;
            foreach (var sample in samples)
            {
                if (sample is null || sample.Sequence <= previousSequence ||
                    sample.TimestampMs <= previousTime || sample.TimestampMs > 600_000 ||
                    sample.Width is < 1 or > 8192 || sample.Height is < 1 or > 8192 ||
                    sample.Points is null || sample.Points.Count > 40)
                    throw new ArgumentException("Kiểm tra thời điểm, thứ tự và kích thước mẫu.");
                foreach (var point in sample.Points.Values)
                {
                    if (point is null || !Unit(point.X) || !Unit(point.Y) || !Unit(point.Score))
                        throw new ArgumentException("Tọa độ và độ tin cậy phải thuộc [0, 1].");
                }
                previousSequence = sample.Sequence;
                previousTime = sample.TimestampMs;
                if (acceptRetries && sample.Sequence <= lastSequence) continue;
                if (sample.Sequence <= lastSequence || sample.TimestampMs <= lastTimestamp)
                    throw new ArgumentException("Mẫu mới phải có thứ tự và thời gian tăng dần.");
                newFrames.Add(sample);
            }

            var timeline = new List<PoseStep>(newFrames.Count);
            foreach (var sample in newFrames)
            {
                FirstTimestampMs ??= sample.TimestampMs;
                lastSequence = sample.Sequence;
                lastTimestamp = sample.TimestampMs;
                var step = engine.Step(sample);
                Latest = step;
                TotalFrames++;
                if (step.Tracking) TrackedFrames++;
                timeline.Add(step);
            }
            return timeline;
        }
    }

    private static bool Unit(double x) => double.IsFinite(x) && x is >= 0 and <= 1;

    private readonly record struct Pixel(double X, double Y);

    /// <summary>Angle in degrees in image pixels. Null indicates a degenerate segment.</summary>
    public static double? JointAngle(PosePoint a, PosePoint b, PosePoint c, int width, int height) =>
        Angle(new(a.X * width, a.Y * height), new(b.X * width, b.Y * height),
              new(c.X * width, c.Y * height));

    private static double? Angle(Pixel a, Pixel b, Pixel c)
    {
        double ux = a.X - b.X, uy = a.Y - b.Y, vx = c.X - b.X, vy = c.Y - b.Y;
        var size = Math.Sqrt(ux * ux + uy * uy) * Math.Sqrt(vx * vx + vy * vy);
        if (size < 1e-6) return null;
        return Math.Acos(Math.Clamp((ux * vx + uy * vy) / size, -1, 1)) * 180 / Math.PI;
    }

    private static double SegmentAngleFromHorizontal(Pixel a, Pixel b)
    {
        var deg = Math.Abs(Math.Atan2(b.Y - a.Y, b.X - a.X) * 180 / Math.PI);
        return deg > 90 ? 180 - deg : deg;
    }

    private sealed class Engine(Rule rule)
    {
        private const double MinConfidence = 0.26;
        private const double SwitchSideConfidence = 0.42;
        private const long MaxGapMs = 950;
        private const long StableMs = 40;
        private const long AlignmentIssueMs = 110;
        private const long MaxRepMs = 14_000;
        private const double FilterTimeMs = 50;
        private const double MaxAngleJumpPer100Ms = 74;

        private enum Phase { Waiting, Ready, Descending, Depth, Holding, HoldingWarn }
        private Phase phase;
        private string? side;
        private readonly Dictionary<string, Pixel> smooth = new();
        private readonly Queue<double> angleWindow = new(3);
        private readonly List<RepAlert> repAlerts = [];
        private double? lastFilteredAngle;
        private double? cyclePeakAngle;
        private long? lastTracked;
        private long? candidateSince;
        private long? formIssueSince;
        private long repStarted;
        private long totalHoldMs;
        private long goodHoldMs;
        private int width, height;
        private int completed, good, partial;
        private bool formIssue;

        public PoseStep Step(PoseFrame frame)
        {
            var now = frame.TimestampMs;
            if (width != frame.Width || height != frame.Height ||
                (lastTracked is long previous && now - previous > MaxGapMs))
            {
                ResetTracking();
            }

            width = frame.Width;
            height = frame.Height;
            var points = frame.Points!;

            // Chọn bên cơ thể rõ nhất; tự chuyển sang bên kia nếu bên hiện tại bị che khuất tạm thời
            var currentSide = side ?? SelectSide(points);
            if (currentSide is null || SideConfidence(points, currentSide) < MinConfidence)
            {
                var otherSide = currentSide == "left" ? "right" : currentSide == "right" ? "left" : null;
                if (otherSide is not null && SideConfidence(points, otherSide) >= SwitchSideConfidence)
                {
                    side = otherSide;
                    currentSide = otherSide;
                    smooth.Clear();
                    angleWindow.Clear();
                }
                else
                {
                    return Missing(frame);
                }
            }

            side = currentSide;
            var dtMs = lastTracked is long prevT ? Math.Max(1, now - prevT) : 100;
            var alpha = lastTracked is long ? 1 - Math.Exp(-dtMs / FilterTimeMs) : 1;

            foreach (var joint in rule.Joints)
            {
                var point = points[$"{side}_{joint}"]!;
                var pixel = new Pixel(point.X * frame.Width, point.Y * frame.Height);
                if (smooth.TryGetValue(joint, out var last))
                    pixel = new(last.X + alpha * (pixel.X - last.X), last.Y + alpha * (pixel.Y - last.Y));
                smooth[joint] = pixel;
            }

            var rawPrimary = ComputePrimaryAngle();
            var alignmentVal = ComputeAlignmentMetric();
            if (rawPrimary is not double primaryAngle || alignmentVal is not double bodyMetric)
                return Missing(frame);

            // Chống nhiễu đột biến 1 frame (spike rejection) + lọc trung vị 3 mẫu tránh đếm ảo rep
            var jointAngle = FilterAngle(primaryAngle, dtMs);
            var prevTracked = lastTracked;
            lastTracked = now;

            var badAlignment = rule.AlignmentMustBeLessOrEqual
                ? bodyMetric > rule.AlignmentThreshold
                : bodyMetric < rule.AlignmentThreshold;

            if (rule.Mode == MovementMode.IsometricHold)
                return StepIsometricHold(frame, now, prevTracked, jointAngle, badAlignment);

            if ((phase is Phase.Descending or Phase.Depth) && now - repStarted > MaxRepMs)
                ResetCycle();

            string? feedback = null;
            if (phase is Phase.Descending or Phase.Depth)
            {
                UpdatePeakAngle(jointAngle);
                if (badAlignment)
                {
                    formIssueSince ??= now;
                    if (now - formIssueSince.Value >= AlignmentIssueMs) formIssue = true;
                }
                else
                {
                    formIssueSince = null;
                }
                if (formIssue) feedback = "review_alignment";
            }

            var inCountReadyZone = rule.Mode == MovementMode.Flexion
                ? jointAngle >= rule.CountReadyAngle
                : jointAngle <= rule.CountReadyAngle;

            var leftReadyZone = rule.Mode == MovementMode.Flexion
                ? jointAngle < rule.CountReadyAngle - rule.HysteresisDeg
                : jointAngle > rule.CountReadyAngle + rule.HysteresisDeg;

            var reachedCountTarget = rule.Mode == MovementMode.Flexion
                ? jointAngle <= rule.CountTargetAngle
                : jointAngle >= rule.CountTargetAngle;

            switch (phase)
            {
                case Phase.Waiting:
                    if (Stable(inCountReadyZone, now)) SetPhase(Phase.Ready);
                    break;

                case Phase.Ready:
                    if (leftReadyZone)
                    {
                        repStarted = now;
                        cyclePeakAngle = jointAngle;
                        formIssue = false;
                        formIssueSince = badAlignment ? now : null;
                        SetPhase(Phase.Descending);
                        // Nếu 1 nhịp di chuyển nhanh đã vượt ngay ngưỡng đếm rep ở frame đầu tiên
                        if (reachedCountTarget) SetPhase(Phase.Depth);
                    }
                    break;

                case Phase.Descending:
                    if (reachedCountTarget)
                    {
                        SetPhase(Phase.Depth);
                    }
                    else if (inCountReadyZone)
                    {
                        if (Stable(true, now))
                        {
                            // Chỉ là rung nhẹ / chưa vào biên độ rep thật -> quay về Ready không đếm ảo
                            cyclePeakAngle = null;
                            formIssue = false;
                            formIssueSince = null;
                            SetPhase(Phase.Ready);
                        }
                    }
                    else
                    {
                        ClearCandidate();
                    }
                    break;

                case Phase.Depth:
                    if (inCountReadyZone)
                    {
                        if (now - repStarted >= rule.MinRepMs)
                        {
                            // TẦNG 1: Đếm đúng số rep người dùng thực sự đã thực hiện (không bắt đứng chờ lâu ở đỉnh)
                            completed++;
                            var peak = cyclePeakAngle ?? jointAngle;
                            var metStrictDepth = rule.Mode == MovementMode.Flexion
                                ? peak <= rule.StrictTargetAngle
                                : peak >= rule.StrictTargetAngle;

                            // TẦNG 2: Đánh giá chuẩn form sau khi đếm -> cảnh báo rõ Rep #N nào chưa chuẩn
                            if (metStrictDepth && !formIssue)
                            {
                                good++;
                                feedback = "rep_complete";
                            }
                            else
                            {
                                if (!metStrictDepth) partial++;
                                var issueCode = !metStrictDepth && formIssue
                                    ? "incomplete_range_and_alignment"
                                    : (!metStrictDepth ? "incomplete_range" : "review_alignment");
                                var alertMsg = BuildRepAlertMessage(completed, peak, metStrictDepth, formIssue);
                                repAlerts.Add(new RepAlert(
                                    completed,
                                    issueCode,
                                    Math.Round(peak, 1),
                                    rule.StrictTargetAngle,
                                    alertMsg));
                                feedback = issueCode;
                            }
                        }
                        cyclePeakAngle = null;
                        formIssue = false;
                        formIssueSince = null;
                        SetPhase(Phase.Ready);
                    }
                    break;
            }

            return Result(frame, true, jointAngle, feedback);
        }

        private PoseStep StepIsometricHold(PoseFrame frame, long now, long? prevTracked, double bodyAngle, bool badAlignment)
        {
            // Bài giữ tư thế tĩnh (Plank / Plank gối): KHÔNG đếm reps, tính tổng thời gian giữ & thời gian chuẩn trục
            var stepDt = prevTracked is long pt ? Math.Clamp(now - pt, 0, 400) : 0;
            var inPlankPosture = bodyAngle >= 105; // Đang thực sự ở tư thế chống giữ (không phải đứng dậy đi lại)
            var isAligned = bodyAngle >= rule.StrictTargetAngle && !badAlignment;

            if (!inPlankPosture)
            {
                phase = Phase.Ready;
                return Result(frame, true, bodyAngle, "review_alignment");
            }

            totalHoldMs += stepDt;
            if (isAligned)
            {
                goodHoldMs += stepDt;
                phase = Phase.Holding;
                return Result(frame, true, bodyAngle, "good_hold");
            }

            phase = Phase.HoldingWarn;
            return Result(frame, true, bodyAngle, "review_alignment");
        }

        private void UpdatePeakAngle(double angle)
        {
            if (cyclePeakAngle is not double current)
            {
                cyclePeakAngle = angle;
                return;
            }
            cyclePeakAngle = rule.Mode == MovementMode.Flexion
                ? Math.Min(current, angle)
                : Math.Max(current, angle);
        }

        private string BuildRepAlertMessage(int repNumber, double peakAngle, bool metStrictDepth, bool hasAlignmentIssue)
        {
            var cmp = rule.Mode == MovementMode.Flexion ? "<=" : ">=";
            var peakText = $"{Math.Round(peakAngle)}°";
            var targetText = $"{Math.Round(rule.StrictTargetAngle)}°";

            if (!metStrictDepth && hasAlignmentIssue)
            {
                return $"Rep #{repNumber} chưa chuẩn: {rule.PrimaryJointLabel} mới đạt {peakText} (chuẩn {cmp} {targetText}) và {rule.AlignmentWarningText}.";
            }
            if (!metStrictDepth)
            {
                var action = rule.Mode == MovementMode.Flexion ? "hạ/gập sâu hơn" : "mở/duỗi hết biên độ hơn";
                return $"Rep #{repNumber} chưa chuẩn: {rule.PrimaryJointLabel} mới đạt {peakText} (cần {action} {cmp} {targetText}).";
            }
            return $"Rep #{repNumber} chưa chuẩn: {char.ToUpper(rule.AlignmentWarningText[0])}{rule.AlignmentWarningText[1..]}.";
        }

        private double FilterAngle(double rawAngle, long dtMs)
        {
            var candidate = rawAngle;
            if (lastFilteredAngle is double prev)
            {
                var maxDelta = Math.Max(26, MaxAngleJumpPer100Ms * (dtMs / 100.0));
                if (Math.Abs(candidate - prev) > maxDelta)
                    candidate = prev + Math.Sign(candidate - prev) * maxDelta;
            }

            if (angleWindow.Count == 3) angleWindow.Dequeue();
            angleWindow.Enqueue(candidate);

            double filtered;
            if (angleWindow.Count == 3)
            {
                Span<double> buf = stackalloc double[3];
                var i = 0;
                foreach (var v in angleWindow) buf[i++] = v;
                if (buf[0] > buf[1]) (buf[0], buf[1]) = (buf[1], buf[0]);
                if (buf[1] > buf[2]) (buf[1], buf[2]) = (buf[2], buf[1]);
                if (buf[0] > buf[1]) (buf[0], buf[1]) = (buf[1], buf[0]);
                filtered = buf[1];
            }
            else
            {
                filtered = candidate;
            }

            lastFilteredAngle = filtered;
            return filtered;
        }

        private double? ComputePrimaryAngle() => rule.PrimaryMetric switch
        {
            AngleMetric.Knee => Angle(smooth["hip"], smooth["knee"], smooth["ankle"]),
            AngleMetric.Elbow => Angle(smooth["shoulder"], smooth["elbow"], smooth["wrist"]),
            AngleMetric.ShoulderAbduction => Angle(smooth["hip"], smooth["shoulder"], smooth["elbow"]),
            AngleMetric.HipExtension => rule.Id == "plank"
                ? Angle(smooth["shoulder"], smooth["hip"], smooth["ankle"])
                : Angle(smooth["shoulder"], smooth["hip"], smooth["knee"]),
            _ => null
        };

        private double? ComputeAlignmentMetric() => rule.Alignment switch
        {
            AlignmentMetric.TorsoLeanVertical =>
                Angle(smooth["shoulder"], smooth["hip"], new(smooth["hip"].X, smooth["hip"].Y - 1)),
            AlignmentMetric.BodyLineAnkle =>
                Angle(smooth["shoulder"], smooth["hip"], smooth["ankle"]),
            AlignmentMetric.BodyLineKnee =>
                Angle(smooth["shoulder"], smooth["hip"], smooth["knee"]),
            AlignmentMetric.UpperArmStable =>
                Angle(smooth["hip"], smooth["shoulder"], smooth["elbow"]),
            AlignmentMetric.TorsoHorizontal =>
                SegmentAngleFromHorizontal(smooth["shoulder"], smooth["hip"]),
            AlignmentMetric.KneeStable =>
                Angle(smooth["hip"], smooth["knee"], smooth["ankle"]),
            _ => null
        };

        private bool Stable(bool condition, long now)
        {
            if (!condition) { ClearCandidate(); return false; }
            candidateSince ??= now;
            return now - candidateSince.Value >= StableMs;
        }

        private void ClearCandidate() { candidateSince = null; }
        private void SetPhase(Phase value) { phase = value; ClearCandidate(); }
        private void ResetCycle()
        {
            SetPhase(Phase.Waiting);
            cyclePeakAngle = null;
            formIssue = false;
            formIssueSince = null;
        }
        private void ResetTracking()
        {
            ResetCycle();
            side = null;
            lastTracked = null;
            lastFilteredAngle = null;
            smooth.Clear();
            angleWindow.Clear();
        }

        private PoseStep Missing(PoseFrame frame)
        {
            ClearCandidate();
            formIssueSince = null;
            smooth.Clear();
            angleWindow.Clear();
            lastFilteredAngle = null;
            return Result(frame, false, null, "tracking_lost");
        }

        private string? SelectSide(Dictionary<string, PosePoint?> points)
        {
            var left = SideConfidence(points, "left");
            var right = SideConfidence(points, "right");
            return Math.Max(left, right) < MinConfidence ? null : left >= right ? "left" : "right";
        }

        private double SideConfidence(Dictionary<string, PosePoint?> points, string sideName) =>
            rule.Joints.Min(j => points.TryGetValue($"{sideName}_{j}", out var p) ? p?.Score ?? 0 : 0);

        private string PhaseCode() => phase switch
        {
            Phase.Holding => "holding",
            Phase.HoldingWarn => "holding_warn",
            _ => phase.ToString().ToLowerInvariant()
        };

        private PoseStep Result(PoseFrame f, bool tracking, double? angle, string? feedback) =>
            new(
                f.Sequence,
                f.TimestampMs,
                tracking ? PhaseCode() : "lost",
                tracking,
                angle is double a ? Math.Round(a, 1) : null,
                completed,
                good,
                partial,
                feedback,
                TrackingMode: rule.Mode == MovementMode.IsometricHold ? "time" : "reps",
                HoldSeconds: Math.Round(totalHoldMs / 1000.0, 1),
                GoodHoldSeconds: Math.Round(goodHoldMs / 1000.0, 1),
                RepAlerts: repAlerts.Count == 0 ? Array.Empty<RepAlert>() : repAlerts.ToArray()
            );
    }
}

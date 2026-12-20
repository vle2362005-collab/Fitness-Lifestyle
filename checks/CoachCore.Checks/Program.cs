using System.Text.Json;
using FitnessLifestyle.Coach;

var options = new JsonSerializerOptions(JsonSerializerDefaults.Web);
var json = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "pose_fixtures.json"));
var fixtures = JsonSerializer.Deserialize<ReplayCase[]>(json, options)
    ?? throw new InvalidOperationException("Thiếu dữ liệu kiểm thử.");

foreach (var test in fixtures)
{
    var result = PoseReplay.Analyze(new(test.Exercise, test.Frames));
    Check(result.Summary.CompletedReps == test.ExpectedCompleted,
        $"{test.Id}: completed (expected {test.ExpectedCompleted}, got {result.Summary.CompletedReps})");
    Check(result.Summary.FormOkReps == test.ExpectedFormOk,
        $"{test.Id}: form (expected {test.ExpectedFormOk}, got {result.Summary.FormOkReps})");
    Check(result.Summary.PartialAttempts == test.ExpectedPartial,
        $"{test.Id}: partial (expected {test.ExpectedPartial}, got {result.Summary.PartialAttempts})");
    Check(result.Timeline.Count == test.Frames.Count, $"{test.Id}: one result per sample");
    if (test.Id is "squat-partial" or "pushup-alignment")
    {
        var alerts = result.Summary.RepAlerts ?? [];
        Check(alerts.Count == 1 && alerts[0].RepNumber == 1,
            $"{test.Id}: phải cảnh báo chính xác Rep #1 chưa chuẩn (thực tế: {alerts.Count}).");
    }
    Console.WriteLine($"PASS {test.Id}: {result.Summary.CompletedReps} rep hoàn tất, {result.Summary.FormOkReps} đạt luật form.");
}

static PosePoint At(double x, double y, double score = .95) => new(x / 1920, y / 1080, score);
var angle = PoseReplay.JointAngle(At(500, 400), At(400, 400), At(500, 500), 1920, 1080);
Check(angle is double a && Math.Abs(a - 45) < 1e-6, "Ảnh 1920×1080 phải ra 45°.");
Check(PoseReplay.JointAngle(At(400, 400), At(400, 400), At(500, 500), 1920, 1080) is null,
    "Hai khớp trùng nhau không được xem là góc 0°.");

var first = fixtures[0].Frames[0] ?? throw new InvalidOperationException("Thiếu mẫu.");
Reject(new("squat", [first, first]), "Từ chối thứ tự trùng.");
Reject(new("squat", [first with { Width = 0 }]), "Từ chối ảnh rỗng.");
Reject(new("squat", [first with { Points = new() { ["left_hip"] = new(2, .5, .95) } }]),
    "Từ chối tọa độ ngoài phạm vi.");
Reject(new("unknown_exercise", [first]), "Từ chối bài chưa có luật.");

// 1. Kiểm tra ánh xạ đầy đủ 15 bài tập + phân loại đúng bài theo thời gian (Plank, Plank gối) vs đếm reps (13 bài)
string[] all15 = [
    "Squat", "Push-up", "Plank", "Bird Dog", "Prone W Raise",
    "Chống đẩy tường", "Chống đẩy gối", "Cuốn tay trước", "Duỗi tay sau",
    "Nâng tay ngang", "Trượt tay trên tường", "Đứng lên – ngồi xuống",
    "Nâng hông", "Dead Bug", "Plank gối"
];
foreach (var exName in all15)
{
    var resolved = PoseReplay.ResolveExerciseKey(exName);
    Check(resolved is not null && PoseReplay.IsSupported(resolved), $"Bài tập '{exName}' phải có luật AI Coach.");
}
Check(PoseReplay.IsTimeBased("Plank") && PoseReplay.IsTimeBased("Plank gối"), "Plank và Plank gối phải ở chế độ tính thời gian.");
Check(!PoseReplay.IsTimeBased("Squat") && !PoseReplay.IsTimeBased("Push-up"), "Squat và Push-up phải ở chế độ đếm reps.");

// 2. Kiểm tra cơ chế đếm reps 2 tầng: Squat 4 reps (Rep #1 chuẩn, Rep #2 nông 122°, Rep #3 chuẩn, Rep #4 nông 125°)
//    -> Phải đếm đủ 4 reps, 2 chuẩn, cảnh báo chính xác Rep #2 và Rep #4!
List<PoseFrame?> mixedSquatFrames = [];
double[] squatSequence = [
    170, 170, 170,
    130, 92, 92, 130, 170, 170,          // Rep #1: Chuẩn (92°)
    135, 122, 122, 140, 170, 170,        // Rep #2: Nông (122° > 105°) -> vẫn đếm Rep #2 + cảnh báo Rep #2!
    128, 95, 95, 132, 170, 170,          // Rep #3: Chuẩn (95°)
    134, 125, 125, 142, 170, 170         // Rep #4: Nông (125° > 105°) -> vẫn đếm Rep #4 + cảnh báo Rep #4!
];
for (var i = 0; i < squatSequence.Length; i++)
{
    var rad = squatSequence[i] * Math.PI / 180.0;
    // knee=(0.5, 0.6), ankle=(0.5, 0.85) -> vector knee->ankle is (0, +0.25); rotate for hip
    var hx = 0.5 - Math.Sin(rad) * 0.25;
    var hy = 0.6 + Math.Cos(rad) * 0.25;
    mixedSquatFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_shoulder"] = new(hx, Math.Max(0.05, hy - 0.22), 0.95),
        ["left_hip"] = new(hx, hy, 0.95),
        ["left_knee"] = new(0.5, 0.6, 0.95),
        ["left_ankle"] = new(0.5, 0.85, 0.95)
    }));
}
var mixedRes = PoseReplay.Analyze(new("squat", mixedSquatFrames));
var mixedAlerts = mixedRes.Summary.RepAlerts ?? [];
Check(mixedRes.Summary.CompletedReps == 4 && mixedRes.Summary.FormOkReps == 2,
    $"Mixed Squat phải đếm đủ 4 rep (2 chuẩn), thực tế: {mixedRes.Summary.CompletedReps}/{mixedRes.Summary.FormOkReps}.");
Check(mixedAlerts.Count == 2 && mixedAlerts[0].RepNumber == 2 && mixedAlerts[1].RepNumber == 4,
    $"Mixed Squat phải cảnh báo đúng Rep #2 và Rep #4 (thực tế: {string.Join(",", mixedAlerts.Select(x => x.RepNumber))}).");

// 3. Kiểm tra bài Extension: Nâng tay ngang (+ 1 frame spike nhiễu 170° không đếm ảo)
List<PoseFrame?> lateralFrames = [];
double[] shoulderAngles = [20, 20, 20, 170 /* spike */, 45, 70, 86, 86, 86, 60, 30, 20, 20, 20];
for (var i = 0; i < shoulderAngles.Length; i++)
{
    var rad = shoulderAngles[i] * Math.PI / 180.0;
    var ex = 0.5 + Math.Sin(rad) * 0.2;
    var ey = 0.3 + Math.Cos(rad) * 0.2;
    lateralFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_hip"] = new(0.5, 0.6, 0.95),
        ["left_shoulder"] = new(0.5, 0.3, 0.95),
        ["left_elbow"] = new(ex, ey, 0.95)
    }));
}
var lateralRes = PoseReplay.Analyze(new("lateral_raise", lateralFrames));
Check(lateralRes.Summary.CompletedReps == 1 && lateralRes.Summary.FormOkReps == 1,
    $"Lateral Raise (+spike) phải đếm đúng 1/1 rep (thực tế: {lateralRes.Summary.CompletedReps}/{lateralRes.Summary.FormOkReps}).");

// 4. Kiểm tra bài Flexion: Cuốn tay trước (Bicep Curl)
List<PoseFrame?> curlFrames = [];
double[] curlAngles = [160, 160, 160, 120, 85, 55, 55, 55, 95, 135, 160, 160, 160];
for (var i = 0; i < curlAngles.Length; i++)
{
    var rad = curlAngles[i] * Math.PI / 180.0;
    var wx = 0.5 + Math.Sin(rad) * 0.2;
    var wy = 0.5 - Math.Cos(rad) * 0.2;
    curlFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_hip"] = new(0.5, 0.65, 0.95),
        ["left_shoulder"] = new(0.5, 0.3, 0.95),
        ["left_elbow"] = new(0.5, 0.5, 0.95),
        ["left_wrist"] = new(wx, wy, 0.95)
    }));
}
var curlRes = PoseReplay.Analyze(new("bicep_curl", curlFrames));
Check(curlRes.Summary.CompletedReps == 1 && curlRes.Summary.FormOkReps == 1,
    $"Bicep Curl phải đếm đúng 1/1 rep (thực tế: {curlRes.Summary.CompletedReps}/{curlRes.Summary.FormOkReps}).");

// 5. Kiểm tra bài Extension: Duỗi tay sau (Tricep Extension)
List<PoseFrame?> tricepFrames = [];
double[] tricepAngles = [85, 85, 85, 115, 145, 160, 160, 160, 125, 90, 85, 85, 85];
for (var i = 0; i < tricepAngles.Length; i++)
{
    var rad = tricepAngles[i] * Math.PI / 180.0;
    var wx = 0.5 + Math.Sin(rad) * 0.2;
    var wy = 0.5 - Math.Cos(rad) * 0.2;
    tricepFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_hip"] = new(0.5, 0.65, 0.95),
        ["left_shoulder"] = new(0.5, 0.3, 0.95),
        ["left_elbow"] = new(0.5, 0.5, 0.95),
        ["left_wrist"] = new(wx, wy, 0.95)
    }));
}
var tricepRes = PoseReplay.Analyze(new("tricep_extension", tricepFrames));
Check(tricepRes.Summary.CompletedReps == 1 && tricepRes.Summary.FormOkReps == 1,
    $"Tricep Extension phải đếm đúng 1/1 rep (thực tế: {tricepRes.Summary.CompletedReps}/{tricepRes.Summary.FormOkReps}).");

// 6. Kiểm tra bài Extension: Nâng hông (Glute Bridge)
List<PoseFrame?> bridgeFrames = [];
double[] hipAngles = [118, 118, 118, 140, 165, 170, 170, 170, 145, 122, 118, 118, 118];
for (var i = 0; i < hipAngles.Length; i++)
{
    var rad = hipAngles[i] * Math.PI / 180.0;
    var kx = 0.50 - Math.Cos(rad) * 0.22;
    var ky = 0.60 - Math.Sin(rad) * 0.22;
    bridgeFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_shoulder"] = new(0.25, 0.60, 0.95),
        ["left_hip"] = new(0.50, 0.60, 0.95),
        ["left_knee"] = new(kx, ky, 0.95),
        ["left_ankle"] = new(kx + 0.05, 0.72, 0.95)
    }));
}
var bridgeRes = PoseReplay.Analyze(new("glute_bridge", bridgeFrames));
Check(bridgeRes.Summary.CompletedReps == 1 && bridgeRes.Summary.FormOkReps == 1,
    $"Glute Bridge phải đếm đúng 1/1 rep (thực tế: {bridgeRes.Summary.CompletedReps}/{bridgeRes.Summary.FormOkReps}).");

// 7. Kiểm tra bài GIỮ THỜI GIAN (Time-based): Plank giữ 6.5s (4.5s thẳng + 2.0s võng lưng)
//    -> KHÔNG đếm reps (CompletedReps == 0), ghi nhận HoldSeconds ~ 6.5s & GoodHoldSeconds ~ 4.5s!
List<PoseFrame?> plankFrames = [];
for (var i = 0; i < 66; i++)
{
    var hipY = i < 46 ? 0.50 : 0.66; // 2 giây cuối võng hông xuống
    plankFrames.Add(new PoseFrame(i + 1, (i + 1) * 100L, 1000, 1000, new()
    {
        ["left_shoulder"] = new(0.25, 0.50, 0.95),
        ["left_hip"] = new(0.55, hipY, 0.95),
        ["left_ankle"] = new(0.85, 0.50, 0.95)
    }));
}
var plankRes = PoseReplay.Analyze(new("plank", plankFrames));
Check(plankRes.Summary.TrackingMode == "time" && plankRes.Summary.CompletedReps == 0,
    $"Plank phải ở chế độ thời gian (không đếm reps), thực tế: mode={plankRes.Summary.TrackingMode}, reps={plankRes.Summary.CompletedReps}.");
Check(plankRes.Summary.HoldSeconds >= 6.0 && plankRes.Summary.GoodHoldSeconds >= 4.0 && plankRes.Summary.GoodHoldSeconds < plankRes.Summary.HoldSeconds,
    $"Plank 6.5s (4.5s chuẩn + 2s võng) phải ghi nhận HoldSeconds/GoodHoldSeconds chính xác (thực tế: {plankRes.Summary.HoldSeconds}s / {plankRes.Summary.GoodHoldSeconds}s).");

// 8. Kiểm tra chống trùng batch khi retry
var tracker = new PoseReplay.Tracker("squat");
var chunked = fixtures[0].Frames.Chunk(8).ToArray();
foreach (var batch in chunked) tracker.Append(batch, acceptRetries: true);
var prior = tracker.Latest;
var accepted = tracker.TotalFrames;
tracker.Append(chunked[^1], acceptRetries: true);
Check(tracker.TotalFrames == accepted && tracker.Latest == prior && prior?.CompletedReps == 2,
    "Retry does not advance the tracker or duplicate repetitions.");

var other = new PoseReplay.Tracker("squat");
try { other.Append([first, first]); throw new InvalidOperationException("Expected rejection"); }
catch (ArgumentException) { }
Check(other.TotalFrames == 0 && other.Latest is null, "Malformed batch is rejected atomically.");
Check(other.TrackedFrames == 0 && tracker.TrackedFrames > 0, "Tracker state is isolated.");
Console.WriteLine("PASS all 15-exercise rules, two-tier rep alerts, time-based Plank hold timer, spike-filter and geometry checks.");

static void Check(bool ok, string description)
{
    if (!ok) throw new InvalidOperationException($"FAIL {description}");
}
static void Reject(PoseReplayRequest request, string description)
{
    try { PoseReplay.Analyze(request); }
    catch (ArgumentException) { return; }
    throw new InvalidOperationException($"FAIL {description}");
}

public sealed record ReplayCase(string Id, string Exercise, List<PoseFrame?> Frames,
    int ExpectedCompleted, int ExpectedFormOk, int ExpectedPartial);

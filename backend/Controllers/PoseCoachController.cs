using System.Security.Claims;
using System.Text.Json;
using FitnessLifestyle.API.Data;
using FitnessLifestyle.API.Models;
using FitnessLifestyle.Coach;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace FitnessLifestyle.API.Controllers;

[ApiController]
[Authorize]
[Route("api/pose-coach")]
public sealed class PoseCoachController(ApplicationDbContext db, CoachSessions sessions) : ControllerBase
{
    public sealed record StartRequest(int ExerciseId);
    public sealed record FramesRequest(List<PoseFrame?>? Frames);

    [HttpPost("replay")]
    [RequestSizeLimit(2_000_000)]
    public IActionResult Replay([FromBody] PoseReplayRequest request)
    {
        try { return Ok(PoseReplay.Analyze(request)); }
        catch (ArgumentException e) { return BadRequest(new { message = e.Message }); }
    }

    [HttpPost("sessions")]
    public async Task<IActionResult> Start(StartRequest request, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        if (!await db.Users.AnyAsync(x => x.Id == userId, ct)) return Unauthorized();
        var exercise = await db.Exercises.AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == request.ExerciseId, ct);
        if (exercise is null) return NotFound(new { message = "Không tìm thấy bài tập." });
        var key = PoseReplay.ResolveExerciseKey(exercise.Name);
        if (key is null) return BadRequest(new { message = "Bài tập này chưa có cấu hình góc khớp AI Coach." });
        var session = sessions.Open(userId, exercise.Id, key);
        if (session is null) return StatusCode(429, new { message = "Đã đạt giới hạn phiên tập đang mở." });
        return Ok(new
        {
            sessionId = session.Id,
            exercise = key,
            trackingMode = session.Tracker.IsTimeBased ? "time" : "reps",
            engineVersion = PoseReplay.EngineVersion
        });
    }

    [HttpPost("sessions/{id:guid}/frames")]
    [RequestSizeLimit(128_000)]
    public async Task<IActionResult> Frames(Guid id, FramesRequest request, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var session = sessions.Get(id, userId);
        if (session is null) return MissingSession();
        if (request.Frames is not { Count: >= 1 and <= 16 } frames)
            return BadRequest(new { message = "Mỗi lần gửi cần từ 1 đến 16 mẫu." });

        await session.Lock.WaitAsync(ct);
        try
        {
            if (session.Cancelled) return MissingSession();
            if (session.Saved is not null) return Conflict(new { message = "Buổi tập đã kết thúc." });
            session.Tracker.Append(frames, acceptRetries: true);
            return Ok(new { latest = session.Tracker.Latest, trackedFrames = session.Tracker.TrackedFrames });
        }
        catch (ArgumentException e) { return BadRequest(new { message = e.Message }); }
        finally { session.Lock.Release(); }
    }

    [HttpPost("sessions/{id:guid}/finish")]
    public async Task<IActionResult> Finish(Guid id, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var session = sessions.Get(id, userId);
        if (session is null) return MissingSession();
        await session.Lock.WaitAsync(ct);
        try
        {
            if (session.Cancelled) return MissingSession();
            if (session.Saved is { } saved) return Ok(saved);
            var tracker = session.Tracker;
            if (tracker.Latest is not PoseStep result || tracker.TrackedFrames < 2)
                return BadRequest(new { message = "Chưa có đủ mẫu theo dõi để lưu." });

            var exercise = await db.Exercises.AsNoTracking()
                .FirstOrDefaultAsync(x => x.Id == session.ExerciseId, ct);
            if (exercise is null || !await db.Users.AnyAsync(x => x.Id == userId, ct)) return MissingSession();

            var sessionSeconds = Math.Max(0.1, (result.TimestampMs - tracker.FirstTimestampMs.GetValueOrDefault()) / 1000d);
            var isTimeBased = tracker.IsTimeBased || string.Equals(result.TrackingMode, "time", StringComparison.OrdinalIgnoreCase);

            var effectiveSeconds = isTimeBased && result.HoldSeconds > 0
                ? result.HoldSeconds
                : sessionSeconds;

            var kcalPerMin = exercise.CaloriesPerMinute > 0 ? exercise.CaloriesPerMinute : 4d;
            var calories = Math.Round(Math.Max(0, kcalPerMin) * effectiveSeconds / 60d, 1);
            if (effectiveSeconds >= 1 && calories < 0.1) calories = 0.1;

            double score;
            string feedbackSummary;
            string? detectedErrorsJson = null;
            int finalReps;
            int finalSets;

            if (isTimeBased)
            {
                // Bài giữ tư thế theo thời gian (Plank, Plank gối): KHÔNG đếm reps, chấm điểm & tính calo theo thời gian giữ
                finalReps = 0;
                finalSets = effectiveSeconds >= 1 ? 1 : 0;
                score = result.HoldSeconds > 0
                    ? Math.Round(100d * result.GoodHoldSeconds / result.HoldSeconds, 1)
                    : 0;
                var warnSec = Math.Max(0, Math.Round(result.HoldSeconds - result.GoodHoldSeconds, 1));
                feedbackSummary = warnSec >= 1.5
                    ? $"Giữ tư thế {result.HoldSeconds:0.0}s ({result.GoodHoldSeconds:0.0}s chuẩn trục, {warnSec:0.0}s lệch lưng/hông) · Đốt {calories:0.0} kcal."
                    : $"Giữ tư thế chuẩn {result.HoldSeconds:0.0}s ({score:0.#}% ổn định trục thân) · Đốt {calories:0.0} kcal.";
                if (warnSec >= 1.5)
                {
                    detectedErrorsJson = JsonSerializer.Serialize(new[]
                    {
                        new { issueCode = "hold_alignment", seconds = warnSec, message = $"Có {warnSec:0.0}s trục vai – hông chưa thẳng." }
                    });
                }
            }
            else
            {
                finalReps = result.CompletedReps;
                finalSets = finalReps > 0 ? Math.Max(1, (int)Math.Ceiling(finalReps / 12d)) : 0;
                score = finalReps == 0 ? 0 : Math.Round(100d * result.FormOkReps / finalReps, 1);
                var alerts = result.RepAlerts ?? [];
                if (finalReps == 0)
                {
                    feedbackSummary = "Chưa ghi nhận rep hoàn tất trong phiên tập.";
                }
                else if (alerts.Count == 0)
                {
                    feedbackSummary = $"Hoàn tất {finalReps} rep — toàn bộ đạt chuẩn kỹ thuật ({score:0.#}%) · Đốt {calories:0.0} kcal.";
                }
                else
                {
                    var repList = string.Join(", ", alerts.Select(a => $"#{a.RepNumber}"));
                    feedbackSummary = $"Hoàn tất {finalReps} rep ({result.FormOkReps} chuẩn). Cần chỉnh ở rep {repList}: {alerts[0].Message}";
                    detectedErrorsJson = JsonSerializer.Serialize(alerts);
                }
            }

            var now = DateTime.UtcNow;
            var workout = new WorkoutSession
            {
                UserId = userId,
                ExerciseId = exercise.Id,
                Date = now,
                PerformedAt = now,
                Reps = finalReps,
                Sets = finalSets,
                DurationMinutes = Math.Max(1, (int)Math.Ceiling(effectiveSeconds / 60d)),
                DurationInSeconds = effectiveSeconds,
                AccuracyScore = score,
                CaloriesBurned = calories
            };
            var analysis = new WorkoutAnalysis
            {
                UserId = userId,
                ExerciseId = exercise.Id,
                WorkoutSession = workout,
                TotalReps = finalReps,
                TotalSets = finalSets,
                DurationInSeconds = effectiveSeconds,
                AccuracyScore = score,
                CaloriesBurned = calories,
                AnalysisType = "coach_server",
                Status = "completed",
                FeedbackSummary = feedbackSummary,
                DetectedErrorsJson = detectedErrorsJson,
                RawResultJson = JsonSerializer.Serialize(new
                {
                    engine = PoseReplay.EngineVersion,
                    trackingMode = isTimeBased ? "time" : "reps",
                    result.CompletedReps,
                    result.FormOkReps,
                    result.PartialAttempts,
                    result.HoldSeconds,
                    result.GoodHoldSeconds,
                    repAlerts = result.RepAlerts ?? [],
                    tracker.TrackedFrames,
                    tracker.TotalFrames
                }),
                CreatedAt = now
            };
            db.WorkoutAnalyses.Add(analysis);
            await db.SaveChangesAsync(CancellationToken.None);
            var response = new CoachSessions.SavedWorkout(
                workout.Id,
                analysis.Id,
                result,
                effectiveSeconds,
                calories,
                feedbackSummary);
            session.Saved = response;
            return Ok(response);
        }
        finally { session.Lock.Release(); }
    }

    [HttpDelete("sessions/{id:guid}")]
    public async Task<IActionResult> Cancel(Guid id, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var session = sessions.Get(id, userId);
        if (session is null) return NoContent();
        await session.Lock.WaitAsync(ct);
        try
        {
            if (session.Saved is null) session.Cancelled = true;
            return NoContent();
        }
        finally { session.Lock.Release(); }
    }

    private int? UserId => int.TryParse(User.FindFirstValue("userId") ??
        User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
    private NotFoundObjectResult MissingSession() => NotFound(new { message = "Phiên tập không tồn tại hoặc đã hết hạn." });
}

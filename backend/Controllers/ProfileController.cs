using FitnessLifestyle.API.Data;
using FitnessLifestyle.API.Models;
using FitnessLifestyle.API.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using System.Security.Claims;

namespace FitnessLifestyle.API.Controllers;

public class UpsertProfileDto
{
    public double Height { get; set; }
    public double Weight { get; set; }
    public int Age { get; set; }
    public Gender Gender { get; set; }
    public ActivityLevel ActivityLevel { get; set; }
    public FitnessGoal Goal { get; set; }
}

[Route("api/[controller]")]
[ApiController]
[Authorize]
public class ProfileController : ControllerBase
{
    private static readonly string[] AllowedImageExtensions = [".jpg", ".jpeg", ".png", ".gif", ".webp"];
    private readonly ApplicationDbContext _context;
    private readonly IFitnessService _fitnessService;
    private readonly IWebHostEnvironment _environment;

    public ProfileController(ApplicationDbContext context, IFitnessService fitnessService, IWebHostEnvironment environment)
    {
        _context = context;
        _fitnessService = fitnessService;
        _environment = environment;
    }

    [HttpGet]
    public async Task<ActionResult<MedicalProfile>> GetMyProfile()
    {
        var userId = GetCurrentUserId();
        if (userId == null) return Unauthorized(new { message = "Token không hợp lệ." });

        var profile = await _context.MedicalProfiles.AsNoTracking().FirstOrDefaultAsync(p => p.UserId == userId.Value);
        return profile == null ? NotFound(new { message = "Bạn chưa cập nhật hồ sơ sức khỏe." }) : Ok(profile);
    }

    [HttpGet("{userId:int}")]
    public async Task<IActionResult> GetProfile(int userId)
    {
        var currentUserId = GetCurrentUserId();
        if (currentUserId == null) return Unauthorized(new { message = "Token không hợp lệ." });
        if (currentUserId.Value != userId && !User.IsInRole("Admin"))
            return Forbid();

        var profile = await _context.MedicalProfiles.AsNoTracking().FirstOrDefaultAsync(p => p.UserId == userId);
        return profile == null ? NotFound(new { message = "Không tìm thấy hồ sơ sức khỏe." }) : Ok(profile);
    }

    [HttpPost]
    [HttpPut]
    public async Task<IActionResult> UpsertMyProfile([FromBody] UpsertProfileDto request)
    {
        var userId = GetCurrentUserId();
        if (userId == null) return Unauthorized(new { message = "Token không hợp lệ." });

        var validation = ValidateProfile(request);
        if (validation != null) return validation;

        var profile = await _context.MedicalProfiles.FindAsync(userId.Value);
        if (profile == null)
        {
            profile = new MedicalProfile { UserId = userId.Value };
            _context.MedicalProfiles.Add(profile);
        }

        profile.Height = request.Height;
        profile.Weight = request.Weight;
        profile.Age = request.Age;
        profile.Gender = request.Gender;
        profile.ActivityLevel = request.ActivityLevel;
        profile.Goal = request.Goal;

        _fitnessService.CalculateFitnessMetrics(profile);
        await _context.SaveChangesAsync();

        return Ok(new { message = "Cập nhật hồ sơ sức khỏe thành công.", profile });
    }

    [HttpPost("avatar")]
    [HttpPut("avatar")]
    [RequestSizeLimit(10_000_000)]
    public async Task<IActionResult> UploadAvatar(CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        if (userId == null) return Unauthorized(new { message = "Token không hợp lệ." });

        var file = Request.HasFormContentType
            ? (Request.Form.Files.GetFile("image")
                ?? Request.Form.Files.GetFile("avatar")
                ?? Request.Form.Files.GetFile("file")
                ?? Request.Form.Files.FirstOrDefault(f => f.Length > 0))
            : null;

        if (file == null || file.Length == 0)
            return BadRequest(new { message = "Vui lòng chọn ảnh cá nhân để tải lên." });
        if (file.Length > 10_000_000)
            return BadRequest(new { message = "Ảnh không được vượt quá 10MB." });
        if (!string.IsNullOrWhiteSpace(file.ContentType) && !file.ContentType.StartsWith("image/", StringComparison.OrdinalIgnoreCase))
            return BadRequest(new { message = "File tải lên phải là định dạng hình ảnh." });

        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(ext)) ext = ".jpg";
        if (!AllowedImageExtensions.Contains(ext))
            return BadRequest(new { message = "Định dạng ảnh hợp lệ: jpg, jpeg, png, gif, webp." });

        var webRoot = string.IsNullOrWhiteSpace(_environment.WebRootPath)
            ? Path.Combine(Directory.GetCurrentDirectory(), "wwwroot")
            : _environment.WebRootPath;
        var folder = Path.Combine(webRoot, "uploads", "avatars");
        Directory.CreateDirectory(folder);

        var fileName = $"user_{userId.Value}_{Guid.NewGuid():N}{ext}";
        var fullPath = Path.Combine(folder, fileName);
        await using (var stream = new FileStream(fullPath, FileMode.Create))
        {
            await file.CopyToAsync(stream, ct);
        }

        var profile = await _context.MedicalProfiles.FindAsync([userId.Value], ct);
        if (profile == null)
        {
            profile = new MedicalProfile
            {
                UserId = userId.Value,
                Height = 170,
                Weight = 65,
                Age = 22,
                Gender = Gender.Male,
                ActivityLevel = ActivityLevel.ModeratelyActive,
                Goal = FitnessGoal.Maintenance
            };
            _fitnessService.CalculateFitnessMetrics(profile);
            _context.MedicalProfiles.Add(profile);
        }

        var oldAvatar = profile.AvatarUrl;
        profile.AvatarUrl = $"/uploads/avatars/{fileName}";
        await _context.SaveChangesAsync(ct);
        DeleteLocalAvatar(oldAvatar);

        return Ok(new { message = "Đã cập nhật ảnh hồ sơ cá nhân.", avatarUrl = profile.AvatarUrl, profile });
    }

    [HttpDelete("avatar")]
    public async Task<IActionResult> DeleteAvatar(CancellationToken ct)
    {
        var userId = GetCurrentUserId();
        if (userId == null) return Unauthorized(new { message = "Token không hợp lệ." });

        var profile = await _context.MedicalProfiles.FindAsync([userId.Value], ct);
        if (profile == null) return NotFound(new { message = "Chưa có hồ sơ sức khỏe." });

        var oldAvatar = profile.AvatarUrl;
        profile.AvatarUrl = null;
        await _context.SaveChangesAsync(ct);
        DeleteLocalAvatar(oldAvatar);

        return Ok(new { message = "Đã gỡ ảnh hồ sơ cá nhân.", profile });
    }

    // Giữ tương thích endpoint cũ nhưng không cho user sửa hồ sơ người khác.
    [HttpPost("{userId:int}")]
    [HttpPut("{userId:int}")]
    public async Task<IActionResult> UpsertProfileById(int userId, [FromBody] UpsertProfileDto request)
    {
        var currentUserId = GetCurrentUserId();
        if (currentUserId == null) return Unauthorized(new { message = "Token không hợp lệ." });
        if (currentUserId.Value != userId && !User.IsInRole("Admin"))
            return Forbid();

        var validation = ValidateProfile(request);
        if (validation != null) return validation;

        var profile = await _context.MedicalProfiles.FindAsync(userId);
        if (profile == null)
        {
            profile = new MedicalProfile { UserId = userId };
            _context.MedicalProfiles.Add(profile);
        }

        profile.Height = request.Height;
        profile.Weight = request.Weight;
        profile.Age = request.Age;
        profile.Gender = request.Gender;
        profile.ActivityLevel = request.ActivityLevel;
        profile.Goal = request.Goal;

        _fitnessService.CalculateFitnessMetrics(profile);
        await _context.SaveChangesAsync();

        return Ok(new { message = "Cập nhật hồ sơ sức khỏe thành công.", profile });
    }

    private void DeleteLocalAvatar(string? relativeUrl)
    {
        if (string.IsNullOrWhiteSpace(relativeUrl)) return;
        if (!relativeUrl.StartsWith("/uploads/avatars/", StringComparison.OrdinalIgnoreCase)) return;

        var webRoot = string.IsNullOrWhiteSpace(_environment.WebRootPath)
            ? Path.Combine(Directory.GetCurrentDirectory(), "wwwroot")
            : _environment.WebRootPath;
        var relativePath = relativeUrl.TrimStart('/').Replace('/', Path.DirectorySeparatorChar);
        var fullPath = Path.Combine(webRoot, relativePath);
        if (System.IO.File.Exists(fullPath)) System.IO.File.Delete(fullPath);
    }

    private BadRequestObjectResult? ValidateProfile(UpsertProfileDto request)
    {
        if (request.Height is < 50 or > 250)
            return BadRequest(new { message = "Chiều cao phải trong khoảng 50-250 cm." });
        if (request.Weight is < 30 or > 300)
            return BadRequest(new { message = "Cân nặng phải trong khoảng 30-300 kg." });
        if (request.Age is < 10 or > 100)
            return BadRequest(new { message = "Tuổi phải trong khoảng 10-100." });
        return null;
    }

    private int? GetCurrentUserId()
    {
        var userIdString = User.FindFirst("userId")?.Value ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        return int.TryParse(userIdString, out var userId) ? userId : null;
    }
}

using System.Security.Claims;
using FitnessLifestyle.API.Data;
using FitnessLifestyle.API.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace FitnessLifestyle.API.Controllers;

[ApiController]
[Authorize]
[Route("api/community/posts")]
[RequestSizeLimit(32_000)]
public sealed class CommunityController(ApplicationDbContext db, IWebHostEnvironment environment) : ControllerBase
{
    private static readonly string[] AllowedImageExtensions = [".jpg", ".jpeg", ".png", ".gif", ".webp"];

    public sealed record WritePost(string? Content, int? AnalysisId, string? ImageUrl = null);
    public sealed record WriteComment(string? Content, bool IsSuggestion);

    public sealed class UploadPostForm
    {
        public string? Content { get; set; }
        public int? AnalysisId { get; set; }
        public IFormFile? Image { get; set; }
        public bool RemoveImage { get; set; }
    }

    [HttpGet]
    public async Task<IActionResult> List([FromQuery] int? before, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var limit = 15;
        var query = db.CommunityPosts.AsNoTracking();
        if (before is int cursor) query = query.Where(p => p.Id < cursor);
        var posts = await query.OrderByDescending(p => p.Id).Take(limit + 1)
            .Select(p => new {
                p.Id, p.Content, p.ImageUrl, p.CreatedAt, p.UpdatedAt,
                Author = p.Author.Username, IsMine = p.AuthorId == userId,
                LikeCount = p.Likes.Count, Liked = p.Likes.Any(l => l.UserId == userId),
                CommentCount = p.Comments.Count,
                p.ExerciseName, p.Reps, p.DurationSeconds
            }).ToListAsync(ct);
        return Ok(new { items = posts.Take(limit), nextBefore = posts.Count > limit ? (int?)posts[limit - 1].Id : null });
    }

    [HttpPost]
    public async Task<IActionResult> Create(WritePost request, CancellationToken ct)
    {
        if (UserId is not int userId || !await db.Users.AnyAsync(u => u.Id == userId, ct)) return Unauthorized();
        var content = request.Content?.Trim();
        if (string.IsNullOrEmpty(content) || content.Length > 1500) return InvalidContent(1500);
        var post = new CommunityPost
        {
            AuthorId = userId,
            Content = content,
            ImageUrl = string.IsNullOrWhiteSpace(request.ImageUrl) ? null : request.ImageUrl.Trim(),
            CreatedAt = DateTime.UtcNow
        };
        if (request.AnalysisId is int analysisId)
        {
            var attachError = await AttachAnalysisSummaryAsync(post, analysisId, userId, ct);
            if (attachError is not null) return attachError;
        }
        db.CommunityPosts.Add(post);
        await db.SaveChangesAsync(ct);
        return Ok(new { post.Id, post.ImageUrl });
    }

    [HttpPost("upload")]
    [RequestSizeLimit(10_000_000)]
    public async Task<IActionResult> CreateWithImage([FromForm] UploadPostForm request, CancellationToken ct)
    {
        if (UserId is not int userId || !await db.Users.AnyAsync(u => u.Id == userId, ct)) return Unauthorized();

        var content = request.Content?.Trim() ?? string.Empty;
        var uploadedFile = GetUploadedImage(request.Image);
        if (string.IsNullOrEmpty(content) && uploadedFile is null)
            return BadRequest(new { message = "Vui lòng nhập nội dung bài viết hoặc chọn ảnh buổi tập." });
        if (content.Length > 1500) return InvalidContent(1500);

        var imageResult = await SaveCommunityImageAsync(uploadedFile, ct);
        if (!imageResult.Success) return BadRequest(new { message = imageResult.Error });

        var post = new CommunityPost
        {
            AuthorId = userId,
            Content = content,
            ImageUrl = imageResult.Url,
            CreatedAt = DateTime.UtcNow
        };

        if (request.AnalysisId is int analysisId)
        {
            var attachError = await AttachAnalysisSummaryAsync(post, analysisId, userId, ct);
            if (attachError is not null)
            {
                DeleteLocalFile(imageResult.Url);
                return attachError;
            }
        }

        db.CommunityPosts.Add(post);
        await db.SaveChangesAsync(ct);
        return Ok(new { post.Id, post.ImageUrl });
    }

    [HttpPut("{id:int}")]
    public async Task<IActionResult> Edit(int id, WritePost request, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var content = request.Content?.Trim();
        if (string.IsNullOrEmpty(content) || content.Length > 1500) return InvalidContent(1500);
        var post = await db.CommunityPosts.FirstOrDefaultAsync(p => p.Id == id && p.AuthorId == userId, ct);
        if (post is null) return NotFound(new { message = "Bạn chỉ có thể sửa bài của mình." });
        post.Content = content;
        post.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync(ct);
        return NoContent();
    }

    [HttpPut("{id:int}/upload")]
    [RequestSizeLimit(10_000_000)]
    public async Task<IActionResult> EditWithImage(int id, [FromForm] UploadPostForm request, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var post = await db.CommunityPosts.FirstOrDefaultAsync(p => p.Id == id && p.AuthorId == userId, ct);
        if (post is null) return NotFound(new { message = "Bạn chỉ có thể sửa bài của mình." });

        var content = request.Content?.Trim() ?? string.Empty;
        var uploadedFile = GetUploadedImage(request.Image);
        var willHaveImage = uploadedFile is not null || (!request.RemoveImage && !string.IsNullOrEmpty(post.ImageUrl));

        if (string.IsNullOrEmpty(content) && !willHaveImage)
            return BadRequest(new { message = "Bài viết cần có nội dung hoặc ảnh đính kèm." });
        if (content.Length > 1500) return InvalidContent(1500);

        if (uploadedFile is not null)
        {
            var imageResult = await SaveCommunityImageAsync(uploadedFile, ct);
            if (!imageResult.Success) return BadRequest(new { message = imageResult.Error });
            var oldImage = post.ImageUrl;
            post.ImageUrl = imageResult.Url;
            DeleteLocalFile(oldImage);
        }
        else if (request.RemoveImage && !string.IsNullOrEmpty(post.ImageUrl))
        {
            var oldImage = post.ImageUrl;
            post.ImageUrl = null;
            DeleteLocalFile(oldImage);
        }

        post.Content = content;
        post.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync(ct);
        return Ok(new { post.Id, post.ImageUrl });
    }

    [HttpDelete("{id:int}")]
    public async Task<IActionResult> Delete(int id, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var post = await db.CommunityPosts.AsNoTracking()
            .Where(p => p.Id == id && p.AuthorId == userId)
            .Select(p => new { p.Id, p.ImageUrl })
            .FirstOrDefaultAsync(ct);
        if (post is null) return NotFound(new { message = "Bạn chỉ có thể xóa bài của mình." });

        var count = await db.CommunityPosts.Where(p => p.Id == id && p.AuthorId == userId).ExecuteDeleteAsync(ct);
        if (count == 0) return NotFound(new { message = "Bạn chỉ có thể xóa bài của mình." });
        DeleteLocalFile(post.ImageUrl);
        return NoContent();
    }

    [HttpPut("{id:int}/like")]
    public async Task<IActionResult> Like(int id, CancellationToken ct)
    {
        if (UserId is not int userId || !await db.Users.AnyAsync(u => u.Id == userId, ct)) return Unauthorized();
        if (!await db.CommunityPosts.AnyAsync(p => p.Id == id, ct)) return NotFound();
        if (await db.CommunityLikes.AnyAsync(l => l.PostId == id && l.UserId == userId, ct)) return NoContent();
        db.CommunityLikes.Add(new CommunityLike { PostId = id, UserId = userId });
        try { await db.SaveChangesAsync(ct); }
        catch (DbUpdateException e) when (e.InnerException is SqlException { Number: 2601 or 2627 }) { }
        catch (DbUpdateException e) when (e.InnerException is SqlException { Number: 547 }) { return NotFound(); }
        return NoContent();
    }

    [HttpDelete("{id:int}/like")]
    public async Task<IActionResult> Unlike(int id, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        await db.CommunityLikes.Where(l => l.PostId == id && l.UserId == userId).ExecuteDeleteAsync(ct);
        return NoContent();
    }

    [HttpGet("{id:int}/comments")]
    public async Task<IActionResult> Comments(int id, [FromQuery] int? before, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        if (!await db.CommunityPosts.AnyAsync(p => p.Id == id, ct)) return NotFound();
        var query = db.CommunityComments.AsNoTracking().Where(c => c.PostId == id);
        if (before is int cursor) query = query.Where(c => c.Id < cursor);
        var rows = await query.OrderByDescending(c => c.Id).Take(31)
            .Select(c => new {
                c.Id, c.Content, c.CreatedAt, c.IsSuggestion,
                Author = c.Author.Username, IsMine = c.AuthorId == userId
            }).ToListAsync(ct);
        return Ok(new { items = rows.Take(30), nextBefore = rows.Count > 30 ? (int?)rows[29].Id : null });
    }

    [HttpPost("{id:int}/comments")]
    public async Task<IActionResult> AddComment(int id, WriteComment request, CancellationToken ct)
    {
        if (UserId is not int userId || !await db.Users.AnyAsync(u => u.Id == userId, ct)) return Unauthorized();
        var content = request.Content?.Trim();
        if (string.IsNullOrEmpty(content) || content.Length > 500) return InvalidContent(500);
        if (!await db.CommunityPosts.AnyAsync(p => p.Id == id, ct)) return NotFound();
        var comment = new CommunityComment {
            PostId = id, AuthorId = userId, Content = content, IsSuggestion = request.IsSuggestion,
            CreatedAt = DateTime.UtcNow
        };
        db.CommunityComments.Add(comment);
        try { await db.SaveChangesAsync(ct); }
        catch (DbUpdateException e) when (e.InnerException is SqlException { Number: 547 }) { return NotFound(); }
        return Ok(new { comment.Id });
    }

    [HttpDelete("{id:int}/comments/{commentId:int}")]
    public async Task<IActionResult> DeleteComment(int id, int commentId, CancellationToken ct)
    {
        if (UserId is not int userId) return Unauthorized();
        var count = await db.CommunityComments.Where(c => c.Id == commentId &&
            c.PostId == id && c.AuthorId == userId).ExecuteDeleteAsync(ct);
        if (count == 0) return NotFound();
        return NoContent();
    }

    private async Task<IActionResult?> AttachAnalysisSummaryAsync(CommunityPost post, int analysisId, int userId, CancellationToken ct)
    {
        // Only the author may share a private analysis; persist only the public summary.
        var summary = await db.WorkoutAnalyses.AsNoTracking()
            .Where(a => a.Id == analysisId && a.UserId == userId)
            .Select(a => new { Name = a.Exercise!.Name, a.TotalReps, a.DurationInSeconds })
            .FirstOrDefaultAsync(ct);
        if (summary is null) return NotFound(new { message = "Không tìm thấy buổi tập của bạn." });
        post.ExerciseName = summary.Name;
        post.Reps = summary.TotalReps;
        post.DurationSeconds = summary.DurationInSeconds;
        return null;
    }

    private IFormFile? GetUploadedImage(IFormFile? direct)
    {
        if (direct is { Length: > 0 }) return direct;
        if (!Request.HasFormContentType) return null;
        return Request.Form.Files.FirstOrDefault(f => f.Length > 0);
    }

    private async Task<(bool Success, string? Url, string? Error)> SaveCommunityImageAsync(IFormFile? file, CancellationToken ct)
    {
        if (file is null || file.Length == 0) return (true, null, null);
        if (file.Length > 10_000_000) return (false, null, "Ảnh không được vượt quá 10MB.");
        if (!string.IsNullOrWhiteSpace(file.ContentType) && !file.ContentType.StartsWith("image/", StringComparison.OrdinalIgnoreCase))
            return (false, null, "File tải lên phải là ảnh.");

        var ext = Path.GetExtension(file.FileName).ToLowerInvariant();
        if (string.IsNullOrWhiteSpace(ext)) ext = ".jpg";
        if (!AllowedImageExtensions.Contains(ext))
            return (false, null, "Định dạng ảnh hợp lệ: jpg, jpeg, png, gif, webp.");

        var webRoot = string.IsNullOrWhiteSpace(environment.WebRootPath)
            ? Path.Combine(Directory.GetCurrentDirectory(), "wwwroot")
            : environment.WebRootPath;
        var folder = Path.Combine(webRoot, "uploads", "community");
        Directory.CreateDirectory(folder);

        var fileName = $"{Guid.NewGuid():N}{ext}";
        var fullPath = Path.Combine(folder, fileName);
        await using var stream = new FileStream(fullPath, FileMode.Create);
        await file.CopyToAsync(stream, ct);
        return (true, $"/uploads/community/{fileName}", null);
    }

    private void DeleteLocalFile(string? relativeUrl)
    {
        if (string.IsNullOrWhiteSpace(relativeUrl)) return;
        if (!relativeUrl.StartsWith("/uploads/community/", StringComparison.OrdinalIgnoreCase)) return;

        var webRoot = string.IsNullOrWhiteSpace(environment.WebRootPath)
            ? Path.Combine(Directory.GetCurrentDirectory(), "wwwroot")
            : environment.WebRootPath;
        var relativePath = relativeUrl.TrimStart('/').Replace('/', Path.DirectorySeparatorChar);
        var fullPath = Path.Combine(webRoot, relativePath);
        if (System.IO.File.Exists(fullPath)) System.IO.File.Delete(fullPath);
    }

    private int? UserId => int.TryParse(User.FindFirstValue("userId") ??
        User.FindFirstValue(ClaimTypes.NameIdentifier), out var id) ? id : null;
    private BadRequestObjectResult InvalidContent(int max) =>
        BadRequest(new { message = $"Nội dung cần từ 1 đến {max} ký tự." });
}

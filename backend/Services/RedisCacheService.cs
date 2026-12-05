using System.Collections.Concurrent;
using System.Text.Json;
using Microsoft.Extensions.Caching.Distributed;
using Microsoft.Extensions.Logging;

namespace FitnessLifestyle.API.Services;

public sealed class RedisCacheService : ICacheService
{
    private static readonly JsonSerializerOptions JsonOptions = new(JsonSerializerDefaults.Web);
    private readonly IDistributedCache _cache;
    private readonly ILogger<RedisCacheService> _logger;
    private readonly ConcurrentDictionary<string, SemaphoreSlim> _locks = new();

    public RedisCacheService(IDistributedCache cache, ILogger<RedisCacheService> logger)
    {
        _cache = cache;
        _logger = logger;
    }

    public async Task<T?> GetAsync<T>(string key, CancellationToken ct = default)
    {
        try
        {
            var payload = await _cache.GetStringAsync(key, ct);
            if (string.IsNullOrEmpty(payload)) return default;
            return JsonSerializer.Deserialize<T>(payload, JsonOptions);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            // Fallback Pattern (Degraded Mode): ghi log và trả về default để hệ thống tự động đọc từ SQL Server.
            _logger.LogWarning(ex, "Redis GetAsync lỗi tại key '{Key}'. Chuyển sang Degraded Mode (đọc SQL Server).", key);
            return default;
        }
    }

    public async Task SetAsync<T>(string key, T value, TimeSpan ttl, CancellationToken ct = default)
    {
        try
        {
            var payload = JsonSerializer.Serialize(value, JsonOptions);
            var options = new DistributedCacheEntryOptions { AbsoluteExpirationRelativeToNow = ttl };
            await _cache.SetStringAsync(key, payload, options, ct);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            // Fallback Pattern (Degraded Mode): không để lỗi ghi Redis làm sập request HTTP 500.
            _logger.LogWarning(ex, "Redis SetAsync lỗi tại key '{Key}'. Bỏ qua ghi cache trong Degraded Mode.", key);
        }
    }

    public async Task RemoveAsync(string key, CancellationToken ct = default)
    {
        try
        {
            await _cache.RemoveAsync(key, ct);
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogWarning(ex, "Redis RemoveAsync lỗi tại key '{Key}'. Bỏ qua xóa cache trong Degraded Mode.", key);
        }
    }

    public async Task<T> GetOrSetAsync<T>(
        string key,
        Func<CancellationToken, Task<T>> factory,
        TimeSpan ttl,
        CancellationToken ct = default)
    {
        // Bước 1: Kiểm tra nhanh ngoài Lock (Fast Path).
        var cached = await GetAsync<T>(key, ct);
        if (cached is not null) return cached;

        // Bước 2: Chống Cache Stampede (Dog-piling) bằng SemaphoreSlim theo từng Key.
        // Khi key (ví dụ exercises:all, TTL 12h) hết hạn và có hàng trăm request ập vào cùng lúc,
        // chỉ request đầu tiên giữ Lock đi xuống SQL Server; các request còn lại xếp hàng chờ.
        var gate = _locks.GetOrAdd(key, static _ => new SemaphoreSlim(1, 1));
        await gate.WaitAsync(ct);
        try
        {
            // Bước 3: Double-Check Cache bên trong Lock.
            // Các request chờ sau sẽ đọc thẳng từ Redis ngay khi request đầu tiên nạp xong và nhả Lock.
            cached = await GetAsync<T>(key, ct);
            if (cached is not null) return cached;

            // Bước 4: Chỉ 1 request duy nhất truy vấn SQL Server và ghi lại vào Redis.
            var freshData = await factory(ct);
            if (freshData is not null)
            {
                await SetAsync(key, freshData, ttl, ct);
            }
            return freshData;
        }
        finally
        {
            gate.Release();
        }
    }
}

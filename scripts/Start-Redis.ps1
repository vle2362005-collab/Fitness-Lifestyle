[CmdletBinding(PositionalBinding = $false)]
param(
    [ValidateRange(1, 65535)][int]$Port = 6379,
    [switch]$Background,
    [switch]$Monitor,
    [switch]$Flush,
    [switch]$Stop,
    [switch]$Cli,
    [Parameter(ValueFromRemainingArguments = $true)][string[]]$CliArgs
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$redisDir = Join-Path $root '.local\redis'
$redisServer = Join-Path $redisDir 'redis-server.exe'
$redisCli = Join-Path $redisDir 'redis-cli.exe'
$downloadUrl = 'https://github.com/tporadowski/redis/releases/download/v5.0.14.1/Redis-x64-5.0.14.1.zip'

function Ensure-PortableRedis {
    if ((Test-Path -LiteralPath $redisServer) -and (Test-Path -LiteralPath $redisCli)) {
        return
    }

    Write-Host "Downloading portable Redis for Windows (v5.0.14.1) into .local\redis ..." -ForegroundColor Cyan
    [void](New-Item -Path $redisDir -ItemType Directory -Force)
    $zipPath = Join-Path $redisDir 'redis.zip'

    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $downloadUrl -OutFile $zipPath -UseBasicParsing
    Expand-Archive -LiteralPath $zipPath -DestinationPath $redisDir -Force
    Remove-Item -LiteralPath $zipPath -Force -ErrorAction SilentlyContinue

    if (-not (Test-Path -LiteralPath $redisServer)) {
        throw "Failed to extract redis-server.exe into $redisDir"
    }
}

function Test-RedisPort([int]$TargetPort) {
    $client = New-Object System.Net.Sockets.TcpClient
    try {
        $iar = $client.BeginConnect('127.0.0.1', $TargetPort, $null, $null)
        if (-not $iar.AsyncWaitHandle.WaitOne(400, $false)) { return $false }
        $client.EndConnect($iar)
        return $true
    } catch {
        return $false
    } finally {
        $client.Close()
    }
}

if ($Stop) {
    $procs = Get-Process -Name 'redis-server' -ErrorAction SilentlyContinue
    if ($procs) {
        $procs | Stop-Process -Force
        Write-Host "Stopped local redis-server." -ForegroundColor Yellow
    } else {
        Write-Host "No running local redis-server process found." -ForegroundColor DarkGray
    }
    return
}

Ensure-PortableRedis

$serverArgs = @(
    '--bind', '127.0.0.1',
    '--port', "$Port",
    '--maxmemory', '256mb',
    '--maxmemory-policy', 'allkeys-lru',
    '--appendonly', 'no',
    '--save', '""'
)

if ($Cli) {
    & $redisCli -h 127.0.0.1 -p $Port @CliArgs
    return
}

if ($Monitor -or $Background -or $Flush) {
    if (-not (Test-RedisPort -TargetPort $Port)) {
        Write-Host "Starting Redis server in background on 127.0.0.1:$Port ..." -ForegroundColor Cyan
        Start-Process -FilePath $redisServer -ArgumentList $serverArgs -WindowStyle Hidden | Out-Null
        $ready = $false
        for ($i = 0; $i -lt 20; $i++) {
            Start-Sleep -Milliseconds 200
            if (Test-RedisPort -TargetPort $Port) { $ready = $true; break }
        }
        if (-not $ready) { throw "Redis server did not start on port $Port." }
    } else {
        Write-Host "Redis is already running on 127.0.0.1:$Port." -ForegroundColor Green
    }

    if ($Flush) {
        & $redisCli -h 127.0.0.1 -p $Port FLUSHALL | Out-Null
        Write-Host "Flushed all Redis keys (FLUSHALL)." -ForegroundColor Yellow
    }

    if ($Monitor) {
        Write-Host "Listening to live Redis commands (press Ctrl+C to stop monitoring)..." -ForegroundColor Green
        & $redisCli -h 127.0.0.1 -p $Port MONITOR
    }
    return
}

if (Test-RedisPort -TargetPort $Port) {
    Write-Host "Redis is already running on 127.0.0.1:$Port. Attaching MONITOR (Ctrl+C to exit)..." -ForegroundColor Green
    & $redisCli -h 127.0.0.1 -p $Port MONITOR
    return
}

Write-Host "Starting Redis server on 127.0.0.1:$Port (Ctrl+C to stop)..." -ForegroundColor Cyan
& $redisServer @serverArgs

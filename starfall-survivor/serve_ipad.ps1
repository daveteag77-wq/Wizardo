# Zero-install static web server for playing Realm Survivor on an iPad over Wi-Fi.
# Serves build/web/ on port 8080 using built-in Windows PowerShell/.NET HttpListener.

param(
    [int]$Port = 8080,
    [string]$Folder = (Join-Path $PSScriptRoot "build\web")
)

if (-not (Test-Path (Join-Path $Folder "index.html"))) {
    Write-Host ""
    Write-Host "Web build not found at: $Folder\index.html" -ForegroundColor Yellow
    Write-Host "Export it first in Godot 4.8:" -ForegroundColor Cyan
    Write-Host "  1. Editor -> Manage Export Templates -> Download and Install"
    Write-Host "  2. Project -> Export... -> 'Web (iPad / Browser)' -> Export Project"
    Write-Host ""
    exit 1
}

$lanIp = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch "Loopback" -and $_.IPAddress -notlike "169.254.*" } | Select-Object -First 1 -ExpandProperty IPAddress)
if (-not $lanIp) { $lanIp = "localhost" }

$mime = @{
    ".html" = "text/html; charset=utf-8"
    ".js"   = "application/javascript; charset=utf-8"
    ".wasm" = "application/wasm"
    ".pck"  = "application/octet-stream"
    ".png"  = "image/png"
    ".svg"  = "image/svg+xml"
    ".ico"  = "image/x-icon"
    ".json" = "application/json"
    ".css"  = "text/css"
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://+:$Port/")
try {
    $listener.Start()
} catch {
    Write-Host "Binding all interfaces requires admin; falling back to localhost only." -ForegroundColor Yellow
    $listener = New-Object System.Net.HttpListener
    $listener.Prefixes.Add("http://localhost:$Port/")
    $listener.Start()
}

Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host "  Realm Survivor is LIVE for iPad & Browser!  " -ForegroundColor Green
Write-Host "  Local:  http://localhost:$Port/             " -ForegroundColor Cyan
Write-Host "  iPad:   http://$($lanIp):$Port/             " -ForegroundColor Yellow
Write-Host "  Relay:  Run start_relay.bat for co-op!      " -ForegroundColor Magenta
Write-Host "==============================================" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop."

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $reqPath = $ctx.Request.Url.AbsolutePath.TrimStart("/")
        if ($reqPath -eq "") { $reqPath = "index.html" }
        $fullPath = Join-Path $Folder $reqPath

        if ((Test-Path $fullPath) -and -not (Get-Item $fullPath).PSIsContainer) {
            $ext = [System.IO.Path]::GetExtension($fullPath).ToLower()
            $ctx.Response.ContentType = if ($mime.ContainsKey($ext)) { $mime[$ext] } else { "application/octet-stream" }
            $bytes = [System.IO.File]::ReadAllBytes($fullPath)
            $ctx.Response.ContentLength64 = $bytes.Length
            $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        } else {
            $ctx.Response.StatusCode = 404
            $msg = [System.Text.Encoding]::UTF8.GetBytes("Not found: $reqPath")
            $ctx.Response.OutputStream.Write($msg, 0, $msg.Length)
        }
        $ctx.Response.Close()
    }
} finally {
    $listener.Stop()
}

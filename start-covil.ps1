# Covil da Bruxa - sobe o Ollama (se preciso) e serve a interface em http://localhost:8080
$ErrorActionPreference = "Stop"
$port = 8080
$root = $PSScriptRoot

# garante o servidor do Ollama
try {
    Invoke-RestMethod "http://127.0.0.1:11434/api/tags" -TimeoutSec 2 | Out-Null
} catch {
    $app = Join-Path $env:LOCALAPPDATA "Programs\Ollama\ollama app.exe"
    if (Test-Path $app) {
        Start-Process $app
        Start-Sleep -Seconds 5
    } else {
        Write-Warning "Ollama nao encontrado. Instale com: winget install Ollama.Ollama"
    }
}

$types = @{
    ".html" = "text/html; charset=utf-8"
    ".js"   = "text/javascript; charset=utf-8"
    ".css"  = "text/css; charset=utf-8"
    ".json" = "application/json; charset=utf-8"
    ".svg"  = "image/svg+xml"
    ".png"  = "image/png"
    ".jpg"  = "image/jpeg"
    ".woff2" = "font/woff2"
    ".woff"  = "font/woff"
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$port/")
$listener.Prefixes.Add("http://127.0.0.1:$port/")
$listener.Start()
Write-Host ""
Write-Host "  COVIL DA BRUXA no ar -> http://localhost:$port" -ForegroundColor White
Write-Host "  (Ctrl+C para fechar o caldeirao)" -ForegroundColor DarkGray
Write-Host ""

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $path = $ctx.Request.Url.AbsolutePath
        if ($path -eq "/") { $path = "/index.html" }
        $rel  = [Uri]::UnescapeDataString($path).TrimStart("/") -replace "/", "\"
        $file = Join-Path $root $rel
        $full = [IO.Path]::GetFullPath($file)
        if ($full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) -and (Test-Path $full -PathType Leaf)) {
            $bytes = [IO.File]::ReadAllBytes($full)
            $ext = [IO.Path]::GetExtension($full).ToLower()
            $ctx.Response.ContentType = if ($types.ContainsKey($ext)) { $types[$ext] } else { "application/octet-stream" }
            $ctx.Response.ContentLength64 = $bytes.Length
            $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
        } else {
            $ctx.Response.StatusCode = 404
        }
        $ctx.Response.OutputStream.Close()
    }
} finally {
    $listener.Stop()
}

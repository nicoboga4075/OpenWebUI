#Requires -Version 7.0
param([switch]$NoBrowser)

$Host.UI.RawUI.WindowTitle = 'Open WebUI'
. "$PSScriptRoot\common.ps1"
try {
    Start-DockerEngine
    Write-Host 'Starting Open WebUI...'
    docker start open-webui | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'The open-webui container could not start.' }
    $ready = $false
    for ($i = 0; $i -lt 90 -and -not $ready; $i++) {
        try { $ready = (Invoke-WebRequest 'http://localhost:3000/health' -TimeoutSec 3).StatusCode -eq 200 } catch { Start-Sleep -Seconds 2 }
    }
    if (-not $ready) { throw 'Open WebUI is not responding on http://localhost:3000.' }
    Write-Host 'Open WebUI is ready.'
    if (-not $NoBrowser) { Start-Process 'http://localhost:3000' }
} catch {
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    if (-not $NoBrowser) { Read-Host 'Press Enter to close' }
    exit 1
}

# Works with Windows PowerShell 5.1 and PowerShell 7.

$Host.UI.RawUI.WindowTitle = 'Open WebUI - change password'
. "$PSScriptRoot\common.ps1"
try {
    Start-DockerEngine
    docker start open-webui | Out-Null
    docker cp "$PSScriptRoot\change_password.py" open-webui:/tmp/change_password.py 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not prepare the open-webui container.' }
    docker exec -it open-webui python /tmp/change_password.py
} catch { Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red }
Read-Host 'Press Enter to close'

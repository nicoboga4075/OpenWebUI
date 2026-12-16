# Open WebUI: the slow steps of the window, run in the background by Start-Work. They answer through $queue.
# Works with Windows PowerShell 5.1 and PowerShell 7. Keep this file in plain ASCII.

$image = 'ghcr.io/open-webui/open-webui:main'
$dataFolder = '/app/backend/data'
$ellipsis = [string][char]0x2026

function Send-Message([string]$Type, $Data) { $queue.Enqueue(@{ Type = $Type; Data = $Data }) }

# Waits until Open WebUI answers, three minutes at most
function Wait-Health([string]$Address) {
    for ($i = 0; $i -lt 90; $i++) {
        try { if ((Invoke-WebRequest "$Address/health" -UseBasicParsing -TimeoutSec 3).StatusCode -eq 200) { return $true } }
        catch { Start-Sleep -Seconds 2 }
    }
    return $false
}

function Get-WebUIVersion([string]$Address) {
    try { return [string](Invoke-RestMethod "$Address/api/version" -TimeoutSec 5).version } catch { return '' }
}

# The container as docker inspect describes it, or nothing when it does not exist
function Get-Container([string]$Name) {
    $json = docker inspect --type container --format '{{json .}}' $Name 2>$null | Out-String
    if ($LASTEXITCODE -ne 0 -or -not $json.Trim()) { return $null }
    return $json | ConvertFrom-Json
}
function Get-ExistingContainer([string]$Name) {
    $info = Get-Container $Name
    if (-not $info) { throw "The $Name container no longer exists. Click Install Open WebUI to create it again." }
    return $info
}

# The volume (or folder) that holds the account and the conversations
function Get-DataSource($Info) {
    $mount = @($Info.Mounts) | Where-Object { $_.Destination -eq $dataFolder } | Select-Object -First 1
    if (-not $mount) { throw "The data of Open WebUI is not kept outside its container, so it cannot be backed up. Create it again with a volume, as in the README." }
    if ($mount.Type -eq 'volume') { return $mount.Name }
    return $mount.Source
}

# Downloads the image, with the number of its parts done
function Get-Image([string]$Image, [string]$What) {
    $parts = 0; $done = 0; $last = ''
    docker pull $Image 2>&1 | ForEach-Object {
        $line = "$_".Trim()
        if (-not $line) { return }
        $last = $line
        if ($line -match ': Pulling fs layer$') { $parts++ }
        if ($line -match ': (Pull complete|Already exists)$') { $done++ }
        $count = if ($parts) { ": $done of $parts parts" } else { '' }
        Send-Message 'progress' "$What$count$ellipsis"
    }
    if ($LASTEXITCODE -eq 0) { return }
    if ($last -match 'no space') { throw 'The disk is full: Open WebUI could not be downloaded. Free some space, then try again.' }
    if ($last -match 'dial tcp|no such host|timeout|connection|TLS') { throw 'Open WebUI could not be downloaded. Check your Internet connection, then try again.' }
    throw "Open WebUI could not be downloaded. $last"
}

# Starts Open WebUI, or tells the window that it is not installed
function Start-WebUI([string]$Name, [string]$Address) {
    Start-DockerEngine
    $answer = "$(docker start $Name 2>&1)"
    if ($LASTEXITCODE -ne 0 -and $answer -match 'No such container') { Send-Message 'missing' $null; return }
    if ($LASTEXITCODE -ne 0) { throw "The $Name container could not start. Click Show logs to see why." }
    if (-not (Wait-Health $Address)) { throw "Open WebUI started but does not answer on $Address. Wait a minute, then start it again." }
    Send-Message 'running' $null
}

# True when no program listens on this port of this PC
function Test-FreePort([int]$Port) {
    $listener = New-Object System.Net.Sockets.TcpListener ([Net.IPAddress]::Loopback), $Port
    try { $listener.Start(); return $true } catch { return $false } finally { $listener.Stop() }
}

# Downloads Open WebUI and creates its container, reachable from this PC only, as in the README
function Install-WebUI([string]$Name, [string]$Address, [int]$Port) {
    Start-DockerEngine
    if (-not (Test-FreePort $Port)) { throw "Port $Port is already used by another program. Close it, then click Install Open WebUI again." }
    Get-Image $image 'Downloading Open WebUI, about 4 GB'
    Send-Message 'progress' "Creating Open WebUI$ellipsis"
    $answer = docker run -d --name $Name -p "127.0.0.1:${Port}:8080" `
        -e OPENAI_API_BASE_URL=http://host.docker.internal:12434/engines/v1 -e OPENAI_API_KEY=unused -e ENABLE_OLLAMA_API=false `
        -v "${Name}:$dataFolder" $image 2>&1 | Select-Object -Last 1
    if ($LASTEXITCODE -ne 0) {
        if ("$answer" -match 'port is already allocated|address already in use') { throw "Port $Port is already used by another program. Close it, then click Install Open WebUI again." }
        throw "Open WebUI could not be created. $answer"
    }
    Send-Message 'progress' "Starting Open WebUI for the first time$ellipsis This takes a few minutes."
    if (-not (Wait-Health $Address)) { throw "Open WebUI is created but does not answer on $Address yet. Wait a minute, then click Start Open WebUI." }
    Send-Message 'running' $null
}

# Copies the data into a dated .tar.gz of the backups folder, from a container that shares its volume; returns the file
function Save-Backup($Info, [string]$Folder, [string]$Tool, [string]$Label) {
    $source = Get-DataSource $Info
    [void](New-Item -ItemType Directory -Force -Path $Folder)
    $file = "$($Info.Name.TrimStart('/'))-$(Get-Date -Format 'yyyyMMdd-HHmmss')$Label.tar.gz"
    $answer = docker run --rm -v "${source}:$dataFolder" -v "${Tool}:/tool:ro" -v "${Folder}:/backup" --entrypoint python $Info.Image /tool/backup.py backup "/backup/$file" 2>&1 | Select-Object -Last 1
    if ($LASTEXITCODE -ne 0) {
        if ("$answer" -match 'No space') { throw 'The disk is full: the backup could not be made. Free some space, then try again.' }
        throw "The backup could not be made. $answer"
    }
    return (Join-Path $Folder $file)
}
function Backup-WebUI([string]$Name, [string]$Folder, [string]$Tool) {
    Start-DockerEngine
    $file = Save-Backup (Get-ExistingContainer $Name) $Folder $Tool ''
    Send-Message 'backed-up' (Split-Path $file -Leaf)
}

# Runs backup.py on a backup file, in a container that shares the data volume; returns its last line and whether it worked
function Invoke-BackupTool($Info, [string]$Step, [string]$File, [string]$Tool) {
    $source = Get-DataSource $Info
    $answer = docker run --rm -v "${source}:$dataFolder" -v "${Tool}:/tool:ro" -v "$(Split-Path $File):/backup:ro" --entrypoint python $Info.Image /tool/backup.py $Step "/backup/$(Split-Path $File -Leaf)" 2>&1 | Select-Object -Last 1
    return @{ Text = "$answer"; Done = $LASTEXITCODE -eq 0 }
}

# Puts a backup back: the file is checked, the current data is backed up, then Open WebUI stops, gets the data of the backup and starts again
function Restore-WebUI([string]$Name, [string]$Address, [string]$File, [string]$Folder, [string]$Tool) {
    Start-DockerEngine
    $info = Get-ExistingContainer $Name
    Send-Message 'progress' "Checking the backup$ellipsis"
    $checked = Invoke-BackupTool $info 'check' $File $Tool
    if (-not $checked.Done) { throw $checked.Text }
    Send-Message 'progress' "Backing up the current data first$ellipsis"
    $before = Save-Backup $info $Folder $Tool '-before-restore'
    Send-Message 'progress' "Stopping Open WebUI$ellipsis"
    docker stop $Name 2>&1 | Out-Null
    Send-Message 'progress' "Restoring the backup$ellipsis"
    $restored = Invoke-BackupTool $info 'restore' $File $Tool
    Send-Message 'progress' "Starting Open WebUI$ellipsis"
    docker start $Name 2>&1 | Out-Null
    $answers = Wait-Health $Address
    if (-not $restored.Done) { throw "$($restored.Text) The data before is in $(Split-Path $before -Leaf)." }
    if (-not $answers) { throw "The backup is restored, but Open WebUI does not answer on $Address yet. Wait a minute, then start it again." }
    Send-Message 'restored' @{ File = (Split-Path $File -Leaf); Before = (Split-Path $before -Leaf) }
}

# The options of docker run that make the same container again: the settings given at its creation, not those of its image
function Get-RunOptions($Info) {
    $options = New-Object System.Collections.ArrayList
    Add-EnvOptions $options $Info
    Add-PortOptions $options $Info.HostConfig.PortBindings
    Add-MountOptions $options $Info.Mounts
    $policy = $Info.HostConfig.RestartPolicy.Name
    if ($policy -and $policy -ne 'no') { [void]$options.AddRange(@('--restart', $policy)) }
    foreach ($line in @($Info.HostConfig.ExtraHosts)) { if ($line) { [void]$options.AddRange(@('--add-host', $line)) } }
    return , $options.ToArray()
}

# The variables given at the creation of the container: those that its image does not set already
function Add-EnvOptions($Options, $Info) {
    # Assigned, not wrapped in @(): Windows PowerShell would make an array of the array
    $imageEnv = docker image inspect --format '{{json .Config.Env}}' $Info.Image | Out-String | ConvertFrom-Json
    foreach ($pair in @($Info.Config.Env)) { if ($imageEnv -notcontains $pair) { [void]$Options.AddRange(@('-e', $pair)) } }
}

# The ports, with the address they listen on when it was given
function Add-PortOptions($Options, $Bindings) {
    if (-not $Bindings) { return }
    foreach ($port in $Bindings.PSObject.Properties) {
        foreach ($binding in @($port.Value)) {
            $hostSide = if ($binding.HostIp) { "$($binding.HostIp):$($binding.HostPort)" } else { $binding.HostPort }
            [void]$Options.AddRange(@('-p', "${hostSide}:$($port.Name -replace '/tcp$', '')"))
        }
    }
}

# The volumes and folders, read-only when they were
function Add-MountOptions($Options, $Mounts) {
    foreach ($mount in @($Mounts)) {
        $from = if ($mount.Type -eq 'volume') { $mount.Name } else { $mount.Source }
        $mode = if ($mount.RW) { '' } else { ':ro' }
        [void]$Options.AddRange(@('-v', "${from}:$($mount.Destination)$mode"))
    }
}

# Makes the container again on the image downloaded; the previous one comes back if the new one does not answer
function Switch-Container($Info, [string]$Address) {
    $name = $Info.Name.TrimStart('/')
    $previous = "$name-previous"
    if (Get-Container $previous) { throw "A container named $previous is left from an earlier update. Remove it in Docker, then try again." }
    $options = Get-RunOptions $Info
    docker stop $name 2>&1 | Out-Null
    docker rename $name $previous 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { docker start $name 2>&1 | Out-Null; throw 'Open WebUI could not be updated: Docker refused to rename it. Try again.' }
    docker run -d --name $name @options $Info.Config.Image 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0 -and (Wait-Health $Address)) { docker rm $previous 2>&1 | Out-Null; return }
    docker rm -f $name 2>&1 | Out-Null
    docker rename $previous $name 2>&1 | Out-Null
    docker start $name 2>&1 | Out-Null
    throw 'The new version of Open WebUI did not start, so the previous one is back, with your data. Try again later.'
}

# Downloads the newest version; if it is new, backs up the data, then makes the container again on it
function Update-WebUI([string]$Name, [string]$Address, [string]$Folder, [string]$Tool) {
    Start-DockerEngine
    $info = Get-ExistingContainer $Name
    $from = Get-WebUIVersion $Address
    Get-Image $info.Config.Image 'Looking for a new version'
    $newest = (docker image inspect --format '{{.Id}}' $info.Config.Image 2>$null | Out-String).Trim()
    if ($newest -eq $info.Image) { Send-Message 'up-to-date' $from; return }
    Send-Message 'progress' "Backing up your data first$ellipsis"
    $backup = Save-Backup $info $Folder $Tool '-before-update'
    Send-Message 'progress' "Starting the new version$ellipsis This can take a few minutes."
    Switch-Container $info $Address
    Send-Message 'updated' @{ From = $from; To = (Get-WebUIVersion $Address); Backup = (Split-Path $backup -Leaf) }
}

# The version, the start time and the memory, for the line under the status
function Read-Facts([string]$Name, [string]$Address) {
    $started = (docker inspect --type container --format '{{.State.StartedAt}}' $Name 2>$null | Out-String).Trim()
    $memory = (docker stats --no-stream --format '{{.MemUsage}}' $Name 2>$null | Out-String).Trim()
    Send-Message 'facts' @{ Version = (Get-WebUIVersion $Address); Started = $started; Memory = ($memory -split ' / ')[0] }
}

# The last lines that Open WebUI wrote, without the colors of the terminal
function Read-Logs([string]$Name) {
    $lines = docker logs --tail 300 $Name 2>&1 | ForEach-Object { "$_" -replace '\x1b\[[0-9;]*m', '' }
    if ($LASTEXITCODE -ne 0) { throw "The logs of $Name could not be read. Check that Docker is running, then try again." }
    Send-Message 'logs' ($lines -join "`r`n")
}

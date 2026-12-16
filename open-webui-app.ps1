# Open WebUI: a small window that starts and stops Open WebUI. The browser opens only with the "Open in browser" button.
# Works with Windows PowerShell 5.1 and PowerShell 7.
# Keep this file in plain ASCII: PowerShell 5.1 misreads accents and symbols in files saved without a BOM.
# -Startup starts Open WebUI without a window: the shortcut that Start with Windows puts in the Startup folder uses it.
# -Container, or OPEN_WEBUI_CONTAINER and OPEN_WEBUI_PORT, choose another container, for a test.
param([switch]$Startup, [string]$Container = $env:OPEN_WEBUI_CONTAINER)

# The version of this window, as on its GitHub release: the one of package.json
$appVersion = (Get-Content -Raw (Join-Path $PSScriptRoot 'package.json') | ConvertFrom-Json).version

$name = if ($Container) { $Container } else { 'open-webui' }
$port = if ($env:OPEN_WEBUI_PORT) { [int]$env:OPEN_WEBUI_PORT } else { 3000 }
if ($Startup) {
    . (Join-Path $PSScriptRoot 'common.ps1')
    try { Start-DockerEngine; docker start $name 2>&1 | Out-Null } catch { exit 1 }
    exit 0
}

. (Join-Path $PSScriptRoot 'window.ps1')
$signal = Get-FirstWindowSignal $(if ($name -eq 'open-webui') { 'OpenWebUI' } else { "OpenWebUI.$name" })
if (-not $signal) { exit 0 }  # already open: that window comes to the front
Enable-SharpDisplay
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Open WebUI" Width="680" Height="470" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#232A3B" Foreground="White" FontSize="14"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Window.Resources>
    <Style TargetType="ToolTip">
      <Setter Property="FontFamily" Value="{DynamicResource Poppins}"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="MaxWidth" Value="300"/>
      <Setter Property="HasDropShadow" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToolTip">
            <Border Margin="8,4,8,12" Background="#141925" BorderBrush="#3A4560" BorderThickness="1" CornerRadius="8" Padding="13,9,14,10">
              <Border.Effect><DropShadowEffect BlurRadius="16" ShadowDepth="4" Direction="270" Opacity="0.5" Color="Black"/></Border.Effect>
              <ContentPresenter/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="Button">
      <Setter Property="ToolTipService.InitialShowDelay" Value="400"/>
      <Setter Property="ToolTipService.ShowOnDisabled" Value="True"/>
      <Setter Property="ToolTipService.Placement" Value="Bottom"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#39435C"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="Margin" Value="0,0,10,0"/>
      <Setter Property="FontWeight" Value="Medium"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="B" Background="{TemplateBinding Background}" CornerRadius="4" BorderThickness="2" BorderBrush="Transparent" Padding="{TemplateBinding Padding}">
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Center">
                <TextBlock x:Name="Glyph" Text="{Binding Tag, RelativeSource={RelativeSource TemplatedParent}}" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="15" FontWeight="Normal" Margin="0,0,9,0" VerticalAlignment="Center"/>
                <ContentPresenter VerticalAlignment="Center"/>
              </StackPanel>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Opacity" Value="0.85"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#8FB4FF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Small" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}">
      <Setter Property="Padding" Value="12,7"/>
      <Setter Property="Margin" Value="0,0,8,0"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Background" Value="#2E374D"/>
    </Style>
    <Style TargetType="CheckBox">
      <Setter Property="ToolTipService.InitialShowDelay" Value="400"/>
      <Setter Property="ToolTipService.ShowOnDisabled" Value="True"/>
      <Setter Property="ToolTipService.Placement" Value="Bottom"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="Box" Width="20" Height="20" CornerRadius="4" BorderThickness="1.5" BorderBrush="#56627F" Background="#2E374D" VerticalAlignment="Center">
                <TextBlock x:Name="Mark" Text="&#xE73E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="12" Foreground="#151A27" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Margin="9,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Box" Property="Background" Value="White"/>
                <Setter TargetName="Box" Property="BorderBrush" Value="White"/>
                <Setter TargetName="Mark" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="#8FB4FF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="PasswordBox">
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#2E374D"/>
      <Setter Property="CaretBrush" Value="White"/>
      <Setter Property="Padding" Value="10,8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="PasswordBox">
            <Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="#56627F" BorderThickness="1.5" CornerRadius="4">
              <ScrollViewer x:Name="PART_ContentHost"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="B" Property="BorderBrush" Value="#8FB4FF"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.5"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>
  <Grid>
    <Grid.RowDefinitions><RowDefinition Height="132"/><RowDefinition/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <Grid Background="#151A27" ClipToBounds="True">
      <Canvas x:Name="Rings" HorizontalAlignment="Right" Width="200" Height="132"/>
      <StackPanel Orientation="Horizontal" Margin="26,0" VerticalAlignment="Center">
        <Image x:Name="Logo" Width="76" Height="76" RenderOptions.BitmapScalingMode="HighQuality"/>
        <TextBlock Text="Open WebUI" FontSize="42" FontWeight="Bold" Margin="18,0,0,0" VerticalAlignment="Center">
          <TextBlock.OpacityMask>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="Black" Offset="0.47"/><GradientStop Color="Transparent" Offset="0.47"/>
              <GradientStop Color="Transparent" Offset="0.495"/><GradientStop Color="Black" Offset="0.495"/>
              <GradientStop Color="Black" Offset="0.565"/><GradientStop Color="Transparent" Offset="0.565"/>
              <GradientStop Color="Transparent" Offset="0.6"/><GradientStop Color="Black" Offset="0.6"/>
              <GradientStop Color="Black" Offset="0.66"/><GradientStop Color="Transparent" Offset="0.66"/>
              <GradientStop Color="Transparent" Offset="0.705"/><GradientStop Color="Black" Offset="0.705"/>
            </LinearGradientBrush>
          </TextBlock.OpacityMask>
        </TextBlock>
        <Border x:Name="VersionChip" Margin="16,0,0,0" VerticalAlignment="Center" CornerRadius="10" BorderThickness="1" BorderBrush="#3A4560" Padding="9,2,9,3">
          <TextBlock x:Name="AppVersion" FontSize="12" FontWeight="Medium" Foreground="#B9C3DA"/>
        </Border>
      </StackPanel>
    </Grid>
    <DockPanel x:Name="MainText" Grid.Row="1" Margin="28,0" VerticalAlignment="Center">
      <TextBlock x:Name="StatusIcon" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="26" Margin="0,0,16,0" VerticalAlignment="Center"/>
      <StackPanel>
        <TextBlock x:Name="Status" FontSize="18" FontWeight="SemiBold" TextWrapping="Wrap"/>
        <TextBlock x:Name="Detail" Foreground="#B9C3DA" TextWrapping="Wrap" Margin="0,4,0,0"/>
        <TextBlock x:Name="Facts" Foreground="#B9C3DA" FontSize="12" TextWrapping="Wrap" Margin="0,8,0,0" Visibility="Collapsed"/>
      </StackPanel>
    </DockPanel>
    <StackPanel x:Name="MainButtons" Grid.Row="2" Orientation="Horizontal" Margin="28,0,28,12">
      <Button x:Name="Open" Tag="&#xE774;" Content="Open in browser" Background="White" Foreground="#151A27" IsEnabled="False"/>
      <Button x:Name="Toggle" Tag="&#xE71A;" Content="Stop Open WebUI" IsEnabled="False"/>
      <Button x:Name="Password" Tag="&#xE72E;" Content="Change password" IsEnabled="False"/>
    </StackPanel>
    <DockPanel x:Name="MoreButtons" Grid.Row="3" Margin="28,0,28,22" LastChildFill="False">
      <CheckBox x:Name="AutoStart" DockPanel.Dock="Right" Content="Start with Windows" IsEnabled="False"/>
      <Button x:Name="Update" Style="{StaticResource Small}" Tag="&#xE777;" Content="Update" IsEnabled="False"/>
      <Button x:Name="Backup" Style="{StaticResource Small}" Tag="&#xE74E;" Content="Back up" IsEnabled="False"/>
      <Button x:Name="Restore" Style="{StaticResource Small}" Tag="&#xE7A7;" Content="Restore" IsEnabled="False"/>
      <Button x:Name="Logs" Style="{StaticResource Small}" Tag="&#xE8A5;" Content="Show logs" IsEnabled="False"/>
    </DockPanel>

    <Grid x:Name="PasswordView" Grid.Row="1" Grid.RowSpan="3" Margin="28,18,28,26" Visibility="Collapsed">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Orientation="Horizontal">
        <TextBlock Text="&#xE72E;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="18" Foreground="#B9C3DA" Margin="0,0,10,0" VerticalAlignment="Center"/>
        <TextBlock Text="Change password" FontSize="18" FontWeight="SemiBold"/>
      </StackPanel>
      <Grid Grid.Row="1" Margin="0,10,0,0">
        <Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition Width="16"/><ColumnDefinition/></Grid.ColumnDefinitions>
        <StackPanel>
          <TextBlock Text="New password" FontSize="12" Foreground="#B9C3DA" Margin="0,0,0,4"/>
          <PasswordBox x:Name="First" MaxLength="72" AutomationProperties.Name="New password"/>
        </StackPanel>
        <StackPanel Grid.Column="2">
          <TextBlock Text="Same password again" FontSize="12" Foreground="#B9C3DA" Margin="0,0,0,4"/>
          <PasswordBox x:Name="Second" MaxLength="72" AutomationProperties.Name="Same password again"/>
        </StackPanel>
      </Grid>
      <DockPanel Grid.Row="2" VerticalAlignment="Center">
        <TextBlock x:Name="HintIcon" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="14" Margin="0,0,8,0" VerticalAlignment="Center"/>
        <TextBlock x:Name="Hint" FontSize="12" Foreground="#B9C3DA" TextWrapping="Wrap" VerticalAlignment="Center"/>
      </DockPanel>
      <StackPanel Grid.Row="3" Orientation="Horizontal">
        <Button x:Name="Save" Tag="&#xE74E;" Content="Save password" Background="White" Foreground="#151A27"/>
        <Button x:Name="Cancel" Tag="&#xE711;" Content="Cancel"/>
      </StackPanel>
    </Grid>

    <Grid x:Name="LogsView" Grid.Row="1" Grid.RowSpan="3" Margin="28,16,28,22" Visibility="Collapsed">
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
      <StackPanel Orientation="Horizontal">
        <TextBlock Text="&#xE8A5;" FontFamily="Segoe Fluent Icons, Segoe MDL2 Assets" FontSize="18" Foreground="#B9C3DA" Margin="0,0,10,0" VerticalAlignment="Center"/>
        <TextBlock Text="Logs of Open WebUI" FontSize="18" FontWeight="SemiBold"/>
        <TextBlock x:Name="LogsNote" Text="The last 300 lines, the newest at the bottom" FontSize="12" Foreground="#B9C3DA" Margin="14,0,0,0" VerticalAlignment="Center"/>
      </StackPanel>
      <TextBox x:Name="LogText" Grid.Row="1" Margin="0,10,0,12" IsReadOnly="True" FontFamily="Cascadia Mono, Consolas" FontSize="11.5"
               Background="#151A27" Foreground="#DDE3F0" BorderThickness="0" Padding="10,8" TextWrapping="NoWrap"
               VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Auto" AutomationProperties.Name="Logs of Open WebUI"/>
      <StackPanel Grid.Row="2" Orientation="Horizontal">
        <Button x:Name="LogsBack" Tag="&#xE72B;" Content="Back" Background="White" Foreground="#151A27"/>
        <Button x:Name="LogsRefresh" Tag="&#xE72C;" Content="Refresh"/>
        <Button x:Name="LogsCopy" Tag="&#xE8C8;" Content="Copy"/>
      </StackPanel>
    </Grid>
  </Grid>
</Window>
'@

$ui = @{}
$queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
$jobs = New-Object System.Collections.ArrayList
$rings = New-Object System.Collections.ArrayList
$state = @{ Busy = $false; Running = $false; Exists = $true; Tick = 0; FactsAt = [datetime]::MinValue; Reading = $false; Syncing = $false }
$address = "http://localhost:$port"
$dots = [string][char]0x2026
$common = Join-Path $PSScriptRoot 'common.ps1'
$steps = Join-Path $PSScriptRoot 'open-webui-steps.ps1'
$backups = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'Open WebUI backups'
$startupLink = Join-Path ([Environment]::GetFolderPath('Startup')) $(if ($name -eq 'open-webui') { 'Open WebUI.lnk' } else { "Open WebUI ($name).lnk" })

# Runs in the background so that the window never freezes, and answers through the queue
# One step of open-webui-steps.ps1, by its name; a problem comes back as a message of the type given
$stepCode = {
    param($queue, $files, $step, $arguments, $errorType)
    $ProgressPreference = 'SilentlyContinue'
    try {
        foreach ($file in $files) { . $file }
        & $step @arguments
    }
    catch { $problem = Resolve-Problem $_; $problem.Type = $errorType; $queue.Enqueue($problem) }
}
$stopCode = {
    param($queue, $common, $name)
    try {
        . $common
        docker stop $name 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Open WebUI could not be stopped. Check it in Docker Desktop.' }
        $queue.Enqueue(@{ Type = 'stopped' })
    }
    catch { $problem = Resolve-Problem $_; $problem.Type = 'error'; $queue.Enqueue($problem) }
}

# The password goes through the standard input, so it never appears in a command line
$passwordCode = {
    param($queue, $common, $file, $encoded, $name)
    try {
        . $common
        docker cp $file "${name}:/tmp/change_password.py" 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Open WebUI could not be reached. Check in Docker Desktop that it is running.' }
        $answer = $encoded | docker exec -i $name python /tmp/change_password.py --stdin 2>&1 | Select-Object -Last 1
        if ($LASTEXITCODE -ne 0) { throw "$answer" }
        $queue.Enqueue(@{ Type = 'password-saved' })
    }
    catch { $problem = Resolve-Problem $_; $problem.Type = 'password-error'; $queue.Enqueue($problem) }
}
function Start-Work([scriptblock]$Code, [object[]]$Arguments) {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($Code.ToString())
    foreach ($argument in $Arguments) { [void]$ps.AddArgument($argument) }
    [void]$jobs.Add(@{ Shell = $ps; Handle = $ps.BeginInvoke() })
}
function Start-Step([string]$Step, [object[]]$Arguments, [string]$ErrorType = 'error') {
    Start-Work $stepCode @($queue, @($common, $steps), $Step, $Arguments, $ErrorType)
}

# A tooltip with a title and a sentence; $Why, when the control is disabled, says what to do first
function Set-Tip($Control, [string]$Title, [string]$Text, [string]$Why) {
    $panel = New-Object Windows.Controls.StackPanel
    $head = New-Object Windows.Controls.TextBlock -Property @{ Text = $Title; FontWeight = 'SemiBold'; FontSize = 13 }
    $body = New-Object Windows.Controls.TextBlock -Property @{ Text = $Text; FontSize = 12; TextWrapping = 'Wrap'; Margin = '0,3,0,0'; Foreground = '#B9C3DA' }
    [void]$panel.Children.Add($head); [void]$panel.Children.Add($body)
    if ($Why -and -not $Control.IsEnabled) {
        $line = New-Object Windows.Controls.DockPanel -Property @{ Margin = '0,7,0,0' }
        $icon = New-Object Windows.Controls.TextBlock -Property @{ Text = [string][char]0xE946; FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'; FontSize = 12; Foreground = '#FFD27A'; Margin = '0,2,7,0' }
        $note = New-Object Windows.Controls.TextBlock -Property @{ Text = $Why; FontSize = 12; TextWrapping = 'Wrap'; Foreground = '#FFD27A' }
        [void]$line.Children.Add($icon); [void]$line.Children.Add($note); [void]$panel.Children.Add($line)
    }
    $Control.ToolTip = $panel
}
# The tooltips follow the state: what each control does, and why it waits when it is disabled
function Update-Tips {
    $notRunning = if ($state.Busy) { 'Wait for the current task to finish.' } elseif (-not $state.Exists) { 'Install Open WebUI first.' } else { 'Start Open WebUI first.' }
    $waitOrInstall = if ($state.Busy) { 'Wait for the current task to finish.' } else { 'Install Open WebUI first.' }
    Set-Tip $ui.Open 'Open in browser' "Opens $address in your browser." $notRunning
    Set-Tip $ui.Password 'Change password' 'Sets a new password for your account. The database is backed up first.' $notRunning
    $toggle = if (-not $state.Exists) { 'Downloads Open WebUI, about 4 GB, and creates it on this PC. Reachable from this PC only.' }
        elseif ($state.Running) { 'Stops Open WebUI to free memory. Your account and conversations are kept.' }
        else { 'Starts Open WebUI, and Docker Desktop if it is closed.' }
    Set-Tip $ui.Toggle $ui.Toggle.Content $toggle 'Wait for the current task to finish.'
    Set-Tip $ui.Update 'Update' 'Downloads the newest version of Open WebUI. Your data is backed up first and kept; if the new version does not start, the previous one comes back.' $waitOrInstall
    Set-Tip $ui.Backup 'Back up' 'Saves your account, conversations and files in Documents\Open WebUI backups.' $waitOrInstall
    Set-Tip $ui.Restore 'Restore' 'Brings back the data of a backup. The current data is backed up first.' $waitOrInstall
    Set-Tip $ui.Logs 'Show logs' 'Shows the last 300 lines that Open WebUI wrote, to copy when something goes wrong.' 'Install Open WebUI first.'
    Set-Tip $ui.AutoStart 'Start with Windows' 'Starts Open WebUI when you sign in to Windows, without this window.' $waitOrInstall
}

# $Kind chooses the icon: ok, busy, stopped, info, or the kind of problem
function Set-Screen([string]$Status, [string]$Detail, [string]$Kind) {
    $failed = $Kind -notin 'ok', 'busy', 'stopped', 'info'
    $ui.Status.Text = $Status
    $ui.Detail.Text = $Detail
    $ui.StatusIcon.Text = Get-StatusGlyph $Kind
    $ui.StatusIcon.Foreground = if ($failed) { '#FFB4A8' } elseif ($Kind -eq 'ok') { '#5FE39A' } else { '#B9C3DA' }
    $state.Busy = $Kind -eq 'busy'
    $ready = $state.Running -and -not $state.Busy
    $ui.Open.IsEnabled = $ui.Password.IsEnabled = $ready
    $ui.Toggle.IsEnabled = -not $state.Busy
    foreach ($button in 'Update', 'Backup', 'Restore', 'AutoStart') { $ui[$button].IsEnabled = $state.Exists -and -not $state.Busy }
    $ui.Logs.IsEnabled = $state.Exists
    if (-not $state.Running) { $ui.Facts.Visibility = 'Collapsed' }
    # Install, stop, try again, or play
    $ui.Toggle.Tag = [string][char]$(if (-not $state.Exists) { 0xE896 } elseif ($state.Running) { 0xE71A } elseif ($failed) { 0xE72C } else { 0xE768 })
    $ui.Toggle.Content = if (-not $state.Exists) { 'Install Open WebUI' } elseif ($state.Running) { 'Stop Open WebUI' } elseif ($failed) { 'Try again' } else { 'Start Open WebUI' }
    Update-Tips
}
function Start-WebUI {
    Set-Screen "Starting Open WebUI$dots" 'This can take a minute or two if Docker Desktop is closed.' 'busy'
    Start-Step 'Start-WebUI' @($name, $address)
}
function Install-WebUI {
    Set-Screen "Installing Open WebUI$dots" "Downloading Open WebUI first, about 4 GB$dots" 'busy'
    Start-Step 'Install-WebUI' @($name, $address, $port)
}
function Update-WebUI {
    Set-Screen "Updating Open WebUI$dots" "Looking for a new version$dots Your data is backed up before any change." 'busy'
    Start-Step 'Update-WebUI' @($name, $address, $backups, $PSScriptRoot)
}
function Backup-WebUI {
    Set-Screen "Backing up Open WebUI$dots" 'Your account, conversations and files go to Documents\Open WebUI backups.' 'busy'
    Start-Step 'Backup-WebUI' @($name, $backups, $PSScriptRoot)
}

# Asks for a backup, then for a confirmation: the data of the backup replaces the current one
function Restore-WebUI {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Title = 'Choose a backup of Open WebUI'
    $dialog.Filter = 'Backups of Open WebUI (*.tar.gz)|*.tar.gz'
    if (Test-Path -LiteralPath $backups) { $dialog.InitialDirectory = $backups }
    if (-not $dialog.ShowDialog($window)) { return }
    $file = $dialog.FileName
    $question = "Restore $(Split-Path $file -Leaf)?`n`nYour account, conversations and files are replaced by those of this backup. A backup of the current ones is made first, and Open WebUI restarts."
    if ([Windows.MessageBox]::Show($window, $question, 'Restore a backup', 'YesNo', 'Warning', 'No') -ne 'Yes') { return }
    Set-Screen "Restoring the backup$dots" "Backing up the current data first$dots" 'busy'
    Start-Step 'Restore-WebUI' @($name, $address, $file, $backups, $PSScriptRoot)
}

# The line under the status: version, time since the start and memory, read again every 30 seconds
function Read-Facts {
    if ($state.Reading -or -not $state.Running -or $state.Busy) { return }
    $state.Reading = $true
    $state.FactsAt = Get-Date
    Start-Step 'Read-Facts' @($name, $address) 'facts-error'
}
function Format-Since([datetime]$Start) {
    $span = (Get-Date) - $Start
    if ($span.TotalMinutes -lt 1) { return 'less than a minute' }
    foreach ($unit in @(@('day', $span.TotalDays), @('hour', $span.TotalHours), @('minute', $span.TotalMinutes))) {
        $count = [int][Math]::Floor($unit[1])
        if ($count -ge 1) { return "$count $($unit[0])$(if ($count -gt 1) { 's' })" }
    }
}
function Show-Facts($Data) {
    $state.Reading = $false
    $parts = @()
    if ($Data.Version) { $parts += "Version $($Data.Version)" }
    $started = [datetime]::MinValue
    if ([datetime]::TryParse($Data.Started, [cultureinfo]::InvariantCulture, 'AdjustToUniversal', [ref]$started) -and $started.Year -gt 2000) {
        $parts += "running for $(Format-Since $started.ToLocalTime())"
    }
    if ($Data.Memory -match '^([\d.]+)\s*([KMG])iB$') {
        $bytes = [double]::Parse($Matches[1], [cultureinfo]::InvariantCulture) * @{ K = 1KB; M = 1MB; G = 1GB }[$Matches[2]]
        $parts += if ($bytes -ge 1GB) { [string]::Format([cultureinfo]::InvariantCulture, 'using {0:N1} GB of memory', $bytes / 1GB) } else { [string]::Format([cultureinfo]::InvariantCulture, 'using {0:N0} MB of memory', $bytes / 1MB) }
    }
    $ui.Facts.Text = ($parts -join ', ') + '.'
    $ui.Facts.Visibility = if ($parts.Count -and $state.Running) { 'Visible' } else { 'Collapsed' }
}

function Show-LogsView([bool]$Visible) {
    $ui.LogsView.Visibility = if ($Visible) { 'Visible' } else { 'Collapsed' }
    $ui.MainText.Visibility = if ($Visible) { 'Collapsed' } else { 'Visible' }
    $ui.MainButtons.Visibility = $ui.MainText.Visibility
    $ui.MoreButtons.Visibility = $ui.MainText.Visibility
    if ($Visible) { Read-Logs; [void]$ui.LogsBack.Focus() } else { [void]$ui.Logs.Focus() }
}
function Read-Logs {
    $ui.LogsNote.Text = "Reading$dots"
    Start-Step 'Read-Logs' @(, $name) 'logs-error'
}

# Start with Windows: a shortcut in the Startup folder that starts Open WebUI without this window
function Set-AutoStart([bool]$On) {
    try {
        if (-not $On) { Remove-Item -LiteralPath $startupLink -ErrorAction Stop; return }
        $shell = (Get-Process -Id $PID).Path
        $link = (New-Object -ComObject WScript.Shell).CreateShortcut($startupLink)
        $link.TargetPath = $shell
        $link.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Startup$(if ($name -ne 'open-webui') { " -Container $name" })"
        $link.WorkingDirectory = $PSScriptRoot
        $link.WindowStyle = 7
        $link.Description = 'Starts Open WebUI when you sign in to Windows'
        $link.Save()
    }
    catch {
        Set-Screen 'Start with Windows could not be changed' "Windows refused to change $startupLink. Check that the Startup folder is not read-only, then try again." 'warning'
    }
    $state.Syncing = $true
    $ui.AutoStart.IsChecked = Test-Path -LiteralPath $startupLink
    $state.Syncing = $false
}

function Show-PasswordView([bool]$Visible) {
    $ui.First.Clear(); $ui.Second.Clear()
    $ui.PasswordView.Visibility = if ($Visible) { 'Visible' } else { 'Collapsed' }
    $ui.MainText.Visibility = if ($Visible) { 'Collapsed' } else { 'Visible' }
    $ui.MainButtons.Visibility = $ui.MainText.Visibility
    Set-Hint 'Use at least 8 characters. Your conversations are kept.' 'info'
    if ($Visible) { [void]$ui.First.Focus() } else { [void]$ui.Password.Focus() }
}

function Set-Hint([string]$Text, [string]$Kind) {
    $failed = $Kind -notin 'info', 'busy'
    $ui.Hint.Text = $Text
    $ui.HintIcon.Text = Get-StatusGlyph $Kind
    $ui.Hint.Foreground = if ($failed) { '#FFB4A8' } else { '#B9C3DA' }
    $ui.HintIcon.Foreground = $ui.Hint.Foreground
}
function Set-PasswordBusy([bool]$Busy) {
    $state.Busy = $Busy
    foreach ($name in 'First', 'Second', 'Save', 'Cancel') { $ui[$name].IsEnabled = -not $Busy }
}

function Save-Password {
    $bytes = [Text.Encoding]::UTF8.GetBytes($ui.First.Password)
    if ($ui.First.Password.Length -lt 8) { Set-Hint 'This password is too short. Use at least 8 characters.' 'warning'; [void]$ui.First.Focus(); return }
    if ($bytes.Length -gt 72) { Set-Hint 'This password is too long. Use 72 characters or fewer, accents count double.' 'warning'; [void]$ui.First.Focus(); return }
    if ($ui.First.Password -cne $ui.Second.Password) { Set-Hint 'The two passwords are different. Type the second one again.' 'warning'; $ui.Second.Clear(); [void]$ui.Second.Focus(); return }
    Set-PasswordBusy $true
    Set-Hint "Saving your new password$dots" 'busy'
    Start-Work $passwordCode @($queue, $common, (Join-Path $PSScriptRoot 'change_password.py'), [Convert]::ToBase64String($bytes), $name)
}

# The O of the logo sends out rings, and the I closes the pattern; the rings light up while Open WebUI starts
function Initialize-Rings {
    for ($i = 0; $i -lt 7; $i++) {
        $size = 34 + $i * 34
        $ring = New-Object Windows.Shapes.Ellipse
        $ring.Width = $size; $ring.Height = $size; $ring.StrokeThickness = 7
        $ring.Stroke = 'White'
        $ring.Opacity = 0.34 - 0.04 * $i
        [Windows.Controls.Canvas]::SetLeft($ring, 120 - $size / 2)
        [Windows.Controls.Canvas]::SetTop($ring, 66 - $size / 2)
        [void]$ui.Rings.Children.Add($ring)
        [void]$rings.Add(@{ Shape = $ring; Rest = $ring.Opacity })
    }
}

function Update-Rings {
    if (-not $state.Busy -and $state.Tick -eq 0) { return }
    $state.Tick = if ($state.Busy) { $state.Tick + 1 } else { 0 }
    $wave = [int][Math]::Floor($state.Tick / 4) % ($rings.Count + 2)
    for ($i = 0; $i -lt $rings.Count; $i++) {
        $rings[$i].Shape.Opacity = if ($state.Busy -and $i -eq $wave) { 0.95 } else { $rings[$i].Rest }
    }
}

try {
    $window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
    foreach ($control in 'Rings', 'Logo', 'VersionChip', 'AppVersion', 'StatusIcon', 'Status', 'Detail', 'Facts', 'Open', 'Toggle', 'Password', 'MainText', 'MainButtons', 'MoreButtons',
        'Update', 'Backup', 'Restore', 'Logs', 'AutoStart', 'PasswordView', 'First', 'Second', 'HintIcon', 'Hint', 'Save', 'Cancel',
        'LogsView', 'LogsNote', 'LogText', 'LogsBack', 'LogsRefresh', 'LogsCopy') { $ui[$control] = $window.FindName($control) }
    $fonts = New-Object System.Uri ((Join-Path $PSScriptRoot 'assets\fonts') + '\')
    $window.FontFamily = New-Object Windows.Media.FontFamily $fonts, './#Poppins, Segoe UI'
    # Tooltips open in their own popup, so they take Poppins from this resource
    $window.Resources['Poppins'] = $window.FontFamily
    $logo = Join-Path $PSScriptRoot 'assets\open-webui-icon.ico'
    if (Test-Path -LiteralPath $logo) {
        $frame = [Windows.Media.Imaging.BitmapFrame]::Create((New-Object System.Uri $logo))
        $image = $frame.Decoder.Frames | Sort-Object PixelWidth | Select-Object -Last 1
        $ui.Logo.Source = $image
        $window.Icon = $frame
    }
    Initialize-Rings
    $ui.AppVersion.Text = "v$appVersion"
    Set-Tip $ui.VersionChip "This window, version $appVersion" 'Open WebUI itself has its own version, shown under the status while it runs.'

    $ui.Open.Add_Click({ Start-Process $address })
    $ui.Toggle.Add_Click({
        if (-not $state.Exists) { Install-WebUI }
        elseif ($state.Running) {
            Set-Screen "Stopping Open WebUI$dots" 'Your account and conversations are kept.' 'busy'
            Start-Work $stopCode @($queue, $common, $name)
        }
        else { Start-WebUI }
    })
    $ui.Update.Add_Click({ Update-WebUI })
    $ui.Backup.Add_Click({ Backup-WebUI })
    $ui.Restore.Add_Click({ Restore-WebUI })
    $ui.Logs.Add_Click({ Show-LogsView $true })
    $ui.LogsBack.Add_Click({ Show-LogsView $false })
    Set-Tip $ui.LogsBack 'Back' 'Returns to the main screen. Esc does the same.'
    Set-Tip $ui.LogsRefresh 'Refresh' 'Reads the last lines again.'
    Set-Tip $ui.LogsCopy 'Copy' 'Copies all the lines, to paste them in a message or an issue.'
    Set-Tip $ui.Save 'Save password' 'Backs up the database, then saves the new password.'
    Set-Tip $ui.Cancel 'Cancel' 'Keeps the current password.'
    $ui.LogsRefresh.Add_Click({ Read-Logs })
    $ui.LogsCopy.Add_Click({ if ($ui.LogText.Text) { [Windows.Clipboard]::SetText($ui.LogText.Text); $ui.LogsNote.Text = 'Copied: paste them where you need them' } })
    $ui.LogsView.Add_PreviewKeyDown({ if ($_.Key -eq 'Escape') { $_.Handled = $true; Show-LogsView $false } })
    $ui.AutoStart.IsChecked = Test-Path -LiteralPath $startupLink
    # Checked and Unchecked, not Click, so that the keyboard and the accessibility tools change it too
    $ui.AutoStart.Add_Checked({ if (-not $state.Syncing) { Set-AutoStart $true } })
    $ui.AutoStart.Add_Unchecked({ if (-not $state.Syncing) { Set-AutoStart $false } })
    $ui.Password.Add_Click({ Show-PasswordView $true })
    $ui.Cancel.Add_Click({ Show-PasswordView $false })
    $ui.Save.Add_Click({ Save-Password })
    $ui.PasswordView.Add_PreviewKeyDown({
        if ($state.Busy) { return }
        if ($_.Key -eq 'Escape') { $_.Handled = $true; Show-PasswordView $false }
        elseif ($_.Key -eq 'Return' -and $_.OriginalSource -is [Windows.Controls.PasswordBox]) { $_.Handled = $true; Save-Password }
    })

    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(50)
    $timer.Add_Tick({
        $message = $null
        while ($queue.TryDequeue([ref]$message)) {
            switch ($message.Type) {
                'running' {
                    $state.Running = $true; $state.Exists = $true
                    Set-Screen 'Open WebUI is running' 'You can close this window: Open WebUI keeps running until you stop it.' 'ok'
                    Read-Facts
                }
                'stopped' { $state.Running = $false; Set-Screen 'Open WebUI is stopped' 'Docker Desktop is still open. Quit it from its icon near the clock to free more memory.' 'stopped' }
                'missing' {
                    $state.Running = $false; $state.Exists = $false
                    Set-Screen 'Open WebUI is not installed' "Install downloads Open WebUI, about 4 GB, and creates it on this PC, reachable from this PC only, at $address." 'info'
                }
                'progress' { $ui.Detail.Text = $message.Data }
                'up-to-date' {
                    $state.Running = $true
                    $version = if ($message.Data) { "Version $($message.Data) is" } else { 'You have' }
                    Set-Screen 'Open WebUI is up to date' "$version the newest one." 'ok'
                    Read-Facts
                }
                'updated' {
                    $state.Running = $true
                    $versions = if ($message.Data.From -and $message.Data.To) { "From version $($message.Data.From) to $($message.Data.To). " } else { '' }
                    Set-Screen 'Open WebUI is updated' "${versions}Your data is kept, and backed up in $($message.Data.Backup)." 'ok'
                    Read-Facts
                }
                'backed-up' { Set-Screen 'Backup saved' "$($message.Data) is in Documents\Open WebUI backups. Restore brings it back." 'ok' }
                'restored' {
                    $state.Running = $true
                    Set-Screen 'Backup restored' "Open WebUI runs with the data of $($message.Data.File). The data before is backed up in $($message.Data.Before)." 'ok'
                    Read-Facts
                }
                'facts' { Show-Facts $message.Data }
                'facts-error' { $state.Reading = $false }
                'logs' {
                    $ui.LogText.Text = if ($message.Data) { $message.Data } else { 'Open WebUI has written nothing yet.' }
                    $ui.LogText.ScrollToEnd()
                    $ui.LogsNote.Text = "The last 300 lines, the newest at the bottom. Read at $(Get-Date -Format 'HH:mm:ss')."
                }
                'logs-error' { $ui.LogsNote.Text = $message.Text }
                'password-saved' {
                    Set-PasswordBusy $false
                    Show-PasswordView $false
                    Set-Screen 'Password changed' 'Sign in to Open WebUI with your new password.' 'ok'
                }
                'password-error' { Set-PasswordBusy $false; Set-Hint $message.Text $message.Kind }
                'error' {
                    $title = switch ($message.Kind) { 'docker' { 'Docker is not available' } 'disk' { 'The disk is full' } default { 'Something needs your attention' } }
                    Set-Screen $title $message.Text $message.Kind
                }
            }
        }
        Update-Rings
        if ($state.Running -and -not $state.Busy -and ((Get-Date) - $state.FactsAt).TotalSeconds -ge 30) { Read-Facts }
        if ($signal.WaitOne(0)) {
            if ($window.WindowState -eq 'Minimized') { $window.WindowState = 'Normal' }
            [void]$window.Activate()
        }
        foreach ($job in @($jobs)) { if ($job.Handle.IsCompleted) { $job.Shell.Dispose(); $jobs.Remove($job) } }
    })
    if (Test-Path -LiteralPath $logo) {
        $window.Add_SourceInitialized({ Set-SharpIcon $window $logo })
        $window.Add_DpiChanged({ Set-SharpIcon $window $logo })
    }
    $window.Add_ContentRendered({ $timer.Start(); Start-WebUI })
    [void]$window.ShowDialog()
    $timer.Stop()
    [Environment]::Exit(0)
}
catch {
    [void][Windows.MessageBox]::Show("Open WebUI could not open.`n`n$($_.Exception.Message)", 'Open WebUI', 'OK', 'Error')
    exit 1
}

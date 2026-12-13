# Open WebUI: a small window that starts and stops Open WebUI. The browser opens only with the "Open in browser" button.
# Works with Windows PowerShell 5.1 and PowerShell 7.
# Keep this file in plain ASCII: PowerShell 5.1 misreads accents and symbols in files saved without a BOM.

# The version of this window, as on its GitHub release: the one of package.json
$appVersion = (Get-Content -Raw (Join-Path $PSScriptRoot 'package.json') | ConvertFrom-Json).version

. (Join-Path $PSScriptRoot 'window.ps1')
$signal = Get-FirstWindowSignal 'OpenWebUI'
if (-not $signal) { exit 0 }  # already open: that window comes to the front
Enable-SharpDisplay
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Open WebUI" Width="680" Height="410" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" Background="#232A3B" Foreground="White" FontSize="14"
        UseLayoutRounding="True" TextOptions.TextFormattingMode="Ideal">
  <Window.Resources>
    <Style TargetType="Button">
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
    <Grid.RowDefinitions><RowDefinition Height="132"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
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
      </StackPanel>
    </DockPanel>
    <StackPanel x:Name="MainButtons" Grid.Row="2" Orientation="Horizontal" Margin="28,0,28,26">
      <Button x:Name="Open" Tag="&#xE774;" Content="Open in browser" Background="White" Foreground="#151A27" IsEnabled="False"/>
      <Button x:Name="Toggle" Tag="&#xE71A;" Content="Stop Open WebUI" IsEnabled="False"/>
      <Button x:Name="Password" Tag="&#xE72E;" Content="Change password" IsEnabled="False"/>
    </StackPanel>

    <Grid x:Name="PasswordView" Grid.Row="1" Grid.RowSpan="2" Margin="28,18,28,26" Visibility="Collapsed">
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
  </Grid>
</Window>
'@

$ui = @{}
$queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
$jobs = New-Object System.Collections.ArrayList
$rings = New-Object System.Collections.ArrayList
$state = @{ Busy = $false; Running = $false; Tick = 0 }
$address = 'http://localhost:3000'
$dots = [string][char]0x2026
$common = Join-Path $PSScriptRoot 'common.ps1'

# Runs in the background so that the window never freezes, and answers through the queue
$startCode = {
    param($queue, $common, $address)
    $ProgressPreference = 'SilentlyContinue'
    try {
        . $common
        Start-DockerEngine
        $answer = "$(docker start open-webui 2>&1)"
        if ($LASTEXITCODE -ne 0 -and $answer -match 'No such container') { throw 'The open-webui container no longer exists. Create it again in Docker Desktop.' }
        if ($LASTEXITCODE -ne 0) { throw 'The open-webui container could not start. Check it in Docker Desktop.' }
        $ready = $false
        for ($i = 0; $i -lt 90 -and -not $ready; $i++) {
            try { $ready = (Invoke-WebRequest "$address/health" -UseBasicParsing -TimeoutSec 3).StatusCode -eq 200 } catch { Start-Sleep -Seconds 2 }
        }
        if (-not $ready) { throw "Open WebUI started but does not answer on $address. Wait a minute, then start it again." }
        $queue.Enqueue(@{ Type = 'running' })
    }
    catch { $problem = Resolve-Problem $_; $problem.Type = 'error'; $queue.Enqueue($problem) }
}
$stopCode = {
    param($queue, $common)
    try {
        . $common
        docker stop open-webui 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Open WebUI could not be stopped. Check it in Docker Desktop.' }
        $queue.Enqueue(@{ Type = 'stopped' })
    }
    catch { $problem = Resolve-Problem $_; $problem.Type = 'error'; $queue.Enqueue($problem) }
}

# The password goes through the standard input, so it never appears in a command line
$passwordCode = {
    param($queue, $common, $file, $encoded)
    try {
        . $common
        docker cp $file open-webui:/tmp/change_password.py 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'Open WebUI could not be reached. Check in Docker Desktop that it is running.' }
        $answer = $encoded | docker exec -i open-webui python /tmp/change_password.py --stdin 2>&1 | Select-Object -Last 1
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

# $Kind chooses the icon: ok, busy, stopped, or the kind of problem
function Set-Screen([string]$Status, [string]$Detail, [string]$Kind) {
    $failed = $Kind -notin 'ok', 'busy', 'stopped'
    $ui.Status.Text = $Status
    $ui.Detail.Text = $Detail
    $ui.StatusIcon.Text = Get-StatusGlyph $Kind
    $ui.StatusIcon.Foreground = if ($failed) { '#FFB4A8' } elseif ($Kind -eq 'ok') { '#5FE39A' } else { '#B9C3DA' }
    $state.Busy = $Kind -eq 'busy'
    $ui.Open.IsEnabled = $state.Running -and -not $state.Busy
    $ui.Password.IsEnabled = $state.Running -and -not $state.Busy
    $ui.Toggle.IsEnabled = -not $state.Busy
    # Stop, try again, or play
    $ui.Toggle.Tag = [string][char]$(if ($state.Running) { 0xE71A } elseif ($failed) { 0xE72C } else { 0xE768 })
    $ui.Toggle.Content = if ($state.Running) { 'Stop Open WebUI' } elseif ($failed) { 'Try again' } else { 'Start Open WebUI' }
}
function Start-WebUI {
    Set-Screen "Starting Open WebUI$dots" 'This can take a minute or two if Docker Desktop is closed.' 'busy'
    Start-Work $startCode @($queue, $common, $address)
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
    Start-Work $passwordCode @($queue, $common, (Join-Path $PSScriptRoot 'change_password.py'), [Convert]::ToBase64String($bytes))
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
    foreach ($name in 'Rings', 'Logo', 'VersionChip', 'AppVersion', 'StatusIcon', 'Status', 'Detail', 'Open', 'Toggle', 'Password', 'MainText', 'MainButtons', 'PasswordView', 'First', 'Second', 'HintIcon', 'Hint', 'Save', 'Cancel') { $ui[$name] = $window.FindName($name) }
    $fonts = New-Object System.Uri ((Join-Path $PSScriptRoot 'assets\fonts') + '\')
    $window.FontFamily = New-Object Windows.Media.FontFamily $fonts, './#Poppins, Segoe UI'
    $logo = Join-Path $PSScriptRoot 'assets\open-webui-icon.ico'
    if (Test-Path -LiteralPath $logo) {
        $frame = [Windows.Media.Imaging.BitmapFrame]::Create((New-Object System.Uri $logo))
        $image = $frame.Decoder.Frames | Sort-Object PixelWidth | Select-Object -Last 1
        $ui.Logo.Source = $image
        $window.Icon = $frame
    }
    Initialize-Rings
    $ui.AppVersion.Text = "v$appVersion"
    $ui.VersionChip.ToolTip = "Open WebUI window, version $appVersion"

    $ui.Open.Add_Click({ Start-Process $address })
    $ui.Toggle.Add_Click({
        if ($state.Running) {
            Set-Screen "Stopping Open WebUI$dots" 'Your account and conversations are kept.' 'busy'
            Start-Work $stopCode @($queue, $common)
        }
        else { Start-WebUI }
    })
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
                    $state.Running = $true
                    Set-Screen 'Open WebUI is running' 'You can close this window: Open WebUI keeps running until you stop it.' 'ok'
                }
                'stopped' { $state.Running = $false; Set-Screen 'Open WebUI is stopped' 'Docker Desktop is still open. Quit it from its icon near the clock to free more memory.' 'stopped' }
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

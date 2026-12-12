# Open WebUI: a small window that starts Open WebUI, opens it in the browser and stops it.
# Works with Windows PowerShell 5.1 and PowerShell 7.
# Keep this file in plain ASCII: PowerShell 5.1 misreads accents and symbols in files saved without a BOM.
param([switch]$NoBrowser)

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Open WebUI" Width="680" Height="380" ResizeMode="CanMinimize"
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
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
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
      </StackPanel>
    </Grid>
    <StackPanel Grid.Row="1" Margin="28,0" VerticalAlignment="Center">
      <TextBlock x:Name="Status" FontSize="18" FontWeight="SemiBold" TextWrapping="Wrap"/>
      <TextBlock x:Name="Detail" Foreground="#B9C3DA" TextWrapping="Wrap" Margin="0,4,0,0"/>
    </StackPanel>
    <StackPanel Grid.Row="2" Orientation="Horizontal" Margin="28,0,28,26">
      <Button x:Name="Open" Content="Open in browser" Background="White" Foreground="#151A27" IsEnabled="False"/>
      <Button x:Name="Toggle" Content="Stop Open WebUI" IsEnabled="False"/>
      <Button x:Name="Password" Content="Change password" IsEnabled="False"/>
    </StackPanel>
  </Grid>
</Window>
'@

$ui = @{}
$queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
$jobs = New-Object System.Collections.ArrayList
$rings = New-Object System.Collections.ArrayList
$state = @{ Busy = $false; Running = $false; Tick = 0; OpenBrowser = -not $NoBrowser }
$address = 'http://localhost:3000'
$dots = [string][char]0x2026

# Runs in the background so that the window never freezes, and answers through the queue
$startCode = {
    param($queue, $common, $address)
    $ProgressPreference = 'SilentlyContinue'
    try {
        . $common
        Start-DockerEngine
        docker start open-webui 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { throw 'The open-webui container could not start. Check it in Docker Desktop.' }
        $ready = $false
        for ($i = 0; $i -lt 90 -and -not $ready; $i++) {
            try { $ready = (Invoke-WebRequest "$address/health" -UseBasicParsing -TimeoutSec 3).StatusCode -eq 200 } catch { Start-Sleep -Seconds 2 }
        }
        if (-not $ready) { throw "Open WebUI started but does not answer on $address. Wait a minute, then start it again." }
        $queue.Enqueue(@{ Type = 'running' })
    }
    catch { $queue.Enqueue(@{ Type = 'error'; Text = $_.Exception.Message }) }
}
$stopCode = {
    param($queue)
    docker stop open-webui 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) { $queue.Enqueue(@{ Type = 'stopped' }) }
    else { $queue.Enqueue(@{ Type = 'error'; Text = 'Open WebUI could not be stopped. Check it in Docker Desktop.' }) }
}

function Start-Work([scriptblock]$Code, [object[]]$Arguments) {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($Code.ToString())
    foreach ($argument in $Arguments) { [void]$ps.AddArgument($argument) }
    [void]$jobs.Add(@{ Shell = $ps; Handle = $ps.BeginInvoke() })
}

function Set-Screen([string]$Status, [string]$Detail, [bool]$Busy) {
    $ui.Status.Text = $Status
    $ui.Detail.Text = $Detail
    $state.Busy = $Busy
    $ui.Open.IsEnabled = $state.Running -and -not $Busy
    $ui.Password.IsEnabled = $state.Running -and -not $Busy
    $ui.Toggle.IsEnabled = -not $Busy
    $ui.Toggle.Content = if ($state.Running) { 'Stop Open WebUI' } else { 'Start Open WebUI' }
}

function Start-WebUI {
    Set-Screen "Starting Open WebUI$dots" 'This can take a minute or two if Docker Desktop is closed.' $true
    Start-Work $startCode @($queue, (Join-Path $PSScriptRoot 'common.ps1'), $address)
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
    foreach ($name in 'Rings', 'Logo', 'Status', 'Detail', 'Open', 'Toggle', 'Password') { $ui[$name] = $window.FindName($name) }
    $fonts = New-Object System.Uri ((Join-Path $PSScriptRoot 'assets\fonts') + '\')
    $window.FontFamily = New-Object Windows.Media.FontFamily $fonts, './#Poppins, Segoe UI'
    $logo = Join-Path $PSScriptRoot 'open-webui.ico'
    if (Test-Path -LiteralPath $logo) {
        $image = New-Object Windows.Media.Imaging.BitmapImage (New-Object System.Uri $logo)
        $ui.Logo.Source = $image
        $window.Icon = $image
    }
    Initialize-Rings

    $ui.Open.Add_Click({ Start-Process $address })
    $ui.Toggle.Add_Click({
        if ($state.Running) {
            Set-Screen "Stopping Open WebUI$dots" 'Your account and conversations are kept.' $true
            Start-Work $stopCode (, $queue)
        }
        else { $state.OpenBrowser = $true; Start-WebUI }
    })
    $ui.Password.Add_Click({
        $shell = (Get-Process -Id $PID).Path
        Start-Process $shell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $PSScriptRoot 'change-password.ps1')`""
    })

    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(50)
    $timer.Add_Tick({
        $message = $null
        while ($queue.TryDequeue([ref]$message)) {
            switch ($message.Type) {
                'running' {
                    $state.Running = $true
                    Set-Screen 'Open WebUI is running' 'You can close this window: Open WebUI keeps running until you stop it.' $false
                    if ($state.OpenBrowser) { Start-Process $address }
                }
                'stopped' { $state.Running = $false; Set-Screen 'Open WebUI is stopped' 'Docker Desktop is still open. Quit it from its icon near the clock to free more memory.' $false }
                'error' { Set-Screen 'Something needs your attention' $message.Text $false }
            }
        }
        Update-Rings
        foreach ($job in @($jobs)) { if ($job.Handle.IsCompleted) { $job.Shell.Dispose(); $jobs.Remove($job) } }
    })
    $window.Add_ContentRendered({ $timer.Start(); Start-WebUI })
    [void]$window.ShowDialog()
    $timer.Stop()
    [Environment]::Exit(0)
}
catch {
    [void][Windows.MessageBox]::Show("Open WebUI could not open.`n`n$($_.Exception.Message)", 'Open WebUI', 'OK', 'Error')
    exit 1
}

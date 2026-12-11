# The setup window of hyperion-setup.exe, in the look of the update splash: confirm, progress, done.
# It runs from a scratch copy of the payload, so nothing is written until Install is chosen.
param(
  # Where the mod's source is installed to, and the stock T3 Code folder.
  [Parameter(Mandatory)] [string] $SourceDir,
  [Parameter(Mandatory)] [string] $App,
  [string] $Version = '',
  # No window: install, write update.log, and exit with the installer's code.
  [switch] $Silent,
  # Starts without waiting for the Install button.
  [switch] $AutoStart,
  # Renders -State to this PNG and exits, to check its looks without showing it.
  [string] $Snapshot,
  [ValidateSet('welcome', 'missing', 'progress', 'done', 'error')] [string] $State = 'welcome',
  # T3 Code processes that hold the files an install replaces.
  [string[]] $ProcessNames = @('T3 Code', 't3code', 'T3 Code (Beta)', 'T3 Code (Nightly)')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'paths.ps1')
$payload = Expand-ShortPath (Split-Path $PSScriptRoot)
$SourceDir = Expand-ShortPath $SourceDir
$App = Expand-ShortPath $App
$root = Join-Path $env:LOCALAPPDATA 't3code-telemetry-mod'
$updateLog = Join-Path $root 'update.log'
# Exists while an install or update is swapping files; t3-mod launch waits for it to go away.
$busyName = 'Local\t3code-telemetry-mod-busy'
# Exit code for a failure this window has already shown.
$shownFailure = 2

function Add-UpdateLog([string[]] $Lines) {
  try {
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    $Lines | Add-Content -LiteralPath $updateLog -Encoding UTF8
  } catch {}
}

# Reads what a running program has written so far, without locking its output file.
function Read-Shared([string] $Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return '' }
  try {
    $stream = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
    try { return (New-Object IO.StreamReader $stream).ReadToEnd() } finally { $stream.Dispose() }
  } catch { return '' }
}

function Start-Script([string] $Script, [string] $Arguments, [string] $Name) {
  $out = Join-Path $payload "$Name.out.txt"
  $err = Join-Path $payload "$Name.err.txt"
  $process = Start-Process -FilePath 'powershell.exe' -NoNewWindow -PassThru `
    -ArgumentList "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$Script`" $Arguments" `
    -WorkingDirectory $env:TEMP -RedirectStandardOutput $out -RedirectStandardError $err
  # Without a handle held from the start, Windows PowerShell loses the exit code.
  $null = $process.Handle
  return @{ process = $process; out = $out; err = $err }
}

function Copy-Payload {
  $prefix = (Resolve-Path -LiteralPath $payload).Path.TrimEnd('\').Length + 1
  foreach ($file in Get-ChildItem -LiteralPath $payload -Recurse -File) {
    $relative = $file.FullName.Substring($prefix)
    # The output of this run's own helpers is not part of the mod.
    if ($relative -match '^[^\\]+\.(out|err)\.txt$') { continue }
    $target = Join-Path $SourceDir $relative
    New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
    Copy-Item -LiteralPath $file.FullName -Destination $target -Force
  }
}

function Start-Install {
  $created = $false
  $mutex = New-Object Threading.Mutex($false, $busyName, [ref] $created)
  if (-not $created) {
    $mutex.Dispose()
    throw 'Another install or update of Brew & Build is already running. Let it finish, then try again.'
  }
  $script:busy = $mutex
  Add-UpdateLog @('', "=== Brew & Build setup $Version $((Get-Date).ToString('o')) ===")
  Copy-Payload
  $script:install = Start-Script (Join-Path $SourceDir 'install.ps1') "-App `"$($App.TrimEnd('\'))`"" 'install'
}

# Logs the finished install and returns its exit code.
function Complete-Install {
  $script:install.process.WaitForExit()
  $code = $script:install.process.ExitCode
  $lines = @((Read-Shared $script:install.out) -split "`r?`n") + @((Read-Shared $script:install.err) -split "`r?`n")
  $script:logTail = @($lines | Where-Object { $_.Trim() } | Select-Object -Last 12)
  Add-UpdateLog (@($lines | Where-Object { $_.Trim() }) + "=== setup finished with exit code $code ===")
  $script:busy.Dispose()
  return $code
}

if ($Silent) {
  try {
    Start-Install
    exit (Complete-Install)
  } catch {
    Add-UpdateLog "setup: $($_.Exception.Message)"
    exit 1
  }
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -Namespace BrewAndBuild -Name Shell -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
'@
[BrewAndBuild.Shell]::SetCurrentProcessExplicitAppUserModelID('BrewAndBuild.Setup') | Out-Null

[xml] $xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Brew &amp; Build Setup" Width="440" SizeToContent="Height" WindowStyle="None"
        AllowsTransparency="True" Background="Transparent" ResizeMode="CanMinimize"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI">
  <Window.Resources>
    <Style x:Key="Primary" TargetType="Button">
      <Setter Property="Foreground" Value="#1E1B17"/>
      <Setter Property="Background" Value="#F59E0B"/>
      <Setter Property="BorderBrush" Value="#F59E0B"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="MinWidth" Value="96"/>
      <Setter Property="Height" Value="32"/>
      <Setter Property="Padding" Value="14,0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="Face" CornerRadius="8" BorderThickness="1" Background="{TemplateBinding Background}"
                    BorderBrush="{TemplateBinding BorderBrush}" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Face" Property="Opacity" Value="0.88"/></Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Face" Property="BorderBrush" Value="#FFF3D6"/></Trigger>
              <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Face" Property="Opacity" Value="0.4"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Quiet" TargetType="Button" BasedOn="{StaticResource Primary}">
      <Setter Property="Foreground" Value="#DED6C8"/>
      <Setter Property="Background" Value="#2A251F"/>
      <Setter Property="BorderBrush" Value="#383229"/>
      <Setter Property="FontWeight" Value="Normal"/>
    </Style>
    <Style x:Key="Chrome" TargetType="Button" BasedOn="{StaticResource Quiet}">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Foreground" Value="#A69D8E"/>
      <Setter Property="MinWidth" Value="28"/>
      <Setter Property="Height" Value="28"/>
      <Setter Property="Padding" Value="0"/>
    </Style>
  </Window.Resources>
  <Border x:Name="Card" CornerRadius="14" BorderThickness="1" Padding="20" Background="#1E1B17" BorderBrush="#383229">
    <StackPanel>
      <DockPanel>
        <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top" Margin="0,-6,-6,0">
          <Button x:Name="Minimize" Style="{StaticResource Chrome}" Content="&#x2013;" ToolTip="Minimize"/>
          <Button x:Name="Dismiss" Style="{StaticResource Chrome}" Content="&#x2715;" ToolTip="Close"/>
        </StackPanel>
        <Viewbox Width="40" Height="40" Margin="0,0,12,0">
          <Canvas Width="96" Height="96">
            <Path Data="M66,44 H74 Q86,44 86,56 V64 Q86,76 74,76 H66" Stroke="#1A120B" StrokeThickness="17"/>
            <Path Data="M66,44 H74 Q86,44 86,56 V64 Q86,76 74,76 H66" Stroke="#F4F4F4" StrokeThickness="7"/>
            <Path Data="M16 30H68V82Q68 90 60 90H24Q16 90 16 82Z" Fill="#FFB81F" Stroke="#1A120B" StrokeThickness="5" StrokeLineJoin="Round"/>
            <Path Data="M52 33H65V82Q65 87 60 87H52Z" Fill="#E8890C"/>
            <Canvas x:Name="Bubbles"/>
            <Path x:Name="Foam" Data="M13 34Q5 24 15 18Q16 7 29 11Q37 1 48 9Q60 3 65 13Q78 14 73 27Q76 36 66 37Q60 42 52 36Q46 40 40 36V49Q40 55 35 55Q30 55 30 49V36Q20 42 13 34Z" Fill="#FFFFFF" Stroke="#1A120B" StrokeThickness="5" StrokeLineJoin="Round">
              <Path.RenderTransform><TranslateTransform/></Path.RenderTransform>
            </Path>
          </Canvas>
        </Viewbox>
        <StackPanel VerticalAlignment="Center">
          <TextBlock Text="Brew &amp; Build" FontSize="15" FontWeight="SemiBold" Foreground="#DED6C8"/>
          <TextBlock x:Name="VersionText" FontSize="11" Foreground="#A69D8E"/>
        </StackPanel>
      </DockPanel>

      <StackPanel x:Name="Welcome" Margin="0,16,0,0">
        <TextBlock FontSize="12" Foreground="#DED6C8" TextWrapping="Wrap" LineHeight="18"
                   Text="Adds the token telemetry bar, Auto-Guard, subscription quota, and one-click handoff. Your official T3 Code stays untouched, and updates arrive from GitHub."/>
        <Border Background="#26221C" CornerRadius="8" Padding="12,10" Margin="0,12,0,0">
          <StackPanel x:Name="Checks">
            <TextBlock x:Name="Checking" Text="Checking this PC..." FontSize="12" Foreground="#A69D8E"/>
          </StackPanel>
        </Border>
        <TextBlock x:Name="AppPath" FontSize="11" Foreground="#A69D8E" Margin="0,8,0,0" TextTrimming="CharacterEllipsis"/>
        <TextBlock x:Name="Running" FontSize="12" Foreground="#F5B94A" Margin="0,8,0,0" TextWrapping="Wrap" Visibility="Collapsed"
                   Text="T3 Code is open. Installing will close it, which stops any task it is running."/>
      </StackPanel>

      <StackPanel x:Name="Progress" Margin="0,16,0,0" Visibility="Collapsed">
        <Border x:Name="Track" Height="6" CornerRadius="3" Background="#38322A">
          <Border x:Name="Fill" HorizontalAlignment="Left" Width="0" CornerRadius="3" Background="#F59E0B"/>
        </Border>
        <DockPanel Margin="0,8,0,0">
          <TextBlock x:Name="Percent" DockPanel.Dock="Right" FontFamily="Consolas" FontSize="12" Foreground="#A69D8E"/>
          <TextBlock x:Name="Label" FontSize="12" Foreground="#DED6C8" TextTrimming="CharacterEllipsis"/>
        </DockPanel>
        <TextBlock x:Name="Note" FontSize="11" Foreground="#A69D8E" Margin="0,8,0,0" TextWrapping="Wrap"/>
      </StackPanel>

      <TextBox x:Name="Details" Visibility="Collapsed" Margin="0,12,0,0" MaxHeight="150" IsReadOnly="True"
               FontFamily="Consolas" FontSize="11" Foreground="#DED6C8" Background="#26221C" BorderThickness="0"
               Padding="8" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>

      <StackPanel x:Name="Actions" Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,16,0,0">
        <Button x:Name="Secondary" Style="{StaticResource Quiet}" Content="Cancel" IsCancel="True" Margin="0,0,8,0"/>
        <Button x:Name="PrimaryButton" Style="{StaticResource Primary}" Content="Install" IsDefault="True" IsEnabled="False"/>
      </StackPanel>
    </StackPanel>
  </Border>
</Window>
'@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
foreach ($name in @('Card', 'Minimize', 'Dismiss', 'Bubbles', 'Foam', 'VersionText', 'Welcome', 'Checks', 'Checking', 'AppPath', 'Running',
    'Progress', 'Fill', 'Label', 'Percent', 'Note', 'Details', 'Actions', 'Secondary', 'PrimaryButton')) {
  $ui[$name] = $window.FindName($name)
}
$trackWidth = 440 - 42
$ui.VersionText.Text = $Version
$ui.AppPath.Text = "Found T3 Code in $App"
$ui.AppPath.ToolTip = $App

$ico = Join-Path $payload 'assets\app.ico'
if (Test-Path -LiteralPath $ico) {
  $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri] $ico,
    [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
}

function Get-Brush([string] $Color) { [Windows.Media.BrushConverter]::new().ConvertFromString($Color) }

# The mug of the update splash: the foam heaves and bubbles rise while there is work going on.
$foam = $ui.Foam.RenderTransform
$bubbles = foreach ($spec in @(@(25, 2.2, 0.0, '#FEF3C7'), @(33, 1.8, 0.9, '#FFFFFF'), @(40, 3.0, 0.35, '#FEF3C7'),
    @(49, 2.0, 1.25, '#FFFFFF'), @(59, 2.4, 0.6, '#FEF3C7'), @(45, 1.6, 1.05, '#FFFFFF'))) {
  $dot = New-Object Windows.Shapes.Ellipse
  $dot.Width = $dot.Height = 2 * $spec[1]
  $dot.Fill = Get-Brush $spec[3]
  $dot.Opacity = 0
  [Windows.Controls.Canvas]::SetLeft($dot, $spec[0] - $spec[1])
  $ui.Bubbles.Children.Add($dot) | Out-Null
  @{ dot = $dot; r = $spec[1]; delay = $spec[2] }
}

function Update-Mug([double] $Seconds) {
  $foam.Y = -1.8 * (1 - [Math]::Cos(2 * [Math]::PI * $Seconds / 1.4))
  foreach ($bubble in $bubbles) {
    $t = (($Seconds + 1.6 - $bubble.delay) % 1.6) / 1.6
    [Windows.Controls.Canvas]::SetTop($bubble.dot, 82 - 40 * $t * $t - $bubble.r)
    $bubble.dot.Opacity = [Math]::Max(0, [Math]::Min(1, [Math]::Min($t / 0.15, (1 - $t) / 0.3)))
  }
}

# Preflight prints "[ok] ...", "[optional] ...", "[check] ..." or "[required] ...".
function Show-Checks([string] $Report) {
  $ui.Checks.Children.Clear()
  $missing = $false
  foreach ($line in $Report -split "`r?`n") {
    if ($line -notmatch '^\[(ok|optional|check|required)\]\s+(.+)$') { continue }
    $kind = $Matches[1]
    $mark, $color = switch ($kind) {
      'ok' { [char] 0x2713, '#9CC87A' }
      'optional' { [char] 0x2013, '#A69D8E' }
      default { '!', '#F5B94A' }
    }
    if ($kind -eq 'required') { $missing = $true }
    $row = New-Object Windows.Controls.DockPanel
    $row.Margin = '0,2,0,2'
    $icon = New-Object Windows.Controls.TextBlock
    $icon.Text = [string] $mark
    $icon.Width = 16
    $icon.FontSize = 12
    $icon.Foreground = Get-Brush $color
    $text = New-Object Windows.Controls.TextBlock
    $text.Text = $Matches[2]
    $text.FontSize = 12
    $text.TextWrapping = 'Wrap'
    $text.Foreground = Get-Brush $(if ($kind -eq 'required') { '#F5B94A' } elseif ($kind -eq 'optional') { '#A69D8E' } else { '#DED6C8' })
    $row.Children.Add($icon) | Out-Null
    $row.Children.Add($text) | Out-Null
    $ui.Checks.Children.Add($row) | Out-Null
  }
  if ($ui.Checks.Children.Count -eq 0) {
    $ui.Checking.Text = 'The prerequisite check could not run. Installing will report anything missing.'
    $ui.Checks.Children.Add($ui.Checking) | Out-Null
  }
  # With something required missing, the button looks again once you have installed it.
  $script:missing = $missing
  $ui.PrimaryButton.Content = if ($missing) { 'Check again' } else { 'Install' }
  $ui.PrimaryButton.IsEnabled = $true
}

function Start-Preflight {
  $ui.PrimaryButton.IsEnabled = $false
  $ui.Checks.Children.Clear()
  $ui.Checking.Text = 'Checking this PC...'
  $ui.Checks.Children.Add($ui.Checking) | Out-Null
  $preflightClock.Restart()
  try { $script:preflight = Start-Script (Join-Path $payload 't3-mod.ps1') 'preflight' 'preflight' }
  catch {
    Show-Checks ''
    if ($AutoStart) { Start-FromWindow }
  }
}

function Test-AppRunning {
  [bool] (@(Get-Process -ErrorAction SilentlyContinue | Where-Object { $ProcessNames -contains $_.ProcessName }).Count)
}

# step: where a stage starts. target: how far the bar may creep while the stage runs.
$stages = @(
  @('Checking prerequisites', 4, 10, 'Checking this PC...'),
  @('Waiting for a background build', 6, 10, 'Waiting for a background build to finish...'),
  @('Copying the mod', 10, 13, 'Copying mod files...'),
  @('Updating Start Menu shortcut', 13, 16, 'Updating Start Menu shortcut...'),
  @('Found T3 Code', 16, 20, 'Reading your T3 Code install...'),
  @('Cloning', 20, 32, 'Downloading T3 Code source...'),
  @('Fetching new upstream', 24, 32, 'Downloading source updates...'),
  @('Checking out upstream', 32, 36, 'Checking out your version...'),
  @('Fetching the files', 36, 42, 'Fetching source files...'),
  @('Applying the mod patch', 42, 48, 'Applying the mod...'),
  @('Installing dependencies', 48, 68, 'Installing dependencies...'),
  @('Regenerating translation', 68, 76, 'Generating translations...'),
  @('Building the desktop', 76, 91, 'Building the app...'),
  @('Writing the patched app', 92, 98, 'Writing the patched app...')
)

$script:shown = 2.0
$script:target = 4.0
$script:phase = 'welcome'
$script:exitCode = 0
$script:readSoFar = 0
$script:missing = $false
$script:doneClock = $null
$started = [Diagnostics.Stopwatch]::StartNew()
$readyFile = Join-Path $env:TEMP "t3mod-setup-$PID.ready"

# Tidying up must never turn a finished install into a failed setup.
function Remove-ReadyFile { try { [IO.File]::Delete($readyFile) } catch {} }

function Set-Bar([double] $Value) {
  $ui.Fill.Width = $trackWidth * $Value / 100
  $ui.Percent.Text = '{0}%' -f [Math]::Floor($Value)
}

function Show-State([string] $Next) {
  $script:phase = $Next
  $ui.Welcome.Visibility = if ($Next -eq 'welcome') { 'Visible' } else { 'Collapsed' }
  $ui.Progress.Visibility = if ($Next -eq 'welcome') { 'Collapsed' } else { 'Visible' }
  $ui.Details.Visibility = if ($Next -eq 'error') { 'Visible' } else { 'Collapsed' }
  $ui.Actions.Visibility = if ($Next -eq 'progress') { 'Collapsed' } else { 'Visible' }
  $ui.Dismiss.Visibility = if ($Next -eq 'progress') { 'Collapsed' } else { 'Visible' }
  switch ($Next) {
    'progress' {
      $ui.Label.Text = 'Preparing installer files...'
      $ui.Note.Text = 'The first install takes a few minutes. You can keep using your PC.'
      Set-Bar $script:shown
    }
    'done' {
      Set-Bar 100
      $ui.Label.Text = 'Installed. Opening Brew & Build...'
      $ui.Note.Text = 'Next time, open "Brew & Build (Mod)" from the Start Menu.'
      $ui.Secondary.Visibility = 'Collapsed'
      $ui.PrimaryButton.Content = 'Close'
      $ui.PrimaryButton.IsEnabled = $true
    }
    'error' {
      $ui.Fill.Background = Get-Brush '#D9694F'
      $ui.Label.Text = 'Setup could not finish.'
      $ui.Note.Text = "Your T3 Code is unchanged. The full log is in $updateLog"
      $ui.Details.Text = $script:logTail -join "`r`n"
      $ui.Secondary.Content = 'Open log'
      $ui.Secondary.IsCancel = $false
      $ui.Secondary.Visibility = 'Visible'
      $ui.PrimaryButton.Content = 'Close'
      $ui.PrimaryButton.IsEnabled = $true
    }
  }
}

function Show-Failure([string] $Message) {
  $script:logTail = @($Message)
  $script:exitCode = $shownFailure
  Add-UpdateLog "setup: $Message"
  if ($script:phase -eq 'welcome') { Set-Bar $script:shown }
  Show-State 'error'
}

function Start-FromWindow {
  try {
    Show-State 'progress'
    if (Test-AppRunning) {
      Get-Process -ErrorAction SilentlyContinue | Where-Object { $ProcessNames -contains $_.ProcessName } |
        Stop-Process -Force -ErrorAction SilentlyContinue
      Start-Sleep -Milliseconds 600
    }
    Start-Install
  } catch { Show-Failure $_.Exception.Message }
}

function Update-Progress {
  $output = Read-Shared $script:install.out
  # Only complete lines, so a half-written stage name is not missed.
  $end = $output.LastIndexOf("`n")
  if ($end -ge $script:readSoFar) {
    foreach ($line in $output.Substring($script:readSoFar, $end + 1 - $script:readSoFar) -split "`n") {
      if ($line -notmatch '==> (.+)$') { continue }
      $text = $Matches[1]
      foreach ($stage in $stages) {
        if (-not $text.StartsWith($stage[0])) { continue }
        $script:shown = [Math]::Max($script:shown, [double] $stage[1])
        $script:target = [double] $stage[2]
        $ui.Label.Text = $stage[3]
        break
      }
    }
    $script:readSoFar = $end + 1
  }
  $script:shown += [Math]::Max(0, $script:target - $script:shown) * 0.008
  Set-Bar $script:shown
}

function Open-Mod {
  $mod = Join-Path $root 'mod'
  $vbs = Join-Path $mod 'lib\launch-hidden.vbs'
  $cli = Join-Path $mod 't3-mod.ps1'
  if (-not ((Test-Path -LiteralPath $vbs) -and (Test-Path -LiteralPath $cli))) { return }
  Remove-ReadyFile
  # The app writes this file once its window is up, as it does for the update splash.
  $env:T3MOD_SPLASH_READY = $readyFile
  try { Start-Process -FilePath 'wscript.exe' -ArgumentList "//B //Nologo `"$vbs`" `"$cli`" launch" -WorkingDirectory $mod }
  finally { Remove-Item Env:T3MOD_SPLASH_READY -ErrorAction SilentlyContinue }
}

if ($Snapshot) {
  $sample = "[ok]       T3 Code 0.1.15`n[ok]       Git`n[ok]       Vite+ (vp)`n[ok]       Claude Code signed in`n[optional] Antigravity CLI (agy) not found. Only its quota readout needs it."
  if ($State -eq 'missing') {
    $sample = "[ok]       T3 Code 0.1.15`n[required] Git for Windows. In PowerShell: winget install --id Git.Git -e`n[required] Vite+. In PowerShell: irm https://vite.plus/ps1 | iex`n[optional] Claude Code not found. Only its quota readout needs it.`n[optional] Antigravity CLI (agy) not found. Only its quota readout needs it."
  }
  Show-Checks $sample
  if ($State -eq 'welcome') { $ui.Running.Visibility = 'Visible' }
  elseif ($State -ne 'missing') {
    $script:shown = 76
    $script:logTail = @('==> Applying the mod patch', 't3-mod: The patch no longer applies to T3 Code 0.1.16.')
    Show-State $State
    if ($State -eq 'progress') { $ui.Label.Text = 'Building the app...' }
  }
  Update-Mug 0.7
  $card = $ui.Card
  $window.Content = $null
  $card.Resources = $window.Resources
  $card.Measure((New-Object Windows.Size 440, 900))
  $height = [int] $card.DesiredSize.Height
  $card.Arrange((New-Object Windows.Rect 0, 0, 440, $height))
  $card.UpdateLayout()
  $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap 880, ($height * 2), 192, 192, ([Windows.Media.PixelFormats]::Pbgra32)
  $bitmap.Render($card)
  $encoder = New-Object Windows.Media.Imaging.PngBitmapEncoder
  $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
  $stream = [IO.File]::Create($Snapshot)
  try { $encoder.Save($stream) } finally { $stream.Dispose() }
  return
}

$preflight = $null
$preflightClock = [Diagnostics.Stopwatch]::StartNew()

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$timer.Add_Tick({
    try {
      switch ($script:phase) {
        'welcome' {
          $ui.Running.Visibility = if (Test-AppRunning) { 'Visible' } else { 'Collapsed' }
          if ($script:preflight -and ($script:preflight.process.HasExited -or $preflightClock.Elapsed.TotalSeconds -ge 45)) {
            Show-Checks (Read-Shared $script:preflight.out)
            $script:preflight = $null
            if ($AutoStart -and -not $script:missing) { Start-FromWindow }
          }
        }
        'progress' {
          if (-not $script:install.process.HasExited) { Update-Progress; return }
          $code = Complete-Install
          if ($code -ne 0) {
            $script:exitCode = $shownFailure
            Show-State 'error'
            return
          }
          Open-Mod
          $script:doneClock = [Diagnostics.Stopwatch]::StartNew()
          Show-State 'done'
        }
        'done' {
          # Leaves once the app is on screen; the time limit covers an app that never reports.
          if ((Test-Path -LiteralPath $readyFile) -or $script:doneClock.Elapsed.TotalSeconds -ge 30) {
            $timer.Stop()
            $animation.Stop()
            Start-Sleep -Milliseconds 500
            $window.Close()
          }
        }
      }
    } catch { Show-Failure $_.Exception.Message }
  })

$animation = New-Object Windows.Threading.DispatcherTimer ([Windows.Threading.DispatcherPriority]::Render)
$animation.Interval = [TimeSpan]::FromMilliseconds(40)
$animation.Add_Tick({
    if ($script:phase -eq 'progress') { Update-Mug $started.Elapsed.TotalSeconds }
  })

$ui.PrimaryButton.Add_Click({
    if ($script:phase -ne 'welcome') { $window.Close() }
    elseif ($script:missing) { Start-Preflight }
    else { Start-FromWindow }
  })
$ui.Secondary.Add_Click({
    if ($script:phase -eq 'error') { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$updateLog`"" } else { $window.Close() }
  })
$ui.Dismiss.Add_Click({ $window.Close() })
$ui.Minimize.Add_Click({ $window.WindowState = 'Minimized' })
$ui.Card.Add_MouseLeftButtonDown({ $window.DragMove() })
# Closing halfway would leave a half-written app.
$window.Add_Closing({ param($source, $event) if ($script:phase -eq 'progress') { $event.Cancel = $true } })
$window.Add_Closed({
    $timer.Stop()
    $animation.Stop()
  })
$window.Add_ContentRendered({
    $window.Activate() | Out-Null
    Start-Preflight
  })

if ([Windows.SystemParameters]::ClientAreaAnimation) { $animation.Start() }
$timer.Start()
$window.ShowDialog() | Out-Null
Remove-ReadyFile
if ($script:preflight -and -not $script:preflight.process.HasExited) {
  try { $script:preflight.process.Kill() } catch {}
}
exit $script:exitCode

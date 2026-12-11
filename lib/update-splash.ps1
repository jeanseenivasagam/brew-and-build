# The window shown while t3-mod finish swaps the app, which has to be closed for that.
# It runs in its own powershell.exe, reads the current step from a JSON file, and closes when the
# reopened app writes the ready file. Time limits make sure it never stays on screen.
param(
  [Parameter(Mandatory)] [string] $StatusFile,
  [Parameter(Mandatory)] [string] $ReadyFile,
  [int] $OwnerPid,
  # The app being replaced. The window stays unseen until the app has none left on screen.
  [int] $AppPid,
  [switch] $Light,
  [int] $TimeoutSeconds = 900,
  [int] $LaunchTimeoutSeconds = 60,
  # Renders the window to this PNG and exits, to check its looks without showing it.
  [string] $Snapshot
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# Without its own identity the taskbar groups this window under PowerShell, with PowerShell's icon.
# Set before any window exists.
Add-Type -Namespace BrewAndBuild -Name Shell -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string id);
'@
[BrewAndBuild.Shell]::SetCurrentProcessExplicitAppUserModelID('BrewAndBuild.Updater') | Out-Null

$c = if ($Light) {
  @{ surface = '#F6F4EF'; border = '#D9D3C6'; text = '#1F1E1C'; muted = '#5C5850'; track = '#DAD4C5'; fill = '#954708' }
} else {
  @{ surface = '#1E1B17'; border = '#383229'; text = '#DED6C8'; muted = '#A69D8E'; track = '#38322A'; fill = '#F59E0B' }
}

[xml] $xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Updating Brew &amp; Build" Width="380" SizeToContent="Height" WindowStyle="None"
        AllowsTransparency="True" Background="Transparent" Topmost="True" ResizeMode="NoResize"
        WindowStartupLocation="CenterScreen" FontFamily="Segoe UI">
  <Border x:Name="Card" CornerRadius="14" BorderThickness="1" Padding="20"
          Background="$($c.surface)" BorderBrush="$($c.border)">
    <StackPanel>
      <StackPanel Orientation="Horizontal">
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
          <TextBlock Text="Brew &amp; Build" FontSize="15" FontWeight="SemiBold" Foreground="$($c.text)"/>
          <TextBlock x:Name="Version" FontSize="11" Foreground="$($c.muted)"/>
        </StackPanel>
      </StackPanel>
      <Border Height="6" CornerRadius="3" Margin="0,16,0,0" Background="$($c.track)">
        <Border x:Name="Fill" HorizontalAlignment="Left" Width="0" CornerRadius="3" Background="$($c.fill)"/>
      </Border>
      <DockPanel Margin="0,8,0,0">
        <TextBlock x:Name="Percent" DockPanel.Dock="Right" FontFamily="Consolas" FontSize="12" Foreground="$($c.muted)"/>
        <TextBlock x:Name="Label" FontSize="12" Foreground="$($c.muted)" TextTrimming="CharacterEllipsis"/>
      </DockPanel>
    </StackPanel>
  </Border>
</Window>
"@

$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$fill = $window.FindName('Fill')
$label = $window.FindName('Label')
$percent = $window.FindName('Percent')
$versionText = $window.FindName('Version')
$trackWidth = 380 - 42

$ico = Join-Path (Split-Path $PSScriptRoot) 'assets\app.ico'
if (Test-Path -LiteralPath $ico) {
  # OnLoad reads the file at once, so the update can replace it while the window is open.
  $window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri] $ico,
    [Windows.Media.Imaging.BitmapCreateOptions]::None, [Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
}

# The mug in the 96-unit space of beer.svg: the foam heaves and bubbles rise from the bottom to it.
$foam = $window.FindName('Foam').RenderTransform
$bubbles = foreach ($spec in @(@(25, 2.2, 0.0, '#FEF3C7'), @(33, 1.8, 0.9, '#FFFFFF'), @(40, 3.0, 0.35, '#FEF3C7'),
    @(49, 2.0, 1.25, '#FFFFFF'), @(59, 2.4, 0.6, '#FEF3C7'), @(45, 1.6, 1.05, '#FFFFFF'))) {
  $dot = New-Object Windows.Shapes.Ellipse
  $dot.Width = $dot.Height = 2 * $spec[1]
  $dot.Fill = [Windows.Media.BrushConverter]::new().ConvertFromString($spec[3])
  $dot.Opacity = 0
  [Windows.Controls.Canvas]::SetLeft($dot, $spec[0] - $spec[1])
  $window.FindName('Bubbles').Children.Add($dot) | Out-Null
  @{ dot = $dot; r = $spec[1]; delay = $spec[2] }
}

function Update-Mug([double] $Seconds) {
  $foam.Y = -1.8 * (1 - [Math]::Cos(2 * [Math]::PI * $Seconds / 1.4))
  foreach ($bubble in $bubbles) {
    $t = (($Seconds + 1.6 - $bubble.delay) % 1.6) / 1.6
    [Windows.Controls.Canvas]::SetTop($bubble.dot, 82 - 40 * $t * $t - $bubble.r)
    # Fades in at the bottom and out as it reaches the foam.
    $bubble.dot.Opacity = [Math]::Max(0, [Math]::Min(1, [Math]::Min($t / 0.15, (1 - $t) / 0.3)))
  }
}

# step: where the stage starts. target: how far the bar may creep while the stage runs.
$script:shown = 10.0
$script:target = 30.0
$script:starting = $null
$label.Text = 'Closing current session...'
$started = [Diagnostics.Stopwatch]::StartNew()

function Read-Status {
  try { Get-Content -LiteralPath $StatusFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json }
  catch { $null }
}

function Update-View {
  $status = Read-Status
  if ($status) {
    if ($status.close) { return $false }
    $label.Text = [string] $status.label
    if ($status.version) { $versionText.Text = [string] $status.version }
    $script:shown = [Math]::Max($script:shown, [double] $status.step)
    $script:target = [double] $status.target
    if ($status.starting -and -not $script:starting) { $script:starting = [Diagnostics.Stopwatch]::StartNew() }
  }
  # Eases toward the stage's limit without ever reaching the next stage early.
  $script:shown += [Math]::Max(0, $script:target - $script:shown) * 0.02
  $fill.Width = $trackWidth * $script:shown / 100
  $percent.Text = '{0}%' -f [Math]::Floor($script:shown)
  return $true
}

if ($Snapshot) {
  Update-View | Out-Null
  Update-Mug 0.7
  $card = $window.FindName('Card')
  $window.Content = $null
  $card.Measure((New-Object Windows.Size 380, 400))
  $height = [int] $card.DesiredSize.Height
  $card.Arrange((New-Object Windows.Rect 0, 0, 380, $height))
  $card.UpdateLayout()
  $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap 760, ($height * 2), 192, 192, ([Windows.Media.PixelFormats]::Pbgra32)
  $bitmap.Render($card)
  $encoder = New-Object Windows.Media.Imaging.PngBitmapEncoder
  $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
  $stream = [IO.File]::Create($Snapshot)
  try { $encoder.Save($stream) } finally { $stream.Dispose() }
  return
}

# Tells finish the card is on screen, so its stages are not over before anyone can see them.
$window.Add_ContentRendered({
    $window.Topmost = $true
    $window.Activate() | Out-Null
    try { [IO.File]::WriteAllText("$StatusFile.shown", 'shown') } catch {}
  })

$script:done = $null
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(100)
$timer.Add_Tick({
    if ($script:done) {
      # A short beat at 100% before the card leaves.
      if ($script:done.Elapsed.TotalMilliseconds -ge 450) { $timer.Stop(); $window.Close() }
      return
    }
    if (Test-Path -LiteralPath $ReadyFile) {
      $fill.Width = $trackWidth
      $percent.Text = '100%'
      $script:done = [Diagnostics.Stopwatch]::StartNew()
      return
    }
    $ownerGone = $OwnerPid -gt 0 -and -not $script:starting -and -not (Get-Process -Id $OwnerPid -ErrorAction SilentlyContinue)
    $launchTimedOut = $script:starting -and $script:starting.Elapsed.TotalSeconds -ge $LaunchTimeoutSeconds
    # finish exits right after starting the app, so a missing owner only counts before that.
    $appReturned = $appLeft -and -not $script:starting -and (Test-AppOnScreen)
    if ($launchTimedOut -or $appReturned -or
      $started.Elapsed.TotalSeconds -ge $TimeoutSeconds -or -not (Update-View) -or
      ($ownerGone -and -not (Read-Status).starting)) {
      $timer.Stop()
      $window.Close()
    }
  })
function Test-AppOnScreen {
  if ($AppPid -le 0) { return $false }
  $app = Get-Process -Id $AppPid -ErrorAction SilentlyContinue
  return [bool] ($app -and $app.MainWindowHandle -ne [IntPtr]::Zero)
}

$window.Add_MouseLeftButtonDown({ $window.DragMove() })

# 25 frames a second, only for as long as the window is open. Windows' own "show animations"
# setting turns it off.
$animation = New-Object Windows.Threading.DispatcherTimer ([Windows.Threading.DispatcherPriority]::Render)
$animation.Interval = [TimeSpan]::FromMilliseconds(40)
$animation.Add_Tick({ Update-Mug $started.Elapsed.TotalSeconds })
$window.Add_Closed({
    $animation.Stop()
    $timer.Stop()
  })
if ([Windows.SystemParameters]::ClientAreaAnimation) { $animation.Start() }
# Loaded: the app may now hide, and this takes its place the moment it has.
if ($env:T3MOD_SPLASH_LOADED) { try { [IO.File]::WriteAllText($env:T3MOD_SPLASH_LOADED, 'loaded') } catch {} }
$waiting = [Diagnostics.Stopwatch]::StartNew()
while ($waiting.Elapsed.TotalSeconds -lt 15 -and (Test-AppOnScreen)) { Start-Sleep -Milliseconds 50 }
$appLeft = -not (Test-AppOnScreen)
$timer.Start()
$window.ShowDialog() | Out-Null
Remove-Item -LiteralPath $StatusFile, $ReadyFile, "$StatusFile.shown" -Force -ErrorAction SilentlyContinue

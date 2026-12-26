# ============================================================================
# windows-vm-test guest script - runs INSIDE the Windows 11 VM at first boot.
# Template: set these three variables per repo, nothing else changes.
# ============================================================================
$Repo       = 'Star-Dust-0/fluent-tls-tunnel'   # GitHub repo with the release
$AssetMatch = 'portable'                # regex on the release asset name
$ExeMatch   = 'FluentTlsTunnel'      # regex on the exe file/process name
# ============================================================================
# Screenshot rules (added 2026-12-26):
#   * the installer console and any other window that covers the app are
#     minimised before the shot;
#   * dialogs owned by the app (location permission, first-run prompts) are
#     dismissed through UI Automation first;
#   * the shot is the app's own window rectangle, not the whole desktop, and
#     only after the window is confirmed to be the foreground window.
#   * anything that fails is logged, and a full-screen shot is saved as
#     app-fallback.png so a bad run is visible instead of silently wrong.
# ============================================================================
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -TypeDefinition @"
using System;
# windows-vm-test guest script - runs INSIDE the Windows 11 VM at first boot.
# Template: set these three variables per repo, nothing else changes.
# ============================================================================
$Repo       = 'Star-Dust-0/fluent-tls-tunnel'   # GitHub repo with the release
$AssetMatch = 'portable'                # regex on the release asset name
$ExeMatch   = 'FluentTlsTunnel'      # regex on the exe file/process name
# ============================================================================
# Screenshot rules (added 2026-12-26):
#   * the installer console and any other window that covers the app are
#     minimised before the shot;
#   * dialogs owned by the app (location permission, first-run prompts) are
#     dismissed through UI Automation first;
#   * the shot is the app's own window rectangle, not the whole desktop, and
#     only after the window is confirmed to be the foreground window.
#   * anything that fails is logged, and a full-screen shot is saved as
#     app-fallback.png so a bad run is visible instead of silently wrong.
# ============================================================================
$ErrorActionPreference='Continue'
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class VmWin {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int hgt, uint flags);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
$HostShare = '\\host.lan\Data'
function Shot($n){ $b=[System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $bm=New-Object System.Drawing.Bitmap $b.Width,$b.Height; $g=[System.Drawing.Graphics]::FromImage($bm); $g.CopyFromScreen($b.Location,[System.Drawing.Point]::Empty,$b.Size); $bm.Save("$HostShare\$n.png"); "shot $n $($b.Width)x$($b.Height)" }
function ShotWindow($hwnd,$n){
  $r = New-Object VmWin+RECT
  if (-not [VmWin]::GetWindowRect($hwnd,[ref]$r)) { return $null }
  $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
  if ($w -lt 200 -or $h -lt 150) { return $null }
  $bm = New-Object System.Drawing.Bitmap $w,$h
  $g = [System.Drawing.Graphics]::FromImage($bm)
  $g.CopyFromScreen($r.Left,$r.Top,0,0,(New-Object System.Drawing.Size $w,$h))
  $bm.Save("$HostShare\$n.png")
  "shot $n ${w}x${h} at $($r.Left),$($r.Top)"
  return $true
}
function FitWindow($hwnd){
  # The app opens taller/wider than the desktop, so a plain window-rect capture
  # also picks up the taskbar. Move and shrink it into the work area first.
  $wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
  $r = New-Object VmWin+RECT
  if (-not [VmWin]::GetWindowRect($hwnd,[ref]$r)) { return }
  $w = $r.Right - $r.Left; $h = $r.Bottom - $r.Top
  $maxW = $wa.Width - 40; $maxH = $wa.Height - 40
  $nw = [Math]::Min($w, $maxW); $nh = [Math]::Min($h, $maxH)
  $x = $wa.X + [int](($wa.Width - $nw) / 2); $y = $wa.Y + [int](($wa.Height - $nh) / 2)
  if ([VmWin]::SetWindowPos($hwnd, [IntPtr]::Zero, $x, $y, $nw, $nh, 0x0040)) {
    "fit window ${nw}x${nh} at $x,$y (was ${w}x${h}, work area $($wa.Width)x$($wa.Height))"
  } else { "fit window failed" }
  Start-Sleep 2
}
function CloseAppDialogs($procId){
  $done = @()
  try {
    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ClassNameProperty,'#32770')
    $dlgs = $root.FindAll([System.Windows.Automation.TreeScope]::Children,$cond)
    foreach ($d in $dlgs) {
      if ($d.Current.ProcessId -ne $procId) { continue }
      $title = $d.Current.Name
      $btnCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)
      $buttons = $d.FindAll([System.Windows.Automation.TreeScope]::Descendants,$btnCond)
      $pick = $null
      foreach ($want in @('No','Don''t allow','Do not allow','Deny','Close','OK','Yes')) {
        foreach ($b in $buttons) { if ($b.Current.Name -eq $want) { $pick = $b; break } }
        if ($pick) { break }
      }
      if (-not $pick -and $buttons.Count -gt 0) { $pick = $buttons[0] }
      if ($pick) {
        $pat = $null
        if ($pick.TryGetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern,[ref]$pat)) {
          $pat.Invoke(); "dialog '$title' -> button '$($pick.Current.Name)'"
          $done += $title
        }
      }
    }
  } catch { "dialog scan failed: $($_.Exception.Message)" }
  return $done
}
function MinimiseObstructions($appPid){
  $ws = New-Object -ComObject WScript.Shell
  $ws.SendKeys('{ESC}'); Start-Sleep 1
  foreach ($p in Get-Process | Where-Object { $_.MainWindowHandle -ne 0 -and $_.Id -ne $appPid }) {
    if ($p.ProcessName -match 'explorer|powershell|pwsh|WmiPrvSE') { continue }
    try { [VmWin]::ShowWindow($p.MainWindowHandle, 6) | Out-Null; "minimised $($p.ProcessName) - $($p.MainWindowTitle)" } catch {}
  }
}
Shot 'desktop'
$rel = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest"
"release: $($rel.tag_name)"; $rel.assets | % { "asset: $($_.name) $($_.size)" }
$a = $rel.assets | ? { $_.name -match $AssetMatch } | select -First 1
if (-not $a) { "ERROR: no release asset matches '$AssetMatch'"; exit 1 }
Invoke-WebRequest $a.browser_download_url -OutFile C:\app.zip
Expand-Archive C:\app.zip C:\app -Force
$exe = Get-ChildItem C:\app -Recurse -Filter *.exe | ? { $_.Name -match $ExeMatch } | select -First 1
if (-not $exe) { "ERROR: no exe matches '$ExeMatch'"; exit 1 }
"exe: $($exe.FullName)"
Start-Process $exe.FullName

# Wait for the app's own top-level window (not just the process).
$app = $null
for ($i = 0; $i -lt 90; $i++) {
  $app = Get-Process | ? { $_.Name -match $ExeMatch -and $_.MainWindowHandle -ne 0 } | select -First 1
  if ($app) { break }
  Start-Sleep 2
}
if (-not $app) { "ERROR: app window never appeared"; Shot 'app-fallback'; exit 1 }
"app: $($app.ProcessName) pid=$($app.Id) title='$($app.MainWindowTitle)'"
Start-Sleep 20

# Give the first-run dialogs time to appear, then dismiss them.
for ($round = 0; $round -lt 6; $round++) {
  $closed = CloseAppDialogs $app.Id
  if ($closed.Count -gt 0) { Start-Sleep 3 } else { break }
}
Start-Sleep 3

MinimiseObstructions $app.Id
$app.Refresh()
$hwnd = $app.MainWindowHandle
[VmWin]::ShowWindow($hwnd, 9) | Out-Null      # SW_RESTORE
[VmWin]::SetForegroundWindow($hwnd) | Out-Null
Start-Sleep 4
$fg = [VmWin]::GetForegroundWindow()
"foreground matches app: $($fg -eq $hwnd)"

# One more dialog pass in case the app raised one after it came forward.
CloseAppDialogs $app.Id | Out-Null
Start-Sleep 2

FitWindow $hwnd
Start-Sleep 2
if (ShotWindow $hwnd 'app') { "app window captured" } else { "window capture failed"; Shot 'app-fallback' }
Shot 'desktop-after'
Get-Process | ? { $_.Name -match $ExeMatch } | % { "proc: $($_.Name) title='$($_.MainWindowTitle)'" }

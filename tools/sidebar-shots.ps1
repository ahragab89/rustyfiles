# Starts the built app on a folder with a long list of pinned folders and screenshots the sidebar, so the Favorites grid, the yellow
# folder pictures and the folder tree under it can be looked at instead of argued from the code; then opens a folder's menu and walks
# the cascading folder menu two levels down, so that can be looked at too; then starts it again in the dark theme, since the runner's
# Windows is light and the light look is all a screenshot would ever show. Used by windows-build.yml.
$ErrorActionPreference = 'Stop'
$out = Join-Path $PWD 'shots'
New-Item -ItemType Directory -Force $out | Out-Null
function Log($m) { Write-Host $m; Add-Content "$out\sidebar-log.txt" $m }
$build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
Log "OS build $build"

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Windows.Forms
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class W {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [StructLayout(LayoutKind.Sequential)] public struct R { public int l, t, r, b; }
  [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out R r, int s);
  delegate bool Each(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(Each f, IntPtr l);
  static string Class(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
  public static R Frame(IntPtr h) { R r; DwmGetWindowAttribute(h, 9, out r, 16); return r; }
  public static int HideConsoles() {
    int n = 0;
    EnumWindows((h, l) => { if (IsWindowVisible(h) && Class(h) == "ConsoleWindowClass") { ShowWindow(h, 6); n++; } return true; }, IntPtr.Zero);
    return n;
  }
  public static IntPtr WindowOf(uint pid) {
    IntPtr best = IntPtr.Zero; long area = 0;
    EnumWindows((h, l) => {
      uint p; GetWindowThreadProcessId(h, out p);
      if (p == pid && IsWindowVisible(h) && Class(h) != "ConsoleWindowClass") {
        R r; GetWindowRect(h, out r); long a = (long)(r.r - r.l) * (r.b - r.t);
        if (a > area) { area = a; best = h; }
      }
      return true;
    }, IntPtr.Zero);
    return best;
  }
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, int dx, int dy, uint d, IntPtr e);
  [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
  public static void Click(int x, int y, bool right) {
    SetCursorPos(x, y); System.Threading.Thread.Sleep(150);
    uint down = right ? 0x0008u : 0x0002u, up = right ? 0x0010u : 0x0004u;
    mouse_event(down, 0, 0, 0, IntPtr.Zero); System.Threading.Thread.Sleep(60);
    mouse_event(up, 0, 0, 0, IntPtr.Zero);
  }
  [DllImport("user32.dll")] public static extern bool MoveWindow(IntPtr h, int x, int y, int w, int h2, bool repaint);
  public static void Key(int vk) { keybd_event((byte)vk, 0, 0, IntPtr.Zero); keybd_event((byte)vk, 0, 2, IntPtr.Zero); }
}
'@
[W]::SetProcessDPIAware() | Out-Null

$root = Join-Path $env:RUNNER_TEMP 'rf-side'
Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
$cfg = Join-Path $root 'config'
$tree = Join-Path $root 'content'
New-Item -ItemType Directory -Force $cfg, $tree | Out-Null
Set-Content -Path (Join-Path $tree 'notes.txt') -Value 'a file so the list is not empty'
# The folders the cascading folder menu walks: Alpha two levels down (Alpha\Beta\Delta), so a level with subfolders of its own is
# always there to open.
foreach ($d in 'Alpha', 'Alpha\Beta', 'Alpha\Beta\Delta', 'Alpha\Beta\Epsilon', 'Alpha\Gamma', 'Zeta') {
  New-Item -ItemType Directory -Force (Join-Path $tree $d) | Out-Null
}

# The pinned folders: a long list, one of them the long name he has, so the grid has to wrap and nothing may be cut off.
$names = @('#Telegram Desktop', '2026 invoices', 'Quran pages', 'Books', 'Photos Part 2', 'Work', 'Scans', 'Projects', 'Downloads old', 'Music', 'Recipes')
$pins = @()
foreach ($n in $names) {
  $d = Join-Path $root "pins\$n"
  New-Item -ItemType Directory -Force $d | Out-Null
  $pins += "'" + $d + "'"
}
# The pin the menu shots walk: a folder with subfolders that have subfolders of their own, two levels down.
foreach ($d in 'Alpha', 'Alpha\Beta', 'Alpha\Beta\Delta', 'Alpha\Beta\Epsilon', 'Alpha\Gamma', 'Zeta') {
  New-Item -ItemType Directory -Force (Join-Path $root "pins\Books\$d") | Out-Null
}
function Write-Settings($theme) {
  $toml = "sidebar_tree = true`nsidebar_width = 248.0`ntheme = `"$theme`"`npinned = [" + ($pins -join ', ') + "]`n"
  Set-Content -Path (Join-Path $cfg 'settings.toml') -Value $toml -Encoding utf8
  Log "settings ($theme): $toml"
}

function Shot($window, $name) {
  [W]::SetForegroundWindow($window) | Out-Null
  Start-Sleep 1
  $f = [W]::Frame($window); $pad = 24
  $width = $f.r - $f.l + 2 * $pad; $height = $f.b - $f.t + 2 * $pad
  $bmp = New-Object Drawing.Bitmap $width, $height; $g = [Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($f.l - $pad, $f.t - $pad, 0, 0, $bmp.Size); $bmp.Save("$out\$name.png")
  $g.Dispose(); $bmp.Dispose()
  Log "shot $name ($width x $height)"
}

# The whole screen: a menu opens to the right of its row and a submenu past the window's edge, so a crop around the window would cut
# the second level off.
function ShotFull($window, $name) {
  # (the menu is a window of its own and closes when the main window is raised, so this one does not touch the foreground)
  Start-Sleep -Milliseconds 400
  $s = [System.Windows.Forms.SystemInformation]::VirtualScreen
  $bmp = New-Object Drawing.Bitmap $s.Width, $s.Height; $g = [Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($s.X, $s.Y, 0, 0, $bmp.Size); $bmp.Save("$out\$name.png")
  $g.Dispose(); $bmp.Dispose()
  Log "shot $name (full screen $($s.Width) x $($s.Height))"
}

# A crop of the window, doubled: the sidebar alone, so a tile can be read in a picture that fits beside a message.
function ShotCrop($window, $name, $x, $y, $w, $h) {
  [W]::SetForegroundWindow($window) | Out-Null
  Start-Sleep -Milliseconds 700
  $f = [W]::Frame($window)
  $src = New-Object Drawing.Bitmap $w, $h
  $g = [Drawing.Graphics]::FromImage($src)
  $g.CopyFromScreen($f.l + $x, $f.t + $y, 0, 0, $src.Size)
  $g.Dispose()
  $big = New-Object Drawing.Bitmap ($w * 2), ($h * 2)
  $g2 = [Drawing.Graphics]::FromImage($big)
  $g2.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g2.DrawImage($src, 0, 0, $big.Width, $big.Height)
  $g2.Dispose(); $big.Save("$out\$name.png"); $big.Dispose(); $src.Dispose()
  Log "shot $name (crop $x,$y $w x $h, doubled)"
}

function Start-App {
  $env:RUSTYFILES_CONFIG_DIR = $cfg
  $env:RUSTYFILES_MULTI_INSTANCE = '1'
  # the app logs at warn and up by default; the menu's own lines (menu-dirs) are info, and the log comes back with the shots
  $env:RUST_LOG = 'info'
  $proc = Start-Process (Join-Path $PWD 'target\release\rustyfiles-fork.exe') -ArgumentList @($tree) -PassThru
  $window = [IntPtr]::Zero
  for ($i = 0; $i -lt 120 -and $window -eq [IntPtr]::Zero; $i++) {
    Start-Sleep -Milliseconds 500; $window = [W]::WindowOf([uint32]$proc.Id)
  }
  if ($window -eq [IntPtr]::Zero) { throw 'no window' }
  Start-Sleep 8
  Log "consoles minimized: $([W]::HideConsoles())"
  [W]::SetForegroundWindow($window) | Out-Null
  Start-Sleep 1
  # nothing else may reach the output, or the caller gets an array instead of the one table
  return @{ proc = $proc; window = $window }
}

# ---- a folder pinned to Quick Access in Explorer itself, the way Explorer pins one ("Pin to Quick access"), so that the
# sidebar can be seen taking it in: the app reads Explorer's pins and they stand beside the pins made in the app.
$qaDir = Join-Path $root 'pins\Explorer Pin'
New-Item -ItemType Directory -Force $qaDir | Out-Null
try {
  $shell = New-Object -ComObject Shell.Application
  $shell.Namespace($qaDir).Self.InvokeVerb('pintohome')
  Start-Sleep 3
  $qa = $shell.Namespace('shell:::{679f85cb-0220-4080-b29b-5540cc05aab6}')
  $pinned = @($qa.Items() | ForEach-Object { "$($_.Path) pinned=$($_.ExtendedProperty('System.Home.IsPinned'))" })
  Log "quick access: $($pinned -join ' | ')"
} catch {
  Log "quick access: pinning failed: $($_.Exception.Message)"
}

# ---- the light theme: the sidebar, then the cascading folder menu
Write-Settings 'light'
$app = Start-App
$window = $app.window
Shot $window '1-sidebar'
# the Favorites grid alone, doubled: the tile of the folder pinned in Explorer is the proof that the app took it in (the crop takes
# the whole grid, which grows by a row for every pin Explorer adds)
ShotCrop $window '9-explorer-pin' 0 125 252 395

# The first row of the list (folders first: "Alpha"), then its menu, then the cascading row and two levels down. The offsets are from
# the window's frame, measured on a shot of this same layout: the list's first row sits 182 px under the frame's top.
$f = [W]::Frame($window)
# the first row of the list (folders first: "Alpha") sits 182 px under the frame's top
$rowX = $f.l + 400
$rowY = $f.t + 182
Log "frame $($f.l),$($f.t) - $($f.r),$($f.b); first row at $rowX,$rowY"
[W]::SetForegroundWindow($window) | Out-Null
Start-Sleep -Milliseconds 500
[W]::Click($rowX, $rowY, $false)
Start-Sleep 1
[W]::Click($rowX, $rowY, $true)
Start-Sleep 2
ShotFull $window '3-menu-root'
# The menu opens at the cursor, so its rows stand at fixed offsets from the click: the quick bar, then a row every 32 px. The folder's
# own row (the cascade) is the fourth of them, and a click on it opens the level that stands to the right. Clicks, not the pointer's
# hover: the root menu keeps the mouse capture while it is open, so a move the script makes lands on the menu window and never reaches
# the level's own window - a click does, and it runs the same row action a hover runs.
[W]::Click($rowX + 120, $rowY + 120, $false)
Start-Sleep 3
ShotFull $window '4-menu-level1'
# the level's first row is the folder itself, then its first subfolder: one click further down
[W]::Click($rowX + 360, $rowY + 160, $false)
Start-Sleep 3
ShotFull $window '5-menu-level2'
[W]::Key(0x1B)
Start-Sleep 1
Stop-Process -Id $app.proc.Id -Force
Copy-Item (Join-Path $cfg 'rustyfiles.log') $out -ErrorAction SilentlyContinue
Log 'light pass done'

# ---- the dark theme: the runner's Windows is light, so "system" is what the shots above show; the dark look needs asking for
Write-Settings 'dark'
$app = Start-App
Shot $app.window '7-sidebar-dark'
Stop-Process -Id $app.proc.Id -Force
Log 'dark pass done'

# ---- side by side with the copy this build is a fork of, and the registrations each of them writes.
# The upstream build comes out of its own release package (a zip), not from an install: it runs beside ours exactly as an installed
# copy would, and its own first start writes its shell registrations the way an installed copy's does. Ours is started the same way
# (no RUSTYFILES_CONFIG_DIR, so it registers too, and keeps its settings in %APPDATA%\rustyfiles-fork).
try {
  Remove-Item Env:RUSTYFILES_CONFIG_DIR -ErrorAction SilentlyContinue
  $up = Join-Path $root 'upstream'
  $nupkg = Join-Path $root 'upstream.zip'
  Invoke-WebRequest -Uri 'https://github.com/gelenmedya/rustyfiles/releases/download/v1.2.0/rustyfiles-1.2.0-full.nupkg' -OutFile $nupkg -UseBasicParsing -TimeoutSec 300
  Expand-Archive -Path $nupkg -DestinationPath $up -Force
  $upExe = Get-ChildItem $up -Recurse -Filter 'rustyfiles.exe' | Select-Object -First 1
  Log "upstream: $($upExe.FullName) ($($upExe.Length) bytes)"
  $upProc = Start-Process $upExe.FullName -ArgumentList @($tree) -PassThru
  $upWin = [IntPtr]::Zero
  for ($i = 0; $i -lt 120 -and $upWin -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 500; $upWin = [W]::WindowOf([uint32]$upProc.Id) }
  Log "upstream window: $upWin"
  Start-Sleep 10
  $forkProc = Start-Process (Join-Path $PWD 'target\release\rustyfiles-fork.exe') -ArgumentList @($tree) -PassThru
  $forkWin = [IntPtr]::Zero
  for ($i = 0; $i -lt 120 -and $forkWin -eq [IntPtr]::Zero; $i++) { Start-Sleep -Milliseconds 500; $forkWin = [W]::WindowOf([uint32]$forkProc.Id) }
  Log "fork window: $forkWin"
  Start-Sleep 10
  if ($upWin -ne [IntPtr]::Zero -and $forkWin -ne [IntPtr]::Zero) {
    [W]::MoveWindow($forkWin, 0, 0, 510, 700, $true) | Out-Null
    [W]::MoveWindow($upWin, 512, 0, 510, 700, $true) | Out-Null
    Start-Sleep 2
    ShotFull $forkWin '10-side-by-side'
  }
  Log "titles: fork='$((Get-Process -Id $forkProc.Id).MainWindowTitle)' upstream='$((Get-Process -Id $upProc.Id).MainWindowTitle)'"
  Log "settings folders: rustyfiles-fork=$(Test-Path (Join-Path $env:APPDATA 'rustyfiles-fork')) rustyfiles=$(Test-Path (Join-Path $env:APPDATA 'rustyfiles'))"
  foreach ($k in 'HKCU:\Software\Classes\RustyFilesFork.Archive\shell\open\command', 'HKCU:\Software\Classes\rustyfiles.Archive\shell\open\command', 'HKCU:\Software\Classes\Folder\shell\open\command') {
    $v = (Get-ItemProperty -Path $k -Name '(default)' -ErrorAction SilentlyContinue).'(default)'
    Log "registry $k = $v"
  }
  Stop-Process -Id $forkProc.Id -Force -ErrorAction SilentlyContinue
  Stop-Process -Id $upProc.Id -Force -ErrorAction SilentlyContinue
} catch {
  Log "side by side: $($_.Exception.Message)"
}
Log 'done'

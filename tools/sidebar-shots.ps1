# Starts the built app on a folder with a long list of pinned folders and screenshots the sidebar, so the Favorites grid, the yellow
# folder pictures and the folder tree under it can be looked at instead of argued from the code. Used by windows-build.yml.
$ErrorActionPreference = 'Stop'
$out = Join-Path $PWD 'shots'
New-Item -ItemType Directory -Force $out | Out-Null
function Log($m) { Write-Host $m; Add-Content "$out\sidebar-log.txt" $m }
$build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
Log "OS build $build"

Add-Type -AssemblyName System.Drawing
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
}
'@
[W]::SetProcessDPIAware() | Out-Null

$root = Join-Path $env:RUNNER_TEMP 'rf-side'
Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
$cfg = Join-Path $root 'config'
$tree = Join-Path $root 'content'
New-Item -ItemType Directory -Force $cfg, $tree | Out-Null
Set-Content -Path (Join-Path $tree 'notes.txt') -Value 'a file so the list is not empty'

# The pinned folders: a long list, one of them the long name he has, so the grid has to wrap and nothing may be cut off.
$names = @('#Telegram Desktop', '2026 invoices', 'Quran pages', 'Books', 'Photos Part 2', 'Work', 'Scans', 'Projects', 'Downloads old', 'Music', 'Recipes')
$pins = @()
foreach ($n in $names) {
  $d = Join-Path $root "pins\$n"
  New-Item -ItemType Directory -Force $d | Out-Null
  $pins += "'" + $d + "'"
}
$toml = "sidebar_tree = true`nsidebar_width = 248.0`npinned = [" + ($pins -join ', ') + "]`n"
Set-Content -Path (Join-Path $cfg 'settings.toml') -Value $toml -Encoding utf8
Log "settings: $toml"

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

$env:RUSTYFILES_CONFIG_DIR = $cfg
$env:RUSTYFILES_MULTI_INSTANCE = '1'
$proc = Start-Process (Join-Path $PWD 'target\release\rustyfiles.exe') -ArgumentList @($tree) -PassThru
$window = [IntPtr]::Zero
for ($i = 0; $i -lt 120 -and $window -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Milliseconds 500; $window = [W]::WindowOf([uint32]$proc.Id)
}
if ($window -eq [IntPtr]::Zero) { throw 'no window' }
Start-Sleep 8
Log "consoles minimized: $([W]::HideConsoles())"
Shot $window '1-sidebar'
Start-Sleep 2
Shot $window '2-sidebar'
Stop-Process -Id $proc.Id -Force
Log 'done'

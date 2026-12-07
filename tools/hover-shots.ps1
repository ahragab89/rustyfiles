# Starts the built app on a folder with a Word document and screenshots the card the pointer opens over it, so what the hover
# preview shows can be seen instead of argued from the code. Used by hover-shots.yml.
$ErrorActionPreference = 'Stop'
$out = Join-Path $PWD 'shots'
New-Item -ItemType Directory -Force $out | Out-Null
function Log($m) { Write-Host $m; Add-Content "$out\log.txt" $m }
$build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuild
Log "OS build $build"

Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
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
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, int data, UIntPtr extra);
  public static void MoveTo(int x, int y) { SetCursorPos(x, y); }
  public static void Click() {
    mouse_event(0x0002, 0, 0, 0, UIntPtr.Zero);
    System.Threading.Thread.Sleep(60);
    mouse_event(0x0004, 0, 0, 0, UIntPtr.Zero);
  }
}
'@
[W]::SetProcessDPIAware() | Out-Null

$root = Join-Path $env:RUNNER_TEMP 'rf-hover'
Remove-Item -Recurse -Force $root -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $root | Out-Null

# A Word document without Word: the smallest .docx that carries the paragraphs the card should show.
function Add-Entry($zip, [string] $name, [string] $text) {
  $entry = $zip.CreateEntry($name)
  $stream = $entry.Open()
  $bytes = [Text.Encoding]::UTF8.GetBytes($text)
  $stream.Write($bytes, 0, $bytes.Length)
  $stream.Dispose()
}
$docx = Join-Path $root 'report.docx'
$zip = [System.IO.Compression.ZipFile]::Open($docx, 'Create')
Add-Entry $zip '[Content_Types].xml' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>'
Add-Entry $zip '_rels/.rels' '<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>'
$paras = @(
  'Quarterly report: the hover card shows these first lines',
  'The pointer rests on the file for a second, then the card comes.',
  'Line three of the document.',
  'Line four of the document.',
  'Line five of the document.',
  'Line six of the document.',
  'Line seven of the document.',
  'Line eight of the document.',
  'Line nine of the document.',
  'Line ten of the document.',
  'Line eleven, past the card.',
  'Line twelve, past the card.'
)
$body = ($paras | ForEach-Object { "<w:p><w:r><w:t xml:space=`"preserve`">$_</w:t></w:r></w:p>" }) -join ''
Add-Entry $zip 'word/document.xml' ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>' + $body + '</w:body></w:document>')
$zip.Dispose()
Log "fixture $docx ($((Get-Item $docx).Length) bytes)"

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

$proc = Start-Process (Join-Path $PWD 'target\release\rustyfiles.exe') -ArgumentList @('--select', $docx) -PassThru
$window = [IntPtr]::Zero
for ($i = 0; $i -lt 120 -and $window -eq [IntPtr]::Zero; $i++) {
  Start-Sleep -Milliseconds 500; $window = [W]::WindowOf([uint32]$proc.Id)
}
if ($window -eq [IntPtr]::Zero) { throw 'no window' }
Start-Sleep 8
Log "consoles minimized: $([W]::HideConsoles())"
Shot $window '1-folder-opened'

# The pointer onto the row, then a wait longer than the card's delay: the card comes where the pointer rests.
$f = [W]::Frame($window)
# The first file row sits just under the list header: about a quarter of the way down the window. The
# earlier fractions (0.16-0.28 of the frame) landed on the toolbar and the header, so the pointer never
# reached the row and no card could open.
$rows = @(0.235, 0.25, 0.265)
$n = 2
foreach ($share in $rows) {
  $x = [int]($f.l + ($f.r - $f.l) * 0.30)
  $y = [int]($f.t + ($f.b - $f.t) * $share)
  [W]::MoveTo(($x + 400), ($y + 300))
  Start-Sleep -Milliseconds 400
  [W]::SetForegroundWindow($window) | Out-Null
  [W]::MoveTo($x, $y)
  Start-Sleep 3
  Shot $window ("{0}-hover-docx" -f $n)
  Log "pointer at $x,$y"
  $n++
}
Stop-Process -Id $proc.Id -Force
Log 'done'

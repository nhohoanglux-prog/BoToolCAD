# Bảng tiến độ cạnh AutoCAD (mẫu A). Chỉ ĐỌC file viec\*.json, không đụng AutoCAD hay DWG.
param([switch]$KiemTra, [long]$Cua = 0)
$ErrorActionPreference = 'Stop'
# Trạng thái nằm ở thư mục _bang-tien-do\viec, đặt ở gốc ổ đĩa hoặc trong một thư mục cấp 1.
function Tim-ThuMuc {
  foreach ($o in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
    $g = $o.RootDirectory.FullName
    foreach ($d in @($g) + @(Get-ChildItem $g -Directory -ErrorAction SilentlyContinue | ForEach-Object FullName)) {
      $p = Join-Path $d '_bang-tien-do\viec'
      if (Test-Path $p -ErrorAction SilentlyContinue) { $p }
    }
  }
}
$script:noi = @(Tim-ThuMuc)

function Doc-Viec {
  $ds = @()
  foreach ($f in @($script:noi | ForEach-Object { Get-ChildItem $_ -Filter *.json -ErrorAction SilentlyContinue })) {
    try {
      $v = Get-Content $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
      $v | Add-Member NoteProperty luc ([datetime]$v.capnhat).ToLocalTime() -Force
      $ds += $v
    } catch { }   # file đang ghi dở: bỏ qua, lần sau đọc lại
  }
  @($ds | Sort-Object luc -Descending)
}

if ($KiemTra) {   # tự kiểm: in ra những gì bảng sẽ hiện
  Doc-Viec | ForEach-Object { '{0} | {1}/{2} bước | cập nhật {3}' -f $_.viec, @($_.buoc | Where-Object tt -eq 'xong').Count, @($_.buoc).Count, $_.luc }
  return
}

$moi = $false
$khoa = New-Object System.Threading.Mutex($true, 'BoToolCAD-BangTienDo', [ref]$moi)
if (-not $moi) { return }   # bảng đang mở rồi

try {
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -Namespace BT -Name Win -MemberDefinition @"
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
[DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
"@
$acad = [IntPtr]$Cua
if (-not [BT.Win]::IsWindow($acad)) {
  $p = Get-Process acad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  $acad = if ($p) { $p.MainWindowHandle } else { [IntPtr]::Zero }
}
[uint32]$acadPid = 0
if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::GetWindowThreadProcessId($acad, [ref]$acadPid) }
function Mau($h) { [System.Drawing.ColorTranslator]::FromHtml($h) }
function Chu($co, $dam) { New-Object System.Drawing.Font('Segoe UI', $co, $(if ($dam) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular })) }

$f = New-Object System.Windows.Forms.Form
$f.Text = 'Claude đang làm'
$f.FormBorderStyle = 'SizableToolWindow'
$f.TopMost = $true
$f.StartPosition = 'Manual'
$f.BackColor = Mau '#22272e'
$f.Size = New-Object System.Drawing.Size(320, 680)
$f.Location = New-Object System.Drawing.Point(60, 170)
$f.AutoScroll = $true
$f.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'Instance,NonPublic').SetValue($f, $true, $null)

# bám mép trái cửa sổ AutoCAD; nhớ khoảng lệch (ngang, dọc) và cỡ mà người dùng kéo
$luu = Join-Path $env:APPDATA 'BoToolCAD'
[void](New-Item -ItemType Directory -Force $luu)
$viTri = Join-Path $luu 'tiendo-vitri.txt'
$script:lech = @(60, 190, 320, 620)
if (Test-Path $viTri) { $p = @((Get-Content $viTri) -split ',' | ForEach-Object { [int]$_ }); if ($p.Count -eq 4) { $script:lech = $p } }
$script:dangKeo = $false
function Khung-Cad { $r = New-Object BT.Win+RECT; [void][BT.Win]::GetWindowRect($acad, [ref]$r); $r }
function Bam-Cad {
  if ($acad -eq [IntPtr]::Zero -or $script:dangKeo) { return }
  if (-not [BT.Win]::IsWindow($acad)) { $f.Close(); return }   # AutoCAD đã tắt
  [uint32]$truoc = 0
  [void][BT.Win]::GetWindowThreadProcessId([BT.Win]::GetForegroundWindow(), [ref]$truoc)
  $hien = -not [BT.Win]::IsIconic($acad) -and ($truoc -eq $acadPid -or $truoc -eq $PID)
  [void][BT.Win]::ShowWindow($f.Handle, $(if ($hien) { 8 } else { 0 }))   # 8 = hiện mà không giành chuột phím
  if (-not $hien) { return }
  $r = Khung-Cad
  $cao = [math]::Min($script:lech[3], [math]::Max(240, $r.B - $r.T - $script:lech[1] - 60))
  $moiKhung = New-Object System.Drawing.Rectangle(($r.L + $script:lech[0]), ($r.T + $script:lech[1]), $script:lech[2], $cao)
  if ($f.Bounds -ne $moiKhung) { $f.Bounds = $moiKhung }
}
$f.Add_ResizeBegin({ $script:dangKeo = $true })
$f.Add_ResizeEnd({
  $script:dangKeo = $false
  if ($acad -ne [IntPtr]::Zero) { $r = Khung-Cad; $b = $f.Bounds
    $script:lech = @(($b.X - $r.L), ($b.Y - $r.T), $b.Width, $b.Height)
    Set-Content $viTri ($script:lech -join ',') }
})

$script:ds = @()
$f.Add_Paint({
  param($s, $e)
  $g = $e.Graphics
  $g.TranslateTransform(0, $f.AutoScrollPosition.Y)
  $rong = $f.ClientSize.Width - 32
  $script:y = 14
  $co = [System.Windows.Forms.TextFormatFlags]'WordBreak,NoPrefix'
  function Viet($t, $coChu, $dam, $mau, $x = 16, $sau = 4) {
    $font = Chu $coChu $dam
    $kich = New-Object System.Drawing.Size(($rong - ($x - 16)), 2000)
    $h = [System.Windows.Forms.TextRenderer]::MeasureText($g, [string]$t, $font, $kich, $co).Height
    $o = New-Object System.Drawing.Rectangle($x, ($script:y + [int]$g.Transform.OffsetY), $kich.Width, $h)
    [System.Windows.Forms.TextRenderer]::DrawText($g, [string]$t, $font, $o, (Mau $mau), $co)
    $script:y += $h + $sau
    $font.Dispose()
  }
  if (-not $script:ds.Count) { Viet 'Chưa có việc nào được ghi.' 11 $false '#dfe5ec'; return }
  $v = $script:ds[0]
  $buoc = @($v.buoc)
  $xong = @($buoc | Where-Object tt -eq 'xong').Count
  $pt = if ($buoc.Count) { [int][math]::Floor(100 * $xong / $buoc.Count) } else { 0 }
  $phut = [int]((Get-Date) - $v.luc).TotalMinutes
  Viet $v.viec 12 $true '#dfe5ec'
  $tt = if ($xong -eq $buoc.Count) { 'Đã xong' } elseif ($v.cho) { "Đang chờ bạn: $($v.cho)" } elseif ($v.conLaiPhut) { "Đang làm · còn khoảng $($v.conLaiPhut) phút (ước tính)" } else { 'Đang làm' }
  Viet $tt 9 $false $(if ($v.cho) { '#ffb000' } else { '#98a2ad' })
  $script:y += 6
  Viet "$pt%" 30 $true '#4cc9f0'
  $yy = $script:y + [int]$g.Transform.OffsetY
  $nen = New-Object System.Drawing.SolidBrush (Mau '#3a414a'); $g.ResetTransform(); $g.FillRectangle($nen, 16, $yy, $rong, 7)
  $xanh = New-Object System.Drawing.SolidBrush (Mau '#4cc9f0'); $g.FillRectangle($xanh, 16, $yy, [int]($rong * $pt / 100), 7)
  $nen.Dispose(); $xanh.Dispose(); $g.TranslateTransform(0, $f.AutoScrollPosition.Y)
  $script:y += 16
  Viet "Xong $xong / $($buoc.Count) bước · còn $($buoc.Count - $xong)" 9 $false '#98a2ad'
  foreach ($nhom in @(@('xong', 'Đã xong', '✓', '#7d8793'), @('dang', 'Đang làm', '▶', '#4cc9f0'), @('cho', 'Sắp làm', '○', '#dfe5ec'))) {
    $l = @($buoc | Where-Object tt -eq $nhom[0])
    if (-not $l.Count) { continue }
    $script:y += 10
    Viet $nhom[1] 8.5 $true '#98a2ad'
    foreach ($b in $l) {
      $dau = $script:y
      Viet $nhom[2] 10 $false $nhom[3] 16 0
      $script:y = $dau
      Viet $b.ten 10.5 ($nhom[0] -eq 'dang') $(if ($nhom[0] -eq 'xong') { '#7d8793' } else { '#dfe5ec' }) 40 7
    }
  }
  $script:y += 14
  if ($v.vuaThem) { Viet 'Vừa thêm vào bản vẽ' 8.5 $true '#98a2ad'; Viet $v.vuaThem 9.5 $false '#dfe5ec' }
  $script:y += 6
  $cu = $phut -ge 10 -and $xong -lt $buoc.Count
  Viet ("Cập nhật {0:HH:mm} ({1} phút trước){2}" -f $v.luc, $phut, $(if ($cu) { '. Lâu chưa có tin, có thể đã dừng.' } else { '' })) 8.5 $false $(if ($cu) { '#ffb000' } else { '#7d8793' })
  if ($script:ds.Count -gt 1) {
    $script:y += 10
    Viet 'Việc khác' 8.5 $true '#98a2ad'
    foreach ($k in $script:ds[1..([math]::Min(4, $script:ds.Count - 1))]) {
      $n = @($k.buoc).Count; $x = @($k.buoc | Where-Object tt -eq 'xong').Count
      Viet "$($k.viec): $x/$n bước" 9 $false '#98a2ad'
    }
  }
  $f.AutoScrollMinSize = New-Object System.Drawing.Size(0, ($script:y + 10))
})
$f.Add_Resize({ $f.Invalidate() })
$f.Add_Scroll({ $f.Invalidate() })
$f.Add_MouseWheel({ $f.Invalidate() })
$dongHo = New-Object System.Windows.Forms.Timer
$dongHo.Interval = 3000
$dongHo.Add_Tick({ $script:ds = @(Doc-Viec); $f.Invalidate() })
$script:ds = @(Doc-Viec)
$dongHo.Start()
$bam = New-Object System.Windows.Forms.Timer
$bam.Interval = 400
$bam.Add_Tick({ Bam-Cad })
$f.Add_Shown({ Bam-Cad; if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::SetForegroundWindow($acad) }; $bam.Start() })
$tim = New-Object System.Windows.Forms.Timer
$tim.Interval = 30000
$tim.Add_Tick({ $script:noi = @(Tim-ThuMuc) })
$tim.Start()
[System.Windows.Forms.Application]::Run($f)
} catch {
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show("Bảng tiến độ bị lỗi, chụp hộp này gửi Claude:`r`n$($_ | Out-String)")
}

# Bảng Bộ Tool AutoCAD: tab Tool (bấm để chạy lệnh), tab Tiến độ (đọc viec\*.json) và tab Chat (chat.ps1).
param([switch]$KiemTra, [long]$Cua = 0)
$ErrorActionPreference = 'Stop'
$goc = Split-Path -Parent $MyInvocation.MyCommand.Path
# Trạng thái nằm ở thư mục _bang-tien-do\viec, đặt ở gốc ổ đĩa hoặc trong một thư mục cấp 1.
function Tim-ThuMuc {
  foreach ($o in [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }) {
    $g = $o.RootDirectory.FullName
    foreach ($d in @($g) + @(Get-ChildItem $g -Directory -ErrorAction SilentlyContinue | ForEach-Object FullName)) {
      foreach ($con in '_claude\bang-tien-do\viec', '_bang-tien-do\viec') {
        $p = Join-Path $d $con
        if (Test-Path $p -ErrorAction SilentlyContinue) { $p }
      }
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
$khoa = New-Object System.Threading.Mutex($true, 'BoToolCAD-Bang2', [ref]$moi)
$goiMo = New-Object System.Threading.EventWaitHandle($false, 'AutoReset', 'BoToolCAD-Mo')
if (-not $moi) { [void]$goiMo.Set(); return }   # bảng đang chạy: nhắn nó mở ra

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
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, string l);
[DllImport("winmm.dll", CharSet=CharSet.Unicode)] public static extern int mciSendString(string c, System.Text.StringBuilder r, int n, IntPtr h);
"@
[void][BT.Win]::SetProcessDPIAware()   # không để Windows phóng ảnh cửa sổ (chữ mờ)
$man = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero)
$script:tl = $man.DpiX / 96; $man.Dispose()   # tỉ lệ màn hình; mọi toạ độ trong bảng tính theo 100%
$acad = [IntPtr]$Cua
if (-not [BT.Win]::IsWindow($acad)) {
  $p = Get-Process acad -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  $acad = if ($p) { $p.MainWindowHandle } else { [IntPtr]::Zero }
}
[uint32]$acadPid = 0
if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::GetWindowThreadProcessId($acad, [ref]$acadPid) }
function Mau($h) { [System.Drawing.ColorTranslator]::FromHtml($h) }
# phông của web kiến trúc: Playfair Display (chữ to), Montserrat (nội dung); thiếu file thì dùng Segoe UI
$script:phong = @{}
foreach ($t in @(@('thuong', 'Montserrat-400'), @('dam', 'Montserrat-600'), @('tieude', 'PlayfairDisplay-400'))) {
  try {
    $kho = New-Object System.Drawing.Text.PrivateFontCollection
    $kho.AddFontFile((Join-Path $goc "fonts\$($t[1]).ttf"))
    $script:phong[$t[0]] = @{ kho = $kho; ho = $kho.Families[0] }
  } catch { }
}
function Chu($co, $dam) {
  $px = [single]($co * 96 / 72)
  $dv = [System.Drawing.GraphicsUnit]::Pixel
  $p = $script:phong[$(if ($co -ge 13) { 'tieude' } elseif ($dam) { 'dam' } else { 'thuong' })]
  if (-not $p) { return New-Object System.Drawing.Font('Segoe UI', $px, [System.Drawing.FontStyle]::Regular, $dv) }
  foreach ($k in 'Regular', 'Bold') {
    if ($p.ho.IsStyleAvailable([System.Drawing.FontStyle]$k)) { return New-Object System.Drawing.Font($p.ho, $px, [System.Drawing.FontStyle]$k, $dv) }
  }
}

# danh sách tool: tên tiếng Việt ở tools.json; tool mới chưa có trong đó vẫn hiện bằng tên lệnh
function Nap-Tool {
  $script:tool = @()
  try { $script:tool = @(Get-Content (Join-Path $goc 'tools.json') -Raw -Encoding UTF8 | ConvertFrom-Json | ForEach-Object { $_ }) } catch { }
  foreach ($l in @(Get-ChildItem (Join-Path $goc '..\tools') -Filter *.lsp -ErrorAction SilentlyContinue)) {
    if ($l.BaseName -ne 'TienDo' -and -not ($script:tool | Where-Object { $_.lenh -eq $l.BaseName })) {
      $script:tool += [pscustomobject]@{ lenh = $l.BaseName.ToUpper(); nhom = 'KHÁC'; ten = $l.BaseName; mota = ''; icon = '•' }
    }
  }
  $script:tool += @(Doc-Nut)   # nút lưu từ tab Chat
}
$ban = ''
try { $ban = @(Get-Content (Join-Path $goc '..\capnhat.txt'))[0] } catch { }

$f = New-Object System.Windows.Forms.Form
$f.Text = 'BoToolCAD'
$f.FormBorderStyle = 'SizableToolWindow'
$f.TopMost = $true
$f.StartPosition = 'Manual'
$f.BackColor = Mau '#ffffff'
$f.Size = New-Object System.Drawing.Size([int](360 * $script:tl), [int](760 * $script:tl))
$f.Location = New-Object System.Drawing.Point(60, 170)
$f.AutoScroll = $true
$f.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'Instance,NonPublic').SetValue($f, $true, $null)

# bám mép trái cửa sổ AutoCAD; nhớ khoảng lệch (ngang, dọc) và cỡ mà người dùng kéo
$luu = Join-Path $env:APPDATA 'BoToolCAD'
[void](New-Item -ItemType Directory -Force $luu)
$viTri = Join-Path $luu 'bang-vitri.txt'
$script:lech = @(60, 190, 360, 760)
if (Test-Path $viTri) { $p = @((Get-Content $viTri) -split ',' | ForEach-Object { [int]$_ }); if ($p.Count -eq 4) { $script:lech = $p } }
$script:dangKeo = $false
function Khung-Cad { $r = New-Object BT.Win+RECT; [void][BT.Win]::GetWindowRect($acad, [ref]$r); $r }
function Bam-Cad {
  if ($acad -eq [IntPtr]::Zero -or $script:dangKeo) { return }
  if (-not [BT.Win]::IsWindow($acad)) { $script:thoat = $true; $f.Close(); return }   # AutoCAD đã tắt
  [uint32]$truoc = 0
  [void][BT.Win]::GetWindowThreadProcessId([BT.Win]::GetForegroundWindow(), [ref]$truoc)
  $hien = -not [BT.Win]::IsIconic($acad) -and ($truoc -eq $acadPid -or $truoc -eq $PID)
  $cua = if ($script:thuNho) { $nho } else { $f }
  [void][BT.Win]::ShowWindow($cua.Handle, $(if ($hien) { 8 } else { 0 }))   # 8 = hiện mà không giành chuột phím
  if (-not $hien) { return }
  $r = Khung-Cad
  $t = $script:tl
  if ($script:thuNho) {
    $cho = New-Object System.Drawing.Point([int]($r.L + $script:lech[0] * $t), [int]($r.T + $script:lech[1] * $t))
    if ($nho.Location -ne $cho) { $nho.Location = $cho }
    return
  }
  $cao = [int][math]::Min($script:lech[3] * $t, [math]::Max(240, $r.B - $r.T - $script:lech[1] * $t - 60))
  $moiKhung = New-Object System.Drawing.Rectangle([int]($r.L + $script:lech[0] * $t), [int]($r.T + $script:lech[1] * $t), [int]($script:lech[2] * $t), $cao)
  if ($f.Bounds -ne $moiKhung) { $f.Bounds = $moiKhung }
}
# bấm X thì thu thành nút nhỏ "Bộ Tool" tại chỗ, bấm nút đó mở lại
$script:thuNho = $false
$script:thoat = $false
$nho = New-Object System.Windows.Forms.Form
$nho.FormBorderStyle = 'None'; $nho.TopMost = $true; $nho.ShowInTaskbar = $false; $nho.StartPosition = 'Manual'
$nho.MinimumSize = New-Object System.Drawing.Size(1, 1)
$nho.Size = New-Object System.Drawing.Size([int](96 * $script:tl), [int](34 * $script:tl))
$nho.BackColor = Mau '#0b63ce'
$nhan = New-Object System.Windows.Forms.Label
$nhan.Text = 'Bộ Tool'; $nhan.Dock = 'Fill'; $nhan.TextAlign = 'MiddleCenter'; $nhan.Cursor = 'Hand'
$nhan.ForeColor = Mau '#ffffff'; $nhan.Font = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
$nho.Controls.Add($nhan)
function Thu-Bang {
  if ($script:chat.thu) { try { [void](Tat-Mic) } catch { } }   # đang thu thì bỏ
  $script:thuNho = $true; $f.Hide(); $nho.Show(); Bam-Cad
  [void][BT.Win]::SetForegroundWindow($acad)
}
function Mo-Bang { $script:thuNho = $false; $nho.Hide(); $f.Show(); Bam-Cad; $f.Invalidate() }
$nhan.Add_Click({ Mo-Bang })
$f.Add_FormClosing({
  param($s, $e)
  if (-not $script:thoat -and $acad -ne [IntPtr]::Zero -and $e.CloseReason -eq 'UserClosing') { $e.Cancel = $true; Thu-Bang }
})
$f.Add_ResizeBegin({ $script:dangKeo = $true })
$f.Add_ResizeEnd({
  $script:dangKeo = $false
  if ($acad -ne [IntPtr]::Zero) { $r = Khung-Cad; $b = $f.Bounds
    $t = $script:tl; $script:lech = @([int](($b.X - $r.L) / $t), [int](($b.Y - $r.T) / $t), [int]($b.Width / $t), [int]($b.Height / $t))
    Set-Content $viTri ($script:lech -join ',') }
})

function Chay-Lenh($lenh) {
  try {
    $app = [Runtime.InteropServices.Marshal]::GetActiveObject('AutoCAD.Application')
    $chuoi = "$([char]27)$([char]27)$lenh "
    try { $app.ActiveDocument.PostCommand($chuoi) } catch { $app.ActiveDocument.SendCommand($chuoi) }
    if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::SetForegroundWindow($acad) }
  } catch { [void][System.Windows.Forms.MessageBox]::Show("AutoCAD đang bận, đóng hộp thoại đang mở rồi bấm lại.") }
}

$tim_o = New-Object System.Windows.Forms.TextBox
$tim_o.BorderStyle = 'None'
$tim_o.BackColor = Mau '#f1f3f4'
$tim_o.Font = New-Object System.Drawing.Font('Segoe UI', 10)
$f.Controls.Add($tim_o)
$tim_o.Add_HandleCreated({ [void][BT.Win]::SendMessage($tim_o.Handle, 0x1501, [IntPtr]1, 'Tìm tool...') })
$tim_o.Add_TextChanged({ $f.Invalidate() })

$script:tab = 'tool'
. (Join-Path $goc 'chat.ps1')
Nap-Tool
$script:vung = @()
$script:ds = @()
$f.Add_Paint({
  param($s, $e)
  $g = $e.Graphics
  $g.TranslateTransform(0, $f.AutoScrollPosition.Y)
  $g.ScaleTransform($script:tl, $script:tl)
  $toanBo = $f.ClientSize.Width / $script:tl
  $rong = $toanBo - 32
  $script:y = 14
  $script:vung = @()
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
  function Viet($t, $coChu, $dam, $mau, $x = 16, $sau = 4) {
    $font = Chu $coChu $dam
    if ($t -ceq '✓' -or $t -ceq '○') { $font.Dispose(); $font = New-Object System.Drawing.Font('Segoe UI Symbol', [single]($coChu * 96 / 72), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel) }   # Montserrat không có 2 dấu này
    $rongChu = [int]($rong - ($x - 16))
    $h = [int][math]::Ceiling($g.MeasureString([string]$t, $font, $rongChu).Height)
    $but = New-Object System.Drawing.SolidBrush (Mau $mau)
    $g.DrawString([string]$t, $font, $but, (New-Object System.Drawing.RectangleF($x, $script:y, $rongChu, ($h + 2))))
    $but.Dispose()
    $script:y += $h + $sau
    $font.Dispose()
  }
  function Cao($t, $coChu, $dam, $x) {
    $font = Chu $coChu $dam
    $h = [int][math]::Ceiling($g.MeasureString([string]$t, $font, [int]($rong - ($x - 16))).Height)
    $font.Dispose(); $h
  }
  function To($mau, $x, $y, $w, $h) {
    $but = New-Object System.Drawing.SolidBrush (Mau $mau)
    $g.FillRectangle($but, $x, $y, $w, $h); $but.Dispose()
  }
  function Bo($mau, $x, $y, $w, $h, $bk) {
    $d = 2 * $bk
    $duong = New-Object System.Drawing.Drawing2D.GraphicsPath
    $duong.AddArc($x, $y, $d, $d, 180, 90); $duong.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $duong.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $duong.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $duong.CloseFigure()
    $but = New-Object System.Drawing.SolidBrush (Mau $mau)
    $g.SmoothingMode = 'AntiAlias'; $g.FillPath($but, $duong); $but.Dispose(); $duong.Dispose()
  }
  function Vung($x, $y, $w, $h, $viec) { $script:vung += , @((New-Object System.Drawing.RectangleF($x, $y, $w, $h)), $viec) }

  Viet 'Bộ Tool AutoCAD' 18 $false '#111111' 16 10
  Bo '#f1f3f4' 16 $script:y $rong 36 9
  $nua = ($rong - 6) / 3
  $i = 0
  foreach ($th in @(@('tool', 'Tool'), @('td', 'Tiến độ'), @('chat', 'Chat'))) {
    $xTab = 19 + $i * $nua
    if ($script:tab -eq $th[0]) { Bo '#ffffff' $xTab ($script:y + 3) $nua 30 7 }
    $yGiu = $script:y; $script:y += 9
    Viet $th[1] 10 $true $(if ($script:tab -eq $th[0]) { '#111111' } else { '#5f6368' }) ($xTab + $nua / 2 - $(if ($i -eq 1) { 28 } else { 16 })) 0
    $script:y = $yGiu
    Vung $xTab $script:y $nua 36 "tab:$($th[0])"
    $i++
  }
  $script:y += 46

  if ($script:tab -eq 'tool') {
    Bo '#f1f3f4' 16 $script:y $rong 36 9
    $cho = New-Object System.Drawing.Point([int](28 * $script:tl), [int](($script:y + 9) * $script:tl + $f.AutoScrollPosition.Y))
    if ($tim_o.Location -ne $cho) { $tim_o.Location = $cho }
    $tim_o.Width = [int](($rong - 24) * $script:tl)
    $script:y += 40
    $loc = $tim_o.Text.Trim()
    $ds = @($script:tool | Where-Object { -not $loc -or "$($_.ten) $($_.mota) $($_.lenh)".IndexOf($loc, [StringComparison]::CurrentCultureIgnoreCase) -ge 0 })
    $nhom = ''
    foreach ($t in $ds) {
      if ($t.nhom -ne $nhom) { $nhom = $t.nhom; $script:y += 14; Viet $nhom 8.5 $true '#80868b' 16 2 }
      $dau = $script:y
      $cao = (Cao $t.ten 11 $true 68) + 22
      if ($t.mota) { $cao += (Cao $t.mota 9.5 $false 68) + 2 }
      $cao = [math]::Max($cao, 60)
      Bo '#eef5fd' 16 ($dau + 11) 40 40 9
      $script:y = $dau + 22; Viet $t.icon 11 $true '#0b63ce' 26 0
      $script:y = $dau + 11; Viet $t.ten 11 $true '#111111' 68 2
      if ($t.mota) { Viet $t.mota 9.5 $false '#5f6368' 68 0 }
      $script:y = $dau + $cao
      To '#eceff1' 16 $script:y $rong 1
      Vung 16 $dau $rong $cao "lenh:$($t.lenh)"
    }
    $day = $f.ClientSize.Height / $script:tl - 56
    $script:y = [math]::Max($script:y + 20, $(if ($loc) { $script:y + 20 } else { $day }))
    To '#e5e7eb' 0 $script:y $toanBo 1
    Bo '#0b63ce' ($toanBo - 116) ($script:y + 11) 100 32 16
    $yChan = $script:y
    $script:y = $yChan + 18; Viet "Bản $ban" 9 $false '#80868b' 16 0
    $script:y = $yChan + 19; Viet 'Cập nhật' 9.5 $true '#ffffff' ($toanBo - 99) 0
    Vung ($toanBo - 116) ($yChan + 11) 100 32 'lenh:BTCAPNHAT'
    $f.AutoScrollMinSize = New-Object System.Drawing.Size(0, [int](($yChan + 54) * $script:tl))
    return
  }
  if ($script:tab -eq 'chat') { Ve-Chat; return }
  $script:y += 6
  if (-not $script:ds.Count) { Viet 'Chưa có việc nào được ghi.' 11 $false '#111111'; return }
  $v = $script:ds[0]
  $buoc = @($v.buoc)
  $xong = @($buoc | Where-Object tt -eq 'xong').Count
  $pt = if ($buoc.Count) { [int][math]::Floor(100 * $xong / $buoc.Count) } else { 0 }
  $phut = [int]((Get-Date) - $v.luc).TotalMinutes
  Viet 'VIỆC ĐANG LÀM' 8.5 $false '#80868b' 16 2
  Viet $v.viec 16 $false '#111111' 16 4
  if ($v.mota) { Viet $v.mota 9.5 $false '#5f6368' 16 8 }
  if ($v.tep) { Viet 'TỆP ĐANG LÀM' 8.5 $true '#80868b' 16 2; Viet $v.tep 10 $true '#111111' }
  if ($v.cho) { Viet "Đang chờ bạn: $($v.cho)" 9.5 $true '#a15c00' }
  $script:y += 4
  $dau = $script:y
  $font = Chu 24 $false
  $rongSo = [int]$g.MeasureString("$pt%", $font).Width
  $font.Dispose()
  Viet "$pt%" 24 $false '#111111' 16 0
  $duoi = $script:y
  $script:y = $dau + 14
  $con = if ($xong -lt $buoc.Count -and $v.conLaiPhut) { " · còn khoảng $($v.conLaiPhut) phút (ước tính)" } else { '' }
  Viet "xong $xong / $($buoc.Count) bước$con" 9.5 $false '#5f6368' (22 + $rongSo) 0
  $script:y = [math]::Max($duoi, $script:y) + 6
  To '#eceff1' 16 $script:y $rong 6
  To '#0b63ce' 16 $script:y ([int]($rong * $pt / 100)) 6
  $script:y += 20
  To '#e5e7eb' 0 $script:y $toanBo 1
  $script:y += 4
  foreach ($nhom in @(@('xong', 'ĐÃ XONG', '✓', '#1a7f37'), @('dang', 'ĐANG LÀM', '▶', '#0b63ce'), @('cho', 'SẮP LÀM', '○', '#9aa0a6'))) {
    $l = @($buoc | Where-Object tt -eq $nhom[0])
    if (-not $l.Count) { continue }
    $script:y += 12
    Viet $nhom[1] 8.5 $true '#80868b' 16 4
    foreach ($b in $l) {
      if ($nhom[0] -eq 'dang') {
        $hNen = (Cao $b.ten 11 $true 40) + 16
        if ($b.ghi) { $hNen += (Cao $b.ghi 9.5 $false 40) + 2 }
        To '#eef5fd' 0 $script:y $toanBo $hNen
      }
      $script:y += 7
      $dau = $script:y
      Viet $nhom[2] 10 $false $nhom[3] 16 0
      $script:y = $dau
      Viet $b.ten 11 $true '#111111' 40 2
      if ($b.ghi) { Viet $b.ghi 9.5 $false '#5f6368' 40 0 }
      $script:y += 7
    }
  }
  $script:y += 10
  To '#e5e7eb' 0 $script:y $toanBo 1
  $script:y += 10
  if ($v.vuaThem) { Viet 'Vừa thêm vào bản vẽ' 8.5 $true '#80868b' 16 2; Viet $v.vuaThem 9.5 $false '#111111' 16 8 }
  $cu = $phut -ge 10 -and $xong -lt $buoc.Count -and -not $v.cho
  Viet ("Cập nhật {0:HH:mm} ({1} phút trước){2}" -f $v.luc, $phut, $(if ($cu) { '. Lâu chưa có tin, có thể đã dừng.' } else { '' })) 8.5 $false $(if ($cu) { '#a15c00' } else { '#80868b' })
  if ($script:ds.Count -gt 1) {
    $script:y += 10
    Viet 'VIỆC KHÁC' 8.5 $true '#80868b'
    foreach ($k in $script:ds[1..([math]::Min(4, $script:ds.Count - 1))]) {
      $n = @($k.buoc).Count; $x = @($k.buoc | Where-Object tt -eq 'xong').Count
      Viet "$($k.viec): xong $x/$n bước" 9 $false '#5f6368'
    }
  }
  $f.AutoScrollMinSize = New-Object System.Drawing.Size(0, [int](($script:y + 10) * $script:tl))
})
$f.Add_MouseClick({
  param($s, $e)
  $diem = New-Object System.Drawing.PointF(($e.X / $script:tl), (($e.Y - $f.AutoScrollPosition.Y) / $script:tl))
  foreach ($v in $script:vung) {
    if (-not $v[0].Contains($diem)) { continue }
    $loai, $gt = $v[1] -split ':', 2
    if ($loai -eq 'tab') { $script:tab = $gt; $tim_o.Visible = ($gt -eq 'tool'); if ($gt -ne 'chat') { $chat_o.Visible = $false; $khoa_o.Visible = $false }; $f.AutoScrollPosition = New-Object System.Drawing.Point(0, 0); $f.Invalidate() }
    elseif ($loai -eq 'chat') { Lam-Chat $gt }
    elseif ($gt -like 'nut|*') { Chay-Nut $gt.Substring(4) }
    else { Chay-Lenh $gt }
    break
  }
})
$f.Add_Resize({ $f.Invalidate() })
$f.Add_Scroll({ $f.Invalidate() })
$f.Add_MouseWheel({ $f.Invalidate() })
$dongHo = New-Object System.Windows.Forms.Timer
$dongHo.Interval = 3000
$tep = $PSCommandPath
$script:moc = (Get-Item $tep).LastWriteTimeUtc
$dongHo.Add_Tick({
  $script:ds = @(Doc-Viec); $f.Invalidate()
  $nay = (Get-Item $tep -ErrorAction SilentlyContinue).LastWriteTimeUtc
  if ($nay -and $nay -ne $script:moc -and -not $script:chat.thu -and -not $script:chat.task) {   # vừa cập nhật: mở bản mới
    $khoa.ReleaseMutex(); $khoa.Dispose()
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -STA -ExecutionPolicy RemoteSigned -File `"$tep`" -Cua $([long]$acad)"
    $script:thoat = $true; $f.Close()
  }
})
$script:ds = @(Doc-Viec)
# đang có việc chạy thì mở tab Tiến độ, không thì tab Tool
if ($script:ds.Count -and ((Get-Date) - $script:ds[0].luc).TotalMinutes -lt 10 -and @($script:ds[0].buoc | Where-Object tt -ne 'xong').Count) { $script:tab = 'td'; $tim_o.Visible = $false }
$dongHo.Start()
$bam = New-Object System.Windows.Forms.Timer
$bam.Interval = 400
$bam.Add_Tick({ if ($goiMo.WaitOne(0)) { Mo-Bang }; Bam-Cad; Kiem-Chat })
$f.Add_Shown({ Bam-Cad; if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::SetForegroundWindow($acad) }; $bam.Start() })
$tim = New-Object System.Windows.Forms.Timer
$tim.Interval = 30000
$tim.Add_Tick({ $script:noi = @(Tim-ThuMuc) })
$tim.Start()
[System.Windows.Forms.Application]::Run($f)
} catch {
  Add-Type -AssemblyName System.Windows.Forms
  [void][System.Windows.Forms.MessageBox]::Show("Bảng BoToolCAD bị lỗi, chụp hộp này gửi Claude:`r`n$($_ | Out-String)")
}

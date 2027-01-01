# Tab Chat: nhắn hoặc nói (mic) với Gemini, xem lệnh rồi bấm Chạy. bang.ps1 nạp file này.
$script:khoaTep = Join-Path $luu 'gemini-khoa.txt'   # khóa mã hóa theo tài khoản Windows, không nằm trong kho
$script:nutThu = Join-Path $luu 'nut'
$script:chat = @{ ban = $null; tra = $null; loi = ''; thu = $false; kemMan = $false; anh = $null; task = $null; wc = $null; than = $null; ds = @(); i = 0; truoc = '' }
$CHI_DAN = @"
Bạn là trợ lý AutoCAD 2021. Người dùng nhắn hoặc nói tiếng Việt. Trả về DUY NHẤT JSON:
{"nghe":"lời người dùng nói nếu có âm thanh, không thì rỗng","traloi":"1-3 câu tiếng Việt: sẽ làm gì","ten":"tên nút ngắn tiếng Việt","lisp":"mã AutoLISP, rỗng nếu chỉ hỏi đáp"}
Quy tắc mã: không xóa file, không lưu hay đóng bản vẽ, không gọi chương trình ngoài, không dùng eval, read, load.
Cần người dùng chọn đối tượng thì dùng (ssget). Lệnh AutoCAD viết dạng (command "_.LINE" ...).
Không chắc thì để lisp rỗng và hỏi lại trong traloi.
"@
# hàm đụng tới tệp, hệ thống, mạng: không cho chạy
$CAM = 'startapp|vl-file-(delete|rename|copy)|\(\s*open[\s)]|vlax-(get-or-)?create-object|vlax-get-object|vlax-import|vl-registry|vl-mkdir|vl-arx|arxload|acet-|dos_|\(\s*(eval|read|load|vl-load-all)[\s)]|vla-(save|saveas|close|quit|sendcommand)|''(save|saveas|close|quit|sendcommand)(?![\w-])|\((command|command-s|vl-cmdf)\s+"[-_.]*(QUIT|EXIT|SHELL|SH|SAVE|SAVEAS|QSAVE|CLOSE)"'
$CHU_Y = 'entdel|vla-delete|_?\.?(ERASE|PURGE|EXPLODE|OVERKILL)["\s]|_?\.?-PURGE'

function Co-Khoa { Test-Path $script:khoaTep }
function Luu-Khoa($k) { ConvertTo-SecureString $k -AsPlainText -Force | ConvertFrom-SecureString | Set-Content $script:khoaTep }
function Lay-Khoa {
  $s = ConvertTo-SecureString (Get-Content $script:khoaTep | Select-Object -First 1)
  (New-Object System.Net.NetworkCredential('', $s)).Password
}

function Mci($l) {
  $loi = [BT.Win]::mciSendString($l, $null, 0, [IntPtr]::Zero)
  if ($loi) { throw "Mic lỗi ($loi). Kiểm tra micro và quyền micro trong Windows." }
}
function Bat-Mic {
  Mci 'open new type waveaudio alias btmic'
  Mci 'set btmic bitspersample 16 channels 1 samplespersec 16000 bytespersec 32000 alignment 2'
  Mci 'record btmic'
  $script:chat.thu = $true; $script:chat.loi = ''
}
function Tat-Mic {   # trả về đường dẫn file wav vừa thu
  $wav = Join-Path $env:TEMP 'btmic.wav'
  $script:chat.thu = $false
  try { Mci 'stop btmic'; Mci "save btmic `"$wav`"" } finally { [void][BT.Win]::mciSendString('close btmic', $null, 0, [IntPtr]::Zero) }
  $wav
}

function Nen-Anh($bmp) {   # JPEG, cạnh dài tối đa 1600
  $t = [math]::Min(1.0, 1600 / [math]::Max($bmp.Width, $bmp.Height))
  $nho = New-Object System.Drawing.Bitmap($bmp, [int]($bmp.Width * $t), [int]($bmp.Height * $t))
  $ms = New-Object IO.MemoryStream
  $nho.Save($ms, [System.Drawing.Imaging.ImageFormat]::Jpeg); $nho.Dispose()
  , $ms.ToArray()
}
function Chup-Cad {
  $f.Opacity = 0; Start-Sleep -Milliseconds 150
  try {
    $r = Khung-Cad
    $bmp = New-Object System.Drawing.Bitmap(($r.R - $r.L), ($r.B - $r.T))
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.CopyFromScreen($r.L, $r.T, 0, 0, $bmp.Size); $g.Dispose()
    $b = Nen-Anh $bmp; $bmp.Dispose(); , $b
  } finally { $f.Opacity = 1 }
}

function Tao-Than($chu, $wav, $anh, $truoc) {
  $phan = @()
  if ($truoc) { $phan += @{ text = "Lượt trước (để hiểu câu nối tiếp): $truoc" } }
  if ($chu) { $phan += @{ text = $chu } }
  if ($wav) { $phan += @{ inline_data = @{ mime_type = 'audio/wav'; data = [Convert]::ToBase64String([IO.File]::ReadAllBytes($wav)) } } }
  if ($anh) { $phan += @{ inline_data = @{ mime_type = 'image/jpeg'; data = [Convert]::ToBase64String($anh) } } }
  ConvertTo-Json -Depth 8 -Compress @{
    system_instruction = @{ parts = @(@{ text = $CHI_DAN }) }
    contents = @(@{ role = 'user'; parts = @($phan) })
    generationConfig = @{ responseMimeType = 'application/json' }
  }
}
function Doc-TraLoi($json) {
  $r = $json | ConvertFrom-Json
  $t = (@($r.candidates[0].content.parts) | Where-Object { $_.text -and -not $_.thought } | ForEach-Object text) -join ''
  if (-not $t) { throw 'Gemini không trả lời, thử nói lại.' }
  $t = $t -replace '^\s*```(json)?', '' -replace '```\s*$', ''
  $t | ConvertFrom-Json
}

function Goi-Mang {
  $c = $script:chat
  $wc = New-Object System.Net.WebClient
  $wc.Headers['Content-Type'] = 'application/json; charset=utf-8'
  $wc.Headers['x-goog-api-key'] = Lay-Khoa
  $url = "https://generativelanguage.googleapis.com/v1beta/models/$($c.ds[$c.i]):generateContent"
  $c.wc = $wc
  $c.task = $wc.UploadDataTaskAsync([Uri]$url, 'POST', [Text.Encoding]::UTF8.GetBytes($c.than))
}
function Gui-Chat($chu, $wav) {
  $c = $script:chat
  if ($c.task) { return }
  $chu = "$chu".Trim()
  if (-not $chu -and -not $wav -and -not $c.anh -and -not $c.kemMan) { return }
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $anh = if ($c.anh) { , $c.anh } elseif ($c.kemMan) { , (Chup-Cad) } else { $null }
    $c.ban = @{ chu = $(if ($chu) { $chu } elseif ($wav) { '(đang nghe giọng nói)' } else { '(gửi ảnh)' }); anh = [bool]$anh }
    $c.tra = $null; $c.loi = ''
    $c.than = Tao-Than $chu $wav $anh $c.truoc
    $rieng = Join-Path $luu 'gemini-model.txt'
    $c.ds = @(if (Test-Path $rieng) { (Get-Content $rieng | Select-Object -First 1).Trim() }) + @('gemini-flash-latest', 'gemini-3.8-flash', 'gemini-3.5-flash-lite')
    $c.i = 0; $c.anh = $null; $c.kemMan = $false
    Goi-Mang
  } catch { $c.task = $null; $c.loi = "$($_.Exception.Message)" }
}
function Kiem-Chat {   # đồng hồ gọi: có câu trả lời chưa
  $c = $script:chat
  if (-not $c.task -or -not $c.task.IsCompleted) { return }
  $task = $c.task; $c.task = $null
  try {
    if ($task.IsFaulted) {
      $e = $task.Exception.GetBaseException()
      $ma = if ($e -is [Net.WebException] -and $e.Response) { [int]$e.Response.StatusCode } else { 0 }
      if ($ma -eq 404 -and $c.i -lt $c.ds.Count - 1) { $c.i++; Goi-Mang; return }
      $c.loi = switch ($ma) {
        429 { 'Hết hạn mức miễn phí lúc này, đợi một lát rồi gửi lại.' }
        { $_ -in 400, 401, 403 } { 'Google từ chối (khóa sai hoặc bị tắt). Bấm "Đổi khóa" rồi dán lại.' }
        default { "Không gọi được Gemini: $($e.Message)" }
      }
    } else {
      $c.tra = Doc-TraLoi ([Text.Encoding]::UTF8.GetString($task.Result))
      if ($c.tra.nghe) { $c.ban.chu = $c.tra.nghe }
      $c.truoc = "người dùng: $($c.ban.chu) | bạn: $($c.tra.traloi) | mã: $($c.tra.lisp)"
    }
  } catch { $c.loi = "Câu trả lời không đọc được, gửi lại. $($_.Exception.Message)" }
  $f.Invalidate()
}

# đổi mọi ký tự ngoài ASCII sang \U+XXXX để AutoCAD đọc đúng tiếng Việt
function Sang-Ascii($s) { [regex]::Replace("$s", '[^\x00-\x7F]', { param($m) '\U+{0:X4}' -f [int][char]$m.Value }) }
function Boc-Lisp($ma) {
  @"
(vl-load-com)
(defun c:BTCHATRUN (/ d r)
  (setq d (vla-get-ActiveDocument (vlax-get-acad-object)))
  (vla-StartUndoMark d)
  (setq r (vl-catch-all-apply '(lambda ()
$(Sang-Ascii $ma)
)))
  (vla-EndUndoMark d)
  (if (vl-catch-all-error-p r) (princ (strcat "\nLoi: " (vl-catch-all-error-message r))))
  (princ))
(princ)
"@
}
function Chay-Ma($ma) {
  if ($ma -match $CAM) { [void][System.Windows.Forms.MessageBox]::Show("Lệnh này đụng tới tệp hoặc hệ thống nên không chạy:`r`n$($Matches[0])"); return }
  $tep = Join-Path $goc 'btchat.lsp'   # trong ApplicationPlugins nên AutoCAD không hỏi bảo mật
  [IO.File]::WriteAllText($tep, (Boc-Lisp $ma), [Text.Encoding]::ASCII)
  try {
    $app = [Runtime.InteropServices.Marshal]::GetActiveObject('AutoCAD.Application')
    $chuoi = "$([char]27)$([char]27)(load `"$($tep -replace '\\', '/')`") BTCHATRUN "
    try { $app.ActiveDocument.PostCommand($chuoi) } catch { $app.ActiveDocument.SendCommand($chuoi) }
    if ($acad -ne [IntPtr]::Zero) { [void][BT.Win]::SetForegroundWindow($acad) }
  } catch { [void][System.Windows.Forms.MessageBox]::Show("AutoCAD đang bận, đóng hộp thoại đang mở rồi bấm lại.") }
}

# nút tự lưu: mỗi nút một file trong %APPDATA%\BoToolCAD\nut, cập nhật bộ tool không mất
function Doc-Nut {
  @(Get-ChildItem $script:nutThu -Filter *.lsp -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object {
    [pscustomobject]@{ lenh = "nut|$($_.BaseName)"; nhom = 'CỦA TÔI'; ten = $_.BaseName; mota = 'Lưu từ Chat'; icon = '★' } })
}
function Luu-Nut($ten, $ma) {
  [void](New-Item -ItemType Directory -Force $script:nutThu)
  $ten = ("$ten" -replace '[\\/:*?"<>|]', ' ').Trim()
  if (-not $ten) { $ten = 'Nút mới' }
  if ($ten.Length -gt 40) { $ten = $ten.Substring(0, 40).Trim() }
  $goi = $ten; $n = 2
  while (Test-Path -LiteralPath (Join-Path $script:nutThu "$goi.lsp")) { $goi = "$ten $n"; $n++ }
  [IO.File]::WriteAllText((Join-Path $script:nutThu "$goi.lsp"), $ma, [Text.Encoding]::UTF8)
  $goi
}
function Chay-Nut($ten) { Chay-Ma ([IO.File]::ReadAllText((Join-Path $script:nutThu "$ten.lsp"), [Text.Encoding]::UTF8)) }

# ô nhập
$chat_o = New-Object System.Windows.Forms.TextBox
$chat_o.Multiline = $true; $chat_o.BorderStyle = 'None'; $chat_o.BackColor = Mau '#f1f3f4'
$chat_o.Font = New-Object System.Drawing.Font('Segoe UI', 10); $chat_o.Visible = $false
$khoa_o = New-Object System.Windows.Forms.TextBox
$khoa_o.BorderStyle = 'None'; $khoa_o.BackColor = Mau '#f1f3f4'; $khoa_o.UseSystemPasswordChar = $true
$khoa_o.Font = New-Object System.Drawing.Font('Segoe UI', 10); $khoa_o.Visible = $false
$f.Controls.Add($chat_o); $f.Controls.Add($khoa_o)
$chat_o.Add_KeyDown({
  param($s, $e)
  if ($e.KeyCode -eq 'Return' -and -not $e.Shift) { $e.SuppressKeyPress = $true; Lam-Chat 'gui' }
  elseif ($e.Control -and $e.KeyCode -eq 'V' -and [System.Windows.Forms.Clipboard]::ContainsImage()) { $e.SuppressKeyPress = $true; Lam-Chat 'dan' }
})

function Lam-Chat($viec) {
  $c = $script:chat
  try {
    switch ($viec) {
      'mic' { if ($c.thu) { $w = Tat-Mic; Gui-Chat $chat_o.Text $w; $chat_o.Text = '' } elseif (-not $c.task) { Bat-Mic } }
      'gui' { if ($c.thu) { Lam-Chat 'mic' } elseif (-not $c.task) { $t = $chat_o.Text; $chat_o.Text = ''; Gui-Chat $t $null } }
      'man' { $c.kemMan = -not $c.kemMan }
      'dan' { $i = [System.Windows.Forms.Clipboard]::GetImage(); if ($i) { $c.anh = Nen-Anh $i; $i.Dispose(); $c.loi = '' } else { $c.loi = 'Chưa có ảnh trong bộ nhớ tạm.' } }
      'chay' { Chay-Ma $c.tra.lisp }
      'luunut' { $g = Luu-Nut $c.tra.ten $c.tra.lisp; Nap-Tool; $c.loi = "Đã lưu nút `"$g`" ở tab Tool." }
      'bo' { $c.tra = $null; $c.ban = $null; $c.loi = '' }
      'luukhoa' { $k = $khoa_o.Text.Trim(); if ($k) { Luu-Khoa $k; $khoa_o.Text = ''; $c.loi = '' } }
      'doikhoa' { if (Test-Path $script:khoaTep) { Move-Item $script:khoaTep "$($script:khoaTep).cu" -Force }; $c.loi = '' }
      'laykhoa' { Start-Process 'https://aistudio.google.com/apikey' }
    }
  } catch { $c.thu = $false; $c.loi = "$($_.Exception.Message)" }
  $f.Invalidate()
}

# vẽ tab Chat; dùng các hàm Viet, Bo, To, Vung của bang.ps1
function Dat($o, $x, $y, $w, $h) {
  $vung = New-Object System.Drawing.Rectangle([int]($x * $script:tl), [int]($y * $script:tl + $f.AutoScrollPosition.Y), [int]($w * $script:tl), [int]($h * $script:tl))
  if ($o.Bounds -ne $vung) { $o.Bounds = $vung }
}
function Nut($chu, $x, $w, $nen, $mau, $viec) {
  $y0 = $script:y
  if ($nen) { Bo $nen $x $y0 $w 32 16 }
  $font = Chu 10 $true; $rc = $g.MeasureString($chu, $font).Width; $font.Dispose()
  $script:y = $y0 + 7; Viet $chu 10 $true $mau ($x + [math]::Max(0, ($w - $rc) / 2)) 0
  $script:y = $y0
  Vung $x $y0 $w 32 "chat:$viec"
}
function Ve-Chat {
  $c = $script:chat
  if (-not (Co-Khoa)) {
    $chat_o.Visible = $false; $khoa_o.Visible = $true
    $script:y += 8
    Viet 'Dán khóa Gemini một lần' 11 $true '#111111' 16 6
    Viet 'Bấm "Lấy khóa", đăng nhập Google, tạo khóa miễn phí rồi dán vào ô dưới. Khóa được mã hóa và chỉ nằm trên máy này; đừng gửi khóa cho ai.' 9.5 $false '#5f6368' 16 10
    Bo '#f1f3f4' 16 $script:y $rong 36 9
    Dat $khoa_o 28 ($script:y + 9) ($rong - 24) 20
    $script:y += 46
    Nut 'Lưu khóa' 16 100 '#0b63ce' '#ffffff' 'luukhoa'
    Nut 'Lấy khóa' 126 100 '#f1f3f4' '#111111' 'laykhoa'
    $script:y += 44
    if ($c.loi) { Viet $c.loi 9.5 $false '#a15c00' }
    $f.AutoScrollMinSize = New-Object System.Drawing.Size(0, [int](($script:y + 10) * $script:tl))
    return
  }
  $khoa_o.Visible = $false; $chat_o.Visible = $true
  Viet 'Gemini (gói miễn phí) · Google có thể dùng nội dung bạn gửi' 8.5 $false '#80868b' 16 10
  To '#e5e7eb' 0 $script:y $toanBo 1
  $script:y += 12
  if (-not $c.ban) { Viet 'Bấm Mic rồi nói, hoặc gõ việc cần làm. Lệnh chỉ chạy khi bạn bấm Chạy.' 10 $false '#5f6368' }
  else {
    $font = Chu 10 $false; $hC = [int][math]::Ceiling($g.MeasureString($c.ban.chu, $font, [int]($rong - 72)).Height); $font.Dispose()
    $cao = $hC + 20 + $(if ($c.ban.anh) { 22 } else { 0 })
    Bo '#eef5fd' 64 $script:y ($rong - 48) $cao 12
    $y0 = $script:y; $script:y += 10
    Viet $c.ban.chu 10 $false '#111111' 76 2
    if ($c.ban.anh) { Viet 'Có ảnh đính kèm' 9 $false '#5f6368' 76 0 }
    $script:y = $y0 + $cao + 14
  }
  if ($c.task) { Viet 'Đang nghĩ...' 10 $false '#80868b' }
  if ($c.tra) {
    $coMa = [bool]"$($c.tra.lisp)".Trim()
    if ($coMa) { Viet 'Tôi sẽ làm' 10 $true '#111111' 16 2 }
    Viet $c.tra.traloi 10 $false '#5f6368' 16 8
    if ($coMa) {
      $ma = "$($c.tra.lisp)"
      $font = New-Object System.Drawing.Font('Consolas', [single]11, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
      $hM = [int][math]::Ceiling($g.MeasureString($ma, $font, [int]($rong - 20)).Height)
      Bo '#f5f6f7' 16 $script:y $rong ($hM + 16) 8
      $but = New-Object System.Drawing.SolidBrush (Mau '#444444')
      $g.DrawString($ma, $font, $but, (New-Object System.Drawing.RectangleF(26, ($script:y + 8), ($rong - 20), ($hM + 2)))); $but.Dispose(); $font.Dispose()
      $script:y += $hM + 24
      if ($ma -match $CHU_Y) { Viet 'Chú ý: lệnh này có xóa hoặc phá đối tượng trong bản vẽ (Ctrl+Z để lùi).' 9.5 $true '#a15c00' 16 8 }
      if ($ma -match $CAM) { Viet 'Lệnh này đụng tới tệp hoặc hệ thống nên không cho chạy.' 9.5 $true '#a15c00' 16 8 }
      else {
        Nut 'Chạy' 16 72 '#0b63ce' '#ffffff' 'chay'
        Nut 'Lưu thành nút' 96 128 '#f1f3f4' '#111111' 'luunut'
        Nut 'Bỏ' 232 44 $null '#5f6368' 'bo'
        $script:y += 42
      }
    }
  }
  if ($c.loi) { Viet $c.loi 9.5 $false '#a15c00' }
  # khối nhập: nằm đáy bảng, nội dung dài thì đẩy xuống
  $script:y = [math]::Max($script:y + 16, $f.ClientSize.Height / $script:tl - 132)
  To '#e5e7eb' 0 $script:y $toanBo 1
  $script:y += 10
  Bo '#f1f3f4' 16 $script:y $rong 56 12
  Dat $chat_o 28 ($script:y + 8) ($rong - 24) 40
  $script:y += 66
  Nut $(if ($c.thu) { '■ Dừng, gửi' } else { '● Mic' }) 16 96 $(if ($c.thu) { '#c5221f' } else { '#f1f3f4' }) $(if ($c.thu) { '#ffffff' } else { '#c5221f' }) 'mic'
  Nut 'Gửi' ($toanBo - 80) 64 '#0b63ce' '#ffffff' 'gui'
  $y0 = $script:y + 38
  $script:y = $y0
  $chuMan = if ($c.kemMan) { '✓ Kèm màn hình' } else { 'Gửi kèm màn hình' }
  Viet $chuMan 9.5 $true '#0b63ce' 16 0
  Vung 16 $y0 130 20 'chat:man'
  $script:y = $y0; Viet $(if ($c.anh) { '✓ Đã dán ảnh' } else { 'Dán ảnh' }) 9.5 $true '#0b63ce' 156 0
  Vung 156 $y0 100 20 'chat:dan'
  $script:y = $y0; Viet 'Đổi khóa' 9.5 $false '#80868b' ($toanBo - 76) 0
  Vung ($toanBo - 76) $y0 64 20 'chat:doikhoa'
  $f.AutoScrollMinSize = New-Object System.Drawing.Size(0, [int](($y0 + 30) * $script:tl))
}

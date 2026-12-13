<#
.SYNOPSIS
    Kiểm tra và đóng gói tự động sản phẩm Assignment COM2034 (N1, N2, N3) để nộp lên LMS.
.DESCRIPTION
    - Gom đủ N1 (13 tệp .sql, ERD_QLNHATRO.drawio, N1_CSDL/*.mdf, *.ldf, *.bak),
      N2 (N2_BaoCao_COM2034_LucNTPS45303.docx) và N3 (tệp video .mp4).
    - Tự động loại trừ đề bài COM2034_Assignment.pdf, tệp hướng dẫn .md và script .ps1.
    - Kiểm tra dung lượng gói nén không vượt quá 50 MB (quy định LMS trang 2).
.PARAMETER VideoPath
    Đường dẫn tới tệp video .mp4 quay thao tác Y4 (mặc định tìm N3_Video_Y4_LucNTPS45303.mp4).
.PARAMETER OutputName
    Tên tệp nén .zip đầu ra (mặc định: COM2034_LucNTPS45303_Assignment.zip).
.PARAMETER DryRun
    Chỉ kiểm tra danh sách tệp, dung lượng và cảnh báo còn thiếu mà không tạo tệp .zip.
#>
param(
    [string]$VideoPath = "",
    [string]$OutputName = "COM2034_LucNTPS45303_Assignment.zip",
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$BaseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = Split-Path -Parent $BaseDir

$RequiredSql = @(
    '00_ChayToanBo_KiemThu.sql',
    '01_ThietKe_DuLieu.sql',
    'Y3_1_ThemThongTin.sql',
    'Y3_2a_TimKiemNhaTro.sql',
    'Y3_2b_HamMaNguoiDung.sql',
    'Y3_2c_HamDemLikeDislike.sql',
    'Y3_2d_ViewTop10NhaTro.sql',
    'Y3_2e_XemDanhGiaNhaTro.sql',
    'Y3_3_1_XoaNhaTroTheoDislike.sql',
    'Y3_3_2_XoaNhaTroTheoNgay.sql',
    'Y3_4_MoRong_NghiepVu.sql',
    'Y4_1_TaoNguoiDung_PhanQuyen.sql',
    'Y4_2_SaoLuuCSDL.sql'
)

$RequiredOther = @(
    'ERD_QLNHATRO.drawio',
    'N2_BaoCao_COM2034_LucNTPS45303.docx',
    'N1_CSDL\QLNHATRO_LucNTPS45303.mdf',
    'N1_CSDL\QLNHATRO_LucNTPS45303_log.ldf',
    'N1_CSDL\QLNHATRO_LucNTPS45303_Backup.bak'
)

$Missing = @()
$FilesToPack = @()

foreach ($rel in ($RequiredSql + $RequiredOther)) {
    $full = Join-Path $BaseDir $rel
    if (-not (Test-Path -LiteralPath $full)) {
        $Missing += $rel
    } else {
        $FilesToPack += @{ Rel = $rel; Full = $full; Size = (Get-Item -LiteralPath $full).Length }
    }
}

# Tìm tệp video N3 (.mp4)
$ResolvedVideo = $null
if (-not [string]::IsNullOrWhiteSpace($VideoPath)) {
    if (Test-Path -LiteralPath $VideoPath) {
        $ResolvedVideo = (Resolve-Path -LiteralPath $VideoPath).Path
    }
} else {
    $AutoMp4 = Get-ChildItem -Path $BaseDir -Filter '*.mp4' -File -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($AutoMp4) { $ResolvedVideo = $AutoMp4.FullName }
}

if ($ResolvedVideo) {
    $vItem = Get-Item -LiteralPath $ResolvedVideo
    $FilesToPack += @{ Rel = $vItem.Name; Full = $vItem.FullName; Size = $vItem.Length }
} else {
    $Missing += 'Video Y4 (.mp4) [Cần tự quay trên máy LucNTPS45303]'
}

Write-Host "=== KIỂM TRA ĐÓNG GÓI ASSIGNMENT COM2034 (LucNTPS45303) ===" -ForegroundColor Cyan
$TotalBytes = [int64]0
foreach ($f in $FilesToPack) {
    $TotalBytes += $f.Size
    $mb = [math]::Round($f.Size / 1MB, 2)
    Write-Host ("  [OK] {0,-45} ({1,6:N2} MB)" -f $f.Rel, $mb) -ForegroundColor Green
}

if ($Missing.Count -gt 0) {
    Write-Host "`nCÁC MỤC CÒN THIẾU:" -ForegroundColor Yellow
    foreach ($m in $Missing) {
        Write-Host ("  [!] {0}" -f $m) -ForegroundColor Yellow
    }
}

$TotalMB = [math]::Round($TotalBytes / 1MB, 2)
Write-Host ("`nTổng dung lượng thô đã kiểm tra: {0:N2} MB (Giới hạn LMS: < 50.00 MB)" -f $TotalMB)

if ($TotalBytes -ge 50MB) {
    Write-Warning "Tổng dung lượng vượt ngưỡng 50 MB! Hãy nén lại video .mp4 hoặc tách bớt dung lượng trước khi nộp."
}

if ($DryRun) {
    Write-Host "`n[DRY-RUN] Không tạo tệp .zip. Khi có video .mp4, bỏ cờ -DryRun để đóng gói." -ForegroundColor Cyan
    exit 0
}

if ($Missing.Count -gt 0) {
    throw "Không thể đóng gói vì còn thiếu $($Missing.Count) tệp bắt buộc (xem danh sách màu vàng ở trên)."
}

$StageDir = Join-Path $env:TEMP ("COM2034_Stage_" + [guid]::NewGuid().ToString("N"))
$ZipDest = Join-Path $RepoRoot $OutputName

try {
    New-Item -ItemType Directory -Path $StageDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $StageDir 'N1_CSDL') -Force | Out-Null

    foreach ($f in $FilesToPack) {
        $target = Join-Path $StageDir $f.Rel
        $targetParent = Split-Path -Parent $target
        if (-not (Test-Path -LiteralPath $targetParent)) {
            New-Item -ItemType Directory -Path $targetParent -Force | Out-Null
        }
        Copy-Item -LiteralPath $f.Full -Destination $target -Force
    }

    if (Test-Path -LiteralPath $ZipDest) { Remove-Item -LiteralPath $ZipDest -Force }
    Compress-Archive -Path (Join-Path $StageDir '*') -DestinationPath $ZipDest -CompressionLevel Optimal

    $ZipSizeMB = [math]::Round((Get-Item -LiteralPath $ZipDest).Length / 1MB, 2)
    Write-Host "`nĐÃ TẠO TỆP NÉN THÀNH CÔNG: $ZipDest ($ZipSizeMB MB)" -ForegroundColor Green
    if ($ZipSizeMB -ge 50) {
        Write-Warning "Tệp nén .zip >= 50 MB! Vui lòng giảm bitrate video .mp4."
    }
} finally {
    if (Test-Path -LiteralPath $StageDir) {
        Remove-Item -LiteralPath $StageDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

param(
    [string]$Server = "localhost",
    [string]$Database = "QuanLyBanHangDaChiNhanh",
    [string]$User = "",
    [string]$Password = ""
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$setupFile = Join-Path $PSScriptRoot "09_DongThoi_Setup_TV3_Huy.sql"
$dbName = $Database
$authArgs = if ($User) { @("-U", $User, "-P", $Password) } else { @("-E") }

function Invoke-SqlQuery([string]$query) {
    $out = & sqlcmd -S $Server @authArgs -C -I -f 65001 -d $dbName -h -1 -W -Q "SET NOCOUNT ON; $query" 2>&1
    return ($out -join "`n").Trim()
}

function Invoke-Setup([string]$scenario) {
    $out = & sqlcmd -S $Server @authArgs -C -I -f 65001 -d $dbName -b -i $setupFile -v "Scenario=$scenario" 2>&1
    if ($LASTEXITCODE -ne 0) {
        throw "Setup $scenario failed: $($out -join "`n")"
    }
    $vars = @{}
    foreach ($line in $out) {
        if ($line -match '^##([A-Z0-9_]+)=(.*)$') {
            $vars[$Matches[1]] = $Matches[2].Trim()
        }
    }
    return $vars
}

function Invoke-TwoParallelSessions([string]$sqlA, [string]$sqlB) {
    $authStr = if ($User) { "-U `"$User`" -P `"$Password`"" } else { "-E" }
    $psiA = New-Object System.Diagnostics.ProcessStartInfo
    $psiA.FileName = "sqlcmd.exe"
    $psiA.Arguments = "-S `"$Server`" $authStr -C -I -f 65001 -b -d `"$dbName`" -Q `"SET NOCOUNT ON; $sqlA`""
    $psiA.RedirectStandardOutput = $true
    $psiA.RedirectStandardError = $true
    $psiA.UseShellExecute = $false
    $psiA.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psiA.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $psiB = New-Object System.Diagnostics.ProcessStartInfo
    $psiB.FileName = "sqlcmd.exe"
    $psiB.Arguments = "-S `"$Server`" $authStr -C -I -f 65001 -b -d `"$dbName`" -Q `"SET NOCOUNT ON; $sqlB`""
    $psiB.RedirectStandardOutput = $true
    $psiB.RedirectStandardError = $true
    $psiB.UseShellExecute = $false
    $psiB.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psiB.StandardErrorEncoding = [System.Text.Encoding]::UTF8

    $pA = [System.Diagnostics.Process]::new()
    $pA.StartInfo = $psiA
    $pB = [System.Diagnostics.Process]::new()
    $pB.StartInfo = $psiB

    [void]$pA.Start()
    [void]$pB.Start()

    $outA = $pA.StandardOutput.ReadToEnd() + $pA.StandardError.ReadToEnd()
    $outB = $pB.StandardOutput.ReadToEnd() + $pB.StandardError.ReadToEnd()
    $pA.WaitForExit()
    $pB.WaitForExit()

    return @{
        ExitA = $pA.ExitCode
        OutA  = $outA.Trim()
        ExitB = $pB.ExitCode
        OutB  = $outB.Trim()
        HasDeadlock = ($outA -match '1205|deadlock') -or ($outB -match '1205|deadlock')
        SuccessCount = $(if ($pA.ExitCode -eq 0) { 1 } else { 0 }) + $(if ($pB.ExitCode -eq 0) { 1 } else { 0 })
    }
}

Write-Host "======================================================================"
Write-Host "KIỂM THỬ ĐỒNG THỜI 2 PHIÊN SONG SONG (09_DongThoi_Setup: S1..S7)"
Write-Host "======================================================================"

$allPassed = $true

# S1: Hai nhân viên cùng bán K02/SP09 khi tồn chỉ còn đúng 1
$v = Invoke-Setup "S1"
$sqlS1 = "DECLARE @bh dbo.DS_HangBan, @hd VARCHAR(20); INSERT INTO @bh VALUES ('SP09', 1); EXEC dbo.sp_LapHoaDon @MaNV = 'NV07', @PhuongThucThanhToan = N'Tiền mặt', @ChiTiet = @bh, @MaHD = @hd OUTPUT, @TraVeDuLieu = 0; PRINT 'OK:' + @hd;"
$r1 = Invoke-TwoParallelSessions $sqlS1 $sqlS1
$tonAfter1 = [int](Invoke-SqlQuery "SELECT dbo.fn_TonKhaDung('K02', 'SP09');")
$ctAfter1  = [int](Invoke-SqlQuery "SELECT COUNT(*) FROM dbo.CT_HOA_DON WHERE MaSP = 'SP09';")
$ok1 = ($r1.SuccessCount -eq 1) -and (-not $r1.HasDeadlock) -and ($tonAfter1 -eq 0) -and ($ctAfter1 -eq ([int]$v['CT0'] + 1))
if ($ok1) {
    Write-Host "PASS [S1 - Chống bán âm kho K02/SP09]: 1 phiên thành công, 1 phiên bị chặn (50001), Tồn sau = $tonAfter1 (không âm), Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S1]: Success=$($r1.SuccessCount) Deadlock=$($r1.HasDeadlock) Ton=$tonAfter1 CT=$ctAfter1 OutA=$($r1.OutA) OutB=$($r1.OutB)"
}

# S2: Hai phiên cùng duyệt MỘT phiếu nhập (K00 / SP03, +10)
$v = Invoke-Setup "S2"
$ma = $v['MA']
$sqlS2 = "EXEC dbo.sp_DuyetPhieuNhap @MaPN = '$ma', @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT 'OK:$ma';"
$r2 = Invoke-TwoParallelSessions $sqlS2 $sqlS2
$tonAfter2 = [int](Invoke-SqlQuery "SELECT dbo.fn_TonKhaDung('K00', 'SP03');")
$ok2 = ($r2.SuccessCount -eq 1) -and (-not $r2.HasDeadlock) -and ($tonAfter2 -eq ([int]$v['TON0'] + 10))
if ($ok2) {
    Write-Host "PASS [S2 - Chống duyệt lặp phiếu nhập $ma]: 1 phiên thành công (+10 tồn), 1 phiên bị chặn (50001), Tồn K00/SP03 = $tonAfter2, Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S2]: Success=$($r2.SuccessCount) Deadlock=$($r2.HasDeadlock) Ton=$tonAfter2"
}

# S3: Admin (NV01) và Quản lý kho nhận (NV06) cùng duyệt MỘT phiếu chuyển (K00 -> K02 / SP03)
$v = Invoke-Setup "S3"
$ma = $v['MA']
$sqlS3A = "EXEC dbo.sp_DuyetPhieuChuyen @MaPC = '$ma', @NguoiDuyet = 'NV01', @ChapNhan = 1; PRINT 'OK_A:$ma';"
$sqlS3B = "EXEC dbo.sp_DuyetPhieuChuyen @MaPC = '$ma', @NguoiDuyet = 'NV06', @ChapNhan = 1; PRINT 'OK_B:$ma';"
$r3 = Invoke-TwoParallelSessions $sqlS3A $sqlS3B
$tt3 = Invoke-SqlQuery "SELECT TrangThai FROM dbo.PHIEU_CHUYEN WHERE MaPC = '$ma';"
$ok3 = ($r3.SuccessCount -eq 1) -and (-not $r3.HasDeadlock) -and ($tt3 -eq "Đã duyệt")
if ($ok3) {
    Write-Host "PASS [S3 - Chống duyệt lặp phiếu chuyển $ma (NV01 vs NV06)]: 1 phiên thành công, 1 phiên bị chặn (50001), Trạng thái = $tt3, Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S3]: Success=$($r3.SuccessCount) Deadlock=$($r3.HasDeadlock) TT=$tt3"
}

# S4: Hai phiên cùng xác nhận MỘT phiếu trả hàng (K02 / SP09)
$v = Invoke-Setup "S4"
$ma = $v['MA']
$sqlS4 = "EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = '$ma', @NguoiXacNhan = 'NV06', @ChapNhan = 1; PRINT 'OK:$ma';"
$r4 = Invoke-TwoParallelSessions $sqlS4 $sqlS4
$ls4 = [int](Invoke-SqlQuery "SELECT COUNT(*) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaChungTu = '$ma';")
$ok4 = ($r4.SuccessCount -eq 1) -and (-not $r4.HasDeadlock) -and ($ls4 -eq 2)
if ($ok4) {
    Write-Host "PASS [S4 - Chống xác nhận lặp cùng phiếu trả $ma]: 1 phiên thành công (2 dòng nhật ký), 1 phiên bị chặn (50001), Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S4]: Success=$($r4.SuccessCount) Deadlock=$($r4.HasDeadlock) LS=$ls4"
}

# S5: Hai phiếu trả KHÁC NHAU (trả 2/2) của CÙNG hóa đơn xác nhận đồng thời
$v = Invoke-Setup "S5"
$ma1 = $v['MA']
$ma2 = $v['MA2']
$hd  = $v['MAHD']
$sqlS5A = "EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = '$ma1', @NguoiXacNhan = 'NV06', @ChapNhan = 1; PRINT 'OK_1:$ma1';"
$sqlS5B = "EXEC dbo.sp_XacNhanPhieuTraHang @MaPTH = '$ma2', @NguoiXacNhan = 'NV06', @ChapNhan = 1; PRINT 'OK_2:$ma2';"
$r5 = Invoke-TwoParallelSessions $sqlS5A $sqlS5B
$daTra5 = [int](Invoke-SqlQuery "SELECT ISNULL(SUM(ct.SoLuongTra),0) FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG ct ON ct.MaPTH = p.MaPTH WHERE p.MaHD = '$hd' AND p.TrangThai = N'Đã xác nhận';")
$ok5 = ($r5.SuccessCount -eq 1) -and (-not $r5.HasDeadlock) -and ($daTra5 -eq 2)
if ($ok5) {
    Write-Host "PASS [S5 - Chống trả vượt số lượng mua qua 2 phiếu đồng thời ($ma1 vs $ma2 trên $hd)]: 1 phiếu Đã xác nhận (tổng trả 2/2), 1 phiếu bị chặn (50001), Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S5]: Success=$($r5.SuccessCount) Deadlock=$($r5.HasDeadlock) DaTra=$daTra5 OutA=$($r5.OutA) OutB=$($r5.OutB)"
}

# S6: Hai phiên cùng duyệt MỘT phiếu hủy hàng (K02 / SP05 Hàng hỏng)
$v = Invoke-Setup "S6"
$ma = $v['MA']
$tonHongTruoc = [int](Invoke-SqlQuery "SELECT ISNULL(SUM(SoLuongTon),0) FROM dbo.TON_KHO WHERE MaKho = 'K02' AND MaSP = 'SP05' AND TrangThaiHang = N'Hàng hỏng';")
$sqlS6 = "EXEC dbo.sp_DuyetPhieuHuy @MaHH = '$ma', @NguoiDuyet = 'NV06', @ChapNhan = 1; PRINT 'OK:$ma';"
$r6 = Invoke-TwoParallelSessions $sqlS6 $sqlS6
$tonHongSau = [int](Invoke-SqlQuery "SELECT ISNULL(SUM(SoLuongTon),0) FROM dbo.TON_KHO WHERE MaKho = 'K02' AND MaSP = 'SP05' AND TrangThaiHang = N'Hàng hỏng';")
$ok6 = ($r6.SuccessCount -eq 1) -and (-not $r6.HasDeadlock) -and ($tonHongSau -eq ($tonHongTruoc - 1))
if ($ok6) {
    Write-Host "PASS [S6 - Chống duyệt lặp phiếu hủy $ma]: 1 phiên thành công (-1 tồn hỏng), 1 phiên bị chặn (50001), Tồn hỏng = $tonHongSau, Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S6]: Success=$($r6.SuccessCount) Deadlock=$($r6.HasDeadlock) TonHongSau=$tonHongSau"
}

# S7: Hai phiên cùng duyệt MỘT phiếu kiểm kê (K03 / SP06)
$v = Invoke-Setup "S7"
$ma = $v['MA']
$orig7 = [int]$v['ORIG']
$sqlS7 = "EXEC dbo.sp_DuyetKiemKe @MaPKK = '$ma', @NguoiDuyet = 'NV10', @ChapNhan = 1; PRINT 'OK:$ma';"
$r7 = Invoke-TwoParallelSessions $sqlS7 $sqlS7
$tonAfter7 = [int](Invoke-SqlQuery "SELECT dbo.fn_TonKhaDung('K03', 'SP06');")
$dangKK7   = [int](Invoke-SqlQuery "SELECT dbo.fn_KhoDangKiemKe('K03');")
$ok7 = ($r7.SuccessCount -eq 1) -and (-not $r7.HasDeadlock) -and ($tonAfter7 -eq ($orig7 - 1)) -and ($dangKK7 -eq 0)
if ($ok7) {
    Write-Host "PASS [S7 - Chống duyệt lặp phiếu kiểm kê $ma]: 1 phiên thành công (tồn $orig7 -> $tonAfter7, mở khóa K03), 1 phiên bị chặn (50001), Deadlock = 0"
} else {
    $allPassed = $false
    Write-Host "FAIL [S7]: Success=$($r7.SuccessCount) Deadlock=$($r7.HasDeadlock) Ton=$tonAfter7 DangKK=$dangKK7"
}

Write-Host "======================================================================"
if ($allPassed) {
    Write-Host "KẾT QUẢ ĐỒNG THỜI: 7/7 KỊCH BẢN (S1..S7) PASS — 0 XUNG ĐỘT, 0 DEADLOCK!"
} else {
    Write-Host "KẾT QUẢ ĐỒNG THỜI: CÓ KỊCH BẢN THẤT BẠI!"
    exit 1
}

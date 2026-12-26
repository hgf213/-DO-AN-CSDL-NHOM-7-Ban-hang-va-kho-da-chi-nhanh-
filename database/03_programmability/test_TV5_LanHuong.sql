-- ============================================================================
-- test_TV5_LanHuong.sql
-- Tách từ phần kiểm thử cuối 3 file view_TV5_LanHuong.sql, function_TV5_LanHuong.sql,
-- và StoredProcedure_TV5_LanHuong.sql để tránh chạy lệnh test khi triển khai.
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

PRINT N'=== 1. KIỂM THỬ 18 VIEW (TV5 - LAN HƯƠNG) ===';
GO
SELECT TOP 5 * FROM dbo.VW_DanhSachSanPham;
SELECT TOP 5 * FROM dbo.VW_TonKhoTheoChiNhanh;
SELECT TOP 5 * FROM dbo.VW_LichSuNhapHang;
SELECT TOP 5 * FROM dbo.VW_DanhSachHoaDon;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoNgay;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoThang;
SELECT TOP 5 * FROM dbo.VW_DoanhThuTheoChiNhanh;
SELECT TOP 5 * FROM dbo.VW_SanPhamBanChay;
SELECT TOP 5 * FROM dbo.VW_BaoCaoNhapXuatTon;
SELECT TOP 5 * FROM dbo.VW_LichSuTraHang;
SELECT TOP 5 * FROM dbo.VW_KetQuaKiemKe;
SELECT TOP 5 * FROM dbo.VW_LichSuChuyenKho;
SELECT TOP 5 * FROM dbo.VW_HangHuy;
SELECT TOP 5 * FROM dbo.VW_NhatKyBienDongTonKho;
SELECT TOP 5 * FROM dbo.VW_BaoCaoTonKhoTheoTrangThai;
SELECT TOP 5 * FROM dbo.VW_LichSuGiaBan;
SELECT TOP 5 * FROM dbo.VW_BaoCaoNhapHang;
SELECT TOP 5 * FROM dbo.VW_HangDangVanChuyen;
GO

-- Tra cứu giá tại thời điểm tùy chọn (không lấy giá tương lai so với thời điểm đó).
DECLARE @NgayTraCuu DATETIME2 = SYSDATETIME();
WITH G AS (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY MaSP ORDER BY NgayBatDauApDung DESC) AS RN
    FROM dbo.VW_LichSuGiaBan
    WHERE NgayBatDauApDung <= @NgayTraCuu
)
SELECT MaSP, TenSP, GiaCu, GiaMoi, NgayBatDauApDung FROM G WHERE RN = 1;
GO

-- Báo cáo xuất-nhập-tồn theo khoảng ngày từ VW_BaoCaoNhapXuatTon
DECLARE @TuNgay DATE = '20260101', @DenNgay DATE = '20261231', @MaKho VARCHAR(20) = NULL, @MaSP VARCHAR(20) = NULL;
WITH KeysKho AS (
    SELECT MaKho, MaSP, TrangThaiHang FROM dbo.TON_KHO
    UNION
    SELECT MaKho, MaSP, TrangThaiHang FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
), A AS (
    SELECT K.*, COALESCE(F.SoLuongTruoc, P.SoLuongSau) AS TonDau,
           ISNULL(M.TongNhap, 0) AS TongNhap,
           ISNULL(M.TongXuat, 0) AS TongXuat,
           ISNULL(M.TongBienDong, 0) AS TongBienDong,
           ISNULL(M.DieuChinhVaBienDongKhac, 0) AS DieuChinhVaBienDongKhac,
           ISNULL(M.SoLoiLienTuc, 0) AS SoLoiLienTuc,
           ISNULL(M.SoLoiPhepTinh, 0) AS SoLoiPhepTinh,
           COALESCE(L.SoLuongSau, P.SoLuongSau) AS TonCuoiNhatKy
    FROM KeysKho K
    OUTER APPLY (SELECT TOP 1 B.SoLuongTruoc FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) BETWEEN @TuNgay AND @DenNgay ORDER BY B.ThoiGian, B.MaBD) F
    OUTER APPLY (SELECT TOP 1 B.SoLuongSau FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) < @TuNgay ORDER BY B.ThoiGian DESC, B.MaBD DESC) P
    OUTER APPLY (SELECT TOP 1 B.SoLuongSau FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B WHERE B.MaKho=K.MaKho AND B.MaSP=K.MaSP AND B.TrangThaiHang=K.TrangThaiHang AND CAST(B.ThoiGian AS DATE) BETWEEN @TuNgay AND @DenNgay ORDER BY B.ThoiGian DESC, B.MaBD DESC) L
    OUTER APPLY (SELECT SUM(V.TongNhap) AS TongNhap, SUM(V.TongXuat) AS TongXuat, SUM(V.TongBienDong) AS TongBienDong, SUM(V.DieuChinhVaBienDongKhac) AS DieuChinhVaBienDongKhac, SUM(V.SoLoiLienTuc) AS SoLoiLienTuc, SUM(V.SoLoiPhepTinh) AS SoLoiPhepTinh FROM dbo.VW_BaoCaoNhapXuatTon V WHERE V.MaKho=K.MaKho AND V.MaSP=K.MaSP AND V.TrangThaiHang=K.TrangThaiHang AND V.Ngay BETWEEN @TuNgay AND @DenNgay) M
    WHERE (@MaKho IS NULL OR K.MaKho = @MaKho) AND (@MaSP IS NULL OR K.MaSP = @MaSP)
)
SELECT A.*, A.TonDau + ISNULL(A.TongBienDong, 0) AS TonCuoi,
       A.TonCuoiNhatKy - (A.TonDau + ISNULL(A.TongBienDong, 0)) AS ChenhLechNhatKy
FROM A
WHERE @TuNgay <= @DenNgay;
GO

PRINT N'=== 2. KIỂM THỬ 4 FUNCTION (TV5 - LAN HƯƠNG) ===';
GO
-- Tổng hóa đơn so với bảng gốc
SELECT MaHD, TongTien AS TongTienGoc,
       dbo.FN_TinhTongTienHoaDon(MaHD) AS TongTienTinhDuoc
FROM dbo.HOA_DON ORDER BY MaHD;

-- Kiểm tra ThanhTien = SoLuong * GiaBanSauGiam
SELECT MaHD, MaSP, SoLuong, DonGia, GiaBanSauGiam, ThanhTien,
       SoLuong * GiaBanSauGiam AS ThanhTienTinhDuoc
FROM dbo.CT_HOA_DON;

-- Tách từng trạng thái tại CN01 & K00
SELECT MaSP, TenSP,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng bán được') AS HangBanDuoc,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng hỏng') AS HangHong,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Chờ kiểm tra') AS ChoKiemTra,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, N'Hàng hết hạn') AS HangHetHan,
       dbo.FN_TinhSoLuongTonKho(MaSP, 'CN01', NULL, NULL) AS TongTon
FROM dbo.SAN_PHAM ORDER BY MaSP;

SELECT MaSP, TenSP,
       dbo.FN_TinhSoLuongTonKho(MaSP, NULL, 'K00', N'Hàng bán được') AS HangBanDuoc,
       dbo.FN_TinhSoLuongTonKho(MaSP, NULL, 'K00', NULL) AS TongTon
FROM dbo.SAN_PHAM ORDER BY MaSP;

-- Doanh thu theo từng chi nhánh và toàn hệ thống năm 2026
SELECT MaChiNhanh, TenChiNhanh,
       dbo.FN_TinhDoanhThu('20260101', '20261231', MaChiNhanh) AS DoanhThu
FROM dbo.CHI_NHANH ORDER BY MaChiNhanh;
SELECT dbo.FN_TinhDoanhThu('20260101', '20261231', NULL) AS DoanhThuToanHeThong;

-- Số lượng bán gộp theo sản phẩm và chi nhánh
SELECT MaSP, TenSP,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', NULL) AS BanToanHeThong,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', 'CN01') AS BanCN01,
       dbo.FN_TongSoLuongSanPhamBan(MaSP, '20260101', '20261231', 'CN02') AS BanCN02
FROM dbo.SAN_PHAM ORDER BY MaSP;
GO

PRINT N'=== 3. KIỂM THỬ 9 STORED PROCEDURE BÁO CÁO (TV5 - LAN HƯƠNG) ===';
GO
EXEC dbo.SP_TraCuuHoaDon @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuNhapHang @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuChuyenKho @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuLichSuTraHang @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeDoanhThuChiNhanh @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeDoanhThuThoiGian @TuNgay = '20260101', @DenNgay = '20261231', @LoaiThongKe = N'Tháng', @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeSanPhamBanChay @Top = 5, @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeNhapXuatTon @TenDangNhap = 'admin_vana';
EXEC dbo.SP_ThongKeKetQuaKiemKe @TenDangNhap = 'admin_vana';
GO

-- Kiểm thử chi tiết hóa đơn & phân quyền chi nhánh/kho (BR02/BR03)
EXEC dbo.SP_TraCuuHoaDon @MaHD = 'HD01', @XemChiTiet = 1, @TenDangNhap = 'admin_vana';
EXEC dbo.SP_TraCuuHoaDon @TenDangNhap = 'ql_thib';
EXEC dbo.SP_ThongKeNhapXuatTon @TenDangNhap = 'kho_vand';
GO

-- Kiểm thử từ chối truy cập ngoài phạm vi
BEGIN TRY
    EXEC dbo.SP_TraCuuHoaDon @MaChiNhanh = 'CN02', @TenDangNhap = 'ql_thib';
    THROW 50099, N'Kiểm thử thất bại: truy cập ngoài quyền.', 1;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50011 THROW;
    PRINT N'[PASS] BR02/BR03 chặn truy cập chi nhánh ngoài quyền: ' + ERROR_MESSAGE();
END CATCH;
GO

-- Đối chiếu loại nghiệp vụ & CHECK constraint hiện hành
SELECT LoaiNghiepVu, COUNT(*) AS SoBanGhi
FROM dbo.LICH_SU_BIEN_DONG_TON_KHO GROUP BY LoaiNghiepVu;

SELECT OBJECT_NAME(parent_object_id) AS TenBang, name AS TenRangBuoc, definition AS DinhNghia
FROM sys.check_constraints
WHERE parent_object_id IN (
    OBJECT_ID('dbo.PHIEU_NHAP'), OBJECT_ID('dbo.HOA_DON'), OBJECT_ID('dbo.PHIEU_CHUYEN'),
    OBJECT_ID('dbo.PHIEU_TRA_HANG'), OBJECT_ID('dbo.PHIEU_KIEM_KE'),
    OBJECT_ID('dbo.HANG_HUY'), OBJECT_ID('dbo.TON_KHO'), OBJECT_ID('dbo.TAI_KHOAN')
);
GO

PRINT N'=== HOÀN TẤT KIỂM THỬ TV5 (LAN HƯƠNG) ===';
GO

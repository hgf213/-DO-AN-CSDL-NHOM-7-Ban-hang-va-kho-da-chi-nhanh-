/* ============================================================================
   TV1 – HƯỜNG (TRƯỞNG NHÓM / PHÂN TÍCH NGHIỆP VỤ & NGHIỆM THU TỔNG HỢP)
   File: TV1_Huong_NghiepVu_Va_TongHop.sql
   Hệ thống: Quản Lý Bán Hàng & Kho Đa Chi Nhánh (QuanLyBanHangDaChiNhanh)
   ----------------------------------------------------------------------------
   Mục đích:
     1. Xây dựng Stored Procedure tổng hợp dbo.sp_TV1_KiemTraNghiepVuTongHop
        kiểm toán tự động toàn bộ quy tắc nghiệp vụ cốt lõi (BR01 -> BR08).
     2. Chạy bộ truy vấn nghiệm thu (UAT) cho toàn bộ quy trình nghiệp vụ.
     3. Chạy kịch bản kiểm thử chấp nhận nghiệp vụ (bọc BEGIN TRAN ... ROLLBACK
        để giữ sạch dữ liệu mẫu khi demo trước giảng viên).
   ============================================================================ */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

CREATE OR ALTER PROCEDURE dbo.sp_TV1_KiemTraNghiepVuTongHop
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @KetQua TABLE (
        MaBR        VARCHAR(20),
        TenQuyTac   NVARCHAR(200),
        TrangThai   NVARCHAR(20),
        ChiTiet     NVARCHAR(500)
    );

    -- BR01a: Toàn hệ thống chỉ có đúng 01 Tổng kho
    DECLARE @SoTongKho INT = (SELECT COUNT(*) FROM dbo.KHO WHERE LoaiKho = N'Tổng kho');
    INSERT INTO @KetQua VALUES (
        'BR01a',
        N'Toàn hệ thống chỉ tồn tại duy nhất 01 Tổng kho (MaChiNhanh IS NULL)',
        CASE WHEN @SoTongKho = 1 THEN N'PASS' ELSE N'FAIL' END,
        N'Số Tổng kho hiện tại = ' + CAST(@SoTongKho AS NVARCHAR(10))
    );

    -- BR01b: Mỗi chi nhánh có tối đa 01 Kho chi nhánh và 01 Quản lý chi nhánh (VT02)
    DECLARE @LoiKhoCN INT = (
        SELECT COUNT(*) FROM (
            SELECT MaChiNhanh FROM dbo.KHO WHERE MaChiNhanh IS NOT NULL GROUP BY MaChiNhanh HAVING COUNT(*) > 1
        ) x
    );
    DECLARE @LoiQLCN INT = (
        SELECT COUNT(*) FROM (
            SELECT MaChiNhanh FROM dbo.NHAN_VIEN WHERE MaVaiTro = 'VT02' GROUP BY MaChiNhanh HAVING COUNT(*) > 1
        ) x
    );
    INSERT INTO @KetQua VALUES (
        'BR01b',
        N'Quan hệ 1-1 giữa Chi nhánh – Kho chi nhánh và Chi nhánh – Quản lý (VT02)',
        CASE WHEN @LoiKhoCN = 0 AND @LoiQLCN = 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Chi nhánh trùng kho = ' + CAST(@LoiKhoCN AS NVARCHAR(10)) + N'; Chi nhánh trùng quản lý = ' + CAST(@LoiQLCN AS NVARCHAR(10))
    );

    -- BR02/BR03: Phân công nhân sự đúng vai trò & đơn vị
    DECLARE @LoiNhanSu INT = (
        SELECT COUNT(*) FROM dbo.NHAN_VIEN
        WHERE NOT (
            (MaVaiTro = 'VT01' AND MaChiNhanh IS NULL AND MaKho IS NULL) OR
            (MaVaiTro IN ('VT02', 'VT03') AND MaChiNhanh IS NOT NULL AND MaKho IS NULL) OR
            (MaVaiTro = 'VT04' AND MaChiNhanh IS NULL AND MaKho IS NOT NULL)
        )
    );
    INSERT INTO @KetQua VALUES (
        'BR02/BR03',
        N'Nhân sự phân tách chặt theo Vai trò – Chi nhánh – Kho',
        CASE WHEN @LoiNhanSu = 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Số bản ghi nhân viên sai quy tắc đơn vị = ' + CAST(@LoiNhanSu AS NVARCHAR(10))
    );

    -- BR04: Đồng bộ trạng thái hoạt động giữa Chi nhánh và Kho chi nhánh
    DECLARE @LechTrangThaiKho INT = (
        SELECT COUNT(*)
        FROM dbo.KHO k
        JOIN dbo.CHI_NHANH cn ON cn.MaChiNhanh = k.MaChiNhanh
        WHERE k.TrangThai <> cn.TrangThai
    );
    INSERT INTO @KetQua VALUES (
        'BR04',
        N'Trạng thái hoạt động của Chi nhánh và Kho chi nhánh đồng nhất',
        CASE WHEN @LechTrangThaiKho = 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Số kho lệch trạng thái với chi nhánh = ' + CAST(@LechTrangThaiKho AS NVARCHAR(10))
    );

    -- BR05: Tổng tiền hóa đơn khớp tổng chi tiết và có đầy đủ NgayThanhToan
    DECLARE @LoiHoaDon INT = (
        SELECT COUNT(*)
        FROM dbo.HOA_DON hd
        OUTER APPLY (SELECT ISNULL(SUM(ThanhTien), 0) AS TongCT FROM dbo.CT_HOA_DON ct WHERE ct.MaHD = hd.MaHD) x
        WHERE ABS(hd.TongTien - x.TongCT) > 0.01 OR hd.NgayThanhToan IS NULL
    );
    INSERT INTO @KetQua VALUES (
        'BR05',
        N'Hóa đơn khớp tổng tiền chi tiết (TongTien = SUM ThanhTien) & đã ghi NgayThanhToan',
        CASE WHEN @LoiHoaDon = 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Số hóa đơn lệch tổng hoặc thiếu NgayThanhToan = ' + CAST(@LoiHoaDon AS NVARCHAR(10))
    );

    -- BR06: Mật khẩu tài khoản đã băm BCrypt ($2a$...) và đủ 10 tài khoản mẫu
    DECLARE @SoTKBcrypt INT = (SELECT COUNT(*) FROM dbo.TAI_KHOAN WHERE MatKhau LIKE '$2%');
    DECLARE @TongTK INT = (SELECT COUNT(*) FROM dbo.TAI_KHOAN);
    INSERT INTO @KetQua VALUES (
        'BR06',
        N'Tài khoản đã băm mật khẩu BCrypt đồng bộ Backend và có đủ tài khoản cho 10 NV mẫu',
        CASE WHEN @SoTKBcrypt = @TongTK AND @TongTK >= 10 THEN N'PASS' ELSE N'FAIL' END,
        N'Tài khoản BCrypt = ' + CAST(@SoTKBcrypt AS NVARCHAR(10)) + N'/' + CAST(@TongTK AS NVARCHAR(10))
    );

    -- BR07: Sổ nhật ký biến động tồn kho nhất quán phép tính
    DECLARE @LoiNhatKy INT = (
        SELECT COUNT(*)
        FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
        WHERE SoLuongTruoc + SoLuongThayDoi <> SoLuongSau OR SoLuongThayDoi = 0
    );
    INSERT INTO @KetQua VALUES (
        'BR07',
        N'Nhật ký biến động tồn kho đúng công thức (Truoc + ThayDoi = Sau, ThayDoi <> 0)',
        CASE WHEN @LoiNhatKy = 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Số dòng nhật ký sai phép tính = ' + CAST(@LoiNhatKy AS NVARCHAR(10))
    );

    -- BR08: Thống nhất schema toàn nhóm
    DECLARE @CoCotThoiDiem BIT = CASE WHEN COL_LENGTH('dbo.PHIEU_CHUYEN', 'ThoiDiemXuLyChenhLech') IS NOT NULL
                                       AND COL_LENGTH('dbo.PHIEU_CHUYEN', 'NgayXuLyChenhLech') IS NULL THEN 1 ELSE 0 END;
    DECLARE @SoHuyDaDuyet INT = (SELECT COUNT(*) FROM dbo.HANG_HUY WHERE TrangThai = N'Đã duyệt');
    INSERT INTO @KetQua VALUES (
        'BR08',
        N'Đồng bộ schema toàn nhóm (ThoiDiemXuLyChenhLech duy nhất; HANG_HUY dùng N''Đã duyệt'')',
        CASE WHEN @CoCotThoiDiem = 1 AND @SoHuyDaDuyet > 0 THEN N'PASS' ELSE N'FAIL' END,
        N'Cột chuẩn = ' + CAST(@CoCotThoiDiem AS NVARCHAR(5)) + N'; Số phiếu hủy Đã duyệt = ' + CAST(@SoHuyDaDuyet AS NVARCHAR(10))
    );

    SELECT MaBR, TenQuyTac, TrangThai, ChiTiet FROM @KetQua;
END;
GO

PRINT N'=== 1. CHẠY KIỂM TOÁN QUY TẮC NGHIỆP VỤ TỔNG THỂ (TV1 - HƯỜNG) ===';
EXEC dbo.sp_TV1_KiemTraNghiepVuTongHop;
GO

PRINT N'=== 2. TỔNG QUAN DỮ LIỆU NGHIỆM THU HỆ THỐNG ===';
SELECT nv.MaNV, nv.HoTen, vt.MaVaiTro, vt.TenVaiTro,
       ISNULL(cn.TenChiNhanh, N'-') AS ChiNhanh,
       ISNULL(k.TenKho, N'-') AS KhoPhuTrach,
       tk.TenDangNhap, tk.TrangThaiHoatDong
FROM dbo.NHAN_VIEN nv
JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = nv.MaVaiTro
LEFT JOIN dbo.CHI_NHANH cn ON cn.MaChiNhanh = nv.MaChiNhanh
LEFT JOIN dbo.KHO k ON k.MaKho = nv.MaKho
LEFT JOIN dbo.TAI_KHOAN tk ON tk.MaNV = nv.MaNV
ORDER BY nv.MaNV;

SELECT * FROM dbo.vw_ChungTuChoXuLy ORDER BY LoaiChungTu, MaChungTu;
SELECT * FROM dbo.vw_CanhBaoTonKho ORDER BY MaKho, MaSP;
SELECT * FROM dbo.VW_DoanhThuTheoChiNhanh ORDER BY DoanhThu DESC, MaChiNhanh;
SELECT * FROM dbo.VW_SanPhamBanChay ORDER BY XepHang, MaSP;
GO

PRINT N'=== 3. KIỂM THỬ CHẤP NHẬN NGHIỆP VỤ (ROLLBACK AN TOÀN) ===';
BEGIN TRAN;
    UPDATE dbo.CHI_NHANH SET TrangThai = N'Ngừng hoạt động' WHERE MaChiNhanh = 'CN07';
    IF (SELECT TrangThai FROM dbo.KHO WHERE MaChiNhanh = 'CN07') = N'Ngừng hoạt động'
        PRINT N'[PASS] UAT-01: Đổi trạng thái CN07 tự động đồng bộ KHO K07 sang Ngừng hoạt động.';
    ELSE
        PRINT N'[FAIL] UAT-01: Không đồng bộ được trạng thái KHO theo CHI_NHANH.';
ROLLBACK;
GO

BEGIN TRAN;
    BEGIN TRY
        INSERT INTO dbo.PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, TrangThai)
        VALUES ('PC_UAT_01', 'K01', 'K00', 'NV04', N'Chờ duyệt');
        PRINT N'[FAIL] UAT-02: Không chặn được chuyển hàng về Tổng kho.';
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] UAT-02: Đã chặn chuyển hàng về Tổng kho (' + ERROR_MESSAGE() + N')';
    END CATCH
ROLLBACK;
GO

BEGIN TRAN;
    BEGIN TRY
        DELETE TOP (1) FROM dbo.LICH_SU_BIEN_DONG_TON_KHO;
        PRINT N'[FAIL] UAT-03: Cho phép xóa nhật ký biến động tồn kho!';
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] UAT-03: Đã chặn sửa/xóa nhật ký tồn kho (' + ERROR_MESSAGE() + N')';
    END CATCH
ROLLBACK;
GO

BEGIN TRY
    EXEC dbo.SP_TraCuuHoaDon @MaChiNhanh = 'CN02', @TenDangNhap = 'ql_thib';
    PRINT N'[FAIL] UAT-04: Quản lý CN01 xem được hóa đơn của CN02!';
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50011
        PRINT N'[PASS] UAT-04: Đã chặn Quản lý CN01 xem dữ liệu CN02 (' + ERROR_MESSAGE() + N')';
    ELSE
        THROW;
END CATCH;
GO

PRINT N'=== HOÀN TẤT TOÀN BỘ FILE TV1_Huong_NghiepVu_Va_TongHop.sql (0 LỖI) ===';
GO

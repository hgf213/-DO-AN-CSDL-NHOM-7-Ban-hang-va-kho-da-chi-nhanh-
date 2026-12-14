/* =====================================================================
   TV3 – FILE 06: TRA CỨU & BÁO CÁO (UC14, UC21, UC22, UC23) – viết trên đúng cấu trúc bảng của file nhom7-do an CSDL.sql
   Phạm vi dữ liệu theo vai trò: Admin = toàn hệ thống; Quản lý / NV bán hàng = chi nhánh/kho của mình; NV kho = kho được gán.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- UC14: tra cứu tồn kho theo phạm vi, hiển thị đủ các trạng thái hàng + đang chuyển đi / đang chuyển đến
CREATE OR ALTER PROCEDURE dbo.sp_TraCuuTonKho
    @NguoiDung VARCHAR(20),
    @MaKho VARCHAR(20) = NULL,
    @MaSP VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @KhoXem VARCHAR(20);
    IF @VaiTro IS NULL THROW 50001, N'Người dùng không hợp lệ.', 1;
    IF @VaiTro = 'VT01'
        SET @KhoXem = @MaKho;
    ELSE
    BEGIN
        SET @KhoXem = dbo.fn_KhoMacDinh(@NguoiDung);
        IF @MaKho IS NOT NULL AND @MaKho <> ISNULL(@KhoXem, '') THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;
    END

    SELECT MaKho, TenKho, MaSP, TenSP, TenDanhMuc, HangBanDuoc, ChoKiemTra, HangHong, HangHetHan, DangChuyenDi, DangChuyenDen, TongTonThucTe
    FROM dbo.vw_TonKhoTongHop
    WHERE (@KhoXem IS NULL OR MaKho = @KhoXem) AND (@MaSP IS NULL OR MaSP = @MaSP)
    ORDER BY MaKho, MaSP;
END;
GO

-- UC23: thống kê tồn kho + cảnh báo (Admin, Quản lý chi nhánh, NV kho)
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeTonKho
    @NguoiDung VARCHAR(20),
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @KhoXem VARCHAR(20);
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01', 'VT02', 'VT04') THROW 50001, N'Bạn không có quyền xem thống kê tồn kho.', 1;
    IF @VaiTro = 'VT01'
        SET @KhoXem = @MaKho;
    ELSE
    BEGIN
        SET @KhoXem = dbo.fn_KhoMacDinh(@NguoiDung);
        IF @MaKho IS NOT NULL AND @MaKho <> ISNULL(@KhoXem, '') THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;
    END

    SELECT MaKho, TenKho, COUNT(*) AS SoMatHang, SUM(HangBanDuoc) AS TongBanDuoc, SUM(ChoKiemTra) AS TongChoKiemTra, SUM(HangHong) AS TongHong,
           SUM(HangHetHan) AS TongHetHan, SUM(DangChuyenDi) AS TongDangChuyenDi, SUM(DangChuyenDen) AS TongDangChuyenDen, SUM(TongTonThucTe) AS TongTonThucTe
    FROM dbo.vw_TonKhoTongHop
    WHERE @KhoXem IS NULL OR MaKho = @KhoXem
    GROUP BY MaKho, TenKho
    ORDER BY MaKho;

    SELECT * FROM dbo.vw_CanhBaoTonKho WHERE @KhoXem IS NULL OR MaKho = @KhoXem ORDER BY MaKho, MaSP;
END;
GO

-- UC23: báo cáo xuất–nhập–tồn theo kỳ của một kho (mọi trạng thái hàng đang nằm trong kho).
-- Neo vào tồn HIỆN TẠI: TonCuoiKy = tồn hiện tại - biến động sau kỳ; TonDauKy = TonCuoiKy - Nhập + Xuất (đúng cả khi lịch sử không đầy đủ từ đầu).
CREATE OR ALTER PROCEDURE dbo.sp_BaoCaoXuatNhapTon
    @NguoiDung VARCHAR(20),
    @MaKho VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung);
    DECLARE @Tu DATETIME2 = CAST(@TuNgay AS DATETIME2), @Den DATETIME2 = DATEADD(DAY, 1, CAST(@DenNgay AS DATETIME2));
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01', 'VT02', 'VT04') THROW 50001, N'Bạn không có quyền xem báo cáo xuất nhập tồn.', 1;
    IF dbo.fn_PhamViKho(@NguoiDung, @MaKho) = 0 THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;
    IF @DenNgay < @TuNgay THROW 50001, N'Đến ngày phải lớn hơn hoặc bằng từ ngày.', 1;

    ;WITH ds AS (
        SELECT MaSP FROM dbo.TON_KHO WHERE MaKho = @MaKho
        UNION
        SELECT MaSP FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaKho = @MaKho
    ),
    cur AS (SELECT MaSP, SUM(SoLuongTon) AS Ton FROM dbo.TON_KHO WHERE MaKho = @MaKho GROUP BY MaSP),
    mv AS (
        SELECT MaSP,
               SUM(CASE WHEN ThoiGian >= @Den THEN SoLuongThayDoi ELSE 0 END) AS SauKy,
               SUM(CASE WHEN ThoiGian >= @Tu AND ThoiGian < @Den AND SoLuongThayDoi > 0 THEN SoLuongThayDoi ELSE 0 END) AS Nhap,
               SUM(CASE WHEN ThoiGian >= @Tu AND ThoiGian < @Den AND SoLuongThayDoi < 0 THEN -SoLuongThayDoi ELSE 0 END) AS Xuat
        FROM dbo.LICH_SU_BIEN_DONG_TON_KHO WHERE MaKho = @MaKho GROUP BY MaSP
    )
    SELECT ds.MaSP, sp.TenSP,
           ISNULL(cur.Ton, 0) - ISNULL(mv.SauKy, 0) - ISNULL(mv.Nhap, 0) + ISNULL(mv.Xuat, 0) AS TonDauKy,
           ISNULL(mv.Nhap, 0) AS NhapTrongKy,
           ISNULL(mv.Xuat, 0) AS XuatTrongKy,
           ISNULL(cur.Ton, 0) - ISNULL(mv.SauKy, 0) AS TonCuoiKy
    FROM ds
    JOIN dbo.SAN_PHAM sp ON sp.MaSP = ds.MaSP
    LEFT JOIN cur ON cur.MaSP = ds.MaSP
    LEFT JOIN mv  ON mv.MaSP = ds.MaSP
    ORDER BY ds.MaSP;
END;
GO

-- Tra cứu lịch sử biến động tồn kho (theo phạm vi kho)
CREATE OR ALTER PROCEDURE dbo.sp_TraCuuLichSuTonKho
    @NguoiDung VARCHAR(20),
    @MaKho VARCHAR(20),
    @MaSP VARCHAR(20) = NULL,
    @LoaiNghiepVu NVARCHAR(100) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF dbo.fn_VaiTro(@NguoiDung) IS NULL THROW 50001, N'Người dùng không hợp lệ.', 1;
    IF dbo.fn_PhamViKho(@NguoiDung, @MaKho) = 0 THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;

    SELECT MaBD, ThoiGian, MaKho, MaSP, TrangThaiHang, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, MaChungTu, NguoiThucHien
    FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
    WHERE MaKho = @MaKho
      AND (@MaSP IS NULL OR MaSP = @MaSP)
      AND (@LoaiNghiepVu IS NULL OR LoaiNghiepVu = @LoaiNghiepVu)
      AND (@TuNgay IS NULL OR ThoiGian >= @TuNgay)
      AND (@DenNgay IS NULL OR ThoiGian < DATEADD(DAY, 1, @DenNgay))
    ORDER BY ThoiGian DESC, MaBD DESC;
END;
GO

-- UC21: thống kê doanh thu (Admin: mọi chi nhánh; Quản lý: chi nhánh mình). @NhomTheo: NGAY | THANG | NAM | CHI_NHANH
--   Tập 1: theo nhóm (số hóa đơn, doanh thu trước giảm, tổng tiền khuyến mãi, doanh thu thực thu); Tập 2: cơ cấu phương thức thanh toán
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeDoanhThu
    @NguoiDung VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE,
    @NhomTheo VARCHAR(10) = 'THANG',
    @MaChiNhanh VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @CN VARCHAR(20);
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01', 'VT02') THROW 50001, N'Chỉ Admin và Quản lý chi nhánh mới xem được thống kê doanh thu.', 1;
    IF @DenNgay < @TuNgay THROW 50001, N'Đến ngày phải lớn hơn hoặc bằng từ ngày.', 1;
    IF @NhomTheo NOT IN ('NGAY', 'THANG', 'NAM', 'CHI_NHANH') THROW 50001, N'Nhóm theo phải là NGAY, THANG, NAM hoặc CHI_NHANH.', 1;
    IF @VaiTro = 'VT02'
    BEGIN
        SET @CN = dbo.fn_ChiNhanhCuaNV(@NguoiDung);
        IF @MaChiNhanh IS NOT NULL AND @MaChiNhanh <> @CN THROW 50001, N'Chi nhánh nằm ngoài phạm vi của bạn.', 1;
        SET @MaChiNhanh = @CN;
    END

    SELECT hd.MaHD, hd.MaChiNhanh, hd.NgayLap, hd.PhuongThucThanhToan, hd.TongTien, x.TruocGiam, x.TienKM
    INTO #HD
    FROM dbo.HOA_DON hd
    CROSS APPLY (SELECT SUM(ct.SoLuong * ct.DonGia) AS TruocGiam, SUM(ct.SoLuong * ct.MucGiamGia) AS TienKM FROM dbo.CT_HOA_DON ct WHERE ct.MaHD = hd.MaHD) x
    WHERE hd.TrangThai = N'Đã thanh toán'
      AND hd.NgayLap >= @TuNgay AND hd.NgayLap < DATEADD(DAY, 1, @DenNgay)
      AND (@MaChiNhanh IS NULL OR hd.MaChiNhanh = @MaChiNhanh);

    SELECT k.Nhom, COUNT(*) AS SoHoaDon, SUM(h.TruocGiam) AS DoanhThuTruocGiam, SUM(h.TienKM) AS TongTienKhuyenMai, SUM(h.TongTien) AS DoanhThuThucThu
    FROM #HD h
    CROSS APPLY (SELECT CASE @NhomTheo WHEN 'NGAY' THEN CONVERT(VARCHAR(10), h.NgayLap, 23)
                                       WHEN 'THANG' THEN CONVERT(VARCHAR(7), h.NgayLap, 23)
                                       WHEN 'NAM' THEN CONVERT(VARCHAR(4), h.NgayLap, 23)
                                       ELSE h.MaChiNhanh END AS Nhom) k
    GROUP BY k.Nhom ORDER BY k.Nhom;

    SELECT PhuongThucThanhToan, COUNT(*) AS SoHoaDon, SUM(TongTien) AS DoanhThuThucThu FROM #HD GROUP BY PhuongThucThanhToan ORDER BY PhuongThucThanhToan;
    DROP TABLE #HD;
END;
GO

-- Top sản phẩm bán chạy; @SapXepTheo: SO_LUONG | DOANH_THU
CREATE OR ALTER PROCEDURE dbo.sp_TopSanPhamBanChay
    @NguoiDung VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE,
    @Top INT = 5,
    @MaChiNhanh VARCHAR(20) = NULL,
    @SapXepTheo VARCHAR(10) = 'SO_LUONG'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @CN VARCHAR(20);
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01', 'VT02') THROW 50001, N'Chỉ Admin và Quản lý chi nhánh mới xem được báo cáo này.', 1;
    IF @SapXepTheo NOT IN ('SO_LUONG', 'DOANH_THU') THROW 50001, N'Sắp xếp theo phải là SO_LUONG hoặc DOANH_THU.', 1;
    IF @VaiTro = 'VT02'
    BEGIN
        SET @CN = dbo.fn_ChiNhanhCuaNV(@NguoiDung);
        IF @MaChiNhanh IS NOT NULL AND @MaChiNhanh <> @CN THROW 50001, N'Chi nhánh nằm ngoài phạm vi của bạn.', 1;
        SET @MaChiNhanh = @CN;
    END

    SELECT TOP (@Top) sp.MaSP, sp.TenSP, SUM(ct.SoLuong) AS TongSoLuongBan, SUM(ct.ThanhTien) AS TongDoanhThu
    FROM dbo.CT_HOA_DON ct
    JOIN dbo.HOA_DON hd ON hd.MaHD = ct.MaHD
    JOIN dbo.SAN_PHAM sp ON sp.MaSP = ct.MaSP
    WHERE hd.NgayLap >= @TuNgay AND hd.NgayLap < DATEADD(DAY, 1, @DenNgay)
      AND (@MaChiNhanh IS NULL OR hd.MaChiNhanh = @MaChiNhanh)
    GROUP BY sp.MaSP, sp.TenSP
    ORDER BY CASE WHEN @SapXepTheo = 'DOANH_THU' THEN SUM(ct.ThanhTien) ELSE SUM(ct.SoLuong) END DESC;
END;
GO

-- UC22: thống kê nhập hàng (phiếu 'Đã xác nhận', lọc theo NgayTao vì bảng không có ngày duyệt):
--   số phiếu, dự kiến vs thực nhận, tỷ lệ chênh lệch, giá trị nhập thực tế. Admin: mọi kho; Quản lý / NV kho: kho của mình
CREATE OR ALTER PROCEDURE dbo.sp_ThongKeNhapHang
    @NguoiDung VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE,
    @MaKho VARCHAR(20) = NULL,
    @MaNCC VARCHAR(20) = NULL,
    @MaSP VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @KhoXem VARCHAR(20);
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01', 'VT02', 'VT04') THROW 50001, N'Bạn không có quyền xem thống kê nhập hàng.', 1;
    IF @DenNgay < @TuNgay THROW 50001, N'Đến ngày phải lớn hơn hoặc bằng từ ngày.', 1;
    IF @VaiTro = 'VT01'
        SET @KhoXem = @MaKho;
    ELSE
    BEGIN
        SET @KhoXem = dbo.fn_KhoMacDinh(@NguoiDung);
        IF @MaKho IS NOT NULL AND @MaKho <> ISNULL(@KhoXem, '') THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;
    END

    SELECT pn.MaKho, pn.MaNCC, COUNT(DISTINCT pn.MaPN) AS SoPhieuNhap,
           SUM(ct.SoLuongDuKien) AS TongDuKien, SUM(ct.SoLuongThucNhan) AS TongThucNhan,
           CAST(CASE WHEN SUM(ct.SoLuongDuKien) = 0 THEN 0
                     ELSE 100.0 * (SUM(ct.SoLuongDuKien) - SUM(ct.SoLuongThucNhan)) / SUM(ct.SoLuongDuKien) END AS DECIMAL(9,2)) AS TyLeChenhLechPct,
           SUM(ct.SoLuongThucNhan * ct.DonGiaNhap) AS GiaTriNhapThucTe
    FROM dbo.PHIEU_NHAP pn
    JOIN dbo.CHI_TIET_PHIEU_NHAP ct ON ct.MaPN = pn.MaPN
    WHERE pn.TrangThai = N'Đã xác nhận'
      AND pn.NgayTao >= @TuNgay AND pn.NgayTao < DATEADD(DAY, 1, @DenNgay)
      AND (@KhoXem IS NULL OR pn.MaKho = @KhoXem)
      AND (@MaNCC IS NULL OR pn.MaNCC = @MaNCC)
      AND (@MaSP IS NULL OR ct.MaSP = @MaSP)
    GROUP BY pn.MaKho, pn.MaNCC
    ORDER BY pn.MaKho, pn.MaNCC;
END;
GO
PRINT N'06_BaoCao_TraCuu: hoàn tất tra cứu & báo cáo.';
GO

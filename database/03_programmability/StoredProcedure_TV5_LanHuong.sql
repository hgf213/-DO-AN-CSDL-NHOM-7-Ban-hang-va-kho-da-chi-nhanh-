-- NHOM 7 - TV5: 9 Stored Procedure bao cao va tra cuu.
-- Tuong thich View lan 5 va Function CapNhat.
-- BR02/BR03: @TenDangNhap PHẢI lấy từ phiên đăng nhập đã xác thực ở Backend,
-- không lấy từ request của người dùng. Chỉ Backend tin cậy được EXEC; không cấp
-- quyền truy cập SQL trực tiếp cho người dùng cuối. NULL tài khoản bị từ chối.
-- Quyền nghiệp vụ chi tiết do Backend kiểm tra; phạm vi dưới đây là giới hạn bổ sung.
-- Admin VT01: toàn hệ thống; VT02/VT03: chi nhánh được gán;
-- VT04: kho được gán, chỉ dùng báo cáo kho (giả định bảo thủ, cần nhóm xác nhận).
USE QuanLyBanHangDaChiNhanh;
GO

-- 1. Tra cuu hoa don (mot dong / hoa don, khong nhan ban TongTien).
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuHoaDon
    @MaHD VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL,
    @XemChiTiet BIT = 0,
    @MaSP VARCHAR(20) = NULL,
    @MaKM VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    IF @XemChiTiet=1
    BEGIN
        SELECT MaHD, NgayLap, MaChiNhanh, TenChiNhanh, MaNV, TenNhanVien,
               MaSP, TenSP, SoLuong, DonGia, MaKM, MucGiamGia,
               GiaBanSauGiam, ThanhTien, TienGiamGia, PhuongThucThanhToan, TrangThai
        FROM dbo.VW_DanhSachHoaDon
        WHERE (@MaHD IS NULL OR MaHD=@MaHD)
          AND (@MaChiNhanh IS NULL OR MaChiNhanh=@MaChiNhanh)
          AND (@TuNgay IS NULL OR CAST(NgayLap AS DATE)>=@TuNgay)
          AND (@DenNgay IS NULL OR CAST(NgayLap AS DATE)<=@DenNgay)
          AND (@MaSP IS NULL OR MaSP=@MaSP)
          AND (@MaKM IS NULL OR MaKM=@MaKM)
        ORDER BY NgayLap DESC, MaHD, MaSP;
        RETURN;
    END;
    SELECT HD.MaHD, HD.NgayLap, HD.MaChiNhanh, CN.TenChiNhanh,
           HD.MaNV, NV.HoTen AS TenNhanVien, HD.PhuongThucThanhToan,
           HD.TongTien, dbo.FN_TinhTongTienHoaDon(HD.MaHD) AS TongTienTinhDuoc,
           HD.TrangThai
    FROM dbo.HOA_DON HD
    JOIN dbo.CHI_NHANH CN ON HD.MaChiNhanh = CN.MaChiNhanh
    JOIN dbo.NHAN_VIEN NV ON HD.MaNV = NV.MaNV
    WHERE (@MaHD IS NULL OR HD.MaHD = @MaHD)
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh)
      AND (@TuNgay IS NULL OR CAST(HD.NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(HD.NgayLap AS DATE) <= @DenNgay)
      AND ((@MaSP IS NULL AND @MaKM IS NULL) OR EXISTS (
          SELECT 1 FROM dbo.CT_HOA_DON CT WHERE CT.MaHD=HD.MaHD
          AND (@MaSP IS NULL OR CT.MaSP=@MaSP)
          AND (@MaKM IS NULL OR CT.MaKM=@MaKM)))
    ORDER BY HD.NgayLap DESC, HD.MaHD;
END;
GO

-- 2. Lich su nhap hang: bao gom phieu cho xac nhan / da huy.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuNhapHang
    @MaPN VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaKho VARCHAR(20) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaNCC VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuNhapHang
    WHERE (@MaPN IS NULL OR MaPN = @MaPN)
      AND (@MaKho IS NULL OR MaKho = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@MaNCC IS NULL OR MaNCC = @MaNCC)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayTao AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayTao AS DATE) <= @DenNgay)
    ORDER BY NgayTao DESC, MaPN, MaSP;
END;
GO

-- 3. Lich su chuyen kho: loc theo kho gui/nhan, ngay lap va trang thai.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuChuyenKho
    @MaPC VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuChuyenKho
    WHERE (@MaPC IS NULL OR MaPC = @MaPC)
      AND (@MaKho IS NULL OR KhoGui = @MaKho OR KhoNhan = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanhGui = @MaChiNhanh OR MaChiNhanhNhan = @MaChiNhanh)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayLap AS DATE) <= @DenNgay)
    ORDER BY NgayLap DESC, MaPC, MaSP;
END;
GO

-- 4. Lich su tra hang: chi doc, khong cap nhat ton kho.
CREATE OR ALTER PROCEDURE dbo.SP_TraCuuLichSuTraHang
    @MaPTH VARCHAR(20) = NULL,
    @MaHD VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_LichSuTraHang
    WHERE (@MaPTH IS NULL OR MaPTH = @MaPTH)
      AND (@MaHD IS NULL OR MaHD = @MaHD)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayTra AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayTra AS DATE) <= @DenNgay)
    ORDER BY NgayTra DESC, MaPTH, MaSP;
END;
GO

-- 5. Doanh thu theo chi nhanh: dung View da gom chi tiet theo MaHD.
-- Giu ca chi nhanh chua phat sinh hoa don.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeDoanhThuChiNhanh
    @MaChiNhanh VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT CN.MaChiNhanh, CN.TenChiNhanh,
           ISNULL(SUM(CAST(V.SoHoaDon AS BIGINT)), 0) AS SoHoaDon,
           ISNULL(SUM(V.DoanhThu), 0) AS DoanhThu,
           ISNULL(SUM(V.TongSoLuongBan), 0) AS TongSoLuongBan,
           ISNULL(SUM(V.TongGiamGia), 0) AS TongGiamGia
    FROM dbo.CHI_NHANH CN
    LEFT JOIN dbo.VW_DoanhThuTheoNgay V ON CN.MaChiNhanh = V.MaChiNhanh
        AND (@TuNgay IS NULL OR V.Ngay >= @TuNgay)
        AND (@DenNgay IS NULL OR V.Ngay <= @DenNgay)
    WHERE (@MaChiNhanh IS NULL OR CN.MaChiNhanh = @MaChiNhanh)
    GROUP BY CN.MaChiNhanh, CN.TenChiNhanh
    ORDER BY DoanhThu DESC, CN.MaChiNhanh;
END;
GO

-- 6. Doanh thu theo ngay/thang va chi nhanh.
-- Loc tu View theo ngay truoc khi gom thang de dung ca ky le thang.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeDoanhThuThoiGian
    @TuNgay DATE,
    @DenNgay DATE,
    @LoaiThongKe NVARCHAR(10) = N'Ngày',
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    IF @LoaiThongKe = N'Ngày'
    BEGIN
        SELECT Ngay, MaChiNhanh, TenChiNhanh, SoHoaDon, DoanhThu,
               TongSoLuongBan, TongGiamGia
        FROM dbo.VW_DoanhThuTheoNgay
        WHERE Ngay BETWEEN @TuNgay AND @DenNgay
          AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
        ORDER BY Ngay, MaChiNhanh;
    END
    ELSE IF @LoaiThongKe = N'Tháng'
    BEGIN
        SELECT YEAR(Ngay) AS Nam, MONTH(Ngay) AS Thang, MaChiNhanh, TenChiNhanh,
               SUM(CAST(SoHoaDon AS BIGINT)) AS SoHoaDon, SUM(DoanhThu) AS DoanhThu,
               SUM(TongSoLuongBan) AS TongSoLuongBan, SUM(TongGiamGia) AS TongGiamGia
        FROM dbo.VW_DoanhThuTheoNgay
        WHERE Ngay BETWEEN @TuNgay AND @DenNgay
          AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
        GROUP BY YEAR(Ngay), MONTH(Ngay), MaChiNhanh, TenChiNhanh
        ORDER BY Nam, Thang, MaChiNhanh;
    END
    ELSE THROW 50002, N'Chỉ hỗ trợ thống kê theo ngày hoặc tháng.', 1;
END;
GO

-- 7. San pham ban chay: ban GOP, chua tru doi/tra, dong nhat Function va View.
-- View ban chay hien tai khong co ngay/CN, nen tong hop bang goc sau khi loc.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeSanPhamBanChay
    @Top INT = 5,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;
    END;
    IF @VaiTro='VT04' THROW 50013, N'Tài khoản kho không có quyền báo cáo bán hàng.', 1;

    IF @Top IS NULL OR @Top <= 0 THROW 50003, N'Số lượng sản phẩm phải lớn hơn 0.', 1;
    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT TOP (@Top) SP.MaSP, SP.TenSP,
           SUM(CAST(CT.SoLuong AS BIGINT)) AS TongSoLuongBan,
           SUM(CT.ThanhTien) AS TongDoanhThu,
           DENSE_RANK() OVER (ORDER BY SUM(CAST(CT.SoLuong AS BIGINT)) DESC) AS XepHang
    FROM dbo.CT_HOA_DON CT
    JOIN dbo.SAN_PHAM SP ON CT.MaSP = SP.MaSP
    JOIN dbo.HOA_DON HD ON CT.MaHD = HD.MaHD
    WHERE HD.TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh)
      AND (@TuNgay IS NULL OR CAST(HD.NgayLap AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(HD.NgayLap AS DATE) <= @DenNgay)
    GROUP BY SP.MaSP, SP.TenSP
    ORDER BY TongSoLuongBan DESC, SP.MaSP;
END;
GO

-- 8. Nhap - xuat - ton theo ky, kho, san pham, trang thai.
-- Khong cong TonDau/TonCuoi cua tung ngay; khong dung cot TonHienTai da bo.
-- Khong co nhat ky truoc/trong ky: TonDau/TonCuoi NULL, khong tu tao ton.
-- Neu co nhat ky truoc ky, lay ton sau gan nhat lam ton dau; kiem tra dut chuoi.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeNhapXuatTon
    @MaKho VARCHAR(20) = NULL,
    @MaSP VARCHAR(20) = NULL,
    @TrangThaiHang NVARCHAR(50) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    ;WITH KeysKho AS (
        SELECT MaKho, MaSP, TrangThaiHang FROM dbo.TON_KHO
        UNION
        SELECT MaKho, MaSP, TrangThaiHang FROM dbo.LICH_SU_BIEN_DONG_TON_KHO
    ), A AS (
        SELECT K.MaKho, K.TenKho, K.LoaiKho, K.MaChiNhanh, CN.TenChiNhanh,
               X.MaSP, SP.TenSP, X.TrangThaiHang,
               COALESCE(P.SoLuongSau, F.SoLuongTruoc) AS TonDau,
               ISNULL(M.TongNhap, 0) AS TongNhap,
               ISNULL(M.TongXuat, 0) AS TongXuat,
               ISNULL(M.DieuChinhVaBienDongKhac, 0) AS DieuChinhVaBienDongKhac,
               ISNULL(M.TongBienDong, 0) AS TongBienDong,
               COALESCE(L.SoLuongSau, P.SoLuongSau) AS TonCuoiNhatKy,
               ISNULL(M.SoLoiLienTuc, 0) AS SoLoiLienTuc,
               ISNULL(M.SoLoiPhepTinh, 0) AS SoLoiPhepTinh,
               ISNULL(M.SoNgayBienDong, 0) AS SoNgayBienDong
        FROM KeysKho X
        JOIN dbo.KHO K ON X.MaKho = K.MaKho
        LEFT JOIN dbo.CHI_NHANH CN ON K.MaChiNhanh = CN.MaChiNhanh
        JOIN dbo.SAN_PHAM SP ON X.MaSP = SP.MaSP
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongSau
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND @TuNgay IS NOT NULL AND CAST(B.ThoiGian AS DATE) < @TuNgay
            ORDER BY B.ThoiGian DESC, B.MaBD DESC
        ) P
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongTruoc
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR CAST(B.ThoiGian AS DATE) >= @TuNgay)
              AND (@DenNgay IS NULL OR CAST(B.ThoiGian AS DATE) <= @DenNgay)
            ORDER BY B.ThoiGian, B.MaBD
        ) F
        OUTER APPLY (
            SELECT TOP 1 B.SoLuongSau
            FROM dbo.LICH_SU_BIEN_DONG_TON_KHO B
            WHERE B.MaKho = X.MaKho AND B.MaSP = X.MaSP AND B.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR CAST(B.ThoiGian AS DATE) >= @TuNgay)
              AND (@DenNgay IS NULL OR CAST(B.ThoiGian AS DATE) <= @DenNgay)
            ORDER BY B.ThoiGian DESC, B.MaBD DESC
        ) L
        OUTER APPLY (
            SELECT SUM(V.TongNhap) AS TongNhap, SUM(V.TongXuat) AS TongXuat,
                   SUM(V.DieuChinhVaBienDongKhac) AS DieuChinhVaBienDongKhac,
                   SUM(V.TongBienDong) AS TongBienDong,
                   SUM(V.SoLoiLienTuc) AS SoLoiLienTuc, SUM(V.SoLoiPhepTinh) AS SoLoiPhepTinh,
                   COUNT(*) AS SoNgayBienDong
            FROM dbo.VW_BaoCaoNhapXuatTon V
            WHERE V.MaKho = X.MaKho AND V.MaSP = X.MaSP AND V.TrangThaiHang = X.TrangThaiHang
              AND (@TuNgay IS NULL OR V.Ngay >= @TuNgay)
              AND (@DenNgay IS NULL OR V.Ngay <= @DenNgay)
        ) M
        WHERE (@MaKho IS NULL OR X.MaKho = @MaKho)
          AND (@MaSP IS NULL OR X.MaSP = @MaSP)
          AND (@TrangThaiHang IS NULL OR X.TrangThaiHang = @TrangThaiHang)
          AND (@MaChiNhanh IS NULL OR K.MaChiNhanh = @MaChiNhanh)
    )
    SELECT A.*, TonDau + TongBienDong AS TonCuoi,
           TonCuoiNhatKy - (TonDau + TongBienDong) AS ChenhLechNhatKy,
           CASE WHEN TonDau IS NULL THEN N'Chưa đủ nhật ký'
                WHEN SoLoiLienTuc > 0 OR SoLoiPhepTinh > 0
                     OR TonCuoiNhatKy <> TonDau + TongBienDong THEN N'Cần đối chiếu'
                WHEN SoNgayBienDong = 0 THEN N'Không có biến động ghi nhận trong kỳ'
                ELSE N'Khớp trong nhật ký' END AS KetQuaKiemTra
    FROM A
    ORDER BY MaKho, MaSP, TrangThaiHang;
END;
GO

-- 9. Ket qua kiem ke: phan biet nguoi kiem ke va nguoi duyet.
CREATE OR ALTER PROCEDURE dbo.SP_ThongKeKetQuaKiemKe
    @MaKho VARCHAR(20) = NULL,
    @TuNgay DATE = NULL,
    @DenNgay DATE = NULL,
    @KetQua NVARCHAR(50) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @TrangThai NVARCHAR(50) = NULL,
    @MaSP VARCHAR(20) = NULL,
    @TenDangNhap VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    -- Không tin mã chi nhánh / kho từ client.
    DECLARE @VaiTro VARCHAR(20), @CNQuyen VARCHAR(20), @KhoQuyen VARCHAR(20);
    SELECT @VaiTro=NV.MaVaiTro, @CNQuyen=NV.MaChiNhanh, @KhoQuyen=NV.MaKho
    FROM dbo.TAI_KHOAN TK JOIN dbo.NHAN_VIEN NV ON TK.MaNV=NV.MaNV
    WHERE TK.TenDangNhap=@TenDangNhap AND TK.TrangThaiHoatDong=N'Đang hoạt động';
    IF @VaiTro IS NULL OR @VaiTro NOT IN ('VT01','VT02','VT03','VT04')
        THROW 50010, N'Tài khoản không hợp lệ hoặc không hoạt động.', 1;
    IF @VaiTro IN ('VT02','VT03')
    BEGIN
        IF @CNQuyen IS NULL OR (@MaChiNhanh IS NOT NULL AND @MaChiNhanh<>@CNQuyen)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaChiNhanh=@CNQuyen;

        IF @MaKho IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@MaKho AND MaChiNhanh=@CNQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
    END;

    IF @VaiTro='VT04'
    BEGIN
        IF @KhoQuyen IS NULL OR (@MaKho IS NOT NULL AND @MaKho<>@KhoQuyen)
            THROW 50012, N'Không có quyền truy cập kho này.', 1;
        IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.KHO WHERE MaKho=@KhoQuyen AND MaChiNhanh=@MaChiNhanh)
            THROW 50011, N'Không có quyền truy cập chi nhánh này.', 1;
        SET @MaKho=@KhoQuyen;
    END;

    IF @TuNgay > @DenNgay THROW 50001, N'Khoảng thời gian không hợp lệ.', 1;
    SELECT * FROM dbo.VW_KetQuaKiemKe
    WHERE (@MaKho IS NULL OR MaKho = @MaKho)
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh)
      AND (@MaSP IS NULL OR MaSP = @MaSP)
      AND (@KetQua IS NULL OR KetQuaKiemKe = @KetQua)
      AND (@TrangThai IS NULL OR TrangThai = @TrangThai)
      AND (@TuNgay IS NULL OR CAST(NgayKiemKe AS DATE) >= @TuNgay)
      AND (@DenNgay IS NULL OR CAST(NgayKiemKe AS DATE) <= @DenNgay)
    ORDER BY NgayKiemKe DESC, MaPKK, MaSP, TrangThaiHang;
END;
GO

PRINT N'StoredProcedure_TV5_LanHuong: hoàn tất tạo 9 Stored Procedure báo cáo/tra cứu.';
GO

USE QuanLyBanHangDaChiNhanh;
GO

-- 1. Tổng tiền hóa đơn: ThanhTien là thành tiền sau giảm giá.
CREATE OR ALTER FUNCTION dbo.FN_TinhTongTienHoaDon
(
    @MaHD VARCHAR(20)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @TongTien DECIMAL(18,2);
    SELECT @TongTien = ISNULL(SUM(ThanhTien), 0)
    FROM dbo.CT_HOA_DON
    WHERE MaHD = @MaHD;
    RETURN @TongTien;
END;
GO

-- 2. Tồn kho theo sản phẩm, chi nhánh, kho và trạng thái.
-- NULL ở mã chi nhánh/kho: không lọc theo tiêu chí đó.
-- NULL ở trạng thái: tổng tồn mọi trạng thái, KHÔNG phải tồn bán được.
-- Mặc định hàng bán được; khi gọi bằng SELECT phải truyền DEFAULT rõ ràng.
CREATE OR ALTER FUNCTION dbo.FN_TinhSoLuongTonKho
(
    @MaSP VARCHAR(20),
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL,
    @TrangThaiHang NVARCHAR(50) = N'Hàng bán được'
)
RETURNS INT
AS
BEGIN
    DECLARE @SoLuongTon INT;
    SELECT @SoLuongTon = ISNULL(SUM(TK.SoLuongTon), 0)
    FROM dbo.TON_KHO TK
    JOIN dbo.KHO K ON TK.MaKho = K.MaKho
    WHERE TK.MaSP = @MaSP
      AND (@MaChiNhanh IS NULL OR K.MaChiNhanh = @MaChiNhanh)
      AND (@MaKho IS NULL OR TK.MaKho = @MaKho)
      AND (@TrangThaiHang IS NULL OR TK.TrangThaiHang = @TrangThaiHang);
    RETURN @SoLuongTon;
END;
GO

-- 3. Doanh thu hóa đơn đã thanh toán theo thời gian và chi nhánh.
-- NULL ở mã chi nhánh: toàn hệ thống. Ngày không hợp lệ: NULL.
CREATE OR ALTER FUNCTION dbo.FN_TinhDoanhThu
(
    @TuNgay DATE,
    @DenNgay DATE,
    @MaChiNhanh VARCHAR(20) = NULL
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        RETURN NULL;
    DECLARE @DoanhThu DECIMAL(18,2);
    SELECT @DoanhThu = ISNULL(SUM(TongTien), 0)
    FROM dbo.HOA_DON
    WHERE CAST(NgayLap AS DATE) BETWEEN @TuNgay AND @DenNgay
      AND TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR MaChiNhanh = @MaChiNhanh);
    RETURN @DoanhThu;
END;
GO

-- 4. Số lượng bán GỘP theo sản phẩm, thời gian và chi nhánh.
-- Không trừ đổi/trả; thống nhất với View sản phẩm bán chạy hiện tại.
CREATE OR ALTER FUNCTION dbo.FN_TongSoLuongSanPhamBan
(
    @MaSP VARCHAR(20),
    @TuNgay DATE,
    @DenNgay DATE,
    @MaChiNhanh VARCHAR(20) = NULL
)
RETURNS INT
AS
BEGIN
    IF @TuNgay IS NULL OR @DenNgay IS NULL OR @TuNgay > @DenNgay
        RETURN NULL;
    DECLARE @TongSoLuong INT;
    SELECT @TongSoLuong = ISNULL(SUM(CT.SoLuong), 0)
    FROM dbo.CT_HOA_DON CT
    JOIN dbo.HOA_DON HD ON CT.MaHD = HD.MaHD
    WHERE CT.MaSP = @MaSP
      AND CAST(HD.NgayLap AS DATE) BETWEEN @TuNgay AND @DenNgay
      AND HD.TrangThai = N'Đã thanh toán'
      AND (@MaChiNhanh IS NULL OR HD.MaChiNhanh = @MaChiNhanh);
    RETURN @TongSoLuong;
END;
GO

PRINT N'function_TV5_LanHuong: hoàn tất tạo 4 Function chuẩn.';
GO

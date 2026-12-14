/* =====================================================================
   TV3 – FILE 03: FUNCTION + VIEW (viết trên đúng cấu trúc bảng của file nhom7-do an CSDL.sql)
   Không có TRIGGER: theo ghi chú đầu file nhom7-do an CSDL.sql, phần Trigger do thành viên khác phụ trách.
   Mọi quy tắc nghiệp vụ trong TV3 được kiểm tra trong Stored Procedure.
   Mã vai trò: VT01 Admin · VT02 Quản lý chi nhánh · VT03 Nhân viên bán hàng · VT04 Nhân viên kho
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   FUNCTION
   --------------------------------------------------------------------- */
-- BR08: thời hạn đổi trả CỐ ĐỊNH 3 ngày (người gọi SP không thay đổi được)
CREATE OR ALTER FUNCTION dbo.fn_SoNgayDoiTra ()
RETURNS INT
AS
BEGIN
    RETURN 3;
END;
GO

-- Giá bán hiệu lực tại thời điểm @Ngay: bản ghi có NgayBatDauApDung <= @Ngay gần @Ngay nhất
CREATE OR ALTER FUNCTION dbo.fn_GiaBanHienTai (@MaSP VARCHAR(20), @Ngay DATETIME2)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Gia DECIMAL(18,2);
    SELECT TOP 1 @Gia = GiaMoi
    FROM dbo.LICH_SU_GIA_BAN
    WHERE MaSP = @MaSP AND NgayBatDauApDung <= @Ngay
    ORDER BY NgayBatDauApDung DESC;
    RETURN @Gia;
END;
GO

-- BR10: khuyến mãi còn hiệu lực của sản phẩm tại @Ngay; nhiều chương trình thì chọn mức giảm (quy ra tiền / 1 đơn vị) lớn nhất
CREATE OR ALTER FUNCTION dbo.fn_KhuyenMaiTotNhat (@MaSP VARCHAR(20), @Ngay DATETIME2)
RETURNS TABLE
AS
RETURN
(
    SELECT TOP 1
        k.MaKM,
        CAST(CASE WHEN k.HinhThucGiamGia = N'Phần trăm' THEN g.Gia * ct.MucGiam / 100.0 ELSE ct.MucGiam END AS DECIMAL(18,2)) AS MucGiamTrenDonVi
    FROM dbo.KHUYEN_MAI k
    JOIN dbo.CHI_TIET_KHUYEN_MAI ct ON ct.MaKM = k.MaKM AND ct.MaSP = @MaSP
    CROSS JOIN (SELECT dbo.fn_GiaBanHienTai(@MaSP, @Ngay) AS Gia) g
    WHERE g.Gia IS NOT NULL AND @Ngay >= k.NgayBatDau AND @Ngay <= k.NgayKetThuc
    ORDER BY MucGiamTrenDonVi DESC
);
GO

-- Tồn khả dụng = "Hàng bán được"
CREATE OR ALTER FUNCTION dbo.fn_TonKhaDung (@MaKho VARCHAR(20), @MaSP VARCHAR(20))
RETURNS INT
AS
BEGIN
    RETURN ISNULL((SELECT SUM(SoLuongTon) FROM dbo.TON_KHO
                   WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = N'Hàng bán được'), 0);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_KhoCuaChiNhanh (@MaChiNhanh VARCHAR(20))
RETURNS VARCHAR(20)
AS
BEGIN
    RETURN (SELECT MaKho FROM dbo.KHO WHERE MaChiNhanh = @MaChiNhanh);
END;
GO

-- Mã vai trò của nhân viên; NULL nếu không tồn tại hoặc tài khoản đã "Ngừng hoạt động" (nghỉ việc)
CREATE OR ALTER FUNCTION dbo.fn_VaiTro (@MaNV VARCHAR(20))
RETURNS VARCHAR(20)
AS
BEGIN
    RETURN (SELECT nv.MaVaiTro FROM dbo.NHAN_VIEN nv
            WHERE nv.MaNV = @MaNV
              AND NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN tk WHERE tk.MaNV = nv.MaNV AND tk.TrangThaiHoatDong = N'Ngừng hoạt động'));
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_ChiNhanhCuaNV (@MaNV VARCHAR(20))
RETURNS VARCHAR(20)
AS
BEGIN
    RETURN (SELECT MaChiNhanh FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV AND dbo.fn_VaiTro(@MaNV) IS NOT NULL);
END;
GO

-- Kho mặc định trong phạm vi của người dùng: NV kho = kho được gán; Quản lý/NV bán hàng = kho của chi nhánh; Admin = NULL (toàn hệ thống)
CREATE OR ALTER FUNCTION dbo.fn_KhoMacDinh (@MaNV VARCHAR(20))
RETURNS VARCHAR(20)
AS
BEGIN
    RETURN (SELECT CASE WHEN nv.MaVaiTro = 'VT04' THEN nv.MaKho
                        WHEN nv.MaVaiTro IN ('VT02', 'VT03') THEN (SELECT k.MaKho FROM dbo.KHO k WHERE k.MaChiNhanh = nv.MaChiNhanh)
                        ELSE NULL END
            FROM dbo.NHAN_VIEN nv WHERE nv.MaNV = @MaNV AND dbo.fn_VaiTro(@MaNV) IS NOT NULL);
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_PhamViKho (@MaNV VARCHAR(20), @MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_VaiTro(@MaNV) = 'VT01' THEN 1
                WHEN dbo.fn_KhoMacDinh(@MaNV) = @MaKho THEN 1
                ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_LaNhanVienKho (@MaNV VARCHAR(20), @MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_VaiTro(@MaNV) = 'VT04' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV AND MaKho = @MaKho)
                THEN 1 ELSE 0 END;
END;
GO

-- Quản lý chi nhánh của chi nhánh sở hữu kho này
CREATE OR ALTER FUNCTION dbo.fn_QuanLyKho (@MaNV VARCHAR(20), @MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_VaiTro(@MaNV) = 'VT02'
                 AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv JOIN dbo.KHO k ON k.MaChiNhanh = nv.MaChiNhanh WHERE nv.MaNV = @MaNV AND k.MaKho = @MaKho)
                THEN 1 ELSE 0 END;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_QuanLyChiNhanh (@MaNV VARCHAR(20), @MaChiNhanh VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_VaiTro(@MaNV) = 'VT02' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV AND MaChiNhanh = @MaChiNhanh)
                THEN 1 ELSE 0 END;
END;
GO

-- Người duyệt nhập hàng / hủy hàng / kiểm kê: Admin cho Tổng kho, Quản lý chi nhánh cho kho chi nhánh mình
CREATE OR ALTER FUNCTION dbo.fn_NguoiDuyetKho (@MaNV VARCHAR(20), @MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE
        WHEN dbo.fn_VaiTro(@MaNV) = 'VT01' AND EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND LoaiKho = N'Tổng kho') THEN 1
        WHEN dbo.fn_QuanLyKho(@MaNV, @MaKho) = 1 THEN 1
        ELSE 0 END;
END;
GO

-- Người duyệt / xử lý chuyển kho: Admin, hoặc Quản lý chi nhánh của kho gửi hoặc kho nhận (chỉ cần 01 người)
CREATE OR ALTER FUNCTION dbo.fn_NguoiDuyetChuyenKho (@MaNV VARCHAR(20), @KhoGui VARCHAR(20), @KhoNhan VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN dbo.fn_VaiTro(@MaNV) = 'VT01' THEN 1
                WHEN dbo.fn_QuanLyKho(@MaNV, @KhoGui) = 1 THEN 1
                WHEN dbo.fn_QuanLyKho(@MaNV, @KhoNhan) = 1 THEN 1
                ELSE 0 END;
END;
GO

-- Kho đang có đợt kiểm kê chưa xong => TẠM DỪNG mọi nghiệp vụ làm thay đổi tồn kho của kho đó (xem sp_CapNhatTonKho)
CREATE OR ALTER FUNCTION dbo.fn_KhoDangKiemKe (@MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE WHEN EXISTS (SELECT 1 FROM dbo.PHIEU_KIEM_KE WHERE MaKho = @MaKho AND TrangThai IN (N'Đang kiểm kê', N'Chờ phê duyệt'))
                THEN 1 ELSE 0 END;
END;
GO

-- Kho còn chứng từ chờ xử lý / đang vận chuyển (chặn chuyển kho/chi nhánh sang "Ngừng hoạt động")
CREATE OR ALTER FUNCTION dbo.fn_KhoConPhieuChoXuLy (@MaKho VARCHAR(20))
RETURNS BIT
AS
BEGIN
    RETURN CASE
        WHEN EXISTS (SELECT 1 FROM dbo.PHIEU_NHAP WHERE MaKho = @MaKho AND TrangThai = N'Chờ xác nhận')
          OR EXISTS (SELECT 1 FROM dbo.PHIEU_CHUYEN WHERE (KhoGui = @MaKho OR KhoNhan = @MaKho) AND TrangThai NOT IN (N'Đã hoàn tất', N'Từ chối', N'Đã hủy'))
          OR EXISTS (SELECT 1 FROM dbo.PHIEU_KIEM_KE WHERE MaKho = @MaKho AND TrangThai IN (N'Đang kiểm kê', N'Chờ phê duyệt'))
          OR EXISTS (SELECT 1 FROM dbo.HANG_HUY WHERE MaKho = @MaKho AND TrangThai = N'Chờ duyệt')
          OR EXISTS (SELECT 1 FROM dbo.PHIEU_TRA_HANG p JOIN dbo.KHO k ON k.MaChiNhanh = p.MaChiNhanh WHERE k.MaKho = @MaKho AND p.TrangThai = N'Chờ xác nhận')
        THEN 1 ELSE 0 END;
END;
GO

/* ---------------------------------------------------------------------
   VIEW
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_TonKhoChiTiet
AS
SELECT k.MaKho, k.TenKho, k.LoaiKho, sp.MaSP, sp.TenSP, dm.TenDanhMuc,
       tk.TrangThaiHang, tk.SoLuongTon, tk.NgayCapNhat
FROM dbo.TON_KHO tk
JOIN dbo.KHO k       ON k.MaKho = tk.MaKho
JOIN dbo.SAN_PHAM sp ON sp.MaSP = tk.MaSP
JOIN dbo.DANH_MUC dm ON dm.MaDanhMuc = sp.MaDanhMuc;
GO

-- Tồn theo từng trạng thái; TongTonThucTe = bán được + hỏng + hết hạn + chờ kiểm tra (hàng đang nằm trong kho);
-- "đang vận chuyển" lấy từ CHI_TIET_PHIEU_CHUYEN.SoLuongDangVanChuyen (đi từ kho này / đến kho này)
CREATE OR ALTER VIEW dbo.vw_TonKhoTongHop
AS
WITH t AS (
    SELECT k.MaKho, k.TenKho, k.LoaiKho, sp.MaSP, sp.TenSP, dm.TenDanhMuc,
           SUM(CASE WHEN tk.TrangThaiHang = N'Hàng bán được' THEN tk.SoLuongTon ELSE 0 END) AS HangBanDuoc,
           SUM(CASE WHEN tk.TrangThaiHang = N'Chờ kiểm tra'  THEN tk.SoLuongTon ELSE 0 END) AS ChoKiemTra,
           SUM(CASE WHEN tk.TrangThaiHang = N'Hàng hỏng'     THEN tk.SoLuongTon ELSE 0 END) AS HangHong,
           SUM(CASE WHEN tk.TrangThaiHang = N'Hàng hết hạn'  THEN tk.SoLuongTon ELSE 0 END) AS HangHetHan,
           SUM(tk.SoLuongTon) AS TongTonThucTe
    FROM dbo.TON_KHO tk
    JOIN dbo.KHO k       ON k.MaKho = tk.MaKho
    JOIN dbo.SAN_PHAM sp ON sp.MaSP = tk.MaSP
    JOIN dbo.DANH_MUC dm ON dm.MaDanhMuc = sp.MaDanhMuc
    GROUP BY k.MaKho, k.TenKho, k.LoaiKho, sp.MaSP, sp.TenSP, dm.TenDanhMuc
)
SELECT t.*,
       ISNULL((SELECT SUM(c.SoLuongDangVanChuyen) FROM dbo.PHIEU_CHUYEN p JOIN dbo.CHI_TIET_PHIEU_CHUYEN c ON c.MaPC = p.MaPC
               WHERE p.KhoGui = t.MaKho AND c.MaSP = t.MaSP AND p.TrangThai IN (N'Đang vận chuyển', N'Nhận một phần')), 0) AS DangChuyenDi,
       ISNULL((SELECT SUM(c.SoLuongDangVanChuyen) FROM dbo.PHIEU_CHUYEN p JOIN dbo.CHI_TIET_PHIEU_CHUYEN c ON c.MaPC = p.MaPC
               WHERE p.KhoNhan = t.MaKho AND c.MaSP = t.MaSP AND p.TrangThai IN (N'Đang vận chuyển', N'Nhận một phần')), 0) AS DangChuyenDen
FROM t;
GO

-- Cảnh báo sắp hết hàng bán được (<= 10) hoặc còn hàng hỏng / hết hạn / chờ kiểm tra tồn đọng
CREATE OR ALTER VIEW dbo.vw_CanhBaoTonKho
AS
SELECT MaKho, TenKho, MaSP, TenSP, HangBanDuoc, ChoKiemTra, HangHong, HangHetHan,
       CASE WHEN HangBanDuoc <= 10 THEN N'Sắp hết hàng' ELSE N'' END
     + CASE WHEN HangBanDuoc <= 10 AND (HangHong > 0 OR HangHetHan > 0 OR ChoKiemTra > 0) THEN N'; ' ELSE N'' END
     + CASE WHEN HangHong > 0 OR HangHetHan > 0 OR ChoKiemTra > 0 THEN N'Có hàng hỏng/hết hạn/chờ kiểm tra chưa xử lý' ELSE N'' END AS CanhBao
FROM dbo.vw_TonKhoTongHop
WHERE HangBanDuoc <= 10 OR HangHong > 0 OR HangHetHan > 0 OR ChoKiemTra > 0;
GO

CREATE OR ALTER VIEW dbo.vw_ChiTietHoaDon
AS
SELECT hd.MaHD, hd.NgayLap, cn.MaChiNhanh, cn.TenChiNhanh, nv.MaNV, nv.HoTen AS TenNhanVien,
       hd.PhuongThucThanhToan, sp.MaSP, sp.TenSP, ct.SoLuong, ct.DonGia, ct.MaKM,
       ct.MucGiamGia, ct.GiaBanSauGiam, ct.ThanhTien, hd.TongTien
FROM dbo.HOA_DON hd
JOIN dbo.CT_HOA_DON ct ON ct.MaHD = hd.MaHD
JOIN dbo.SAN_PHAM sp   ON sp.MaSP = ct.MaSP
JOIN dbo.CHI_NHANH cn  ON cn.MaChiNhanh = hd.MaChiNhanh
JOIN dbo.NHAN_VIEN nv  ON nv.MaNV = hd.MaNV;
GO

CREATE OR ALTER VIEW dbo.vw_DoanhThuThang
AS
SELECT cn.MaChiNhanh, cn.TenChiNhanh, YEAR(hd.NgayLap) AS Nam, MONTH(hd.NgayLap) AS Thang,
       COUNT(*) AS SoHoaDon, SUM(hd.TongTien) AS DoanhThuThucThu
FROM dbo.HOA_DON hd
JOIN dbo.CHI_NHANH cn ON cn.MaChiNhanh = hd.MaChiNhanh
WHERE hd.TrangThai = N'Đã thanh toán'
GROUP BY cn.MaChiNhanh, cn.TenChiNhanh, YEAR(hd.NgayLap), MONTH(hd.NgayLap);
GO

-- dbo.VW_SanPhamBanChay đã được hợp nhất làm 1 bản chuẩn duy nhất tại view_TV5_LanHuong.sql
-- (có lọc HOA_DON.TrangThai = N'Đã thanh toán' và xếp hạng DENSE_RANK).
GO

CREATE OR ALTER VIEW dbo.vw_SanPhamGiaHienTai
AS
SELECT sp.MaSP, sp.TenSP, dm.TenDanhMuc, sp.DonViTinh,
       dbo.fn_GiaBanHienTai(sp.MaSP, SYSDATETIME()) AS GiaBan,
       km.MaKM, ISNULL(km.MucGiamTrenDonVi, 0) AS MucGiamTrenDonVi,
       dbo.fn_GiaBanHienTai(sp.MaSP, SYSDATETIME()) - ISNULL(km.MucGiamTrenDonVi, 0) AS GiaSauKhuyenMai
FROM dbo.SAN_PHAM sp
JOIN dbo.DANH_MUC dm ON dm.MaDanhMuc = sp.MaDanhMuc
OUTER APPLY dbo.fn_KhuyenMaiTotNhat(sp.MaSP, SYSDATETIME()) km;
GO

-- Chứng từ đang chờ người có thẩm quyền xử lý
CREATE OR ALTER VIEW dbo.vw_ChungTuChoXuLy
AS
SELECT N'Phiếu nhập' AS LoaiChungTu, pn.MaPN AS MaChungTu, pn.MaKho, k.MaChiNhanh, pn.NgayTao AS NgayLap, pn.NguoiTao AS NguoiLap, pn.TrangThai
FROM dbo.PHIEU_NHAP pn JOIN dbo.KHO k ON k.MaKho = pn.MaKho
WHERE pn.TrangThai = N'Chờ xác nhận'
UNION ALL
SELECT N'Phiếu chuyển kho', pc.MaPC, pc.KhoGui, k.MaChiNhanh, pc.NgayLap, pc.NguoiLap, pc.TrangThai
FROM dbo.PHIEU_CHUYEN pc JOIN dbo.KHO k ON k.MaKho = pc.KhoGui
WHERE pc.TrangThai IN (N'Chờ duyệt', N'Chờ xử lý chênh lệch')
UNION ALL
SELECT N'Phiếu hủy hàng', hh.MaHH, hh.MaKho, k.MaChiNhanh, hh.NgayHuy, hh.NguoiLap, hh.TrangThai
FROM dbo.HANG_HUY hh JOIN dbo.KHO k ON k.MaKho = hh.MaKho
WHERE hh.TrangThai = N'Chờ duyệt'
UNION ALL
SELECT N'Phiếu kiểm kê', pk.MaPKK, pk.MaKho, k.MaChiNhanh, pk.NgayKiemKe, pk.NguoiKiemKe, pk.TrangThai
FROM dbo.PHIEU_KIEM_KE pk JOIN dbo.KHO k ON k.MaKho = pk.MaKho
WHERE pk.TrangThai = N'Chờ phê duyệt'
UNION ALL
SELECT N'Phiếu trả hàng', pt.MaPTH, k.MaKho, pt.MaChiNhanh, pt.NgayTra, pt.MaNV, pt.TrangThai
FROM dbo.PHIEU_TRA_HANG pt JOIN dbo.KHO k ON k.MaChiNhanh = pt.MaChiNhanh
WHERE pt.TrangThai = N'Chờ xác nhận';
GO
PRINT N'03_Function_View: hoàn tất function và view.';
GO

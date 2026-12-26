/* ============================================================================
   TV3 – HUY (LẬP TRÌNH CSDL NÂNG CAO: SP, TRANSACTION, TRIGGER, TEMPORAL, PHÂN QUYỀN)
   File: TV3_Huy_ThuTuc_Trigger_PhanQuyen.sql
   Lưu ý: Chạy SAU khi đã có CSDL QuanLyBanHangDaChiNhanh (Schema + Seed + Migrations).
   ============================================================================ */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ============================================================================
-- PHẦN 1: SEQUENCE & TABLE TYPE (01_DoiTuongHoTro_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 01: ĐỐI TƯỢNG HỖ TRỢ CHO STORED PROCEDURE (SEQUENCE + TABLE TYPE)
   ---------------------------------------------------------------------
   Chạy SAU file nhom7-do an CSDL.sql của nhóm (KHÔNG sửa file đó).
   File này KHÔNG tạo bảng, KHÔNG thêm cột vào bảng nào.
   - SEQUENCE: sinh mã chứng từ (HD09, PN09, PC09, PTH09, HH09, PKK09 ...), giá trị bắt đầu = mã lớn nhất hiện có + 1.
   - TABLE TYPE: kiểu dữ liệu để truyền danh sách dòng chi tiết vào Stored Procedure (không phải bảng của CSDL).
   Chạy lại nhiều lần được.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @cfg TABLE (Seq SYSNAME, Tbl SYSNAME, Col SYSNAME, Pre INT);
INSERT INTO @cfg VALUES
    (N'seq_HD',  N'HOA_DON',        N'MaHD',  2),
    (N'seq_PN',  N'PHIEU_NHAP',     N'MaPN',  2),
    (N'seq_PC',  N'PHIEU_CHUYEN',   N'MaPC',  2),
    (N'seq_PTH', N'PHIEU_TRA_HANG', N'MaPTH', 3),
    (N'seq_HH',  N'HANG_HUY',       N'MaHH',  2),
    (N'seq_PKK', N'PHIEU_KIEM_KE',  N'MaPKK', 3);

DECLARE @seq SYSNAME, @tbl SYSNAME, @col SYSNAME, @pre INT, @sql NVARCHAR(MAX);
DECLARE cur_seq CURSOR LOCAL FAST_FORWARD FOR SELECT Seq, Tbl, Col, Pre FROM @cfg;
OPEN cur_seq;
FETCH NEXT FROM cur_seq INTO @seq, @tbl, @col, @pre;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF OBJECT_ID(N'dbo.' + @seq, N'SO') IS NULL
    BEGIN
        SET @sql = N'DECLARE @n INT = ISNULL((SELECT MAX(TRY_CAST(SUBSTRING(' + QUOTENAME(@col) + N',' + CAST(@pre + 1 AS NVARCHAR(5))
                 + N',20) AS INT)) FROM dbo.' + QUOTENAME(@tbl) + N'), 0) + 1; '
                 + N'DECLARE @s NVARCHAR(200) = N''CREATE SEQUENCE dbo.' + @seq + N' AS INT START WITH '' + CAST(@n AS NVARCHAR(10)); '
                 + N'EXEC (@s);';
        EXEC (@sql);
    END
    FETCH NEXT FROM cur_seq INTO @seq, @tbl, @col, @pre;
END
CLOSE cur_seq;
DEALLOCATE cur_seq;
GO

IF TYPE_ID(N'dbo.DS_HangBan') IS NULL
    CREATE TYPE dbo.DS_HangBan AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuong INT NOT NULL);
IF TYPE_ID(N'dbo.DS_ChiTietNhap') IS NULL
    CREATE TYPE dbo.DS_ChiTietNhap AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongDuKien INT NOT NULL, DonGiaNhap DECIMAL(18,2) NOT NULL);
IF TYPE_ID(N'dbo.DS_ThucNhan') IS NULL
    CREATE TYPE dbo.DS_ThucNhan AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongThucNhan INT NOT NULL);
IF TYPE_ID(N'dbo.DS_HangTra') IS NULL
    CREATE TYPE dbo.DS_HangTra AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongTra INT NOT NULL, LyDoTra NVARCHAR(500) NULL,
                                         TinhTrangHang NVARCHAR(100) NOT NULL, CachXuLy NVARCHAR(100) NOT NULL,
                                         MaSPDoi VARCHAR(20) NULL, SoLuongDoi INT NULL);
IF TYPE_ID(N'dbo.DS_HangChuyen') IS NULL
    CREATE TYPE dbo.DS_HangChuyen AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongXuat INT NOT NULL);
IF TYPE_ID(N'dbo.DS_NhanChuyen') IS NULL
    CREATE TYPE dbo.DS_NhanChuyen AS TABLE (MaSP VARCHAR(20) NOT NULL, SoLuongNhanLanNay INT NOT NULL);
IF TYPE_ID(N'dbo.DS_KiemKe') IS NULL
    CREATE TYPE dbo.DS_KiemKe AS TABLE (MaSP VARCHAR(20) NOT NULL, TrangThaiHang NVARCHAR(50) NOT NULL, SoLuongThucTe INT NOT NULL, NguyenNhan NVARCHAR(500) NULL);
IF TYPE_ID(N'dbo.DS_KhuyenMaiSP') IS NULL
    CREATE TYPE dbo.DS_KhuyenMaiSP AS TABLE (MaSP VARCHAR(20) NOT NULL, MucGiam DECIMAL(18,2) NOT NULL);
GO
PRINT N'01_DoiTuongHoTro: hoàn tất sequence và table type.';
GO


-- ============================================================================
-- PHẦN 2: TEMPORAL TABLE (4 BẢNG) & 15 INDEX (02_Temporal_Index_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 02: TEMPORAL TABLE + INDEX
   ---------------------------------------------------------------------
   LƯU Ý: đây là file DUY NHẤT của TV3 tác động vào bảng có sẵn, theo yêu cầu "Temporal Table" của phần TV3
   (và mục 7 trong bản nhận xét): với 4 bảng SAN_PHAM, TON_KHO, NHAN_VIEN, KHUYEN_MAI, SQL Server tự thêm 2 cột
   thời gian ẨN (ValidFrom, ValidTo) và tạo bảng lịch sử <Bảng>_LichSu. Cột nghiệp vụ không bị đổi.
   Nếu nhóm chưa muốn bật Temporal thì bỏ qua phần 1 (các file khác không phụ thuộc vào phần này).
   Phần 2 chỉ tạo INDEX (không đổi cấu trúc bảng).
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------- 1. TEMPORAL (system-versioned) ---------- */
DECLARE @DanhSach TABLE (Tbl SYSNAME);
INSERT INTO @DanhSach VALUES (N'SAN_PHAM'), (N'TON_KHO'), (N'NHAN_VIEN'), (N'KHUYEN_MAI');

DECLARE @T SYSNAME, @sqlT NVARCHAR(MAX);
DECLARE cur_tmp CURSOR LOCAL FAST_FORWARD FOR SELECT Tbl FROM @DanhSach;
OPEN cur_tmp;
FETCH NEXT FROM cur_tmp INTO @T;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF EXISTS (SELECT 1 FROM sys.tables WHERE object_id = OBJECT_ID(N'dbo.' + @T) AND temporal_type = 0)
    BEGIN
        SET @sqlT = N'ALTER TABLE dbo.' + QUOTENAME(@T) + N' ADD '
            + N'ValidFrom DATETIME2 GENERATED ALWAYS AS ROW START HIDDEN CONSTRAINT ' + QUOTENAME(N'DF_' + @T + N'_ValidFrom') + N' DEFAULT SYSUTCDATETIME(), '
            + N'ValidTo DATETIME2 GENERATED ALWAYS AS ROW END HIDDEN CONSTRAINT ' + QUOTENAME(N'DF_' + @T + N'_ValidTo') + N' DEFAULT CONVERT(DATETIME2, ''9999-12-31 23:59:59.9999999''), '
            + N'PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo);';
        EXEC (@sqlT);

        SET @sqlT = N'ALTER TABLE dbo.' + QUOTENAME(@T) + N' SET (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.' + QUOTENAME(@T + N'_LichSu') + N'));';
        EXEC (@sqlT);
    END
    FETCH NEXT FROM cur_tmp INTO @T;
END
CLOSE cur_tmp;
DEALLOCATE cur_tmp;
GO

/* ---------- 2. INDEX (PK/UNIQUE đã có sẵn; chỉ thêm index phục vụ truy vấn của các SP) ---------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_HoaDon_ChiNhanh_NgayLap' AND object_id = OBJECT_ID(N'dbo.HOA_DON'))
    CREATE NONCLUSTERED INDEX IX_HoaDon_ChiNhanh_NgayLap ON dbo.HOA_DON (MaChiNhanh, NgayLap) INCLUDE (TongTien, PhuongThucThanhToan, MaNV);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CTHD_MaSP' AND object_id = OBJECT_ID(N'dbo.CT_HOA_DON'))
    CREATE NONCLUSTERED INDEX IX_CTHD_MaSP ON dbo.CT_HOA_DON (MaSP) INCLUDE (SoLuong, ThanhTien);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_LSBD_Kho_SP_ThoiGian' AND object_id = OBJECT_ID(N'dbo.LICH_SU_BIEN_DONG_TON_KHO'))
    CREATE NONCLUSTERED INDEX IX_LSBD_Kho_SP_ThoiGian ON dbo.LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, ThoiGian DESC)
        INCLUDE (LoaiNghiepVu, TrangThaiHang, SoLuongThayDoi, SoLuongSau, MaChungTu);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_LSBD_MaChungTu' AND object_id = OBJECT_ID(N'dbo.LICH_SU_BIEN_DONG_TON_KHO'))
    CREATE NONCLUSTERED INDEX IX_LSBD_MaChungTu ON dbo.LICH_SU_BIEN_DONG_TON_KHO (MaChungTu);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_TonKho_MaSP' AND object_id = OBJECT_ID(N'dbo.TON_KHO'))
    CREATE NONCLUSTERED INDEX IX_TonKho_MaSP ON dbo.TON_KHO (MaSP) INCLUDE (TrangThaiHang, SoLuongTon);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuNhap_ChoXacNhan' AND object_id = OBJECT_ID(N'dbo.PHIEU_NHAP'))
    CREATE NONCLUSTERED INDEX IX_PhieuNhap_ChoXacNhan ON dbo.PHIEU_NHAP (MaKho) WHERE TrangThai = N'Chờ xác nhận';
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuNhap_Kho_NgayTao' AND object_id = OBJECT_ID(N'dbo.PHIEU_NHAP'))
    CREATE NONCLUSTERED INDEX IX_PhieuNhap_Kho_NgayTao ON dbo.PHIEU_NHAP (MaKho, NgayTao) INCLUDE (MaNCC, TrangThai, TongTien);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuChuyen_ChoDuyet' AND object_id = OBJECT_ID(N'dbo.PHIEU_CHUYEN'))
    CREATE NONCLUSTERED INDEX IX_PhieuChuyen_ChoDuyet ON dbo.PHIEU_CHUYEN (KhoGui) WHERE TrangThai = N'Chờ duyệt';
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuChuyen_KhoNhan_TrangThai' AND object_id = OBJECT_ID(N'dbo.PHIEU_CHUYEN'))
    CREATE NONCLUSTERED INDEX IX_PhieuChuyen_KhoNhan_TrangThai ON dbo.PHIEU_CHUYEN (KhoNhan, TrangThai);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuTraHang_MaHD' AND object_id = OBJECT_ID(N'dbo.PHIEU_TRA_HANG'))
    CREATE NONCLUSTERED INDEX IX_PhieuTraHang_MaHD ON dbo.PHIEU_TRA_HANG (MaHD) INCLUDE (TrangThai);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_PhieuKiemKe_Kho_TrangThai' AND object_id = OBJECT_ID(N'dbo.PHIEU_KIEM_KE'))
    CREATE NONCLUSTERED INDEX IX_PhieuKiemKe_Kho_TrangThai ON dbo.PHIEU_KIEM_KE (MaKho, TrangThai);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_KhuyenMai_Ngay' AND object_id = OBJECT_ID(N'dbo.KHUYEN_MAI'))
    CREATE NONCLUSTERED INDEX IX_KhuyenMai_Ngay ON dbo.KHUYEN_MAI (NgayBatDau, NgayKetThuc) INCLUDE (HinhThucGiamGia);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_CTKM_MaSP' AND object_id = OBJECT_ID(N'dbo.CHI_TIET_KHUYEN_MAI'))
    CREATE NONCLUSTERED INDEX IX_CTKM_MaSP ON dbo.CHI_TIET_KHUYEN_MAI (MaSP) INCLUDE (MaKM, MucGiam);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_SanPham_DanhMuc' AND object_id = OBJECT_ID(N'dbo.SAN_PHAM'))
    CREATE NONCLUSTERED INDEX IX_SanPham_DanhMuc ON dbo.SAN_PHAM (MaDanhMuc);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_NhanVien_VaiTro' AND object_id = OBJECT_ID(N'dbo.NHAN_VIEN'))
    CREATE NONCLUSTERED INDEX IX_NhanVien_VaiTro ON dbo.NHAN_VIEN (MaVaiTro, MaChiNhanh, MaKho);
GO
PRINT N'02_Temporal_Index: hoàn tất temporal và index.';
GO


-- ============================================================================
-- PHẦN 3: 16 FUNCTION & 7 VIEW NGHIỆP VỤ (03_Function_View_TV3_Huy.sql)
-- ============================================================================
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


-- ============================================================================
-- PHẦN 4: 21 STORED PROCEDURE HỆ THỐNG & DANH MỤC (04_ThuTuc_HeThong_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 04: STORED PROCEDURE NHÓM HỆ THỐNG / DANH MỤC
   UC01 Đăng nhập · UC03 Tài khoản · UC04 Nhân viên · UC05/UC25 Chi nhánh & Kho
   UC06 Danh mục · UC07 Sản phẩm & giá · UC08 Khuyến mãi · UC09 Nhà cung cấp · tra cứu sản phẩm
   Chỉ dùng các bảng/cột có trong nhom7-do an CSDL.sql (không giả định cột nào khác).
   @NguoiThucHien = MaNV đã đăng nhập (backend lấy từ phiên); SP kiểm tra lại vai trò/phạm vi.
   Lỗi nghiệp vụ dùng THROW 50001.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   UC01 – ĐĂNG NHẬP (dùng đúng 3 cột có sẵn: SoLanDangNhapSai, SoLanSaiSauMoKhoa, ThoiDiemKhoa)
   - Giai đoạn 1: sai 5 lần liên tiếp -> TrangThaiHoatDong = 'Bị khóa', ThoiDiemKhoa = lúc khóa (khóa tạm 24 giờ)
   - Hết 24 giờ: lần đăng nhập kế tiếp tự mở lại ('Đang hoạt động'); ThoiDiemKhoa được giữ lại để biết tài khoản
     đã từng bị khóa => sang giai đoạn 2: sai 3 lần (SoLanSaiSauMoKhoa = 3) -> 'Bị khóa' VĨNH VIỄN (chỉ Admin mở)
   - 'Bị khóa' mà ThoiDiemKhoa IS NULL: do Admin khóa tay -> giữ khóa đến khi Admin mở
   - Đăng nhập đúng: xóa cả 2 bộ đếm và ThoiDiemKhoa
   - @MatKhau là chuỗi đã băm phía backend, so khớp phân biệt hoa/thường
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DangNhap
    @TenDangNhap VARCHAR(50),
    @MatKhau VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Max1 INT = 5, @Max2 INT = 3, @GioKhoa INT = 24;
    DECLARE @Now DATETIME2 = SYSDATETIME();
    DECLARE @MaNV VARCHAR(20), @MatKhauDung VARCHAR(255), @TT NVARCHAR(50), @Sai1 INT, @Sai2 INT, @Khoa DATETIME2;
    DECLARE @KetQua BIT = 0, @ThongBao NVARCHAR(300) = N'';

    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DangNhap; END

        SELECT @MaNV = MaNV, @MatKhauDung = MatKhau, @TT = TrangThaiHoatDong,
               @Sai1 = SoLanDangNhapSai, @Sai2 = SoLanSaiSauMoKhoa, @Khoa = ThoiDiemKhoa
        FROM dbo.TAI_KHOAN WITH (UPDLOCK) WHERE TenDangNhap = @TenDangNhap;

        IF @MaNV IS NULL
        BEGIN
            SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
        END
        ELSE IF @TT = N'Ngừng hoạt động'
        BEGIN
            SET @ThongBao = N'Tài khoản không còn hoạt động. Vui lòng liên hệ Admin.';
        END
        ELSE IF @TT = N'Bị khóa' AND (@Sai2 >= @Max2 OR @Khoa IS NULL)
        BEGIN
            SET @ThongBao = N'Tài khoản đã bị khóa. Vui lòng liên hệ Admin để mở khóa.';
        END
        ELSE IF @TT = N'Bị khóa' AND @Now < DATEADD(HOUR, @GioKhoa, @Khoa)
        BEGIN
            SET @ThongBao = N'Tài khoản đang bị khóa tạm. Thử lại sau '
                          + CAST(DATEDIFF(MINUTE, @Now, DATEADD(HOUR, @GioKhoa, @Khoa)) + 1 AS NVARCHAR(10)) + N' phút.';
        END
        ELSE
        BEGIN
            -- Hết thời gian khóa tạm: mở lại để thử tiếp (bắt đầu giai đoạn 2)
            IF @TT = N'Bị khóa'
            BEGIN
                SET @TT = N'Đang hoạt động';
                SET @Sai1 = 0;
                UPDATE dbo.TAI_KHOAN SET TrangThaiHoatDong = N'Đang hoạt động', SoLanDangNhapSai = 0 WHERE TenDangNhap = @TenDangNhap;
            END

            IF @MatKhauDung COLLATE Latin1_General_100_BIN2 = @MatKhau COLLATE Latin1_General_100_BIN2
            BEGIN
                UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = 0, SoLanSaiSauMoKhoa = 0, ThoiDiemKhoa = NULL WHERE TenDangNhap = @TenDangNhap;
                SET @KetQua = 1;
                SET @ThongBao = N'Đăng nhập thành công.';
            END
            ELSE IF @Khoa IS NOT NULL
            BEGIN
                -- Giai đoạn 2: đã từng bị khóa tạm
                SET @Sai2 += 1;
                IF @Sai2 >= @Max2
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanSaiSauMoKhoa = @Sai2, TrangThaiHoatDong = N'Bị khóa' WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai mật khẩu quá nhiều lần sau khi mở khóa. Tài khoản bị khóa, chỉ Admin mới mở được.';
                END
                ELSE
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanSaiSauMoKhoa = @Sai2 WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
                END
            END
            ELSE
            BEGIN
                -- Giai đoạn 1: chưa từng bị khóa
                SET @Sai1 += 1;
                IF @Sai1 >= @Max1
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = @Sai1, TrangThaiHoatDong = N'Bị khóa', ThoiDiemKhoa = @Now WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai mật khẩu 5 lần. Tài khoản bị khóa tạm 24 giờ.';
                END
                ELSE
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = @Sai1 WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
                END
            END
        END

        IF @own = 1 COMMIT TRANSACTION;

        IF @KetQua = 1
            SELECT CAST(1 AS BIT) AS KetQua, @ThongBao AS ThongBao, nv.MaNV, nv.HoTen, nv.MaVaiTro, vt.TenVaiTro, nv.MaChiNhanh, nv.MaKho
            FROM dbo.NHAN_VIEN nv JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = nv.MaVaiTro
            WHERE nv.MaNV = @MaNV;
        ELSE
            SELECT CAST(0 AS BIT) AS KetQua, @ThongBao AS ThongBao, CAST(NULL AS VARCHAR(20)) AS MaNV, CAST(NULL AS NVARCHAR(100)) AS HoTen,
                   CAST(NULL AS VARCHAR(20)) AS MaVaiTro, CAST(NULL AS NVARCHAR(100)) AS TenVaiTro,
                   CAST(NULL AS VARCHAR(20)) AS MaChiNhanh, CAST(NULL AS VARCHAR(20)) AS MaKho;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DangNhap;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC03 – QUẢN LÝ TÀI KHOẢN (chỉ Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_TaoTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @MatKhau VARCHAR(255),
    @MaNV VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được tạo tài khoản.', 1;
    IF ISNULL(@TenDangNhap, '') = '' OR ISNULL(@MatKhau, '') = '' THROW 50001, N'Tên đăng nhập và mật khẩu không được để trống.', 1;
    IF dbo.fn_VaiTro(@MaNV) IS NULL THROW 50001, N'Nhân viên không tồn tại hoặc đã ngừng hoạt động.', 1;
    IF EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE MaNV = @MaNV) THROW 50001, N'Nhân viên này đã có tài khoản.', 1;
    IF EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap) THROW 50001, N'Tên đăng nhập đã tồn tại.', 1;

    INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, MaNV) VALUES (@TenDangNhap, @MatKhau, @MaNV);
END;
GO

-- Đổi trạng thái tài khoản: 'Đang hoạt động' (= mở khóa, xóa bộ đếm) / 'Bị khóa' (Admin khóa tay, giữ đến khi Admin mở) / 'Ngừng hoạt động'
-- Admin không được tự khóa / ngừng tài khoản của chính mình.
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @TrangThaiHoatDong NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @MaNVDich VARCHAR(20);
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật tài khoản.', 1;
    IF @TrangThaiHoatDong NOT IN (N'Đang hoạt động', N'Bị khóa', N'Ngừng hoạt động') THROW 50001, N'Trạng thái tài khoản không hợp lệ.', 1;
    SELECT @MaNVDich = MaNV FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap;
    IF @MaNVDich IS NULL THROW 50001, N'Tài khoản không tồn tại.', 1;
    IF @MaNVDich = @NguoiThucHien AND @TrangThaiHoatDong <> N'Đang hoạt động' THROW 50001, N'Admin không được tự khóa hoặc ngừng tài khoản của chính mình.', 1;

    UPDATE dbo.TAI_KHOAN
    SET TrangThaiHoatDong = @TrangThaiHoatDong,
        SoLanDangNhapSai  = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN 0 ELSE SoLanDangNhapSai END,
        SoLanSaiSauMoKhoa = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN 0 ELSE SoLanSaiSauMoKhoa END,
        ThoiDiemKhoa      = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN NULL ELSE ThoiDiemKhoa END
    WHERE TenDangNhap = @TenDangNhap;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_MoKhoaTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_CapNhatTaiKhoan @NguoiThucHien = @NguoiThucHien, @TenDangNhap = @TenDangNhap, @TrangThaiHoatDong = N'Đang hoạt động';
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DatLaiMatKhau
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @MatKhauMoi VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được đặt lại mật khẩu.', 1;
    IF ISNULL(@MatKhauMoi, '') = '' THROW 50001, N'Mật khẩu mới không được để trống.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap) THROW 50001, N'Tài khoản không tồn tại.', 1;
    UPDATE dbo.TAI_KHOAN SET MatKhau = @MatKhauMoi WHERE TenDangNhap = @TenDangNhap;
END;
GO

/* ---------------------------------------------------------------------
   UC04 – QUẢN LÝ NHÂN VIÊN
   Admin: mọi nhân viên, được đổi chức vụ/phân công.
   Quản lý chi nhánh: chỉ NV bán hàng / NV kho thuộc chi nhánh mình; không đổi quyền.
   "Nghỉ việc" = tài khoản chuyển 'Ngừng hoạt động' (bảng NHAN_VIEN không có cột trạng thái).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemNhanVien
    @NguoiThucHien VARCHAR(20),
    @MaNV VARCHAR(20),
    @HoTen NVARCHAR(100),
    @MaVaiTro VARCHAR(20),
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTroNguoi VARCHAR(20) = dbo.fn_VaiTro(@NguoiThucHien), @CNNguoi VARCHAR(20), @KhoCN VARCHAR(20);

    IF @VaiTroNguoi IS NULL OR @VaiTroNguoi NOT IN ('VT01', 'VT02') THROW 50001, N'Bạn không có quyền thêm nhân viên.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO WHERE MaVaiTro = @MaVaiTro) THROW 50001, N'Chức vụ không hợp lệ.', 1;
    IF EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV) THROW 50001, N'Mã nhân viên đã tồn tại.', 1;

    IF @VaiTroNguoi = 'VT02'
    BEGIN
        SET @CNNguoi = dbo.fn_ChiNhanhCuaNV(@NguoiThucHien);
        SET @KhoCN = dbo.fn_KhoCuaChiNhanh(@CNNguoi);
        IF @MaVaiTro NOT IN ('VT03', 'VT04') THROW 50001, N'Quản lý chi nhánh chỉ được thêm nhân viên bán hàng hoặc nhân viên kho.', 1;
        IF (@MaVaiTro = 'VT03' AND ISNULL(@MaChiNhanh, '') <> @CNNguoi) OR (@MaVaiTro = 'VT04' AND ISNULL(@MaKho, '') <> ISNULL(@KhoCN, ''))
            THROW 50001, N'Chỉ được thêm nhân viên thuộc chi nhánh/kho của mình.', 1;
    END

    IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh AND TrangThai = N'Đang hoạt động')
        THROW 50001, N'Chi nhánh không tồn tại hoặc không hoạt động.', 1;
    IF @MaKho IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động')
        THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
    -- BR01: mỗi chi nhánh tối đa 01 Quản lý chi nhánh (kiểm tra trong SP vì không thêm ràng buộc vào bảng)
    IF @MaVaiTro = 'VT02' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaChiNhanh = @MaChiNhanh AND nv.MaVaiTro = 'VT02' AND dbo.fn_VaiTro(nv.MaNV) IS NOT NULL)
        THROW 50001, N'Chi nhánh đã có Quản lý chi nhánh đang hoạt động.', 1;

    -- Ràng buộc phân công theo chức vụ (BR01) do CHECK CHK_NhanVien_VaiTro_DonVi của bảng bảo vệ
    INSERT INTO dbo.NHAN_VIEN (MaNV, HoTen, MaVaiTro, MaChiNhanh, MaKho) VALUES (@MaNV, @HoTen, @MaVaiTro, @MaChiNhanh, @MaKho);
END;
GO

-- Tham số NULL = giữ nguyên. Đổi chức vụ/phân công: @DoiPhanCong = 1 và truyền đủ @MaVaiTro/@MaChiNhanh/@MaKho (chỉ Admin).
-- @NgungHoatDong = 1: nhân viên nghỉ việc => tài khoản chuyển 'Ngừng hoạt động'.
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatNhanVien
    @NguoiThucHien VARCHAR(20),
    @MaNV VARCHAR(20),
    @HoTen NVARCHAR(100) = NULL,
    @NgungHoatDong BIT = 0,
    @DoiPhanCong BIT = 0,
    @MaVaiTro VARCHAR(20) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @VaiTroNguoi VARCHAR(20) = dbo.fn_VaiTro(@NguoiThucHien), @CNNguoi VARCHAR(20), @KhoCN VARCHAR(20);
    DECLARE @VaiTroCu VARCHAR(20), @CNCu VARCHAR(20), @KhoCu VARCHAR(20);

    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_CapNhatNhanVien; END

        SELECT @VaiTroCu = MaVaiTro, @CNCu = MaChiNhanh, @KhoCu = MaKho FROM dbo.NHAN_VIEN WITH (UPDLOCK) WHERE MaNV = @MaNV;
        IF @VaiTroCu IS NULL THROW 50001, N'Nhân viên không tồn tại.', 1;
        IF @VaiTroNguoi IS NULL OR @VaiTroNguoi NOT IN ('VT01', 'VT02') THROW 50001, N'Bạn không có quyền cập nhật nhân viên.', 1;

        IF @VaiTroNguoi = 'VT02'
        BEGIN
            SET @CNNguoi = dbo.fn_ChiNhanhCuaNV(@NguoiThucHien);
            SET @KhoCN = dbo.fn_KhoCuaChiNhanh(@CNNguoi);
            IF @VaiTroCu NOT IN ('VT03', 'VT04') OR NOT (ISNULL(@CNCu, '') = @CNNguoi OR ISNULL(@KhoCu, '') = ISNULL(@KhoCN, '#'))
                THROW 50001, N'Quản lý chi nhánh chỉ được cập nhật nhân viên bán hàng/kho thuộc chi nhánh mình.', 1;
            IF @DoiPhanCong = 1 THROW 50001, N'Quản lý chi nhánh không được đổi chức vụ hoặc phân công.', 1;
        END

        IF @NguoiThucHien = @MaNV AND (@DoiPhanCong = 1 OR @NgungHoatDong = 1)
            THROW 50001, N'Không được tự đổi quyền hoặc tự ngừng hoạt động của chính mình.', 1;

        IF @DoiPhanCong = 1
        BEGIN
            IF @MaVaiTro IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO WHERE MaVaiTro = @MaVaiTro) THROW 50001, N'Chức vụ mới không hợp lệ.', 1;
            IF @MaVaiTro = 'VT02' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaChiNhanh = @MaChiNhanh AND nv.MaVaiTro = 'VT02' AND nv.MaNV <> @MaNV AND dbo.fn_VaiTro(nv.MaNV) IS NOT NULL)
                THROW 50001, N'Chi nhánh đã có Quản lý chi nhánh đang hoạt động.', 1;
        END

        UPDATE dbo.NHAN_VIEN
        SET HoTen = ISNULL(@HoTen, HoTen),
            MaVaiTro   = CASE WHEN @DoiPhanCong = 1 THEN @MaVaiTro ELSE MaVaiTro END,
            MaChiNhanh = CASE WHEN @DoiPhanCong = 1 THEN @MaChiNhanh ELSE MaChiNhanh END,
            MaKho      = CASE WHEN @DoiPhanCong = 1 THEN @MaKho ELSE MaKho END
        WHERE MaNV = @MaNV;

        IF @NgungHoatDong = 1
            UPDATE dbo.TAI_KHOAN SET TrangThaiHoatDong = N'Ngừng hoạt động' WHERE MaNV = @MaNV;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_CapNhatNhanVien;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC05 / UC25 – CHI NHÁNH & KHO (Admin)
   Mỗi chi nhánh đúng 1 kho (tạo cùng lúc). Không cho "Ngừng hoạt động" khi còn chứng từ chờ xử lý.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemChiNhanh
    @NguoiThucHien VARCHAR(20),
    @MaChiNhanh VARCHAR(20),
    @TenChiNhanh NVARCHAR(200),
    @DiaChi NVARCHAR(500),
    @MaKho VARCHAR(20),
    @TenKho NVARCHAR(200),
    @DiaChiKho NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemChiNhanh; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thêm chi nhánh.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh) THROW 50001, N'Mã chi nhánh đã tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho) THROW 50001, N'Mã kho đã tồn tại.', 1;

        INSERT INTO dbo.CHI_NHANH (MaChiNhanh, TenChiNhanh, DiaChi) VALUES (@MaChiNhanh, @TenChiNhanh, @DiaChi);
        INSERT INTO dbo.KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho) VALUES (@MaKho, @TenKho, N'Kho chi nhánh', @MaChiNhanh, ISNULL(@DiaChiKho, @DiaChi));

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemChiNhanh;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatChiNhanh
    @NguoiThucHien VARCHAR(20),
    @MaChiNhanh VARCHAR(20),
    @TenChiNhanh NVARCHAR(200) = NULL,
    @DiaChi NVARCHAR(500) = NULL,
    @TrangThai NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật chi nhánh.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh) THROW 50001, N'Chi nhánh không tồn tại.', 1;
    IF @TrangThai IS NOT NULL AND @TrangThai NOT IN (N'Đang hoạt động', N'Ngừng hoạt động') THROW 50001, N'Trạng thái không hợp lệ.', 1;
    IF @TrangThai = N'Ngừng hoạt động' AND dbo.fn_KhoConPhieuChoXuLy(dbo.fn_KhoCuaChiNhanh(@MaChiNhanh)) = 1
        THROW 50001, N'Chi nhánh còn chứng từ chờ xử lý hoặc đang vận chuyển, chưa thể ngừng hoạt động.', 1;

    UPDATE dbo.CHI_NHANH
    SET TenChiNhanh = ISNULL(@TenChiNhanh, TenChiNhanh), DiaChi = ISNULL(@DiaChi, DiaChi), TrangThai = ISNULL(@TrangThai, TrangThai)
    WHERE MaChiNhanh = @MaChiNhanh;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatKho
    @NguoiThucHien VARCHAR(20),
    @MaKho VARCHAR(20),
    @TenKho NVARCHAR(200) = NULL,
    @DiaChiKho NVARCHAR(500) = NULL,
    @TrangThai NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật kho.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho) THROW 50001, N'Kho không tồn tại.', 1;
    IF @TrangThai IS NOT NULL AND @TrangThai NOT IN (N'Đang hoạt động', N'Ngừng hoạt động') THROW 50001, N'Trạng thái không hợp lệ.', 1;
    IF @TrangThai = N'Ngừng hoạt động' AND dbo.fn_KhoConPhieuChoXuLy(@MaKho) = 1
        THROW 50001, N'Kho còn chứng từ chờ xử lý hoặc đang vận chuyển, chưa thể ngừng hoạt động.', 1;

    UPDATE dbo.KHO
    SET TenKho = ISNULL(@TenKho, TenKho), DiaChiKho = ISNULL(@DiaChiKho, DiaChiKho), TrangThai = ISNULL(@TrangThai, TrangThai)
    WHERE MaKho = @MaKho;
END;
GO

/* ---------------------------------------------------------------------
   UC06 – DANH MỤC (Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20),
    @TenDanhMuc NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Mã danh mục đã tồn tại.', 1;
    IF ISNULL(@TenDanhMuc, N'') = N'' THROW 50001, N'Tên danh mục không được để trống.', 1;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc) VALUES (@MaDanhMuc, @TenDanhMuc);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20),
    @TenDanhMuc NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    IF ISNULL(@TenDanhMuc, N'') = N'' THROW 50001, N'Tên danh mục không được để trống.', 1;
    UPDATE dbo.DANH_MUC SET TenDanhMuc = @TenDanhMuc WHERE MaDanhMuc = @MaDanhMuc;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XoaDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Không thể xóa danh mục đang có sản phẩm.', 1;
    DELETE FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc;
END;
GO

/* ---------------------------------------------------------------------
   UC07 – SẢN PHẨM & GIÁ (Admin)
   --------------------------------------------------------------------- */
-- Tạo sản phẩm bắt buộc kèm giá khởi tạo -> ghi LICH_SU_GIA_BAN (GiaCu = 0)
CREATE OR ALTER PROCEDURE dbo.sp_ThemSanPham
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @TenSP NVARCHAR(255),
    @MaDanhMuc VARCHAR(20),
    @DonViTinh NVARCHAR(50),
    @GiaKhoiTao DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemSanPham; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thêm sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Mã sản phẩm đã tồn tại.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
        IF ISNULL(@TenSP, N'') = N'' OR ISNULL(@DonViTinh, N'') = N'' THROW 50001, N'Tên sản phẩm và đơn vị tính không được để trống.', 1;
        IF ISNULL(@GiaKhoiTao, 0) <= 0 THROW 50001, N'Giá khởi tạo phải lớn hơn 0.', 1;

        INSERT INTO dbo.SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES (@MaSP, @TenSP, @MaDanhMuc, @DonViTinh);
        INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES (@MaSP, SYSDATETIME(), 0, @GiaKhoiTao);

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemSanPham;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatSanPham
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @TenSP NVARCHAR(255) = NULL,
    @MaDanhMuc VARCHAR(20) = NULL,
    @DonViTinh NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật sản phẩm.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
    IF @MaDanhMuc IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    UPDATE dbo.SAN_PHAM
    SET TenSP = ISNULL(@TenSP, TenSP), MaDanhMuc = ISNULL(@MaDanhMuc, MaDanhMuc), DonViTinh = ISNULL(@DonViTinh, DonViTinh)
    WHERE MaSP = @MaSP;
END;
GO

-- Đổi giá: ngày áp dụng >= thời điểm hiện tại; GiaCu = giá hiệu lực liền kề trước đó
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatGiaBan
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @GiaMoi DECIMAL(18,2),
    @NgayBatDauApDung DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME2 = SYSDATETIME(), @GiaCu DECIMAL(18,2);
    SET @NgayBatDauApDung = ISNULL(@NgayBatDauApDung, @Now);

    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thay đổi giá bán.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
    IF ISNULL(@GiaMoi, 0) <= 0 THROW 50001, N'Giá mới phải lớn hơn 0.', 1;
    IF @NgayBatDauApDung < @Now THROW 50001, N'Ngày bắt đầu áp dụng phải từ thời điểm hiện tại trở đi.', 1;
    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = @MaSP AND NgayBatDauApDung = @NgayBatDauApDung) THROW 50001, N'Đã có mức giá áp dụng đúng thời điểm này.', 1;

    SET @GiaCu = ISNULL(dbo.fn_GiaBanHienTai(@MaSP, @NgayBatDauApDung), 0);
    INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES (@MaSP, @NgayBatDauApDung, @GiaCu, @GiaMoi);
END;
GO

/* ---------------------------------------------------------------------
   UC08 – KHUYẾN MÃI (Admin). Mức giảm nằm ở CHI_TIET_KHUYEN_MAI.MucGiam (theo từng sản phẩm).
   Quy tắc: 'Phần trăm' -> 0 < MucGiam <= 100; 'Tiền mặt' -> MucGiam không vượt giá bán tại ngày bắt đầu.
   (Bảng không có trạng thái khuyến mãi nên không có thao tác "ngừng" khuyến mãi.)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemKhuyenMai
    @NguoiThucHien VARCHAR(20),
    @MaKM VARCHAR(20),
    @TenKM NVARCHAR(255),
    @NgayBatDau DATETIME2,
    @NgayKetThuc DATETIME2,
    @HinhThucGiamGia NVARCHAR(50),
    @ChiTiet dbo.DS_KhuyenMaiSP READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemKhuyenMai; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý khuyến mãi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHUYEN_MAI WHERE MaKM = @MaKM) THROW 50001, N'Mã khuyến mãi đã tồn tại.', 1;
        IF @NgayKetThuc <= @NgayBatDau THROW 50001, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;
        IF @HinhThucGiamGia NOT IN (N'Phần trăm', N'Tiền mặt') THROW 50001, N'Hình thức giảm giá phải là "Phần trăm" hoặc "Tiền mặt".', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Khuyến mãi phải áp dụng cho ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet d LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = d.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE MucGiam <= 0 OR (@HinhThucGiamGia = N'Phần trăm' AND MucGiam > 100))
            THROW 50001, N'Mức giảm không hợp lệ (phần trăm phải trong khoảng 0–100).', 1;
        IF @HinhThucGiamGia = N'Tiền mặt' AND EXISTS (SELECT 1 FROM @ChiTiet d WHERE d.MucGiam > ISNULL(dbo.fn_GiaBanHienTai(d.MaSP, @NgayBatDau), 0))
            THROW 50001, N'Mức giảm tiền mặt không được vượt quá giá bán của sản phẩm.', 1;

        INSERT INTO dbo.KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) VALUES (@MaKM, @TenKM, @NgayBatDau, @NgayKetThuc, @HinhThucGiamGia);
        INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) SELECT @MaKM, MaSP, MucGiam FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemKhuyenMai;
        THROW;
    END CATCH
END;
GO

-- Tham số NULL = giữ nguyên; nếu @ChiTiet có dòng thì thay toàn bộ danh sách sản phẩm/mức giảm
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatKhuyenMai
    @NguoiThucHien VARCHAR(20),
    @MaKM VARCHAR(20),
    @ChiTiet dbo.DS_KhuyenMaiSP READONLY,
    @TenKM NVARCHAR(255) = NULL,
    @NgayBatDau DATETIME2 = NULL,
    @NgayKetThuc DATETIME2 = NULL,
    @HinhThucGiamGia NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Bat DATETIME2, @Ket DATETIME2, @Hinh NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_CapNhatKhuyenMai; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý khuyến mãi.', 1;
        SELECT @Bat = NgayBatDau, @Ket = NgayKetThuc, @Hinh = HinhThucGiamGia FROM dbo.KHUYEN_MAI WITH (UPDLOCK) WHERE MaKM = @MaKM;
        IF @Bat IS NULL THROW 50001, N'Khuyến mãi không tồn tại.', 1;
        IF @HinhThucGiamGia IS NOT NULL AND @HinhThucGiamGia NOT IN (N'Phần trăm', N'Tiền mặt') THROW 50001, N'Hình thức giảm giá không hợp lệ.', 1;
        SET @Bat = ISNULL(@NgayBatDau, @Bat); SET @Ket = ISNULL(@NgayKetThuc, @Ket); SET @Hinh = ISNULL(@HinhThucGiamGia, @Hinh);
        IF @Ket <= @Bat THROW 50001, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;

        UPDATE dbo.KHUYEN_MAI SET TenKM = ISNULL(@TenKM, TenKM), NgayBatDau = @Bat, NgayKetThuc = @Ket, HinhThucGiamGia = @Hinh WHERE MaKM = @MaKM;

        IF EXISTS (SELECT 1 FROM @ChiTiet)
        BEGIN
            IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
            IF EXISTS (SELECT 1 FROM @ChiTiet d LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = d.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
            DELETE FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = @MaKM;
            INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) SELECT @MaKM, MaSP, MucGiam FROM @ChiTiet;
        END

        -- Kiểm tra lại toàn bộ dòng chi tiết theo hình thức/ngày mới
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KHUYEN_MAI ct WHERE ct.MaKM = @MaKM AND @Hinh = N'Phần trăm' AND ct.MucGiam > 100)
            THROW 50001, N'Mức giảm phần trăm không được vượt quá 100.', 1;
        IF @Hinh = N'Tiền mặt' AND EXISTS (SELECT 1 FROM dbo.CHI_TIET_KHUYEN_MAI ct WHERE ct.MaKM = @MaKM AND ct.MucGiam > ISNULL(dbo.fn_GiaBanHienTai(ct.MaSP, @Bat), 0))
            THROW 50001, N'Mức giảm tiền mặt không được vượt quá giá bán của sản phẩm.', 1;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_CapNhatKhuyenMai;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC09 – NHÀ CUNG CẤP (Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemNhaCungCap
    @NguoiThucHien VARCHAR(20),
    @MaNCC VARCHAR(20),
    @TenNCC NVARCHAR(255),
    @SoDienThoai VARCHAR(20) = NULL,
    @DiaChi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý nhà cung cấp.', 1;
    IF EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Mã nhà cung cấp đã tồn tại.', 1;
    INSERT INTO dbo.NHA_CUNG_CAP (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES (@MaNCC, @TenNCC, @SoDienThoai, @DiaChi);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatNhaCungCap
    @NguoiThucHien VARCHAR(20),
    @MaNCC VARCHAR(20),
    @TenNCC NVARCHAR(255) = NULL,
    @SoDienThoai VARCHAR(20) = NULL,
    @DiaChi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý nhà cung cấp.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Nhà cung cấp không tồn tại.', 1;
    UPDATE dbo.NHA_CUNG_CAP
    SET TenNCC = ISNULL(@TenNCC, TenNCC), SoDienThoai = ISNULL(@SoDienThoai, SoDienThoai), DiaChi = ISNULL(@DiaChi, DiaChi)
    WHERE MaNCC = @MaNCC;
END;
GO

/* ---------------------------------------------------------------------
   Tra cứu sản phẩm (mọi vai trò): giá hiện hành, khuyến mãi đang chạy, tồn khả dụng trong phạm vi của người dùng
   Admin: tổng hệ thống hoặc theo @MaKho; vai trò khác: chỉ kho trong phạm vi của mình
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_TraCuuSanPham
    @NguoiDung VARCHAR(20),
    @TuKhoa NVARCHAR(200) = NULL,
    @MaDanhMuc VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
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

    SELECT sp.MaSP, sp.TenSP, dm.TenDanhMuc, sp.DonViTinh,
           dbo.fn_GiaBanHienTai(sp.MaSP, SYSDATETIME()) AS GiaHienHanh,
           km.MaKM, km.MucGiamTrenDonVi,
           ISNULL((SELECT SUM(t.SoLuongTon) FROM dbo.TON_KHO t
                   WHERE t.MaSP = sp.MaSP AND t.TrangThaiHang = N'Hàng bán được' AND (@KhoXem IS NULL OR t.MaKho = @KhoXem)), 0) AS TonKhaDung
    FROM dbo.SAN_PHAM sp
    JOIN dbo.DANH_MUC dm ON dm.MaDanhMuc = sp.MaDanhMuc
    OUTER APPLY dbo.fn_KhuyenMaiTotNhat(sp.MaSP, SYSDATETIME()) km
    WHERE (@TuKhoa IS NULL OR sp.MaSP LIKE N'%' + @TuKhoa + N'%' OR sp.TenSP LIKE N'%' + @TuKhoa + N'%')
      AND (@MaDanhMuc IS NULL OR sp.MaDanhMuc = @MaDanhMuc)
    ORDER BY sp.MaSP;
END;
GO
PRINT N'04_ThuTuc_HeThong: hoàn tất thủ tục hệ thống/danh mục.';
GO


-- ============================================================================
-- PHẦN 5: 18 STORED PROCEDURE NGHIỆP VỤ GIAO DỊCH (TRANSACTION) (05_ThuTuc_NghiepVu_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 05: STORED PROCEDURE NGHIỆP VỤ KHO / BÁN HÀNG / BÁO CÁO
   UC10-11 Nhập hàng · UC12 Bán hàng · UC13 Trả/đổi · UC15-17 Kiểm kê · UC18-20 Chuyển kho
   UC24 Hủy hàng · UC14/21/22/23 Tra cứu & báo cáo
   Viết trên đúng cấu trúc bảng của nhom7-do an CSDL.sql (không giả định cột nào khác).
   Quy ước chung:
   - Mỗi SP tự mở transaction nếu chưa có; nếu được gọi lồng thì dùng SAVE TRANSACTION.
   - Mọi thay đổi tồn kho đi qua sp_CapNhatTonKho (khóa dòng + ghi LICH_SU_BIEN_DONG_TON_KHO).
   - Phiếu cần xử lý được khóa bằng UPDLOCK/HOLDLOCK trong transaction => không xử lý lặp khi nhiều người thao tác cùng lúc.
   - Thứ tự khóa theo MaSP để tránh deadlock; nếu SQL Server chọn một giao dịch làm nạn nhân (lỗi 1205) thì client thử lại.
   - Lỗi nghiệp vụ dùng THROW 50001.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   (Nội bộ) Cập nhật tồn kho + ghi lịch sử. Không cấp quyền EXECUTE cho role nào.
   KHO ĐANG KIỂM KÊ (có phiếu 'Đang kiểm kê' / 'Chờ phê duyệt'): TẠM DỪNG mọi nghiệp vụ làm thay đổi tồn của kho đó
   (chỉ riêng "Điều chỉnh kiểm kê" khi duyệt phiếu được phép) để số đếm không bị lệch với tồn hệ thống.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTonKho
    @MaKho VARCHAR(20),
    @MaSP VARCHAR(20),
    @TrangThaiHang NVARCHAR(50),
    @SoLuongThayDoi INT,
    @LoaiNghiepVu NVARCHAR(100),
    @MaChungTu VARCHAR(20),
    @NguoiThucHien VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @SoLuongThayDoi = 0 RETURN;

    DECLARE @Truoc INT, @Sau INT, @Msg NVARCHAR(400);

    IF @LoaiNghiepVu <> N'Điều chỉnh kiểm kê' AND dbo.fn_KhoDangKiemKe(@MaKho) = 1
    BEGIN
        SET @Msg = N'Kho ' + @MaKho + N' đang kiểm kê: tạm dừng mọi nghiệp vụ làm thay đổi tồn kho cho đến khi đợt kiểm kê được phê duyệt hoặc từ chối.';
        THROW 50001, @Msg, 1;
    END

    -- Khóa dòng tồn (kể cả khoảng trống nếu chưa có dòng) để tránh bán vượt tồn khi nhiều người thao tác cùng lúc
    SELECT @Truoc = SoLuongTon
    FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK)
    WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHang;

    IF @Truoc IS NULL
    BEGIN
        IF @SoLuongThayDoi < 0
        BEGIN
            SET @Msg = N'Không đủ tồn kho: kho ' + @MaKho + N', sản phẩm ' + @MaSP + N' (' + @TrangThaiHang
                     + N') hiện có 0, cần ' + CAST(-@SoLuongThayDoi AS NVARCHAR(12)) + N'.';
            THROW 50001, @Msg, 1;
        END
        SET @Truoc = 0;
        INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) VALUES (@MaKho, @MaSP, @TrangThaiHang, @SoLuongThayDoi, SYSDATETIME());
    END
    ELSE
    BEGIN
        IF @Truoc + @SoLuongThayDoi < 0
        BEGIN
            SET @Msg = N'Không đủ tồn kho: kho ' + @MaKho + N', sản phẩm ' + @MaSP + N' (' + @TrangThaiHang
                     + N') hiện có ' + CAST(@Truoc AS NVARCHAR(12)) + N', cần ' + CAST(-@SoLuongThayDoi AS NVARCHAR(12)) + N'.';
            THROW 50001, @Msg, 1;
        END
        UPDATE dbo.TON_KHO SET SoLuongTon = SoLuongTon + @SoLuongThayDoi, NgayCapNhat = SYSDATETIME()
        WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHang;
    END

    SET @Sau = @Truoc + @SoLuongThayDoi;
    INSERT INTO dbo.LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien)
    VALUES (@MaKho, @MaSP, @LoaiNghiepVu, @Truoc, @SoLuongThayDoi, @Sau, @TrangThaiHang, @MaChungTu, @NguoiThucHien);
END;
GO

/* =====================================================================
   NHẬP HÀNG (UC10, UC11)
   Bước 1: NV kho / Quản lý chi nhánh của kho lập phiếu (SoLuongDuKien)
   Bước 2: NV kho ghi nhận SoLuongThucNhan
   Bước 3: Admin (Tổng kho) / Quản lý chi nhánh (kho CN) duyệt -> cộng 'Hàng bán được', hoặc hủy phiếu
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuNhap
    @MaKho VARCHAR(20),
    @MaNCC VARCHAR(20),
    @NguoiTao VARCHAR(20),
    @ChiTiet dbo.DS_ChiTietNhap READONLY,
    @MaPN VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuNhap; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Nhà cung cấp không tồn tại.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiTao, @MaKho) = 0 AND dbo.fn_QuanLyKho(@NguoiTao, @MaKho) = 0
            THROW 50001, N'Chỉ nhân viên kho hoặc quản lý chi nhánh của kho này mới được lập phiếu nhập.', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu nhập phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = c.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongDuKien <= 0 OR DonGiaNhap <= 0) THROW 50001, N'Số lượng dự kiến và đơn giá nhập phải lớn hơn 0.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PN;
        SET @MaPN = 'PN' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_NHAP (MaPN, MaKho, MaNCC, NguoiTao, TongTien) VALUES (@MaPN, @MaKho, @MaNCC, @NguoiTao, 0);
        INSERT INTO dbo.CHI_TIET_PHIEU_NHAP (MaPN, MaSP, SoLuongDuKien, SoLuongThucNhan, DonGiaNhap)
        SELECT @MaPN, MaSP, SoLuongDuKien, NULL, DonGiaNhap FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuNhap;
        SET @MaPN = NULL;
        THROW;
    END CATCH
END;
GO

-- NV kho ghi nhận số lượng thực nhận (chưa cộng tồn)
CREATE OR ALTER PROCEDURE dbo.sp_GhiNhanThucNhan
    @MaPN VARCHAR(20),
    @NguoiKiemNhan VARCHAR(20),
    @ThucNhan dbo.DS_ThucNhan READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_GhiNhanThucNhan; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = @MaPN;
        IF @MaKho IS NULL THROW 50001, N'Phiếu nhập không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu nhập không ở trạng thái chờ xác nhận.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiKiemNhan, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được ghi nhận thực nhận.', 1;
        IF EXISTS (SELECT MaSP FROM @ThucNhan GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách thực nhận bị trùng mã sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP c WHERE c.MaPN = @MaPN AND NOT EXISTS (SELECT 1 FROM @ThucNhan t WHERE t.MaSP = c.MaSP))
           OR EXISTS (SELECT 1 FROM @ThucNhan t WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP c WHERE c.MaPN = @MaPN AND c.MaSP = t.MaSP))
            THROW 50001, N'Phải nhập số lượng thực nhận đúng cho các sản phẩm có trên phiếu.', 1;
        IF EXISTS (SELECT 1 FROM @ThucNhan WHERE SoLuongThucNhan < 0) THROW 50001, N'Số lượng thực nhận không được âm.', 1;

        UPDATE c SET SoLuongThucNhan = t.SoLuongThucNhan,
                     SoLuongHangBanDuoc = t.SoLuongThucNhan,
                     SoLuongHangHong = 0,
                     SoLuongChoKiemTra = 0
        FROM dbo.CHI_TIET_PHIEU_NHAP c JOIN @ThucNhan t ON t.MaSP = c.MaSP
        WHERE c.MaPN = @MaPN;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_GhiNhanThucNhan;
        THROW;
    END CATCH
END;
GO

-- Duyệt (cộng tồn, tính TongTien theo thực nhận) hoặc hủy phiếu nhập
CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuNhap
    @MaPN VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50), @NguoiTao VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SL INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuNhap; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai, @NguoiTao = NguoiTao FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = @MaPN;
        IF @MaKho IS NULL THROW 50001, N'Phiếu nhập không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu nhập không ở trạng thái chờ xác nhận (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0
            THROW 50001, N'Người duyệt không có thẩm quyền (Admin duyệt kho tổng, Quản lý duyệt kho chi nhánh mình).', 1;

        IF @ChapNhan = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN AND SoLuongThucNhan IS NULL)
                THROW 50001, N'Nhân viên kho chưa ghi nhận đầy đủ số lượng thực nhận.', 1;

            INSERT INTO @Lines (MaSP, SL) SELECT MaSP, SoLuongThucNhan FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN AND SoLuongThucNhan > 0 ORDER BY MaSP;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);
            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @SL = SL FROM @Lines WHERE Id = @i;
                EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, N'Hàng bán được', @SL, N'Nhập hàng', @MaPN, @NguoiTao;
                SET @i += 1;
            END

            UPDATE dbo.PHIEU_NHAP
            SET TrangThai = N'Đã xác nhận', NguoiDuyet = @NguoiDuyet,
                TongTien = ISNULL((SELECT SUM(SoLuongThucNhan * DonGiaNhap) FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN), 0)
            WHERE MaPN = @MaPN;
        END
        ELSE
            UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Đã hủy', NguoiDuyet = @NguoiDuyet WHERE MaPN = @MaPN;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuNhap;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   BÁN HÀNG (UC12) – NV bán hàng (VT03); trừ 'Hàng bán được' của kho chi nhánh mình
   - Giá lấy từ LICH_SU_GIA_BAN tại thời điểm lập; khuyến mãi còn hiệu lực chọn mức giảm lớn nhất
     (MucGiamGia = tiền giảm trên 1 đơn vị, không vượt giá; GiaBanSauGiam không âm)
   - Thiếu tồn bất kỳ dòng nào => hủy cả hóa đơn
   - Thanh toán 'Tiền mặt' có thể truyền @TienKhachDua để nhận @TienThua (không lưu vào bảng)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_LapHoaDon
    @MaNV VARCHAR(20),
    @PhuongThucThanhToan NVARCHAR(50),
    @ChiTiet dbo.DS_HangBan READONLY,
    @MaHD VARCHAR(20) OUTPUT,
    @TienKhachDua DECIMAL(18,2) = NULL,
    @TienThua DECIMAL(18,2) = NULL OUTPUT,
    @TraVeDuLieu BIT = 1                    -- 1: trả dữ liệu in/hiển thị hóa đơn sau khi COMMIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Now DATETIME2 = SYSDATETIME(), @MaChiNhanh VARCHAR(20), @MaKho VARCHAR(20), @n INT, @Tong DECIMAL(18,2);
    DECLARE @Lines TABLE (
        Id INT IDENTITY(1,1), MaSP VARCHAR(20) PRIMARY KEY, SoLuong INT NOT NULL,
        DonGia DECIMAL(18,2) NULL, MaKM VARCHAR(20) NULL, MucGiam DECIMAL(18,2) NOT NULL DEFAULT 0,
        GiaSau DECIMAL(18,2) NULL, ThanhTien DECIMAL(18,2) NULL);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_LapHoaDon; END

        IF dbo.fn_VaiTro(@MaNV) <> 'VT03' OR dbo.fn_VaiTro(@MaNV) IS NULL THROW 50001, N'Chỉ nhân viên bán hàng mới được lập hóa đơn.', 1;
        SELECT @MaChiNhanh = MaChiNhanh FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV;
        IF NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh AND TrangThai = N'Đang hoạt động') THROW 50001, N'Chi nhánh không hoạt động.', 1;
        SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);
        IF @MaKho IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Chi nhánh chưa có kho hoạt động.', 1;
        IF @PhuongThucThanhToan NOT IN (N'Tiền mặt', N'Chuyển khoản thủ công') THROW 50001, N'Phương thức thanh toán phải là "Tiền mặt" hoặc "Chuyển khoản thủ công".', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Hóa đơn phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuong <= 0) THROW 50001, N'Số lượng bán phải lớn hơn 0.', 1;

        INSERT INTO @Lines (MaSP, SoLuong) SELECT MaSP, SUM(SoLuong) FROM @ChiTiet GROUP BY MaSP ORDER BY MaSP;   -- thứ tự khóa cố định
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = l.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;

        UPDATE l
        SET DonGia  = g.Gia,
            MaKM    = km.MaKM,
            MucGiam = ISNULL(CASE WHEN km.MucGiamTrenDonVi > g.Gia THEN g.Gia ELSE km.MucGiamTrenDonVi END, 0)
        FROM @Lines l
        CROSS APPLY (SELECT dbo.fn_GiaBanHienTai(l.MaSP, @Now) AS Gia) g
        OUTER APPLY dbo.fn_KhuyenMaiTotNhat(l.MaSP, @Now) km;

        IF EXISTS (SELECT 1 FROM @Lines WHERE DonGia IS NULL) THROW 50001, N'Có sản phẩm chưa có giá bán.', 1;

        UPDATE @Lines SET GiaSau = DonGia - MucGiam, ThanhTien = SoLuong * (DonGia - MucGiam);
        SELECT @Tong = SUM(ThanhTien) FROM @Lines;

        IF @PhuongThucThanhToan = N'Tiền mặt' AND @TienKhachDua IS NOT NULL
        BEGIN
            IF @TienKhachDua < @Tong THROW 50001, N'Tiền khách đưa chưa đủ để thanh toán.', 1;
            SET @TienThua = @TienKhachDua - @Tong;
        END
        ELSE
            SET @TienThua = NULL;

        SET @n = NEXT VALUE FOR dbo.seq_HD;
        SET @MaHD = 'HD' + FORMAT(@n, '00');

        INSERT INTO dbo.HOA_DON (MaHD, MaChiNhanh, MaNV, NgayLap, NgayThanhToan, PhuongThucThanhToan, TongTien) VALUES (@MaHD, @MaChiNhanh, @MaNV, @Now, @Now, @PhuongThucThanhToan, @Tong);
        INSERT INTO dbo.CT_HOA_DON (MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien)
        SELECT @MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiam, GiaSau, ThanhTien FROM @Lines;

        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SL = -SoLuong FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, N'Hàng bán được', @SL, N'Bán hàng', @MaHD, @MaNV;
            SET @i += 1;
        END

        IF @own = 1 COMMIT TRANSACTION;

        IF @TraVeDuLieu = 1
            SELECT MaHD, NgayLap, TenChiNhanh, TenNhanVien, PhuongThucThanhToan, MaSP, TenSP, SoLuong, DonGia, MucGiamGia, GiaBanSauGiam, ThanhTien, TongTien
            FROM dbo.vw_ChiTietHoaDon WHERE MaHD = @MaHD ORDER BY MaSP;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_LapHoaDon;
        SET @MaHD = NULL;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   TRẢ / ĐỔI HÀNG (UC13) – BR08
   - Mỗi dòng ghi nhận sản phẩm TRẢ (MaSP) và cách xử lý (CachXuLy). Với 'Đổi sản phẩm': ghi thêm sản phẩm ĐỔI (MaSPDoi),
     phải CÙNG DANH MỤC với sản phẩm trả (có thể khác mã), đổi 1-1 (SoLuongDoi = SoLuongTra).
     'Nhập lại kho': hàng trả nhập lại kho theo TinhTrangHang. 'Hủy/Loại bỏ': hàng trả bị loại, không nhập kho.
   - Thời hạn 3 ngày kể từ NgayLap hóa đơn, CỐ ĐỊNH trong dbo.fn_SoNgayDoiTra() (người gọi không thay đổi được)
   - SoLuongTra <= SoLuongCon (đã mua - tổng đã trả ở các phiếu 'Đã xác nhận')
   - Hàng đổi phải còn đủ 'Hàng bán được' (cộng dồn theo từng mã đổi)
   - Quản lý chi nhánh xác nhận: KHÓA hóa đơn -> kiểm tra lại số lượng + tồn -> trừ tồn hàng đổi ('Đổi hàng')
     -> nhập lại hàng khách trả theo tình trạng thực tế ('Trả hàng')
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuTraHang
    @MaHD VARCHAR(20),
    @MaNV VARCHAR(20),
    @ChiTiet dbo.DS_HangTra READONLY,
    @MaPTH VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaChiNhanh VARCHAR(20), @NgayLap DATETIME2, @MaKho VARCHAR(20), @n INT;
    DECLARE @Dong TABLE (MaSP VARCHAR(20) PRIMARY KEY, SoLuongTra INT NOT NULL, LyDoTra NVARCHAR(500) NULL,
                         TinhTrang NVARCHAR(100) NOT NULL, CachXuLy NVARCHAR(100) NOT NULL, MaSPDoi VARCHAR(20) NULL, SoLuongDoi INT NULL);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuTraHang; END

        SELECT @MaChiNhanh = MaChiNhanh, @NgayLap = NgayLap FROM dbo.HOA_DON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán';
        IF @MaChiNhanh IS NULL THROW 50001, N'Hóa đơn không tồn tại.', 1;
        IF dbo.fn_VaiTro(@MaNV) <> 'VT03' OR dbo.fn_VaiTro(@MaNV) IS NULL OR dbo.fn_ChiNhanhCuaNV(@MaNV) <> @MaChiNhanh
            THROW 50001, N'Chỉ nhân viên bán hàng của chi nhánh đã lập hóa đơn mới được tạo phiếu trả hàng.', 1;
        IF DATEDIFF(DAY, @NgayLap, SYSDATETIME()) > dbo.fn_SoNgayDoiTra() THROW 50001, N'Hóa đơn đã quá thời hạn đổi trả (3 ngày kể từ ngày lập).', 1;
        SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);

        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu trả hàng phải có ít nhất một dòng.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm trả bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongTra <= 0) THROW 50001, N'Số lượng trả phải lớn hơn 0.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE TinhTrangHang NOT IN (N'Hàng bán được', N'Hàng hỏng', N'Chờ kiểm tra', N'Hàng hết hạn'))
            THROW 50001, N'Tình trạng hàng trả không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy NOT IN (N'Đổi sản phẩm', N'Nhập lại kho', N'Hủy/Loại bỏ'))
            THROW 50001, N'Cách xử lý không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy = N'Đổi sản phẩm' AND (MaSPDoi IS NULL OR ISNULL(SoLuongDoi, SoLuongTra) <> SoLuongTra))
            THROW 50001, N'Đổi sản phẩm phải có sản phẩm đổi và số lượng đổi bằng số lượng trả.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy <> N'Đổi sản phẩm' AND (MaSPDoi IS NOT NULL OR SoLuongDoi IS NOT NULL))
            THROW 50001, N'Chỉ dòng "Đổi sản phẩm" mới có sản phẩm đổi.', 1;

        INSERT INTO @Dong (MaSP, SoLuongTra, LyDoTra, TinhTrang, CachXuLy, MaSPDoi, SoLuongDoi)
        SELECT MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, CASE WHEN CachXuLy = N'Đổi sản phẩm' THEN SoLuongTra END FROM @ChiTiet;

        IF EXISTS (SELECT 1 FROM @Dong d LEFT JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = d.MaSP WHERE ct.MaSP IS NULL)
            THROW 50001, N'Có sản phẩm trả không nằm trong hóa đơn.', 1;
        IF EXISTS (
            SELECT 1
            FROM @Dong d
            JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = d.MaSP
            OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                         FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                         WHERE p.MaHD = @MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = d.MaSP) t
            WHERE d.SoLuongTra > ct.SoLuong - t.DaTra)
            THROW 50001, N'Số lượng trả vượt quá số lượng đã mua còn được phép trả.', 1;

        -- Sản phẩm đổi: tồn tại, cùng danh mục với sản phẩm trả, còn đủ 'Hàng bán được' (cộng dồn theo mã đổi)
        IF EXISTS (SELECT 1 FROM @Dong d LEFT JOIN dbo.SAN_PHAM sd ON sd.MaSP = d.MaSPDoi WHERE d.CachXuLy = N'Đổi sản phẩm' AND sd.MaSP IS NULL)
            THROW 50001, N'Sản phẩm đổi không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @Dong d JOIN dbo.SAN_PHAM st ON st.MaSP = d.MaSP JOIN dbo.SAN_PHAM sd ON sd.MaSP = d.MaSPDoi WHERE st.MaDanhMuc <> sd.MaDanhMuc)
            THROW 50001, N'Sản phẩm đổi phải cùng loại (danh mục) với sản phẩm khách trả.', 1;
        IF EXISTS (SELECT 1 FROM (SELECT MaSPDoi, SUM(SoLuongDoi) AS Can FROM @Dong WHERE CachXuLy = N'Đổi sản phẩm' GROUP BY MaSPDoi) x
                   WHERE x.Can > dbo.fn_TonKhaDung(@MaKho, x.MaSPDoi))
            THROW 50001, N'Kho chi nhánh không còn đủ hàng bán được của sản phẩm đổi.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PTH;
        SET @MaPTH = 'PTH' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_TRA_HANG (MaPTH, MaHD, MaChiNhanh, MaNV) VALUES (@MaPTH, @MaHD, @MaChiNhanh, @MaNV);
        INSERT INTO dbo.CHI_TIET_PHIEU_TRA_HANG (MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi)
        SELECT @MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrang, CachXuLy, MaSPDoi, SoLuongDoi FROM @Dong;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuTraHang;
        SET @MaPTH = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XacNhanPhieuTraHang
    @MaPTH VARCHAR(20),
    @NguoiXacNhan VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaHD VARCHAR(20), @MaChiNhanh VARCHAR(20), @TrangThai NVARCHAR(50), @MaNV VARCHAR(20), @MaKho VARCHAR(20), @Khoa VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SLTra INT, TinhTrang NVARCHAR(100), CachXuLy NVARCHAR(100), MaSPDoi VARCHAR(20), SLDoi INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @MaSPDoi VARCHAR(20), @SLTra INT, @SLDoiAm INT, @TinhTrang NVARCHAR(100), @Cach NVARCHAR(100);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XacNhanPhieuTraHang; END

        SELECT @MaHD = MaHD, @MaChiNhanh = MaChiNhanh, @TrangThai = TrangThai, @MaNV = MaNV
        FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = @MaPTH;

        IF @MaHD IS NULL THROW 50001, N'Phiếu trả hàng không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu trả hàng không ở trạng thái chờ xác nhận (đã được xử lý).', 1;
        IF dbo.fn_QuanLyChiNhanh(@NguoiXacNhan, @MaChiNhanh) = 0 THROW 50001, N'Chỉ Quản lý chi nhánh của chi nhánh này mới được xác nhận phiếu trả hàng.', 1;

        IF @ChapNhan = 1
        BEGIN
            -- Tuần tự hóa các phiếu trả của CÙNG hóa đơn: khóa dòng hóa đơn + chi tiết hóa đơn đến hết transaction,
            -- để hai phiếu trả khác nhau không thể cùng vượt qua bước kiểm tra tổng số lượng đã trả
            SELECT @Khoa = MaHD FROM dbo.HOA_DON WITH (UPDLOCK, HOLDLOCK) WHERE MaHD = @MaHD;
            SELECT @Khoa = MIN(MaHD) FROM dbo.CT_HOA_DON WITH (UPDLOCK, HOLDLOCK) WHERE MaHD = @MaHD;

            SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);

            IF EXISTS (
                SELECT 1
                FROM dbo.CHI_TIET_PHIEU_TRA_HANG c
                JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = c.MaSP
                OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                             FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                             WHERE p.MaHD = @MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = c.MaSP AND p.MaPTH <> @MaPTH) t
                WHERE c.MaPTH = @MaPTH AND c.SoLuongTra > ct.SoLuong - t.DaTra)
                THROW 50001, N'Số lượng trả vượt quá số lượng còn được phép trả (đã có phiếu khác xác nhận trước).', 1;

            -- Kiểm tra lại tồn 'Hàng bán được' của hàng đổi TRƯỚC khi nhập hàng trả
            IF EXISTS (SELECT 1 FROM (SELECT MaSPDoi, SUM(SoLuongDoi) AS Can FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = @MaPTH AND CachXuLy = N'Đổi sản phẩm' GROUP BY MaSPDoi) x
                       WHERE x.Can > dbo.fn_TonKhaDung(@MaKho, x.MaSPDoi))
                THROW 50001, N'Kho chi nhánh không còn đủ hàng bán được của sản phẩm đổi.', 1;

            INSERT INTO @Lines (MaSP, SLTra, TinhTrang, CachXuLy, MaSPDoi, SLDoi)
            SELECT MaSP, SoLuongTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = @MaPTH ORDER BY MaSP;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);

            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @SLTra = SLTra, @TinhTrang = TinhTrang, @Cach = CachXuLy, @MaSPDoi = MaSPDoi, @SLDoiAm = -ISNULL(SLDoi, 0) FROM @Lines WHERE Id = @i;
                IF @Cach = N'Đổi sản phẩm'
                    EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSPDoi, N'Hàng bán được', @SLDoiAm, N'Đổi hàng', @MaPTH, @MaNV;          -- 1) xuất hàng đổi
                IF @Cach IN (N'Đổi sản phẩm', N'Nhập lại kho')
                    EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TinhTrang, @SLTra, N'Trả hàng', @MaPTH, @MaNV;                      -- 2) nhập hàng trả theo tình trạng
                SET @i += 1;
            END

            UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Đã xác nhận', NguoiXacNhan = @NguoiXacNhan WHERE MaPTH = @MaPTH;
        END
        ELSE
            UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Từ chối', NguoiXacNhan = @NguoiXacNhan WHERE MaPTH = @MaPTH;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XacNhanPhieuTraHang;
        THROW;
    END CATCH
END;
GO

-- Màn hình lập phiếu trả: kiểm tra hóa đơn (tồn tại, cùng chi nhánh, còn hạn 3 ngày) và hiển thị
--   Tập 1: số đã mua / đã trả trước đó (phiếu 'Đã xác nhận') / còn được trả
--   Tập 2: sản phẩm được phép dùng để ĐỔI cho từng dòng (cùng danh mục, còn 'Hàng bán được' tại kho chi nhánh)
CREATE OR ALTER PROCEDURE dbo.sp_ChiTietHoaDonDeTra
    @NguoiDung VARCHAR(20),
    @MaHD VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CNHD VARCHAR(20), @NgayLap DATETIME2, @CN VARCHAR(20), @MaKho VARCHAR(20);
    IF ISNULL(dbo.fn_VaiTro(@NguoiDung), '') <> 'VT03' THROW 50001, N'Chỉ nhân viên bán hàng mới tra cứu hóa đơn để lập phiếu trả.', 1;
    SELECT @CNHD = MaChiNhanh, @NgayLap = NgayLap FROM dbo.HOA_DON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán';
    IF @CNHD IS NULL THROW 50001, N'Hóa đơn không tồn tại.', 1;
    SET @CN = dbo.fn_ChiNhanhCuaNV(@NguoiDung);
    IF @CNHD <> @CN THROW 50001, N'Hóa đơn không được lập tại chi nhánh của bạn.', 1;
    IF DATEDIFF(DAY, @NgayLap, SYSDATETIME()) > dbo.fn_SoNgayDoiTra() THROW 50001, N'Hóa đơn đã quá thời hạn đổi trả (3 ngày kể từ ngày lập).', 1;
    SET @MaKho = dbo.fn_KhoCuaChiNhanh(@CN);

    SELECT ct.MaSP, sp.TenSP, sp.MaDanhMuc, ct.SoLuong AS SoLuongDaMua, t.DaTra AS SoLuongDaTraTruocDo,
           ct.SoLuong - t.DaTra AS SoLuongConDuocTra, ct.GiaBanSauGiam
    FROM dbo.CT_HOA_DON ct
    JOIN dbo.SAN_PHAM sp ON sp.MaSP = ct.MaSP
    OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                 FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                 WHERE p.MaHD = ct.MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = ct.MaSP) t
    WHERE ct.MaHD = @MaHD
    ORDER BY ct.MaSP;

    SELECT ct.MaSP AS MaSPTra, sd.MaSP AS MaSPDoi, sd.TenSP AS TenSPDoi, dbo.fn_TonKhaDung(@MaKho, sd.MaSP) AS TonKhaDungDeDoi,
           dbo.fn_GiaBanHienTai(sd.MaSP, SYSDATETIME()) AS GiaHienHanh
    FROM dbo.CT_HOA_DON ct
    JOIN dbo.SAN_PHAM st ON st.MaSP = ct.MaSP
    JOIN dbo.SAN_PHAM sd ON sd.MaDanhMuc = st.MaDanhMuc
    WHERE ct.MaHD = @MaHD AND dbo.fn_TonKhaDung(@MaKho, sd.MaSP) > 0
    ORDER BY ct.MaSP, sd.MaSP;
END;
GO

/* =====================================================================
   KIỂM KÊ (UC15, UC16, UC17) – kiểm TOÀN BỘ hàng trong kho, theo từng trạng thái hàng
   Admin (Tổng kho) / Quản lý (kho CN mình) tạo đợt -> NV kho nhập thực tế -> Admin/Quản lý duyệt.
   Trong thời gian đợt kiểm kê chưa xong ('Đang kiểm kê' / 'Chờ phê duyệt'), mọi nghiệp vụ làm thay đổi tồn của kho đó
   bị TẠM DỪNG (sp_CapNhatTonKho) => số liệu hệ thống lúc chụp snapshot đúng bằng số liệu lúc duyệt, không mất biến động.
   Duyệt: đặt tồn = SoLuongThucTe, ghi 'Điều chỉnh kiểm kê'. Từ chối: phiếu chuyển sang 'Từ chối' (bảng yêu cầu có NguoiDuyet).
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuKiemKe
    @MaKho VARCHAR(20),
    @NguoiTao VARCHAR(20),
    @MaPKK VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuKiemKe; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiTao, @MaKho) = 0
            THROW 50001, N'Chỉ Admin (Tổng kho) hoặc Quản lý chi nhánh (kho chi nhánh mình) mới được tạo đợt kiểm kê.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PKK;
        SET @MaPKK = 'PKK' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_KIEM_KE (MaPKK, MaKho) VALUES (@MaPKK, @MaKho);

        -- Snapshot toàn bộ hàng trong kho theo từng trạng thái (giữ khóa phạm vi tới hết transaction)
        INSERT INTO dbo.CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong)
        SELECT @MaPKK, MaSP, TrangThaiHang, SoLuongTon FROM dbo.TON_KHO WITH (HOLDLOCK) WHERE MaKho = @MaKho;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuKiemKe;
        SET @MaPKK = NULL;
        THROW;
    END CATCH
END;
GO

-- NV kho nhập kết quả đếm: phải điền đủ mọi dòng (sản phẩm, trạng thái hàng); dòng chênh lệch phải có nguyên nhân -> 'Chờ phê duyệt'
CREATE OR ALTER PROCEDURE dbo.sp_GuiKetQuaKiemKe
    @MaPKK VARCHAR(20),
    @NguoiKiemKe VARCHAR(20),
    @KetQua dbo.DS_KiemKe READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_GuiKetQuaKiemKe; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai FROM dbo.PHIEU_KIEM_KE WITH (UPDLOCK, HOLDLOCK) WHERE MaPKK = @MaPKK;
        IF @MaKho IS NULL THROW 50001, N'Phiếu kiểm kê không tồn tại.', 1;
        IF @TrangThai <> N'Đang kiểm kê' THROW 50001, N'Phiếu không ở trạng thái đang kiểm kê.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiKiemKe, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được nhập kết quả kiểm kê.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua WHERE SoLuongThucTe < 0) THROW 50001, N'Số lượng thực tế không được âm.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua WHERE TrangThaiHang NOT IN (N'Hàng bán được', N'Hàng hỏng', N'Chờ kiểm tra', N'Hàng hết hạn'))
            THROW 50001, N'Trạng thái hàng kiểm kê không hợp lệ.', 1;
        IF EXISTS (SELECT MaSP, TrangThaiHang FROM @KetQua GROUP BY MaSP, TrangThaiHang HAVING COUNT(*) > 1) THROW 50001, N'Danh sách kiểm kê bị trùng (sản phẩm, trạng thái).', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = k.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;

        UPDATE ct SET SoLuongThucTe = k.SoLuongThucTe, NguyenNhan = k.NguyenNhan
        FROM dbo.CHI_TIET_KIEM_KE ct JOIN @KetQua k ON k.MaSP = ct.MaSP AND k.TrangThaiHang = ct.TrangThaiHang
        WHERE ct.MaPKK = @MaPKK;

        -- Hàng tìm thấy ngoài snapshot: kho đang tạm dừng nghiệp vụ nên lúc chụp chưa có dòng tồn này => SoLuongHeThong = 0
        INSERT INTO dbo.CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe, NguyenNhan)
        SELECT @MaPKK, k.MaSP, k.TrangThaiHang, 0, k.SoLuongThucTe, k.NguyenNhan
        FROM @KetQua k
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE ct WHERE ct.MaPKK = @MaPKK AND ct.MaSP = k.MaSP AND ct.TrangThaiHang = k.TrangThaiHang);

        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe IS NULL)
            THROW 50001, N'Còn dòng (sản phẩm, trạng thái hàng) chưa nhập số lượng thực tế.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe <> SoLuongHeThong AND ISNULL(NguyenNhan, N'') = N'')
            THROW 50001, N'Dòng có chênh lệch bắt buộc phải nhập nguyên nhân.', 1;

        UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Chờ phê duyệt', NguoiKiemKe = @NguoiKiemKe WHERE MaPKK = @MaPKK;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_GuiKetQuaKiemKe;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DuyetKiemKe
    @MaPKK VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50), @NguoiKiemKe VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), TT NVARCHAR(50), ThucTe INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @TT NVARCHAR(50), @ThucTe INT, @Hien INT, @Delta INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetKiemKe; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai, @NguoiKiemKe = NguoiKiemKe FROM dbo.PHIEU_KIEM_KE WITH (UPDLOCK, HOLDLOCK) WHERE MaPKK = @MaPKK;
        IF @MaKho IS NULL THROW 50001, N'Phiếu kiểm kê không tồn tại.', 1;
        IF @TrangThai <> N'Chờ phê duyệt' THROW 50001, N'Phiếu không ở trạng thái chờ phê duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0 THROW 50001, N'Người duyệt không có thẩm quyền với kho này.', 1;

        IF @ChapNhan = 1
        BEGIN
            INSERT INTO @Lines (MaSP, TT, ThucTe)
            SELECT MaSP, TrangThaiHang, SoLuongThucTe FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe <> SoLuongHeThong ORDER BY MaSP, TrangThaiHang;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);
            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @TT = TT, @ThucTe = ThucTe FROM @Lines WHERE Id = @i;
                SELECT @Hien = ISNULL(MAX(SoLuongTon), 0) FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK) WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TT;
                SET @Delta = @ThucTe - @Hien;                          -- đặt tồn = số lượng thực tế
                EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TT, @Delta, N'Điều chỉnh kiểm kê', @MaPKK, @NguoiKiemKe;
                SET @i += 1;
            END
            UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Đã phê duyệt', NguoiDuyet = @NguoiDuyet WHERE MaPKK = @MaPKK;
        END
        ELSE
            UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet WHERE MaPKK = @MaPKK;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetKiemKe;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   CHUYỂN KHO (UC18–UC20) – BR07: không chuyển hàng về Tổng kho (Tổng kho -> Kho CN, Kho CN A -> Kho CN B)
   Chờ duyệt -> Đã duyệt -> Đang vận chuyển -> (Nhận một phần) -> Đã hoàn tất
                                              \-> Chờ xử lý chênh lệch -> Đã hoàn tất
   Tồn: xuất = trừ 'Hàng bán được' kho gửi, SoLuongDangVanChuyen = SoLuongXuat; nhận = cộng 'Hàng bán được' kho nhận,
        SoLuongNhan cộng dồn, SoLuongDangVanChuyen = SoLuongXuat - SoLuongNhan.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuChuyen
    @KhoGui VARCHAR(20),
    @KhoNhan VARCHAR(20),
    @NguoiLap VARCHAR(20),
    @ChiTiet dbo.DS_HangChuyen READONLY,
    @MaPC VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuChuyen; END

        IF @KhoGui = @KhoNhan THROW 50001, N'Kho gửi và kho nhận phải khác nhau.', 1;
        IF (SELECT COUNT(*) FROM dbo.KHO WHERE MaKho IN (@KhoGui, @KhoNhan) AND TrangThai = N'Đang hoạt động') <> 2
            THROW 50001, N'Kho gửi hoặc kho nhận không tồn tại / không hoạt động.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @KhoNhan AND LoaiKho = N'Tổng kho')
            THROW 50001, N'Tuyến vận chuyển không hợp lệ: không được chuyển hàng về Tổng kho.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiLap, @KhoGui) = 0 AND dbo.fn_QuanLyKho(@NguoiLap, @KhoGui) = 0 AND dbo.fn_QuanLyKho(@NguoiLap, @KhoNhan) = 0
            THROW 50001, N'Chỉ nhân viên kho của kho gửi hoặc quản lý chi nhánh liên quan mới được lập phiếu chuyển.', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu chuyển phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongXuat <= 0) THROW 50001, N'Số lượng xuất phải lớn hơn 0.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = c.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c WHERE c.SoLuongXuat > dbo.fn_TonKhaDung(@KhoGui, c.MaSP)) THROW 50001, N'Kho gửi không đủ hàng bán được để chuyển.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PC;
        SET @MaPC = 'PC' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap) VALUES (@MaPC, @KhoGui, @KhoNhan, @NguoiLap);
        INSERT INTO dbo.CHI_TIET_PHIEU_CHUYEN (MaPC, MaSP, SoLuongXuat) SELECT @MaPC, MaSP, SoLuongXuat FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuChuyen;
        SET @MaPC = NULL;
        THROW;
    END CATCH
END;
GO

-- Admin hoặc Quản lý chi nhánh của kho gửi/kho nhận (chỉ cần 01 người). Phiếu được khóa trong toàn bộ quá trình kiểm tra + cập nhật.
CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuChuyen; END

        SELECT @KhoGui = KhoGui, @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Chờ duyệt' THROW 50001, N'Phiếu chuyển không ở trạng thái chờ duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetChuyenKho(@NguoiDuyet, @KhoGui, @KhoNhan) = 0 THROW 50001, N'Người duyệt không có thẩm quyền với phiếu chuyển này.', 1;

        IF @ChapNhan = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_CHUYEN c WHERE c.MaPC = @MaPC AND c.SoLuongXuat > dbo.fn_TonKhaDung(@KhoGui, c.MaSP))
                THROW 50001, N'Kho gửi không còn đủ hàng bán được cho phiếu này.', 1;
            UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã duyệt', NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME() WHERE MaPC = @MaPC AND TrangThai = N'Chờ duyệt';
        END
        ELSE
            UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME() WHERE MaPC = @MaPC AND TrangThai = N'Chờ duyệt';

        IF @@ROWCOUNT <> 1 THROW 50001, N'Phiếu chuyển đã bị xử lý bởi người khác.', 1;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- NV kho gửi xuất kho (xuất đúng SoLuongXuat): trừ 'Hàng bán được' kho gửi, đặt SoLuongDangVanChuyen
CREATE OR ALTER PROCEDURE dbo.sp_XuatKhoPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiXuat VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @TrangThai NVARCHAR(50);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SLAm INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SLAm INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XuatKhoPhieuChuyen; END

        SELECT @KhoGui = KhoGui, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Đã duyệt' THROW 50001, N'Chỉ xuất kho được phiếu chuyển đã duyệt.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiXuat, @KhoGui) = 0 THROW 50001, N'Chỉ nhân viên kho của kho gửi mới được xuất kho.', 1;

        INSERT INTO @Lines (MaSP, SLAm) SELECT MaSP, -SoLuongXuat FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @MaPC ORDER BY MaSP;
        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SLAm = SLAm FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @KhoGui, @MaSP, N'Hàng bán được', @SLAm, N'Xuất chuyển kho', @MaPC, @NguoiXuat;
            SET @i += 1;
        END

        UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = SoLuongXuat, SoLuongNhan = 0, SoLuongChenhLech = NULL WHERE MaPC = @MaPC;
        UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đang vận chuyển', NguoiXuat = @NguoiXuat, NgayXuat = SYSDATETIME() WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XuatKhoPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- NV kho nhận: nhận nhiều đợt. @LaDotCuoi = 1: bên gửi đã giao hết đợt cuối; nếu vẫn thiếu => 'Chờ xử lý chênh lệch'
CREATE OR ALTER PROCEDURE dbo.sp_NhanHangPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiNhan VARCHAR(20),
    @KetQua dbo.DS_NhanChuyen READONLY,
    @LaDotCuoi BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50), @ConLai INT;
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SL INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_NhanHangPhieuChuyen; END

        SELECT @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoNhan IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai NOT IN (N'Đang vận chuyển', N'Nhận một phần') THROW 50001, N'Phiếu chuyển không ở trạng thái đang vận chuyển / nhận một phần.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiNhan, @KhoNhan) = 0 THROW 50001, N'Chỉ nhân viên kho của kho nhận mới được xác nhận nhận hàng.', 1;
        IF EXISTS (SELECT MaSP FROM @KetQua GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách nhận bị trùng mã sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_CHUYEN c WHERE c.MaPC = @MaPC AND c.MaSP = k.MaSP))
            THROW 50001, N'Có sản phẩm không thuộc phiếu chuyển.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k JOIN dbo.CHI_TIET_PHIEU_CHUYEN c ON c.MaPC = @MaPC AND c.MaSP = k.MaSP
                   WHERE k.SoLuongNhanLanNay < 0 OR k.SoLuongNhanLanNay > c.SoLuongXuat - ISNULL(c.SoLuongNhan, 0))
            THROW 50001, N'Số lượng nhận lần này phải từ 0 đến số lượng còn chưa nhận.', 1;

        INSERT INTO @Lines (MaSP, SL) SELECT MaSP, SoLuongNhanLanNay FROM @KetQua WHERE SoLuongNhanLanNay > 0 ORDER BY MaSP;
        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SL = SL FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @KhoNhan, @MaSP, N'Hàng bán được', @SL, N'Nhận chuyển kho', @MaPC, @NguoiNhan;
            SET @i += 1;
        END

        UPDATE c SET SoLuongNhan = ISNULL(c.SoLuongNhan, 0) + k.SoLuongNhanLanNay
        FROM dbo.CHI_TIET_PHIEU_CHUYEN c JOIN @KetQua k ON k.MaSP = c.MaSP WHERE c.MaPC = @MaPC;

        SELECT @ConLai = SUM(SoLuongXuat - ISNULL(SoLuongNhan, 0)) FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @MaPC;

        IF @ConLai = 0
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = 0, SoLuongChenhLech = 0 WHERE MaPC = @MaPC;
            SET @TrangThai = N'Đã hoàn tất';
        END
        ELSE IF @LaDotCuoi = 1
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongChenhLech = SoLuongXuat - SoLuongNhan, SoLuongDangVanChuyen = 0 WHERE MaPC = @MaPC;
            SET @TrangThai = N'Chờ xử lý chênh lệch';
        END
        ELSE
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = SoLuongXuat - SoLuongNhan WHERE MaPC = @MaPC;
            SET @TrangThai = N'Nhận một phần';
        END

        UPDATE dbo.PHIEU_CHUYEN SET TrangThai = @TrangThai, NguoiNhan = @NguoiNhan, NgayNhan = SYSDATETIME() WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_NhanHangPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- Chốt xử lý chênh lệch (Admin / Quản lý chi nhánh của kho gửi hoặc kho nhận): ghi người xử lý, thời điểm, nội dung
CREATE OR ALTER PROCEDURE dbo.sp_XuLyChenhLechPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiXuLy VARCHAR(20),
    @NoiDungXuLy NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XuLyChenhLech; END

        SELECT @KhoGui = KhoGui, @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xử lý chênh lệch' THROW 50001, N'Phiếu không ở trạng thái chờ xử lý chênh lệch.', 1;
        IF dbo.fn_NguoiDuyetChuyenKho(@NguoiXuLy, @KhoGui, @KhoNhan) = 0 THROW 50001, N'Người xử lý không có thẩm quyền với phiếu này.', 1;
        IF ISNULL(@NoiDungXuLy, N'') = N'' THROW 50001, N'Phải nhập nội dung xử lý chênh lệch.', 1;

        UPDATE dbo.PHIEU_CHUYEN
        SET TrangThai = N'Đã hoàn tất', NguoiXuLyChenhLech = @NguoiXuLy, ThoiDiemXuLyChenhLech = SYSDATETIME(), NoiDungXuLyChenhLech = @NoiDungXuLy
        WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XuLyChenhLech;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   HỦY HÀNG (UC24) – hủy đúng trạng thái hàng gốc (TrangThaiHangGoc: 'Hàng hỏng' hoặc 'Hàng hết hạn')
   NV kho lập phiếu -> Admin (Tổng kho) / Quản lý (kho CN mình) duyệt; chỉ khi duyệt mới trừ tồn
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_LapPhieuHuy
    @MaKho VARCHAR(20),
    @MaSP VARCHAR(20),
    @TrangThaiHangGoc NVARCHAR(50),
    @SoLuong INT,
    @LyDo NVARCHAR(500),
    @NguoiLap VARCHAR(20),
    @MaHH VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT, @Ton INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_LapPhieuHuy; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiLap, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được lập phiếu hủy.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
        IF @TrangThaiHangGoc NOT IN (N'Hàng hỏng', N'Hàng hết hạn') THROW 50001, N'Chỉ hủy hàng ở trạng thái "Hàng hỏng" hoặc "Hàng hết hạn".', 1;
        IF @SoLuong <= 0 THROW 50001, N'Số lượng hủy phải lớn hơn 0.', 1;
        IF ISNULL(@LyDo, N'') = N'' THROW 50001, N'Phải nhập lý do hủy.', 1;

        SELECT @Ton = ISNULL(SoLuongTon, 0) FROM dbo.TON_KHO WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHangGoc;
        IF ISNULL(@Ton, 0) < @SoLuong THROW 50001, N'Số lượng hủy vượt quá tồn của kho ở đúng trạng thái hàng đã chọn.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_HH;
        SET @MaHH = 'HH' + FORMAT(@n, '00');

        INSERT INTO dbo.HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, LyDo, NguoiLap) VALUES (@MaHH, @MaKho, @MaSP, @TrangThaiHangGoc, @SoLuong, @LyDo, @NguoiLap);

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_LapPhieuHuy;
        SET @MaHH = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuHuy
    @MaHH VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @MaSP VARCHAR(20), @TT NVARCHAR(50), @SLAm INT, @TrangThai NVARCHAR(50), @NguoiLap VARCHAR(20);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuHuy; END

        SELECT @MaKho = MaKho, @MaSP = MaSP, @TT = TrangThaiHangGoc, @SLAm = -SoLuong, @TrangThai = TrangThai, @NguoiLap = NguoiLap
        FROM dbo.HANG_HUY WITH (UPDLOCK, HOLDLOCK) WHERE MaHH = @MaHH;

        IF @MaKho IS NULL THROW 50001, N'Phiếu hủy không tồn tại.', 1;
        IF @TrangThai <> N'Chờ duyệt' THROW 50001, N'Phiếu hủy không ở trạng thái chờ duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0 THROW 50001, N'Người duyệt không có thẩm quyền (Admin duyệt kho tổng, Quản lý duyệt kho chi nhánh mình).', 1;

        IF @ChapNhan = 1
        BEGIN
            EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TT, @SLAm, N'Hủy hàng', @MaHH, @NguoiLap;
            UPDATE dbo.HANG_HUY SET TrangThai = N'Đã duyệt', NguoiDuyet = @NguoiDuyet WHERE MaHH = @MaHH;
        END
        ELSE
            UPDATE dbo.HANG_HUY SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet WHERE MaHH = @MaHH;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuHuy;
        THROW;
    END CATCH
END;
GO
PRINT N'05_ThuTuc_NghiepVu: hoàn tất thủ tục nghiệp vụ. Phần báo cáo nằm ở 06_BaoCao_TraCuu.sql.';
GO


-- ============================================================================
-- PHẦN 6: 7 STORED PROCEDURE BÁO CÁO & TRA CỨU (06_BaoCao_TraCuu_TV3_Huy.sql)
-- ============================================================================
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


-- ============================================================================
-- PHẦN 7: 6 TRIGGER NGHIỆP VỤ & BẢO VỆ TOÀN VẸN (10_Trigger_NghiepVu_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 10: TRIGGER NGHIỆP VỤ & BẢO VỆ TOÀN VẸN DỮ LIỆU
   ---------------------------------------------------------------------
   Bổ sung đầy đủ tầng Trigger theo phân công TV1 cho TV3, được thiết kế
   tương thích 100% (không trừ/cộng tồn trùng lặp) với cả Stored Procedure
   của TV3 và Backend Spring Boot của TV4:
   1. trg_TON_KHO_CapNhatNgayVaBaoVe: Tự động cập nhật NgayCapNhat & chặn
      biến động tồn tại kho đang Ngừng hoạt động.
   2. trg_CT_HOA_DON_KiemTraVaDongBoTongTien: Kiểm tra công thức thành tiền
      và tự động đồng bộ HOA_DON.TongTien khi chi tiết hóa đơn thay đổi.
   3. trg_CTPN_DongBoTongTienPhieuNhap: Tự động đồng bộ PHIEU_NHAP.TongTien
      khi chi tiết phiếu nhập thay đổi ở trạng thái Đã xác nhận.
   4. trg_CHI_NHANH_DongBoTrangThaiKho: Đồng bộ trạng thái hoạt động giữa
      CHI_NHANH và KHO chi nhánh tương ứng.
   5. trg_PHIEU_CHUYEN_KiemTraKhoHopLe: Chặn lập phiếu chuyển có kho ngừng
      hoạt động hoặc chuyển hàng ngược về Tổng kho.
   6. trg_LSBD_BaoVeNhatKyTonKho: Đảm bảo sổ nhật ký biến động tồn kho có
      SoLuongThayDoi <> 0 và bất biến (cấm UPDATE / DELETE nhật ký).
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- 1. Trigger trên TON_KHO: tự động cập nhật NgayCapNhat & chặn kho ngừng hoạt động
CREATE OR ALTER TRIGGER dbo.trg_TON_KHO_CapNhatNgayVaBaoVe
ON dbo.TON_KHO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO k ON k.MaKho = i.MaKho
        WHERE k.TrangThai = N'Ngừng hoạt động'
    )
    BEGIN
        THROW 51001, N'Không thể thay đổi tồn kho của kho đang ở trạng thái Ngừng hoạt động.', 1;
    END;

    IF UPDATE(SoLuongTon) AND NOT UPDATE(NgayCapNhat)
    BEGIN
        UPDATE tk
        SET NgayCapNhat = SYSDATETIME()
        FROM dbo.TON_KHO tk
        JOIN inserted i
          ON tk.MaKho = i.MaKho
         AND tk.MaSP = i.MaSP
         AND tk.TrangThaiHang = i.TrangThaiHang;
    END;
END;
GO

-- 2. Trigger trên CT_HOA_DON: kiểm tra công thức thành tiền & đồng bộ HOA_DON.TongTien
CREATE OR ALTER TRIGGER dbo.trg_CT_HOA_DON_KiemTraVaDongBoTongTien
ON dbo.CT_HOA_DON
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE ABS(ThanhTien - (CAST(SoLuong AS DECIMAL(18,2)) * GiaBanSauGiam)) > 0.01
    )
    BEGIN
        THROW 51002, N'Chi tiết hóa đơn sai công thức: ThanhTien phải bằng SoLuong * GiaBanSauGiam.', 1;
    END;

    ;WITH Affected AS (
        SELECT MaHD FROM inserted
        UNION
        SELECT MaHD FROM deleted
    ),
    Totals AS (
        SELECT a.MaHD, ISNULL(SUM(ct.ThanhTien), 0) AS TongMoi
        FROM Affected a
        LEFT JOIN dbo.CT_HOA_DON ct ON ct.MaHD = a.MaHD
        GROUP BY a.MaHD
    )
    UPDATE hd
    SET TongTien = t.TongMoi
    FROM dbo.HOA_DON hd
    JOIN Totals t ON t.MaHD = hd.MaHD
    WHERE hd.TongTien <> t.TongMoi;
END;
GO

-- 3. Trigger trên CHI_TIET_PHIEU_NHAP: đồng bộ PHIEU_NHAP.TongTien với phiếu Đã xác nhận
CREATE OR ALTER TRIGGER dbo.trg_CTPN_DongBoTongTienPhieuNhap
ON dbo.CHI_TIET_PHIEU_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Affected AS (
        SELECT MaPN FROM inserted
        UNION
        SELECT MaPN FROM deleted
    ),
    Totals AS (
        SELECT a.MaPN,
               ISNULL(SUM(CAST(ISNULL(ct.SoLuongThucNhan, 0) AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongMoi
        FROM Affected a
        LEFT JOIN dbo.CHI_TIET_PHIEU_NHAP ct ON ct.MaPN = a.MaPN
        GROUP BY a.MaPN
    )
    UPDATE pn
    SET TongTien = t.TongMoi
    FROM dbo.PHIEU_NHAP pn
    JOIN Totals t ON t.MaPN = pn.MaPN
    WHERE pn.TrangThai = N'Đã xác nhận'
      AND pn.TongTien <> t.TongMoi;
END;
GO

-- 4. Trigger trên CHI_NHANH: tự động đồng bộ trạng thái KHO chi nhánh khi đổi trạng thái chi nhánh
CREATE OR ALTER TRIGGER dbo.trg_CHI_NHANH_DongBoTrangThaiKho
ON dbo.CHI_NHANH
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    UPDATE k
    SET TrangThai = i.TrangThai
    FROM dbo.KHO k
    JOIN inserted i ON i.MaChiNhanh = k.MaChiNhanh
    WHERE k.TrangThai <> i.TrangThai;
END;
GO

-- 5. Trigger trên PHIEU_CHUYEN: chặn lập phiếu chuyển với kho ngừng hoạt động hoặc chuyển về Tổng kho
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_CHUYEN_KiemTraKhoHopLe
ON dbo.PHIEU_CHUYEN
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO kn ON kn.MaKho = i.KhoNhan
        WHERE kn.LoaiKho = N'Tổng kho'
    )
    BEGIN
        THROW 51003, N'Không được lập phiếu chuyển hàng về Tổng kho.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO kg ON kg.MaKho = i.KhoGui
        JOIN dbo.KHO kn ON kn.MaKho = i.KhoNhan
        WHERE kg.TrangThai <> N'Đang hoạt động' OR kn.TrangThai <> N'Đang hoạt động'
    )
    BEGIN
        THROW 51004, N'Kho gửi và kho nhận đều phải ở trạng thái Đang hoạt động.', 1;
    END;
END;
GO

-- 6. Trigger trên LICH_SU_BIEN_DONG_TON_KHO: bảo vệ tính bất biến của sổ nhật ký biến động
CREATE OR ALTER TRIGGER dbo.trg_LSBD_BaoVeNhatKyTonKho
ON dbo.LICH_SU_BIEN_DONG_TON_KHO
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        THROW 51005, N'Nhật ký biến động tồn kho là bất biến: không được phép sửa hoặc xóa bản ghi đã ghi.', 1;
    END;

    IF EXISTS (SELECT 1 FROM inserted WHERE SoLuongThayDoi = 0)
    BEGIN
        THROW 51006, N'Không được ghi nhật ký biến động tồn kho với SoLuongThayDoi = 0.', 1;
    END;
END;
GO

PRINT N'10_Trigger_NghiepVu: hoàn tất tạo 6 Trigger nghiệp vụ & bảo vệ toàn vẹn.';
GO


-- ============================================================================
-- PHẦN 8: PHÂN QUYỀN 5 ROLE / USER (07_PhanQuyen_TV3_Huy.sql)
-- ============================================================================
/* =====================================================================
   TV3 – FILE 07: PHÂN QUYỀN CSDL (role / user / GRANT / DENY)
   ---------------------------------------------------------------------
   Mô hình: ứng dụng đăng nhập người dùng bằng TAI_KHOAN (sp_DangNhap) rồi kết nối CSDL bằng user theo vai trò.
   Role KHÔNG có quyền trực tiếp trên bảng (DENY) – chỉ được EXECUTE SP và SELECT view (ownership chaining: SP/view cùng chủ dbo
   nên vẫn đọc/ghi được bảng bên trong). Phạm vi chi nhánh/kho do SP kiểm tra lại theo @MaNV.
   Tạo Login thật + kiểm thử bằng login: xem 07B_TaoLogin.sql.
   Chạy sau file 03, 04, 05, 06.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO

IF DATABASE_PRINCIPAL_ID(N'role_Admin')          IS NULL CREATE ROLE role_Admin;
IF DATABASE_PRINCIPAL_ID(N'role_QuanLyChiNhanh') IS NULL CREATE ROLE role_QuanLyChiNhanh;
IF DATABASE_PRINCIPAL_ID(N'role_NVBanHang')      IS NULL CREATE ROLE role_NVBanHang;
IF DATABASE_PRINCIPAL_ID(N'role_NVKho')          IS NULL CREATE ROLE role_NVKho;
IF DATABASE_PRINCIPAL_ID(N'role_DangNhap')       IS NULL CREATE ROLE role_DangNhap;   -- chỉ được gọi sp_DangNhap
GO

-- User không đăng nhập (dùng cho demo/kiểm thử); gắn Login thật bằng 07B_TaoLogin.sql
IF DATABASE_PRINCIPAL_ID(N'usr_login')   IS NULL CREATE USER usr_login   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_admin')   IS NULL CREATE USER usr_admin   WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_quanly')  IS NULL CREATE USER usr_quanly  WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_banhang') IS NULL CREATE USER usr_banhang WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'usr_kho')     IS NULL CREATE USER usr_kho     WITHOUT LOGIN;
GO
IF IS_ROLEMEMBER(N'role_DangNhap', N'usr_login') = 0        ALTER ROLE role_DangNhap       ADD MEMBER usr_login;
IF IS_ROLEMEMBER(N'role_Admin', N'usr_admin') = 0           ALTER ROLE role_Admin          ADD MEMBER usr_admin;
IF IS_ROLEMEMBER(N'role_QuanLyChiNhanh', N'usr_quanly') = 0 ALTER ROLE role_QuanLyChiNhanh ADD MEMBER usr_quanly;
IF IS_ROLEMEMBER(N'role_NVBanHang', N'usr_banhang') = 0     ALTER ROLE role_NVBanHang      ADD MEMBER usr_banhang;
IF IS_ROLEMEMBER(N'role_NVKho', N'usr_kho') = 0             ALTER ROLE role_NVKho          ADD MEMBER usr_kho;
GO

-- 1. Cấm truy cập trực tiếp mọi bảng (kể cả TAI_KHOAN chứa mật khẩu); bỏ qua bảng lịch sử của temporal
DECLARE @sqlDeny NVARCHAR(MAX) = N'';
SELECT @sqlDeny += N'DENY SELECT, INSERT, UPDATE, DELETE ON dbo.' + QUOTENAME(name)
                 + N' TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho, role_DangNhap;' + CHAR(10)
FROM sys.tables
WHERE schema_id = SCHEMA_ID(N'dbo') AND temporal_type <> 1;
EXEC sp_executesql @sqlDeny;
GO

-- 2. Quyền dùng table type (bắt buộc để truyền tham số bảng)
GRANT EXECUTE ON TYPE::dbo.DS_KhuyenMaiSP  TO role_Admin;
GRANT EXECUTE ON TYPE::dbo.DS_HangBan      TO role_NVBanHang;
GRANT EXECUTE ON TYPE::dbo.DS_HangTra      TO role_NVBanHang;
GRANT EXECUTE ON TYPE::dbo.DS_ChiTietNhap  TO role_NVKho, role_QuanLyChiNhanh;
GRANT EXECUTE ON TYPE::dbo.DS_ThucNhan     TO role_NVKho;
GRANT EXECUTE ON TYPE::dbo.DS_HangChuyen   TO role_NVKho, role_QuanLyChiNhanh;
GRANT EXECUTE ON TYPE::dbo.DS_NhanChuyen   TO role_NVKho;
GRANT EXECUTE ON TYPE::dbo.DS_KiemKe       TO role_NVKho;
GO

-- 3. Đăng nhập
GRANT EXECUTE ON dbo.sp_DangNhap TO role_DangNhap;

-- 4. Tra cứu chung – mọi vai trò đã đăng nhập; phạm vi do SP kiểm tra
GRANT EXECUTE ON dbo.sp_TraCuuSanPham      TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT EXECUTE ON dbo.sp_TraCuuTonKho       TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
GRANT SELECT  ON dbo.vw_SanPhamGiaHienTai  TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;

-- 5. Nhân viên bán hàng
GRANT EXECUTE ON dbo.sp_LapHoaDon          TO role_NVBanHang;
GRANT EXECUTE ON dbo.sp_TaoPhieuTraHang    TO role_NVBanHang;
GRANT EXECUTE ON dbo.sp_ChiTietHoaDonDeTra TO role_NVBanHang;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon      TO role_NVBanHang;

-- 6. Nhân viên kho
GRANT EXECUTE ON dbo.sp_TaoPhieuNhap           TO role_NVKho;
GRANT EXECUTE ON dbo.sp_GhiNhanThucNhan        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_TaoPhieuChuyen         TO role_NVKho;
GRANT EXECUTE ON dbo.sp_XuatKhoPhieuChuyen     TO role_NVKho;
GRANT EXECUTE ON dbo.sp_NhanHangPhieuChuyen    TO role_NVKho;
GRANT EXECUTE ON dbo.sp_LapPhieuHuy            TO role_NVKho;
GRANT EXECUTE ON dbo.sp_GuiKetQuaKiemKe        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_NVKho;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_NVKho;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_NVKho;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_NVKho;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_NVKho;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_NVKho;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_NVKho;

-- 7. Quản lý chi nhánh: duyệt/xác nhận chứng từ + báo cáo
GRANT EXECUTE ON dbo.sp_ThemNhanVien           TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_CapNhatNhanVien        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuNhap           TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuNhap         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_XacNhanPhieuTraHang    TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuKiemKe         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetKiemKe            TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TaoPhieuChuyen         TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuChuyen       TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_XuLyChenhLechPhieuChuyen TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_DuyetPhieuHuy          TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeDoanhThu        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TopSanPhamBanChay      TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_QuanLyChiNhanh;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_ChungTuChoXuLy         TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_DoanhThuThang          TO role_QuanLyChiNhanh;
GRANT SELECT  ON dbo.vw_SanPhamBanChay         TO role_QuanLyChiNhanh;

-- 8. Admin: quản trị hệ thống + duyệt kho tổng + xem toàn bộ
GRANT EXECUTE ON dbo.sp_TaoTaiKhoan            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatTaiKhoan        TO role_Admin;
GRANT EXECUTE ON dbo.sp_MoKhoaTaiKhoan         TO role_Admin;
GRANT EXECUTE ON dbo.sp_DatLaiMatKhau          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemNhanVien           TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatNhanVien        TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemChiNhanh           TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatChiNhanh        TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatKho             TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemDanhMuc            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatDanhMuc         TO role_Admin;
GRANT EXECUTE ON dbo.sp_XoaDanhMuc             TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemSanPham            TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatSanPham         TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatGiaBan          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemKhuyenMai          TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatKhuyenMai       TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThemNhaCungCap         TO role_Admin;
GRANT EXECUTE ON dbo.sp_CapNhatNhaCungCap      TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuNhap         TO role_Admin;
GRANT EXECUTE ON dbo.sp_TaoPhieuKiemKe         TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetKiemKe            TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuChuyen       TO role_Admin;
GRANT EXECUTE ON dbo.sp_XuLyChenhLechPhieuChuyen TO role_Admin;
GRANT EXECUTE ON dbo.sp_DuyetPhieuHuy          TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeDoanhThu        TO role_Admin;
GRANT EXECUTE ON dbo.sp_TopSanPhamBanChay      TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeNhapHang        TO role_Admin;
GRANT EXECUTE ON dbo.sp_ThongKeTonKho          TO role_Admin;
GRANT EXECUTE ON dbo.sp_BaoCaoXuatNhapTon      TO role_Admin;
GRANT EXECUTE ON dbo.sp_TraCuuLichSuTonKho     TO role_Admin;
GRANT SELECT  ON dbo.vw_ChungTuChoXuLy         TO role_Admin;
GRANT SELECT  ON dbo.vw_TonKhoChiTiet          TO role_Admin;
GRANT SELECT  ON dbo.vw_TonKhoTongHop          TO role_Admin;
GRANT SELECT  ON dbo.vw_CanhBaoTonKho          TO role_Admin;
GRANT SELECT  ON dbo.vw_ChiTietHoaDon          TO role_Admin;
GRANT SELECT  ON dbo.vw_DoanhThuThang          TO role_Admin;
IF OBJECT_ID(N'dbo.VW_SanPhamBanChay') IS NOT NULL GRANT SELECT  ON dbo.VW_SanPhamBanChay         TO role_Admin;
GO

-- 9. Bổ sung phân quyền đầy đủ cho toàn bộ 18 View, 4 Function và 9 SP báo cáo của TV5 (Lan Hương)
-- 9a. 4 Function của TV5
IF OBJECT_ID(N'dbo.FN_TinhTongTienHoaDon') IS NOT NULL GRANT EXECUTE ON dbo.FN_TinhTongTienHoaDon     TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
IF OBJECT_ID(N'dbo.FN_TinhSoLuongTonKho') IS NOT NULL GRANT EXECUTE ON dbo.FN_TinhSoLuongTonKho      TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
IF OBJECT_ID(N'dbo.FN_TinhDoanhThu') IS NOT NULL GRANT EXECUTE ON dbo.FN_TinhDoanhThu           TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.FN_TongSoLuongSanPhamBan') IS NOT NULL GRANT EXECUTE ON dbo.FN_TongSoLuongSanPhamBan  TO role_Admin, role_QuanLyChiNhanh;

-- 9b. 18 View của TV5
IF OBJECT_ID(N'dbo.VW_DanhSachSanPham') IS NOT NULL GRANT SELECT  ON dbo.VW_DanhSachSanPham        TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
IF OBJECT_ID(N'dbo.VW_LichSuGiaBan') IS NOT NULL GRANT SELECT  ON dbo.VW_LichSuGiaBan           TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
IF OBJECT_ID(N'dbo.VW_TonKhoTheoChiNhanh') IS NOT NULL GRANT SELECT  ON dbo.VW_TonKhoTheoChiNhanh     TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang, role_NVKho;
IF OBJECT_ID(N'dbo.VW_BaoCaoTonKhoTheoTrangThai') IS NOT NULL GRANT SELECT  ON dbo.VW_BaoCaoTonKhoTheoTrangThai TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_LichSuNhapHang') IS NOT NULL GRANT SELECT  ON dbo.VW_LichSuNhapHang         TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_BaoCaoNhapHang') IS NOT NULL GRANT SELECT  ON dbo.VW_BaoCaoNhapHang         TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_LichSuChuyenKho') IS NOT NULL GRANT SELECT  ON dbo.VW_LichSuChuyenKho        TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_HangDangVanChuyen') IS NOT NULL GRANT SELECT  ON dbo.VW_HangDangVanChuyen      TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_KetQuaKiemKe') IS NOT NULL GRANT SELECT  ON dbo.VW_KetQuaKiemKe           TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_HangHuy') IS NOT NULL GRANT SELECT  ON dbo.VW_HangHuy                TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_NhatKyBienDongTonKho') IS NOT NULL GRANT SELECT  ON dbo.VW_NhatKyBienDongTonKho   TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_BaoCaoNhapXuatTon') IS NOT NULL GRANT SELECT  ON dbo.VW_BaoCaoNhapXuatTon      TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.VW_DanhSachHoaDon') IS NOT NULL GRANT SELECT  ON dbo.VW_DanhSachHoaDon         TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
IF OBJECT_ID(N'dbo.VW_LichSuTraHang') IS NOT NULL GRANT SELECT  ON dbo.VW_LichSuTraHang          TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
IF OBJECT_ID(N'dbo.VW_DoanhThuTheoNgay') IS NOT NULL GRANT SELECT  ON dbo.VW_DoanhThuTheoNgay       TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.VW_DoanhThuTheoThang') IS NOT NULL GRANT SELECT  ON dbo.VW_DoanhThuTheoThang      TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.VW_DoanhThuTheoChiNhanh') IS NOT NULL GRANT SELECT  ON dbo.VW_DoanhThuTheoChiNhanh   TO role_Admin, role_QuanLyChiNhanh;
-- VW_SanPhamBanChay đã được cấp ở trên cho role_Admin và role_QuanLyChiNhanh

-- 9c. 9 Stored Procedure báo cáo/tra cứu của TV5 (tự kiểm tra BR02/BR03 theo @TenDangNhap)
IF OBJECT_ID(N'dbo.SP_TraCuuHoaDon') IS NOT NULL GRANT EXECUTE ON dbo.SP_TraCuuHoaDon           TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
IF OBJECT_ID(N'dbo.SP_TraCuuLichSuTraHang') IS NOT NULL GRANT EXECUTE ON dbo.SP_TraCuuLichSuTraHang    TO role_Admin, role_QuanLyChiNhanh, role_NVBanHang;
IF OBJECT_ID(N'dbo.SP_ThongKeDoanhThuChiNhanh') IS NOT NULL GRANT EXECUTE ON dbo.SP_ThongKeDoanhThuChiNhanh TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.SP_ThongKeDoanhThuThoiGian') IS NOT NULL GRANT EXECUTE ON dbo.SP_ThongKeDoanhThuThoiGian TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.SP_ThongKeSanPhamBanChay') IS NOT NULL GRANT EXECUTE ON dbo.SP_ThongKeSanPhamBanChay  TO role_Admin, role_QuanLyChiNhanh;
IF OBJECT_ID(N'dbo.SP_TraCuuLichSuNhapHang') IS NOT NULL GRANT EXECUTE ON dbo.SP_TraCuuLichSuNhapHang   TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.SP_TraCuuLichSuChuyenKho') IS NOT NULL GRANT EXECUTE ON dbo.SP_TraCuuLichSuChuyenKho  TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.SP_ThongKeNhapXuatTon') IS NOT NULL GRANT EXECUTE ON dbo.SP_ThongKeNhapXuatTon     TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
IF OBJECT_ID(N'dbo.SP_ThongKeKetQuaKiemKe') IS NOT NULL GRANT EXECUTE ON dbo.SP_ThongKeKetQuaKiemKe    TO role_Admin, role_QuanLyChiNhanh, role_NVKho;
GO

/* sp_CapNhatTonKho là SP nội bộ: KHÔNG cấp quyền cho role nào.
   Nếu bị từ chối quyền khi dùng NEXT VALUE FOR (một số môi trường), bổ sung, ví dụ:
     GRANT UPDATE ON OBJECT::dbo.seq_HD TO role_NVBanHang;   (tương tự các sequence khác) */
PRINT N'07_PhanQuyen: hoàn tất phân quyền (đã gộp đầy đủ đối tượng TV3 + TV5).';
GO

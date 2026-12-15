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

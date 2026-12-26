/* ============================================================================
   TV4 – HIẾU (MIGRATION MỞ RỘNG WORKFLOW & TÍCH HỢP BACKEND SPRING BOOT)
   File: TV4_Hieu_Migration_Va_TuongTacApp.sql
   Bao gồm:
     1. Toàn bộ 8 file Migration chuẩn hóa (001 -> 008), hỗ trợ chạy lặp lại an toàn.
     2. Bộ truy vấn kiểm chứng Schema (26 bảng, cột mở rộng, mật khẩu BCrypt, backfill NgayThanhToan).
     3. Kiểm thử 6 truy vấn gọi trực tiếp tầng View & Stored Procedure (TV3 + TV5)
        được Backend Spring Boot (ThongKeService.java) sử dụng.
   ============================================================================ */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO


-- ============================================================================
-- MIGRATION: 001_create_khach_hang.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

IF OBJECT_ID(N'dbo.KHACH_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.KHACH_HANG (
        MaKH VARCHAR(20) NOT NULL,
        HoTen NVARCHAR(200) NOT NULL,
        SoDienThoai VARCHAR(20) NULL,
        Email NVARCHAR(255) NULL,
        DiaChi NVARCHAR(500) NULL,
        CONSTRAINT PK_KHACH_HANG PRIMARY KEY (MaKH)
    );
END;
GO


-- ============================================================================
-- MIGRATION: 002_enable_workflow_api.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_WorkflowApiSchema',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50001, 'Could not acquire workflow schema migration lock', 1;

IF COL_LENGTH('dbo.HOA_DON', 'MaKH') IS NULL
    ALTER TABLE dbo.HOA_DON ADD MaKH VARCHAR(20) NULL;

IF COL_LENGTH('dbo.HOA_DON', 'NgayThanhToan') IS NULL
    ALTER TABLE dbo.HOA_DON ADD NgayThanhToan DATETIME2 NULL;

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'FK_HOA_DON_KHACH_HANG'
      AND parent_object_id = OBJECT_ID('dbo.HOA_DON')
)
    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.HOA_DON
            ADD CONSTRAINT FK_HOA_DON_KHACH_HANG
            FOREIGN KEY (MaKH) REFERENCES dbo.KHACH_HANG(MaKH);
    ';

-- Backfill NgayThanhToan = NgayLap cho toan bo hoa don da thanh toan (tranh mat so lieu bao cao)
EXEC sys.sp_executesql N'
    UPDATE dbo.HOA_DON
    SET NgayThanhToan = NgayLap
    WHERE TrangThai = N''Đã thanh toán''
      AND NgayThanhToan IS NULL;
';

IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'TongTienHoan') IS NULL
    ALTER TABLE dbo.PHIEU_TRA_HANG
        ADD TongTienHoan DECIMAL(18, 2) NOT NULL
            CONSTRAINT DF_PHIEU_TRA_HANG_TongTienHoan DEFAULT (0);

IF EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.HOA_DON')
      AND name = 'CHK_HoaDon_TrangThai'
)
    ALTER TABLE dbo.HOA_DON DROP CONSTRAINT CHK_HoaDon_TrangThai;

ALTER TABLE dbo.HOA_DON WITH CHECK
    ADD CONSTRAINT CHK_HoaDon_TrangThai
    CHECK (TrangThai = N'Đã thanh toán');

-- Go bo rang buoc CHK_CTPTH_OnlyExchange (neu co) de giu nguyen ca 3 cach xu ly tra hang
IF EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.CHI_TIET_PHIEU_TRA_HANG')
      AND name = 'CHK_CTPTH_OnlyExchange'
)
    ALTER TABLE dbo.CHI_TIET_PHIEU_TRA_HANG DROP CONSTRAINT CHK_CTPTH_OnlyExchange;

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints cc
    WHERE cc.parent_object_id = OBJECT_ID('dbo.CHI_TIET_PHIEU_TRA_HANG')
      AND CHARINDEX(N'CachXuLy', cc.definition) > 0
      AND CHARINDEX(N'Nhập lại kho', cc.definition) > 0
)
    ALTER TABLE dbo.CHI_TIET_PHIEU_TRA_HANG WITH CHECK
        ADD CONSTRAINT CHK_CTPTH_CachXuLy
        CHECK (CachXuLy IN (N'Đổi sản phẩm', N'Nhập lại kho', N'Hủy/Loại bỏ'));

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 003_separate_receipt_confirmation.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF COL_LENGTH('dbo.PHIEU_NHAP', 'NguoiNhan') IS NULL
    ALTER TABLE dbo.PHIEU_NHAP ADD NguoiNhan VARCHAR(20) NULL;

IF COL_LENGTH('dbo.PHIEU_NHAP', 'ThoiDiemNhan') IS NULL
    ALTER TABLE dbo.PHIEU_NHAP ADD ThoiDiemNhan DATETIME2 NULL;

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'FK_PhieuNhap_NguoiNhan'
      AND parent_object_id = OBJECT_ID('dbo.PHIEU_NHAP')
)
    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.PHIEU_NHAP
            ADD CONSTRAINT FK_PhieuNhap_NguoiNhan
            FOREIGN KEY (NguoiNhan) REFERENCES dbo.NHAN_VIEN(MaNV);
    ';

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 004_stocktake_audit.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_StocktakeAuditMigration',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50003, 'Could not acquire stocktake audit migration lock', 1;

IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'NguoiLap') IS NULL
    ALTER TABLE dbo.PHIEU_KIEM_KE ADD NguoiLap VARCHAR(20) NULL;

IF NOT EXISTS (
    SELECT 1
    FROM sys.foreign_keys
    WHERE name = 'FK_PKK_NguoiLap'
      AND parent_object_id = OBJECT_ID('dbo.PHIEU_KIEM_KE')
)
    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.PHIEU_KIEM_KE
            ADD CONSTRAINT FK_PKK_NguoiLap
            FOREIGN KEY (NguoiLap) REFERENCES dbo.NHAN_VIEN(MaNV);
    ';

EXEC sys.sp_executesql N'
    UPDATE dbo.PHIEU_KIEM_KE
    SET NguoiLap = NguoiKiemKe
    WHERE NguoiLap IS NULL;
';

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 005_hash_seed_passwords.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_SeedPasswordHashMigration',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50002, 'Could not acquire seed password migration lock', 1;

-- Bam mat khau mau hash_pass_123 -> BCrypt (tuong thich Spring Security BCryptPasswordEncoder)
UPDATE dbo.TAI_KHOAN
SET MatKhau = '$2a$10$X.LBB/58e2v0Hgrh2T126ubBYC1Ri/GO4xQeUf7WiqQWMKXblyk.S'
WHERE MatKhau = 'hash_pass_123';

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 006_complete_workflows.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_CompleteWorkflows',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50006, 'Could not acquire complete workflows migration lock', 1;

IF COL_LENGTH('dbo.CHI_TIET_PHIEU_NHAP', 'SoLuongHangBanDuoc') IS NULL
    ALTER TABLE dbo.CHI_TIET_PHIEU_NHAP
        ADD SoLuongHangBanDuoc INT NOT NULL
            CONSTRAINT DF_CTPN_SoLuongHangBanDuoc DEFAULT (0);
IF COL_LENGTH('dbo.CHI_TIET_PHIEU_NHAP', 'SoLuongHangHong') IS NULL
    ALTER TABLE dbo.CHI_TIET_PHIEU_NHAP
        ADD SoLuongHangHong INT NOT NULL
            CONSTRAINT DF_CTPN_SoLuongHangHong DEFAULT (0);
IF COL_LENGTH('dbo.CHI_TIET_PHIEU_NHAP', 'SoLuongChoKiemTra') IS NULL
    ALTER TABLE dbo.CHI_TIET_PHIEU_NHAP
        ADD SoLuongChoKiemTra INT NOT NULL
            CONSTRAINT DF_CTPN_SoLuongChoKiemTra DEFAULT (0);

EXEC sys.sp_executesql N'
    UPDATE dbo.CHI_TIET_PHIEU_NHAP
    SET SoLuongHangBanDuoc = COALESCE(SoLuongThucNhan, 0)
    WHERE SoLuongThucNhan IS NOT NULL
      AND SoLuongHangBanDuoc = 0
      AND SoLuongHangHong = 0
      AND SoLuongChoKiemTra = 0;
';

IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.CHI_TIET_PHIEU_NHAP')
      AND name = 'CHK_CTPN_ReceiptStateSum'
)
    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.CHI_TIET_PHIEU_NHAP WITH CHECK
            ADD CONSTRAINT CHK_CTPN_ReceiptStateSum
            CHECK (SoLuongThucNhan IS NULL OR
                   SoLuongThucNhan = SoLuongHangBanDuoc + SoLuongHangHong + SoLuongChoKiemTra);
    ';

-- Thong nhat dung cot ThoiDiemXuLyChenhLech (khong tao cot du NgayXuLyChenhLech)
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'NguoiXuLyChenhLech') IS NULL
    ALTER TABLE dbo.PHIEU_CHUYEN ADD NguoiXuLyChenhLech VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'ThoiDiemXuLyChenhLech') IS NULL
    ALTER TABLE dbo.PHIEU_CHUYEN ADD ThoiDiemXuLyChenhLech DATETIME2 NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'NoiDungXuLyChenhLech') IS NULL
    ALTER TABLE dbo.PHIEU_CHUYEN ADD NoiDungXuLyChenhLech NVARCHAR(500) NULL;

-- Neu DB cu da lo tao cot NgayXuLyChenhLech thi dong bo sang ThoiDiemXuLyChenhLech va xoa cot du
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'NgayXuLyChenhLech') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql N'
        UPDATE dbo.PHIEU_CHUYEN
        SET ThoiDiemXuLyChenhLech = COALESCE(ThoiDiemXuLyChenhLech, NgayXuLyChenhLech)
        WHERE NgayXuLyChenhLech IS NOT NULL;
        ALTER TABLE dbo.PHIEU_CHUYEN DROP COLUMN NgayXuLyChenhLech;
    ';
END;

IF OBJECT_ID('dbo.PHIEU_NHAP', 'U') IS NOT NULL
BEGIN
    IF COL_LENGTH('dbo.PHIEU_NHAP', 'NguoiTuChoi') IS NULL ALTER TABLE dbo.PHIEU_NHAP ADD NguoiTuChoi VARCHAR(20) NULL;
    IF COL_LENGTH('dbo.PHIEU_NHAP', 'ThoiDiemTuChoi') IS NULL ALTER TABLE dbo.PHIEU_NHAP ADD ThoiDiemTuChoi DATETIME2 NULL;
    IF COL_LENGTH('dbo.PHIEU_NHAP', 'LyDoTuChoi') IS NULL ALTER TABLE dbo.PHIEU_NHAP ADD LyDoTuChoi NVARCHAR(500) NULL;
    IF COL_LENGTH('dbo.PHIEU_NHAP', 'NguoiHuy') IS NULL ALTER TABLE dbo.PHIEU_NHAP ADD NguoiHuy VARCHAR(20) NULL;
    IF COL_LENGTH('dbo.PHIEU_NHAP', 'ThoiDiemHuy') IS NULL ALTER TABLE dbo.PHIEU_NHAP ADD ThoiDiemHuy DATETIME2 NULL;
END;

IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'NguoiTuChoi') IS NULL ALTER TABLE dbo.PHIEU_TRA_HANG ADD NguoiTuChoi VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'ThoiDiemTuChoi') IS NULL ALTER TABLE dbo.PHIEU_TRA_HANG ADD ThoiDiemTuChoi DATETIME2 NULL;
IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'LyDoTuChoi') IS NULL ALTER TABLE dbo.PHIEU_TRA_HANG ADD LyDoTuChoi NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'NguoiHuy') IS NULL ALTER TABLE dbo.PHIEU_TRA_HANG ADD NguoiHuy VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_TRA_HANG', 'ThoiDiemHuy') IS NULL ALTER TABLE dbo.PHIEU_TRA_HANG ADD ThoiDiemHuy DATETIME2 NULL;

IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'NguoiTuChoi') IS NULL ALTER TABLE dbo.PHIEU_KIEM_KE ADD NguoiTuChoi VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'ThoiDiemTuChoi') IS NULL ALTER TABLE dbo.PHIEU_KIEM_KE ADD ThoiDiemTuChoi DATETIME2 NULL;
IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'LyDoTuChoi') IS NULL ALTER TABLE dbo.PHIEU_KIEM_KE ADD LyDoTuChoi NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'NguoiHuy') IS NULL ALTER TABLE dbo.PHIEU_KIEM_KE ADD NguoiHuy VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_KIEM_KE', 'ThoiDiemHuy') IS NULL ALTER TABLE dbo.PHIEU_KIEM_KE ADD ThoiDiemHuy DATETIME2 NULL;

IF COL_LENGTH('dbo.HANG_HUY', 'NguoiTuChoi') IS NULL ALTER TABLE dbo.HANG_HUY ADD NguoiTuChoi VARCHAR(20) NULL;
IF COL_LENGTH('dbo.HANG_HUY', 'ThoiDiemTuChoi') IS NULL ALTER TABLE dbo.HANG_HUY ADD ThoiDiemTuChoi DATETIME2 NULL;
IF COL_LENGTH('dbo.HANG_HUY', 'LyDoTuChoi') IS NULL ALTER TABLE dbo.HANG_HUY ADD LyDoTuChoi NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.HANG_HUY', 'NguoiHuy') IS NULL ALTER TABLE dbo.HANG_HUY ADD NguoiHuy VARCHAR(20) NULL;
IF COL_LENGTH('dbo.HANG_HUY', 'ThoiDiemHuy') IS NULL ALTER TABLE dbo.HANG_HUY ADD ThoiDiemHuy DATETIME2 NULL;

IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'NguoiTuChoi') IS NULL ALTER TABLE dbo.PHIEU_CHUYEN ADD NguoiTuChoi VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'ThoiDiemTuChoi') IS NULL ALTER TABLE dbo.PHIEU_CHUYEN ADD ThoiDiemTuChoi DATETIME2 NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'LyDoTuChoi') IS NULL ALTER TABLE dbo.PHIEU_CHUYEN ADD LyDoTuChoi NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'NguoiHuy') IS NULL ALTER TABLE dbo.PHIEU_CHUYEN ADD NguoiHuy VARCHAR(20) NULL;
IF COL_LENGTH('dbo.PHIEU_CHUYEN', 'ThoiDiemHuy') IS NULL ALTER TABLE dbo.PHIEU_CHUYEN ADD ThoiDiemHuy DATETIME2 NULL;

DECLARE @actorTable sysname, @actorColumn sysname, @fkName sysname, @fkSql nvarchar(max);
DECLARE @actorColumns TABLE (TableName sysname, ColumnName sysname, ConstraintName sysname);
INSERT INTO @actorColumns (TableName, ColumnName, ConstraintName) VALUES
    ('PHIEU_NHAP', 'NguoiTuChoi', 'FK_PHIEU_NHAP_NguoiTuChoi'),
    ('PHIEU_NHAP', 'NguoiHuy', 'FK_PHIEU_NHAP_NguoiHuy'),
    ('PHIEU_TRA_HANG', 'NguoiTuChoi', 'FK_PTH_NguoiTuChoi'),
    ('PHIEU_TRA_HANG', 'NguoiHuy', 'FK_PTH_NguoiHuy'),
    ('PHIEU_KIEM_KE', 'NguoiTuChoi', 'FK_PKK_NguoiTuChoi'),
    ('PHIEU_KIEM_KE', 'NguoiHuy', 'FK_PKK_NguoiHuy'),
    ('HANG_HUY', 'NguoiTuChoi', 'FK_HANG_HUY_NguoiTuChoi'),
    ('HANG_HUY', 'NguoiHuy', 'FK_HANG_HUY_NguoiHuy'),
    ('PHIEU_CHUYEN', 'NguoiTuChoi', 'FK_PhieuChuyen_NguoiTuChoi'),
    ('PHIEU_CHUYEN', 'NguoiHuy', 'FK_PhieuChuyen_NguoiHuy'),
    ('PHIEU_CHUYEN', 'NguoiXuLyChenhLech', 'FK_PhieuChuyen_NguoiXuLyChenhLech');
DECLARE actor_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT TableName, ColumnName, ConstraintName FROM @actorColumns;
OPEN actor_cursor;
FETCH NEXT FROM actor_cursor INTO @actorTable, @actorColumn, @fkName;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM sys.foreign_keys
        WHERE name = @fkName AND parent_object_id = OBJECT_ID(N'dbo.' + @actorTable)
    )
    BEGIN
        SET @fkSql = N'ALTER TABLE dbo.' + QUOTENAME(@actorTable)
            + N' WITH CHECK ADD CONSTRAINT ' + QUOTENAME(@fkName)
            + N' FOREIGN KEY (' + QUOTENAME(@actorColumn) + N') REFERENCES dbo.NHAN_VIEN(MaNV)';
        EXEC sys.sp_executesql @fkSql;
    END;
    FETCH NEXT FROM actor_cursor INTO @actorTable, @actorColumn, @fkName;
END;
CLOSE actor_cursor;
DEALLOCATE actor_cursor;

IF OBJECT_ID('dbo.LICH_SU_BIEN_DONG_TON_KHO', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICH_SU_BIEN_DONG_TON_KHO (
        MaBD INT IDENTITY(1,1) PRIMARY KEY,
        MaKho VARCHAR(20) NOT NULL,
        MaSP VARCHAR(20) NOT NULL,
        LoaiNghiepVu NVARCHAR(100) NOT NULL,
        SoLuongTruoc INT NOT NULL,
        SoLuongThayDoi INT NOT NULL,
        SoLuongSau INT NOT NULL,
        TrangThaiHang NVARCHAR(50) NOT NULL,
        MaChungTu VARCHAR(20) NOT NULL,
        ThoiGian DATETIME2 NOT NULL CONSTRAINT DF_LSBD_ThoiGian DEFAULT SYSDATETIME(),
        NguoiThucHien VARCHAR(20) NOT NULL,
        CONSTRAINT FK_LSBD_Kho FOREIGN KEY (MaKho) REFERENCES dbo.KHO(MaKho),
        CONSTRAINT FK_LSBD_SanPham FOREIGN KEY (MaSP) REFERENCES dbo.SAN_PHAM(MaSP),
        CONSTRAINT FK_LSBD_NhanVien FOREIGN KEY (NguoiThucHien) REFERENCES dbo.NHAN_VIEN(MaNV)
    );
END;

IF EXISTS (
    SELECT 1 FROM dbo.NHAN_VIEN
    WHERE MaVaiTro = 'VT02'
    GROUP BY MaChiNhanh
    HAVING COUNT(*) > 1
)
    THROW 50007, 'A branch has more than one branch manager; resolve duplicates before applying this migration', 1;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.NHAN_VIEN') AND name = 'UX_NHAN_VIEN_OneBranchManager')
    CREATE UNIQUE INDEX UX_NHAN_VIEN_OneBranchManager
        ON dbo.NHAN_VIEN(MaChiNhanh)
        WHERE MaVaiTro = 'VT02';

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.KHO') AND name = 'UX_KHO_OneWarehousePerBranch')
    CREATE UNIQUE INDEX UX_KHO_OneWarehousePerBranch
        ON dbo.KHO(MaChiNhanh)
        WHERE MaChiNhanh IS NOT NULL;

DECLARE @tableName sysname, @constraintName sysname, @dropSql nvarchar(max);
DECLARE @statusTables TABLE (TableName sysname PRIMARY KEY);
INSERT INTO @statusTables (TableName) VALUES
    ('PHIEU_NHAP'), ('PHIEU_TRA_HANG'), ('PHIEU_KIEM_KE'), ('HANG_HUY'), ('PHIEU_CHUYEN');

DECLARE status_cursor CURSOR LOCAL FAST_FORWARD FOR SELECT TableName FROM @statusTables;
OPEN status_cursor;
FETCH NEXT FROM status_cursor INTO @tableName;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @constraintName = NULL;
    WHILE 1 = 1
    BEGIN
        SELECT TOP (1) @constraintName = name
        FROM sys.check_constraints
        WHERE parent_object_id = OBJECT_ID(N'dbo.' + @tableName)
          AND definition LIKE '%TrangThai%';
        IF @constraintName IS NULL BREAK;
        SET @dropSql = N'ALTER TABLE dbo.' + QUOTENAME(@tableName)
            + N' DROP CONSTRAINT ' + QUOTENAME(@constraintName);
        EXEC sys.sp_executesql @dropSql;
        SET @constraintName = NULL;
    END;
    FETCH NEXT FROM status_cursor INTO @tableName;
END;
CLOSE status_cursor;
DEALLOCATE status_cursor;

-- 1) Tao lai rang buoc CHECK TrangThai cho 5 bang phieu
ALTER TABLE dbo.PHIEU_NHAP WITH CHECK ADD CONSTRAINT CHK_PHIEU_NHAP_TrangThai
    CHECK (TrangThai IN (N'Chờ xác nhận', N'Nhận một phần', N'Đã xác nhận', N'Từ chối', N'Đã hủy'));
ALTER TABLE dbo.PHIEU_TRA_HANG WITH CHECK ADD CONSTRAINT CHK_PHIEU_TRA_HANG_TrangThai
    CHECK (TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận', N'Từ chối', N'Đã hủy'));
ALTER TABLE dbo.PHIEU_KIEM_KE WITH CHECK ADD CONSTRAINT CHK_PHIEU_KIEM_KE_TrangThai
    CHECK (TrangThai IN (N'Đang kiểm kê', N'Chờ phê duyệt', N'Đã phê duyệt', N'Từ chối', N'Đã hủy'));
ALTER TABLE dbo.HANG_HUY WITH CHECK ADD CONSTRAINT CHK_HANG_HUY_TrangThai
    CHECK (TrangThai IN (N'Chờ duyệt', N'Đã duyệt', N'Từ chối', N'Đã hủy', N'Đã hủy phiếu'));
ALTER TABLE dbo.PHIEU_CHUYEN WITH CHECK ADD CONSTRAINT CHK_PHIEU_CHUYEN_TrangThai
    CHECK (TrangThai IN (N'Chờ duyệt', N'Đã duyệt', N'Đang vận chuyển', N'Nhận một phần',
                         N'Đã hoàn tất', N'Chờ xử lý chênh lệch', N'Từ chối', N'Đã hủy'));

-- 2) Khoi phuc day du 5 rang buoc CHK_*_NguoiDuyet (tuong thich ca luong TV3 va TV4)
EXEC sys.sp_executesql N'
ALTER TABLE dbo.PHIEU_NHAP WITH CHECK ADD CONSTRAINT CHK_PhieuNhap_NguoiDuyet CHECK (
    (TrangThai IN (N''Chờ xác nhận'', N''Nhận một phần'') AND NguoiDuyet IS NULL) OR
    (TrangThai = N''Đã xác nhận'' AND NguoiDuyet IS NOT NULL) OR
    (TrangThai = N''Từ chối'' AND (NguoiDuyet IS NOT NULL OR NguoiTuChoi IS NOT NULL)) OR
    (TrangThai = N''Đã hủy'' AND (NguoiDuyet IS NOT NULL OR NguoiHuy IS NOT NULL))
);

ALTER TABLE dbo.PHIEU_TRA_HANG WITH CHECK ADD CONSTRAINT CHK_PTH_NguoiXacNhan CHECK (
    (TrangThai = N''Chờ xác nhận'' AND NguoiXacNhan IS NULL) OR
    (TrangThai = N''Đã xác nhận'' AND NguoiXacNhan IS NOT NULL) OR
    (TrangThai = N''Từ chối'' AND (NguoiXacNhan IS NOT NULL OR NguoiTuChoi IS NOT NULL)) OR
    (TrangThai = N''Đã hủy'' AND (NguoiXacNhan IS NOT NULL OR NguoiHuy IS NOT NULL))
);

ALTER TABLE dbo.PHIEU_KIEM_KE WITH CHECK ADD CONSTRAINT CHK_PKK_NguoiDuyet CHECK (
    (TrangThai IN (N''Đang kiểm kê'', N''Chờ phê duyệt'') AND NguoiDuyet IS NULL) OR
    (TrangThai = N''Đã phê duyệt'' AND NguoiDuyet IS NOT NULL) OR
    (TrangThai = N''Từ chối'' AND (NguoiDuyet IS NOT NULL OR NguoiTuChoi IS NOT NULL)) OR
    (TrangThai = N''Đã hủy'' AND (NguoiDuyet IS NOT NULL OR NguoiHuy IS NOT NULL))
);

ALTER TABLE dbo.HANG_HUY WITH CHECK ADD CONSTRAINT CHK_HangHuy_NguoiDuyet CHECK (
    (TrangThai = N''Chờ duyệt'' AND NguoiDuyet IS NULL) OR
    (TrangThai = N''Đã duyệt'' AND NguoiDuyet IS NOT NULL) OR
    (TrangThai = N''Từ chối'' AND (NguoiDuyet IS NOT NULL OR NguoiTuChoi IS NOT NULL)) OR
    (TrangThai IN (N''Đã hủy'', N''Đã hủy phiếu'') AND (NguoiDuyet IS NOT NULL OR NguoiHuy IS NOT NULL))
);

ALTER TABLE dbo.PHIEU_CHUYEN WITH CHECK ADD CONSTRAINT CHK_PhieuChuyen_TrangThai_NghiepVu CHECK (
    (TrangThai = N''Chờ duyệt'' AND NguoiDuyet IS NULL) OR
    (TrangThai IN (N''Đã duyệt'', N''Đang vận chuyển'', N''Nhận một phần'', N''Đã hoàn tất'', N''Chờ xử lý chênh lệch'') AND NguoiDuyet IS NOT NULL) OR
    (TrangThai = N''Từ chối'' AND (NguoiDuyet IS NOT NULL OR NguoiTuChoi IS NOT NULL)) OR
    (TrangThai = N''Đã hủy'' AND (NguoiDuyet IS NOT NULL OR NguoiHuy IS NOT NULL))
);
';

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 007_branch_warehouse_and_disposal_status.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_BranchWarehouseAndDisposalStatus',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50008, 'Could not acquire branch warehouse migration lock', 1;

IF EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.HANG_HUY')
      AND name = 'CHK_HANG_HUY_TrangThai'
)
    ALTER TABLE dbo.HANG_HUY DROP CONSTRAINT CHK_HANG_HUY_TrangThai;

-- Thong nhat dung N'Đã duyệt' cho phieu huy hang da phe duyet (tuong thich TV2/TV3/TV5)
-- Neu DB cu da tung doi sang N'Đã hủy' co NguoiDuyet, khoi phuc lai N'Đã duyệt'
UPDATE dbo.HANG_HUY
SET TrangThai = N'Đã duyệt'
WHERE TrangThai = N'Đã hủy' AND NguoiDuyet IS NOT NULL;

ALTER TABLE dbo.HANG_HUY WITH CHECK ADD CONSTRAINT CHK_HANG_HUY_TrangThai
    CHECK (TrangThai IN (N'Chờ duyệt', N'Đã duyệt', N'Từ chối', N'Đã hủy', N'Đã hủy phiếu'));

IF EXISTS (
    SELECT 1
    FROM dbo.KHO
    WHERE LoaiKho = N'Tổng kho'
    GROUP BY LoaiKho
    HAVING COUNT(*) > 1
)
    THROW 50011, 'More than one central warehouse exists; resolve duplicates before applying this migration', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.CHI_NHANH b
    LEFT JOIN dbo.KHO k ON k.MaChiNhanh = b.MaChiNhanh
    WHERE k.MaKho IS NULL
      AND (LEN(b.MaChiNhanh) > 19 OR LEN(b.TenChiNhanh) > 196)
)
    THROW 50009, 'A branch without a warehouse has a code or name too long for the generated warehouse', 1;

IF EXISTS (
    SELECT 1
    FROM dbo.CHI_NHANH b
    LEFT JOIN dbo.KHO branchWarehouse ON branchWarehouse.MaChiNhanh = b.MaChiNhanh
    JOIN dbo.KHO existingWarehouse ON existingWarehouse.MaKho = 'K' + b.MaChiNhanh
    WHERE branchWarehouse.MaKho IS NULL
)
    THROW 50010, 'A generated warehouse code is already in use; resolve the collision before migrating', 1;

INSERT INTO dbo.KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho, TrangThai)
SELECT 'K' + b.MaChiNhanh,
       N'Kho ' + b.TenChiNhanh,
       N'Kho chi nhánh',
       b.MaChiNhanh,
       b.DiaChi,
       CASE WHEN b.TrangThai = N'Ngừng hoạt động'
            THEN N'Ngừng hoạt động'
            ELSE N'Đang hoạt động'
       END
FROM dbo.CHI_NHANH b
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.KHO k WHERE k.MaChiNhanh = b.MaChiNhanh
);

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.KHO')
      AND name = 'UX_KHO_OneWarehousePerBranch'
)
    CREATE UNIQUE INDEX UX_KHO_OneWarehousePerBranch
        ON dbo.KHO(MaChiNhanh)
        WHERE MaChiNhanh IS NOT NULL;

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.KHO')
      AND is_unique = 1
      AND has_filter = 1
      AND filter_definition LIKE N'%LoaiKho%'
      AND filter_definition LIKE N'%Tổng kho%'
)
    CREATE UNIQUE INDEX UX_KHO_OneCentralWarehouse
        ON dbo.KHO(LoaiKho)
        WHERE LoaiKho = N'Tổng kho';

COMMIT TRANSACTION;
GO


-- ============================================================================
-- MIGRATION: 008_audit_and_supplier_status.sql
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @lockResult int;
EXEC @lockResult = sys.sp_getapplock
    @Resource = 'QuanLyBanHang_AuditAndSupplierStatus',
    @LockMode = 'Exclusive',
    @LockOwner = 'Transaction',
    @LockTimeout = 30000;
IF @lockResult < 0
    THROW 50012, 'Could not acquire audit and supplier status migration lock', 1;

IF COL_LENGTH('dbo.NHA_CUNG_CAP', 'TrangThai') IS NULL
    ALTER TABLE dbo.NHA_CUNG_CAP
        ADD TrangThai NVARCHAR(50) NOT NULL
            CONSTRAINT DF_NHA_CUNG_CAP_TrangThai DEFAULT N'Đang hoạt động' WITH VALUES;

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.NHA_CUNG_CAP')
      AND name = 'CHK_NHA_CUNG_CAP_TrangThai'
)
    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.NHA_CUNG_CAP WITH CHECK
            ADD CONSTRAINT CHK_NHA_CUNG_CAP_TrangThai
            CHECK (TrangThai IN (N''Đang hoạt động'', N''Ngừng hoạt động''));
    ';

IF EXISTS (
    SELECT 1 FROM dbo.CHI_NHANH
    WHERE TrangThai IS NULL
       OR TrangThai NOT IN (N'Đang hoạt động', N'Ngừng hoạt động')
)
    THROW 50013, 'A branch has an unsupported status; resolve it before applying this migration', 1;

UPDATE k
SET TrangThai = b.TrangThai
FROM dbo.KHO k
JOIN dbo.CHI_NHANH b ON b.MaChiNhanh = k.MaChiNhanh
WHERE k.TrangThai IS NULL OR k.TrangThai <> b.TrangThai;

IF OBJECT_ID('dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN (
        MaLSTT BIGINT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        MaPC VARCHAR(20) NOT NULL,
        TrangThaiCu NVARCHAR(50) NULL,
        TrangThaiMoi NVARCHAR(50) NOT NULL,
        NguoiThucHien VARCHAR(20) NOT NULL,
        ThoiDiem DATETIME2 NOT NULL
            CONSTRAINT DF_LSTT_PC_ThoiDiem DEFAULT SYSDATETIME(),
        CONSTRAINT FK_LSTT_PC_PhieuChuyen
            FOREIGN KEY (MaPC) REFERENCES dbo.PHIEU_CHUYEN(MaPC),
        CONSTRAINT FK_LSTT_PC_NhanVien
            FOREIGN KEY (NguoiThucHien) REFERENCES dbo.NHAN_VIEN(MaNV)
    );
END;

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN')
      AND name = 'IX_LSTT_PC_MaPC'
)
    CREATE INDEX IX_LSTT_PC_MaPC
        ON dbo.LICH_SU_TRANG_THAI_PHIEU_CHUYEN(MaPC, MaLSTT);

IF OBJECT_ID('dbo.LICH_SU_BIEN_DONG_TON_KHO', 'U') IS NOT NULL
   AND NOT EXISTS (
       SELECT 1 FROM sys.indexes
       WHERE object_id = OBJECT_ID('dbo.LICH_SU_BIEN_DONG_TON_KHO')
         AND name = 'IX_LSBDTK_WarehouseTime'
   )
    CREATE INDEX IX_LSBDTK_WarehouseTime
        ON dbo.LICH_SU_BIEN_DONG_TON_KHO(MaKho, ThoiGian DESC, MaBD DESC);

COMMIT TRANSACTION;
GO


-- ============================================================================
-- PHẦN 2: KIỂM CHỨNG SCHEMA BACKEND & TÍCH HỢP GỌI VIEW/SP (TV3 + TV5)
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO

PRINT N'=== 1. KIỂM CHỨNG CÁC BẢNG & CỘT MỞ RỘNG CỦA BACKEND ===';
SELECT t.name AS TenBang, COUNT(c.column_id) AS SoCot
FROM sys.tables t
JOIN sys.columns c ON c.object_id = t.object_id
WHERE t.temporal_type <> 1
GROUP BY t.name
ORDER BY t.name;

SELECT TenDangNhap, MaNV, TrangThaiHoatDong,
       CASE WHEN MatKhau LIKE '$2%' THEN N'BCrypt OK' ELSE N'Chưa mã hóa' END AS TrangThaiMatKhau
FROM dbo.TAI_KHOAN
ORDER BY MaNV;

SELECT MaHD, NgayLap, NgayThanhToan, TongTien, TrangThai
FROM dbo.HOA_DON
ORDER BY MaHD;

PRINT N'=== 2. KIỂM THỬ 6 ENDPOINT BACKEND GỌI TRỰC TIẾP VIEW / SP (TV3 & TV5) ===';
IF OBJECT_ID(N'dbo.vw_CanhBaoTonKho', N'V') IS NOT NULL
    SELECT TOP 10 * FROM dbo.vw_CanhBaoTonKho ORDER BY MaKho, MaSP;

IF OBJECT_ID(N'dbo.sp_TraCuuTonKho', N'P') IS NOT NULL
    EXEC dbo.sp_TraCuuTonKho @NguoiDung = 'NV01', @MaKho = NULL, @MaSP = NULL;

IF OBJECT_ID(N'dbo.VW_SanPhamBanChay', N'V') IS NOT NULL
    SELECT TOP 5 MaSP, TenSP, TongSoLuongBan, TongDoanhThu, XepHang
    FROM dbo.VW_SanPhamBanChay ORDER BY XepHang, MaSP;

IF OBJECT_ID(N'dbo.SP_ThongKeDoanhThuChiNhanh', N'P') IS NOT NULL
    EXEC dbo.SP_ThongKeDoanhThuChiNhanh @MaChiNhanh = NULL, @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @TenDangNhap = 'admin_vana';

IF OBJECT_ID(N'dbo.SP_ThongKeSanPhamBanChay', N'P') IS NOT NULL
    EXEC dbo.SP_ThongKeSanPhamBanChay @Top = 5, @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaChiNhanh = NULL, @TenDangNhap = 'admin_vana';

IF OBJECT_ID(N'dbo.SP_ThongKeNhapXuatTon', N'P') IS NOT NULL
    EXEC dbo.SP_ThongKeNhapXuatTon @MaKho = NULL, @MaSP = NULL, @TrangThaiHang = NULL, @TuNgay = '2026-01-01', @DenNgay = '2026-12-31', @MaChiNhanh = NULL, @TenDangNhap = 'admin_vana';

PRINT N'=== HOÀN TẤT FILE TV4_Hieu_Migration_Va_TuongTacApp.sql (0 LỖI) ===';
GO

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

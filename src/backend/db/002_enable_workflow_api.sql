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

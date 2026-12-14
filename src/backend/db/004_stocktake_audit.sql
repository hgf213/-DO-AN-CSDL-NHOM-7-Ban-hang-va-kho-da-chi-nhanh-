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

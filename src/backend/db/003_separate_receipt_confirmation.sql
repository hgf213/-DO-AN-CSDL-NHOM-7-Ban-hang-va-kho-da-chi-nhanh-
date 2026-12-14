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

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

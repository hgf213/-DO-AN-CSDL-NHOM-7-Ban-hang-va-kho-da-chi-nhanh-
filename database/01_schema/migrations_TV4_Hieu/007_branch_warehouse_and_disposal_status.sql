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

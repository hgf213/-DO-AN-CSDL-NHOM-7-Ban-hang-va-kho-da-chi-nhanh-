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

/* =====================================================================
   TV3 – FILE 07B: TẠO LOGIN SQL SERVER THẬT + GẮN VÀO USER/ROLE + KIỂM THỬ QUYỀN BẰNG LOGIN
   ---------------------------------------------------------------------
   MÔ HÌNH KẾT NỐI (chọn 1 trong 2, ghi rõ trong tài liệu bàn giao):
   (A) Kết nối THEO VAI TRÒ (file này): backend giữ 5 connection string tương ứng 5 login
         lg_tv3_dangnhap -> chỉ gọi sp_DangNhap (lúc chưa biết người dùng là ai)
         lg_tv3_admin / lg_tv3_quanly / lg_tv3_banhang / lg_tv3_kho -> sau đăng nhập, chọn login theo MaVaiTro
       Quyền SQL Server giới hạn đúng ma trận phân quyền; trong mỗi vai trò, phạm vi chi nhánh/kho do SP kiểm tra
       theo @NguoiThucHien/@NguoiDung (backend lấy từ phiên đăng nhập, KHÔNG nhận từ client).
   (B) Một kết nối DÙNG CHUNG (service account): chỉ cần 1 login gắn vào TẤT CẢ các role (rộng quyền hơn) – khi đó
       backend BẮT BUỘC kiểm soát quyền theo người dùng trước khi gọi SP; SP vẫn kiểm tra lại vai trò/phạm vi (lớp thứ hai).
       Không dùng login sysadmin/sa cho ứng dụng.

   CÁCH CHẠY: sửa 5 mật khẩu bên dưới (script từ chối chạy nếu còn giá trị mẫu), chạy bằng tài khoản sysadmin, sau 07_PhanQuyen.sql.
   ===================================================================== */
USE master;
GO
DECLARE @pwLogin   NVARCHAR(128) = N'<DOI-MAT-KHAU-1>';
DECLARE @pwAdmin   NVARCHAR(128) = N'<DOI-MAT-KHAU-2>';
DECLARE @pwQuanLy  NVARCHAR(128) = N'<DOI-MAT-KHAU-3>';
DECLARE @pwBanHang NVARCHAR(128) = N'<DOI-MAT-KHAU-4>';
DECLARE @pwKho     NVARCHAR(128) = N'<DOI-MAT-KHAU-5>';

IF @pwLogin LIKE N'<%' OR @pwAdmin LIKE N'<%' OR @pwQuanLy LIKE N'<%' OR @pwBanHang LIKE N'<%' OR @pwKho LIKE N'<%'
    THROW 50001, N'Chưa đổi mật khẩu mẫu: hãy thay 5 giá trị <DOI-MAT-KHAU-n> bằng mật khẩu mạnh (>= 12 ký tự) rồi chạy lại.', 1;

DECLARE @ds TABLE (Ten SYSNAME, Pw NVARCHAR(128));
INSERT INTO @ds VALUES (N'lg_tv3_dangnhap', @pwLogin), (N'lg_tv3_admin', @pwAdmin), (N'lg_tv3_quanly', @pwQuanLy),
                       (N'lg_tv3_banhang', @pwBanHang), (N'lg_tv3_kho', @pwKho);
DECLARE @ten SYSNAME, @pw NVARCHAR(128), @sql NVARCHAR(MAX);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT Ten, Pw FROM @ds;
OPEN c; FETCH NEXT FROM c INTO @ten, @pw;
WHILE @@FETCH_STATUS = 0
BEGIN
    IF SUSER_ID(@ten) IS NULL
    BEGIN
        SET @sql = N'CREATE LOGIN ' + QUOTENAME(@ten) + N' WITH PASSWORD = N''' + REPLACE(@pw, N'''', N'''''')
                 + N''', CHECK_POLICY = ON, CHECK_EXPIRATION = OFF, DEFAULT_DATABASE = QuanLyBanHangDaChiNhanh;';
        EXEC (@sql);
    END
    FETCH NEXT FROM c INTO @ten, @pw;
END
CLOSE c; DEALLOCATE c;
GO

USE QuanLyBanHangDaChiNhanh;
GO
ALTER USER usr_login   WITH LOGIN = lg_tv3_dangnhap;
ALTER USER usr_admin   WITH LOGIN = lg_tv3_admin;
ALTER USER usr_quanly  WITH LOGIN = lg_tv3_quanly;
ALTER USER usr_banhang WITH LOGIN = lg_tv3_banhang;
ALTER USER usr_kho     WITH LOGIN = lg_tv3_kho;
GO

/* ---------- KIỂM THỬ QUYỀN BẰNG LOGIN THẬT (EXECUTE AS LOGIN) ---------- */
DECLARE @m TABLE (Id INT IDENTITY(1,1), Lg SYSNAME, Obj NVARCHAR(200), Perm VARCHAR(20), KyVong BIT);
INSERT INTO @m (Lg, Obj, Perm, KyVong) VALUES
 ('lg_tv3_dangnhap', 'dbo.sp_DangNhap',        'EXECUTE', 1), ('lg_tv3_dangnhap', 'dbo.sp_LapHoaDon',          'EXECUTE', 0), ('lg_tv3_dangnhap', 'dbo.TAI_KHOAN', 'SELECT', 0),
 ('lg_tv3_admin',    'dbo.sp_CapNhatGiaBan',   'EXECUTE', 1), ('lg_tv3_admin',    'dbo.sp_DuyetPhieuNhap',     'EXECUTE', 1), ('lg_tv3_admin',    'dbo.sp_LapHoaDon',   'EXECUTE', 0),
 ('lg_tv3_quanly',   'dbo.sp_DuyetPhieuNhap',  'EXECUTE', 1), ('lg_tv3_quanly',   'dbo.sp_XacNhanPhieuTraHang','EXECUTE', 1), ('lg_tv3_quanly',   'dbo.sp_CapNhatGiaBan', 'EXECUTE', 0),
 ('lg_tv3_banhang',  'dbo.sp_LapHoaDon',       'EXECUTE', 1), ('lg_tv3_banhang',  'dbo.sp_TaoPhieuTraHang',    'EXECUTE', 1), ('lg_tv3_banhang',  'dbo.sp_TaoPhieuNhap', 'EXECUTE', 0),
 ('lg_tv3_banhang',  'dbo.HOA_DON',            'SELECT',  0),
 ('lg_tv3_kho',      'dbo.sp_TaoPhieuNhap',    'EXECUTE', 1), ('lg_tv3_kho',      'dbo.sp_GuiKetQuaKiemKe',    'EXECUTE', 1), ('lg_tv3_kho',      'dbo.sp_DuyetPhieuNhap', 'EXECUTE', 0),
 ('lg_tv3_kho',      'dbo.sp_LapHoaDon',       'EXECUTE', 0);

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @m), @lg SYSNAME, @o NVARCHAR(200), @p VARCHAR(20), @ky BIT, @r INT, @sai INT = 0;
WHILE @i <= @n
BEGIN
    SELECT @lg = Lg, @o = Obj, @p = Perm, @ky = KyVong FROM @m WHERE Id = @i;
    EXECUTE AS LOGIN = @lg;
    SET @r = ISNULL(HAS_PERMS_BY_NAME(@o, 'OBJECT', @p), 0);
    REVERT;
    IF @r <> @ky
    BEGIN
        SET @sai += 1;
        PRINT N'FAIL: ' + @lg + N' ' + @p + N' ' + @o + N' (kỳ vọng ' + CAST(@ky AS NVARCHAR(1)) + N', thực tế ' + CAST(@r AS NVARCHAR(5)) + N')';
    END
    SET @i += 1;
END
PRINT IIF(@sai = 0, N'PASS: quyền của 5 login thật đúng (' + CAST(@n AS NVARCHAR(10)) + N' kiểm tra)', N'FAIL: có ' + CAST(@sai AS NVARCHAR(10)) + N' quyền sai');
GO

/* =====================================================================
   TV3 – FILE 04: STORED PROCEDURE NHÓM HỆ THỐNG / DANH MỤC
   UC01 Đăng nhập · UC03 Tài khoản · UC04 Nhân viên · UC05/UC25 Chi nhánh & Kho
   UC06 Danh mục · UC07 Sản phẩm & giá · UC08 Khuyến mãi · UC09 Nhà cung cấp · tra cứu sản phẩm
   Chỉ dùng các bảng/cột có trong nhom7-do an CSDL.sql (không giả định cột nào khác).
   @NguoiThucHien = MaNV đã đăng nhập (backend lấy từ phiên); SP kiểm tra lại vai trò/phạm vi.
   Lỗi nghiệp vụ dùng THROW 50001.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   UC01 – ĐĂNG NHẬP (dùng đúng 3 cột có sẵn: SoLanDangNhapSai, SoLanSaiSauMoKhoa, ThoiDiemKhoa)
   - Giai đoạn 1: sai 5 lần liên tiếp -> TrangThaiHoatDong = 'Bị khóa', ThoiDiemKhoa = lúc khóa (khóa tạm 24 giờ)
   - Hết 24 giờ: lần đăng nhập kế tiếp tự mở lại ('Đang hoạt động'); ThoiDiemKhoa được giữ lại để biết tài khoản
     đã từng bị khóa => sang giai đoạn 2: sai 3 lần (SoLanSaiSauMoKhoa = 3) -> 'Bị khóa' VĨNH VIỄN (chỉ Admin mở)
   - 'Bị khóa' mà ThoiDiemKhoa IS NULL: do Admin khóa tay -> giữ khóa đến khi Admin mở
   - Đăng nhập đúng: xóa cả 2 bộ đếm và ThoiDiemKhoa
   - @MatKhau là chuỗi đã băm phía backend, so khớp phân biệt hoa/thường
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_DangNhap
    @TenDangNhap VARCHAR(50),
    @MatKhau VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Max1 INT = 5, @Max2 INT = 3, @GioKhoa INT = 24;
    DECLARE @Now DATETIME2 = SYSDATETIME();
    DECLARE @MaNV VARCHAR(20), @MatKhauDung VARCHAR(255), @TT NVARCHAR(50), @Sai1 INT, @Sai2 INT, @Khoa DATETIME2;
    DECLARE @KetQua BIT = 0, @ThongBao NVARCHAR(300) = N'';

    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DangNhap; END

        SELECT @MaNV = MaNV, @MatKhauDung = MatKhau, @TT = TrangThaiHoatDong,
               @Sai1 = SoLanDangNhapSai, @Sai2 = SoLanSaiSauMoKhoa, @Khoa = ThoiDiemKhoa
        FROM dbo.TAI_KHOAN WITH (UPDLOCK) WHERE TenDangNhap = @TenDangNhap;

        IF @MaNV IS NULL
        BEGIN
            SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
        END
        ELSE IF @TT = N'Ngừng hoạt động'
        BEGIN
            SET @ThongBao = N'Tài khoản không còn hoạt động. Vui lòng liên hệ Admin.';
        END
        ELSE IF @TT = N'Bị khóa' AND (@Sai2 >= @Max2 OR @Khoa IS NULL)
        BEGIN
            SET @ThongBao = N'Tài khoản đã bị khóa. Vui lòng liên hệ Admin để mở khóa.';
        END
        ELSE IF @TT = N'Bị khóa' AND @Now < DATEADD(HOUR, @GioKhoa, @Khoa)
        BEGIN
            SET @ThongBao = N'Tài khoản đang bị khóa tạm. Thử lại sau '
                          + CAST(DATEDIFF(MINUTE, @Now, DATEADD(HOUR, @GioKhoa, @Khoa)) + 1 AS NVARCHAR(10)) + N' phút.';
        END
        ELSE
        BEGIN
            -- Hết thời gian khóa tạm: mở lại để thử tiếp (bắt đầu giai đoạn 2)
            IF @TT = N'Bị khóa'
            BEGIN
                SET @TT = N'Đang hoạt động';
                SET @Sai1 = 0;
                UPDATE dbo.TAI_KHOAN SET TrangThaiHoatDong = N'Đang hoạt động', SoLanDangNhapSai = 0 WHERE TenDangNhap = @TenDangNhap;
            END

            IF @MatKhauDung COLLATE Latin1_General_100_BIN2 = @MatKhau COLLATE Latin1_General_100_BIN2
            BEGIN
                UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = 0, SoLanSaiSauMoKhoa = 0, ThoiDiemKhoa = NULL WHERE TenDangNhap = @TenDangNhap;
                SET @KetQua = 1;
                SET @ThongBao = N'Đăng nhập thành công.';
            END
            ELSE IF @Khoa IS NOT NULL
            BEGIN
                -- Giai đoạn 2: đã từng bị khóa tạm
                SET @Sai2 += 1;
                IF @Sai2 >= @Max2
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanSaiSauMoKhoa = @Sai2, TrangThaiHoatDong = N'Bị khóa' WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai mật khẩu quá nhiều lần sau khi mở khóa. Tài khoản bị khóa, chỉ Admin mới mở được.';
                END
                ELSE
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanSaiSauMoKhoa = @Sai2 WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
                END
            END
            ELSE
            BEGIN
                -- Giai đoạn 1: chưa từng bị khóa
                SET @Sai1 += 1;
                IF @Sai1 >= @Max1
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = @Sai1, TrangThaiHoatDong = N'Bị khóa', ThoiDiemKhoa = @Now WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai mật khẩu 5 lần. Tài khoản bị khóa tạm 24 giờ.';
                END
                ELSE
                BEGIN
                    UPDATE dbo.TAI_KHOAN SET SoLanDangNhapSai = @Sai1 WHERE TenDangNhap = @TenDangNhap;
                    SET @ThongBao = N'Sai tên đăng nhập hoặc mật khẩu.';
                END
            END
        END

        IF @own = 1 COMMIT TRANSACTION;

        IF @KetQua = 1
            SELECT CAST(1 AS BIT) AS KetQua, @ThongBao AS ThongBao, nv.MaNV, nv.HoTen, nv.MaVaiTro, vt.TenVaiTro, nv.MaChiNhanh, nv.MaKho
            FROM dbo.NHAN_VIEN nv JOIN dbo.VAI_TRO vt ON vt.MaVaiTro = nv.MaVaiTro
            WHERE nv.MaNV = @MaNV;
        ELSE
            SELECT CAST(0 AS BIT) AS KetQua, @ThongBao AS ThongBao, CAST(NULL AS VARCHAR(20)) AS MaNV, CAST(NULL AS NVARCHAR(100)) AS HoTen,
                   CAST(NULL AS VARCHAR(20)) AS MaVaiTro, CAST(NULL AS NVARCHAR(100)) AS TenVaiTro,
                   CAST(NULL AS VARCHAR(20)) AS MaChiNhanh, CAST(NULL AS VARCHAR(20)) AS MaKho;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DangNhap;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC03 – QUẢN LÝ TÀI KHOẢN (chỉ Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_TaoTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @MatKhau VARCHAR(255),
    @MaNV VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được tạo tài khoản.', 1;
    IF ISNULL(@TenDangNhap, '') = '' OR ISNULL(@MatKhau, '') = '' THROW 50001, N'Tên đăng nhập và mật khẩu không được để trống.', 1;
    IF dbo.fn_VaiTro(@MaNV) IS NULL THROW 50001, N'Nhân viên không tồn tại hoặc đã ngừng hoạt động.', 1;
    IF EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE MaNV = @MaNV) THROW 50001, N'Nhân viên này đã có tài khoản.', 1;
    IF EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap) THROW 50001, N'Tên đăng nhập đã tồn tại.', 1;

    INSERT INTO dbo.TAI_KHOAN (TenDangNhap, MatKhau, MaNV) VALUES (@TenDangNhap, @MatKhau, @MaNV);
END;
GO

-- Đổi trạng thái tài khoản: 'Đang hoạt động' (= mở khóa, xóa bộ đếm) / 'Bị khóa' (Admin khóa tay, giữ đến khi Admin mở) / 'Ngừng hoạt động'
-- Admin không được tự khóa / ngừng tài khoản của chính mình.
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @TrangThaiHoatDong NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @MaNVDich VARCHAR(20);
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật tài khoản.', 1;
    IF @TrangThaiHoatDong NOT IN (N'Đang hoạt động', N'Bị khóa', N'Ngừng hoạt động') THROW 50001, N'Trạng thái tài khoản không hợp lệ.', 1;
    SELECT @MaNVDich = MaNV FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap;
    IF @MaNVDich IS NULL THROW 50001, N'Tài khoản không tồn tại.', 1;
    IF @MaNVDich = @NguoiThucHien AND @TrangThaiHoatDong <> N'Đang hoạt động' THROW 50001, N'Admin không được tự khóa hoặc ngừng tài khoản của chính mình.', 1;

    UPDATE dbo.TAI_KHOAN
    SET TrangThaiHoatDong = @TrangThaiHoatDong,
        SoLanDangNhapSai  = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN 0 ELSE SoLanDangNhapSai END,
        SoLanSaiSauMoKhoa = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN 0 ELSE SoLanSaiSauMoKhoa END,
        ThoiDiemKhoa      = CASE WHEN @TrangThaiHoatDong = N'Đang hoạt động' THEN NULL ELSE ThoiDiemKhoa END
    WHERE TenDangNhap = @TenDangNhap;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_MoKhoaTaiKhoan
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_CapNhatTaiKhoan @NguoiThucHien = @NguoiThucHien, @TenDangNhap = @TenDangNhap, @TrangThaiHoatDong = N'Đang hoạt động';
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DatLaiMatKhau
    @NguoiThucHien VARCHAR(20),
    @TenDangNhap VARCHAR(50),
    @MatKhauMoi VARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được đặt lại mật khẩu.', 1;
    IF ISNULL(@MatKhauMoi, '') = '' THROW 50001, N'Mật khẩu mới không được để trống.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TAI_KHOAN WHERE TenDangNhap = @TenDangNhap) THROW 50001, N'Tài khoản không tồn tại.', 1;
    UPDATE dbo.TAI_KHOAN SET MatKhau = @MatKhauMoi WHERE TenDangNhap = @TenDangNhap;
END;
GO

/* ---------------------------------------------------------------------
   UC04 – QUẢN LÝ NHÂN VIÊN
   Admin: mọi nhân viên, được đổi chức vụ/phân công.
   Quản lý chi nhánh: chỉ NV bán hàng / NV kho thuộc chi nhánh mình; không đổi quyền.
   "Nghỉ việc" = tài khoản chuyển 'Ngừng hoạt động' (bảng NHAN_VIEN không có cột trạng thái).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemNhanVien
    @NguoiThucHien VARCHAR(20),
    @MaNV VARCHAR(20),
    @HoTen NVARCHAR(100),
    @MaVaiTro VARCHAR(20),
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTroNguoi VARCHAR(20) = dbo.fn_VaiTro(@NguoiThucHien), @CNNguoi VARCHAR(20), @KhoCN VARCHAR(20);

    IF @VaiTroNguoi IS NULL OR @VaiTroNguoi NOT IN ('VT01', 'VT02') THROW 50001, N'Bạn không có quyền thêm nhân viên.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO WHERE MaVaiTro = @MaVaiTro) THROW 50001, N'Chức vụ không hợp lệ.', 1;
    IF EXISTS (SELECT 1 FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV) THROW 50001, N'Mã nhân viên đã tồn tại.', 1;

    IF @VaiTroNguoi = 'VT02'
    BEGIN
        SET @CNNguoi = dbo.fn_ChiNhanhCuaNV(@NguoiThucHien);
        SET @KhoCN = dbo.fn_KhoCuaChiNhanh(@CNNguoi);
        IF @MaVaiTro NOT IN ('VT03', 'VT04') THROW 50001, N'Quản lý chi nhánh chỉ được thêm nhân viên bán hàng hoặc nhân viên kho.', 1;
        IF (@MaVaiTro = 'VT03' AND ISNULL(@MaChiNhanh, '') <> @CNNguoi) OR (@MaVaiTro = 'VT04' AND ISNULL(@MaKho, '') <> ISNULL(@KhoCN, ''))
            THROW 50001, N'Chỉ được thêm nhân viên thuộc chi nhánh/kho của mình.', 1;
    END

    IF @MaChiNhanh IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh AND TrangThai = N'Đang hoạt động')
        THROW 50001, N'Chi nhánh không tồn tại hoặc không hoạt động.', 1;
    IF @MaKho IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động')
        THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
    -- BR01: mỗi chi nhánh tối đa 01 Quản lý chi nhánh (kiểm tra trong SP vì không thêm ràng buộc vào bảng)
    IF @MaVaiTro = 'VT02' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaChiNhanh = @MaChiNhanh AND nv.MaVaiTro = 'VT02' AND dbo.fn_VaiTro(nv.MaNV) IS NOT NULL)
        THROW 50001, N'Chi nhánh đã có Quản lý chi nhánh đang hoạt động.', 1;

    -- Ràng buộc phân công theo chức vụ (BR01) do CHECK CHK_NhanVien_VaiTro_DonVi của bảng bảo vệ
    INSERT INTO dbo.NHAN_VIEN (MaNV, HoTen, MaVaiTro, MaChiNhanh, MaKho) VALUES (@MaNV, @HoTen, @MaVaiTro, @MaChiNhanh, @MaKho);
END;
GO

-- Tham số NULL = giữ nguyên. Đổi chức vụ/phân công: @DoiPhanCong = 1 và truyền đủ @MaVaiTro/@MaChiNhanh/@MaKho (chỉ Admin).
-- @NgungHoatDong = 1: nhân viên nghỉ việc => tài khoản chuyển 'Ngừng hoạt động'.
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatNhanVien
    @NguoiThucHien VARCHAR(20),
    @MaNV VARCHAR(20),
    @HoTen NVARCHAR(100) = NULL,
    @NgungHoatDong BIT = 0,
    @DoiPhanCong BIT = 0,
    @MaVaiTro VARCHAR(20) = NULL,
    @MaChiNhanh VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @VaiTroNguoi VARCHAR(20) = dbo.fn_VaiTro(@NguoiThucHien), @CNNguoi VARCHAR(20), @KhoCN VARCHAR(20);
    DECLARE @VaiTroCu VARCHAR(20), @CNCu VARCHAR(20), @KhoCu VARCHAR(20);

    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_CapNhatNhanVien; END

        SELECT @VaiTroCu = MaVaiTro, @CNCu = MaChiNhanh, @KhoCu = MaKho FROM dbo.NHAN_VIEN WITH (UPDLOCK) WHERE MaNV = @MaNV;
        IF @VaiTroCu IS NULL THROW 50001, N'Nhân viên không tồn tại.', 1;
        IF @VaiTroNguoi IS NULL OR @VaiTroNguoi NOT IN ('VT01', 'VT02') THROW 50001, N'Bạn không có quyền cập nhật nhân viên.', 1;

        IF @VaiTroNguoi = 'VT02'
        BEGIN
            SET @CNNguoi = dbo.fn_ChiNhanhCuaNV(@NguoiThucHien);
            SET @KhoCN = dbo.fn_KhoCuaChiNhanh(@CNNguoi);
            IF @VaiTroCu NOT IN ('VT03', 'VT04') OR NOT (ISNULL(@CNCu, '') = @CNNguoi OR ISNULL(@KhoCu, '') = ISNULL(@KhoCN, '#'))
                THROW 50001, N'Quản lý chi nhánh chỉ được cập nhật nhân viên bán hàng/kho thuộc chi nhánh mình.', 1;
            IF @DoiPhanCong = 1 THROW 50001, N'Quản lý chi nhánh không được đổi chức vụ hoặc phân công.', 1;
        END

        IF @NguoiThucHien = @MaNV AND (@DoiPhanCong = 1 OR @NgungHoatDong = 1)
            THROW 50001, N'Không được tự đổi quyền hoặc tự ngừng hoạt động của chính mình.', 1;

        IF @DoiPhanCong = 1
        BEGIN
            IF @MaVaiTro IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO WHERE MaVaiTro = @MaVaiTro) THROW 50001, N'Chức vụ mới không hợp lệ.', 1;
            IF @MaVaiTro = 'VT02' AND EXISTS (SELECT 1 FROM dbo.NHAN_VIEN nv WHERE nv.MaChiNhanh = @MaChiNhanh AND nv.MaVaiTro = 'VT02' AND nv.MaNV <> @MaNV AND dbo.fn_VaiTro(nv.MaNV) IS NOT NULL)
                THROW 50001, N'Chi nhánh đã có Quản lý chi nhánh đang hoạt động.', 1;
        END

        UPDATE dbo.NHAN_VIEN
        SET HoTen = ISNULL(@HoTen, HoTen),
            MaVaiTro   = CASE WHEN @DoiPhanCong = 1 THEN @MaVaiTro ELSE MaVaiTro END,
            MaChiNhanh = CASE WHEN @DoiPhanCong = 1 THEN @MaChiNhanh ELSE MaChiNhanh END,
            MaKho      = CASE WHEN @DoiPhanCong = 1 THEN @MaKho ELSE MaKho END
        WHERE MaNV = @MaNV;

        IF @NgungHoatDong = 1
            UPDATE dbo.TAI_KHOAN SET TrangThaiHoatDong = N'Ngừng hoạt động' WHERE MaNV = @MaNV;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_CapNhatNhanVien;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC05 / UC25 – CHI NHÁNH & KHO (Admin)
   Mỗi chi nhánh đúng 1 kho (tạo cùng lúc). Không cho "Ngừng hoạt động" khi còn chứng từ chờ xử lý.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemChiNhanh
    @NguoiThucHien VARCHAR(20),
    @MaChiNhanh VARCHAR(20),
    @TenChiNhanh NVARCHAR(200),
    @DiaChi NVARCHAR(500),
    @MaKho VARCHAR(20),
    @TenKho NVARCHAR(200),
    @DiaChiKho NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemChiNhanh; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thêm chi nhánh.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh) THROW 50001, N'Mã chi nhánh đã tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho) THROW 50001, N'Mã kho đã tồn tại.', 1;

        INSERT INTO dbo.CHI_NHANH (MaChiNhanh, TenChiNhanh, DiaChi) VALUES (@MaChiNhanh, @TenChiNhanh, @DiaChi);
        INSERT INTO dbo.KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho) VALUES (@MaKho, @TenKho, N'Kho chi nhánh', @MaChiNhanh, ISNULL(@DiaChiKho, @DiaChi));

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemChiNhanh;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatChiNhanh
    @NguoiThucHien VARCHAR(20),
    @MaChiNhanh VARCHAR(20),
    @TenChiNhanh NVARCHAR(200) = NULL,
    @DiaChi NVARCHAR(500) = NULL,
    @TrangThai NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật chi nhánh.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh) THROW 50001, N'Chi nhánh không tồn tại.', 1;
    IF @TrangThai IS NOT NULL AND @TrangThai NOT IN (N'Đang hoạt động', N'Ngừng hoạt động') THROW 50001, N'Trạng thái không hợp lệ.', 1;
    IF @TrangThai = N'Ngừng hoạt động' AND dbo.fn_KhoConPhieuChoXuLy(dbo.fn_KhoCuaChiNhanh(@MaChiNhanh)) = 1
        THROW 50001, N'Chi nhánh còn chứng từ chờ xử lý hoặc đang vận chuyển, chưa thể ngừng hoạt động.', 1;

    UPDATE dbo.CHI_NHANH
    SET TenChiNhanh = ISNULL(@TenChiNhanh, TenChiNhanh), DiaChi = ISNULL(@DiaChi, DiaChi), TrangThai = ISNULL(@TrangThai, TrangThai)
    WHERE MaChiNhanh = @MaChiNhanh;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatKho
    @NguoiThucHien VARCHAR(20),
    @MaKho VARCHAR(20),
    @TenKho NVARCHAR(200) = NULL,
    @DiaChiKho NVARCHAR(500) = NULL,
    @TrangThai NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật kho.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho) THROW 50001, N'Kho không tồn tại.', 1;
    IF @TrangThai IS NOT NULL AND @TrangThai NOT IN (N'Đang hoạt động', N'Ngừng hoạt động') THROW 50001, N'Trạng thái không hợp lệ.', 1;
    IF @TrangThai = N'Ngừng hoạt động' AND dbo.fn_KhoConPhieuChoXuLy(@MaKho) = 1
        THROW 50001, N'Kho còn chứng từ chờ xử lý hoặc đang vận chuyển, chưa thể ngừng hoạt động.', 1;

    UPDATE dbo.KHO
    SET TenKho = ISNULL(@TenKho, TenKho), DiaChiKho = ISNULL(@DiaChiKho, DiaChiKho), TrangThai = ISNULL(@TrangThai, TrangThai)
    WHERE MaKho = @MaKho;
END;
GO

/* ---------------------------------------------------------------------
   UC06 – DANH MỤC (Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20),
    @TenDanhMuc NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Mã danh mục đã tồn tại.', 1;
    IF ISNULL(@TenDanhMuc, N'') = N'' THROW 50001, N'Tên danh mục không được để trống.', 1;
    INSERT INTO dbo.DANH_MUC (MaDanhMuc, TenDanhMuc) VALUES (@MaDanhMuc, @TenDanhMuc);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20),
    @TenDanhMuc NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    IF ISNULL(@TenDanhMuc, N'') = N'' THROW 50001, N'Tên danh mục không được để trống.', 1;
    UPDATE dbo.DANH_MUC SET TenDanhMuc = @TenDanhMuc WHERE MaDanhMuc = @MaDanhMuc;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XoaDanhMuc
    @NguoiThucHien VARCHAR(20),
    @MaDanhMuc VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý danh mục.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Không thể xóa danh mục đang có sản phẩm.', 1;
    DELETE FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc;
END;
GO

/* ---------------------------------------------------------------------
   UC07 – SẢN PHẨM & GIÁ (Admin)
   --------------------------------------------------------------------- */
-- Tạo sản phẩm bắt buộc kèm giá khởi tạo -> ghi LICH_SU_GIA_BAN (GiaCu = 0)
CREATE OR ALTER PROCEDURE dbo.sp_ThemSanPham
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @TenSP NVARCHAR(255),
    @MaDanhMuc VARCHAR(20),
    @DonViTinh NVARCHAR(50),
    @GiaKhoiTao DECIMAL(18,2)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemSanPham; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thêm sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Mã sản phẩm đã tồn tại.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
        IF ISNULL(@TenSP, N'') = N'' OR ISNULL(@DonViTinh, N'') = N'' THROW 50001, N'Tên sản phẩm và đơn vị tính không được để trống.', 1;
        IF ISNULL(@GiaKhoiTao, 0) <= 0 THROW 50001, N'Giá khởi tạo phải lớn hơn 0.', 1;

        INSERT INTO dbo.SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES (@MaSP, @TenSP, @MaDanhMuc, @DonViTinh);
        INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES (@MaSP, SYSDATETIME(), 0, @GiaKhoiTao);

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemSanPham;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatSanPham
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @TenSP NVARCHAR(255) = NULL,
    @MaDanhMuc VARCHAR(20) = NULL,
    @DonViTinh NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được cập nhật sản phẩm.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
    IF @MaDanhMuc IS NOT NULL AND NOT EXISTS (SELECT 1 FROM dbo.DANH_MUC WHERE MaDanhMuc = @MaDanhMuc) THROW 50001, N'Danh mục không tồn tại.', 1;
    UPDATE dbo.SAN_PHAM
    SET TenSP = ISNULL(@TenSP, TenSP), MaDanhMuc = ISNULL(@MaDanhMuc, MaDanhMuc), DonViTinh = ISNULL(@DonViTinh, DonViTinh)
    WHERE MaSP = @MaSP;
END;
GO

-- Đổi giá: ngày áp dụng >= thời điểm hiện tại; GiaCu = giá hiệu lực liền kề trước đó
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatGiaBan
    @NguoiThucHien VARCHAR(20),
    @MaSP VARCHAR(20),
    @GiaMoi DECIMAL(18,2),
    @NgayBatDauApDung DATETIME2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Now DATETIME2 = SYSDATETIME(), @GiaCu DECIMAL(18,2);
    SET @NgayBatDauApDung = ISNULL(@NgayBatDauApDung, @Now);

    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được thay đổi giá bán.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
    IF ISNULL(@GiaMoi, 0) <= 0 THROW 50001, N'Giá mới phải lớn hơn 0.', 1;
    IF @NgayBatDauApDung < @Now THROW 50001, N'Ngày bắt đầu áp dụng phải từ thời điểm hiện tại trở đi.', 1;
    IF EXISTS (SELECT 1 FROM dbo.LICH_SU_GIA_BAN WHERE MaSP = @MaSP AND NgayBatDauApDung = @NgayBatDauApDung) THROW 50001, N'Đã có mức giá áp dụng đúng thời điểm này.', 1;

    SET @GiaCu = ISNULL(dbo.fn_GiaBanHienTai(@MaSP, @NgayBatDauApDung), 0);
    INSERT INTO dbo.LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES (@MaSP, @NgayBatDauApDung, @GiaCu, @GiaMoi);
END;
GO

/* ---------------------------------------------------------------------
   UC08 – KHUYẾN MÃI (Admin). Mức giảm nằm ở CHI_TIET_KHUYEN_MAI.MucGiam (theo từng sản phẩm).
   Quy tắc: 'Phần trăm' -> 0 < MucGiam <= 100; 'Tiền mặt' -> MucGiam không vượt giá bán tại ngày bắt đầu.
   (Bảng không có trạng thái khuyến mãi nên không có thao tác "ngừng" khuyến mãi.)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemKhuyenMai
    @NguoiThucHien VARCHAR(20),
    @MaKM VARCHAR(20),
    @TenKM NVARCHAR(255),
    @NgayBatDau DATETIME2,
    @NgayKetThuc DATETIME2,
    @HinhThucGiamGia NVARCHAR(50),
    @ChiTiet dbo.DS_KhuyenMaiSP READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_ThemKhuyenMai; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý khuyến mãi.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHUYEN_MAI WHERE MaKM = @MaKM) THROW 50001, N'Mã khuyến mãi đã tồn tại.', 1;
        IF @NgayKetThuc <= @NgayBatDau THROW 50001, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;
        IF @HinhThucGiamGia NOT IN (N'Phần trăm', N'Tiền mặt') THROW 50001, N'Hình thức giảm giá phải là "Phần trăm" hoặc "Tiền mặt".', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Khuyến mãi phải áp dụng cho ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet d LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = d.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE MucGiam <= 0 OR (@HinhThucGiamGia = N'Phần trăm' AND MucGiam > 100))
            THROW 50001, N'Mức giảm không hợp lệ (phần trăm phải trong khoảng 0–100).', 1;
        IF @HinhThucGiamGia = N'Tiền mặt' AND EXISTS (SELECT 1 FROM @ChiTiet d WHERE d.MucGiam > ISNULL(dbo.fn_GiaBanHienTai(d.MaSP, @NgayBatDau), 0))
            THROW 50001, N'Mức giảm tiền mặt không được vượt quá giá bán của sản phẩm.', 1;

        INSERT INTO dbo.KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) VALUES (@MaKM, @TenKM, @NgayBatDau, @NgayKetThuc, @HinhThucGiamGia);
        INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) SELECT @MaKM, MaSP, MucGiam FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_ThemKhuyenMai;
        THROW;
    END CATCH
END;
GO

-- Tham số NULL = giữ nguyên; nếu @ChiTiet có dòng thì thay toàn bộ danh sách sản phẩm/mức giảm
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatKhuyenMai
    @NguoiThucHien VARCHAR(20),
    @MaKM VARCHAR(20),
    @ChiTiet dbo.DS_KhuyenMaiSP READONLY,
    @TenKM NVARCHAR(255) = NULL,
    @NgayBatDau DATETIME2 = NULL,
    @NgayKetThuc DATETIME2 = NULL,
    @HinhThucGiamGia NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Bat DATETIME2, @Ket DATETIME2, @Hinh NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_CapNhatKhuyenMai; END

        IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý khuyến mãi.', 1;
        SELECT @Bat = NgayBatDau, @Ket = NgayKetThuc, @Hinh = HinhThucGiamGia FROM dbo.KHUYEN_MAI WITH (UPDLOCK) WHERE MaKM = @MaKM;
        IF @Bat IS NULL THROW 50001, N'Khuyến mãi không tồn tại.', 1;
        IF @HinhThucGiamGia IS NOT NULL AND @HinhThucGiamGia NOT IN (N'Phần trăm', N'Tiền mặt') THROW 50001, N'Hình thức giảm giá không hợp lệ.', 1;
        SET @Bat = ISNULL(@NgayBatDau, @Bat); SET @Ket = ISNULL(@NgayKetThuc, @Ket); SET @Hinh = ISNULL(@HinhThucGiamGia, @Hinh);
        IF @Ket <= @Bat THROW 50001, N'Ngày kết thúc phải sau ngày bắt đầu.', 1;

        UPDATE dbo.KHUYEN_MAI SET TenKM = ISNULL(@TenKM, TenKM), NgayBatDau = @Bat, NgayKetThuc = @Ket, HinhThucGiamGia = @Hinh WHERE MaKM = @MaKM;

        IF EXISTS (SELECT 1 FROM @ChiTiet)
        BEGIN
            IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
            IF EXISTS (SELECT 1 FROM @ChiTiet d LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = d.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
            DELETE FROM dbo.CHI_TIET_KHUYEN_MAI WHERE MaKM = @MaKM;
            INSERT INTO dbo.CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) SELECT @MaKM, MaSP, MucGiam FROM @ChiTiet;
        END

        -- Kiểm tra lại toàn bộ dòng chi tiết theo hình thức/ngày mới
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KHUYEN_MAI ct WHERE ct.MaKM = @MaKM AND @Hinh = N'Phần trăm' AND ct.MucGiam > 100)
            THROW 50001, N'Mức giảm phần trăm không được vượt quá 100.', 1;
        IF @Hinh = N'Tiền mặt' AND EXISTS (SELECT 1 FROM dbo.CHI_TIET_KHUYEN_MAI ct WHERE ct.MaKM = @MaKM AND ct.MucGiam > ISNULL(dbo.fn_GiaBanHienTai(ct.MaSP, @Bat), 0))
            THROW 50001, N'Mức giảm tiền mặt không được vượt quá giá bán của sản phẩm.', 1;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_CapNhatKhuyenMai;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   UC09 – NHÀ CUNG CẤP (Admin)
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_ThemNhaCungCap
    @NguoiThucHien VARCHAR(20),
    @MaNCC VARCHAR(20),
    @TenNCC NVARCHAR(255),
    @SoDienThoai VARCHAR(20) = NULL,
    @DiaChi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý nhà cung cấp.', 1;
    IF EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Mã nhà cung cấp đã tồn tại.', 1;
    INSERT INTO dbo.NHA_CUNG_CAP (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES (@MaNCC, @TenNCC, @SoDienThoai, @DiaChi);
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatNhaCungCap
    @NguoiThucHien VARCHAR(20),
    @MaNCC VARCHAR(20),
    @TenNCC NVARCHAR(255) = NULL,
    @SoDienThoai VARCHAR(20) = NULL,
    @DiaChi NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF ISNULL(dbo.fn_VaiTro(@NguoiThucHien), '') <> 'VT01' THROW 50001, N'Chỉ Admin mới được quản lý nhà cung cấp.', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Nhà cung cấp không tồn tại.', 1;
    UPDATE dbo.NHA_CUNG_CAP
    SET TenNCC = ISNULL(@TenNCC, TenNCC), SoDienThoai = ISNULL(@SoDienThoai, SoDienThoai), DiaChi = ISNULL(@DiaChi, DiaChi)
    WHERE MaNCC = @MaNCC;
END;
GO

/* ---------------------------------------------------------------------
   Tra cứu sản phẩm (mọi vai trò): giá hiện hành, khuyến mãi đang chạy, tồn khả dụng trong phạm vi của người dùng
   Admin: tổng hệ thống hoặc theo @MaKho; vai trò khác: chỉ kho trong phạm vi của mình
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_TraCuuSanPham
    @NguoiDung VARCHAR(20),
    @TuKhoa NVARCHAR(200) = NULL,
    @MaDanhMuc VARCHAR(20) = NULL,
    @MaKho VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @VaiTro VARCHAR(20) = dbo.fn_VaiTro(@NguoiDung), @KhoXem VARCHAR(20);
    IF @VaiTro IS NULL THROW 50001, N'Người dùng không hợp lệ.', 1;
    IF @VaiTro = 'VT01'
        SET @KhoXem = @MaKho;
    ELSE
    BEGIN
        SET @KhoXem = dbo.fn_KhoMacDinh(@NguoiDung);
        IF @MaKho IS NOT NULL AND @MaKho <> ISNULL(@KhoXem, '') THROW 50001, N'Kho nằm ngoài phạm vi của bạn.', 1;
    END

    SELECT sp.MaSP, sp.TenSP, dm.TenDanhMuc, sp.DonViTinh,
           dbo.fn_GiaBanHienTai(sp.MaSP, SYSDATETIME()) AS GiaHienHanh,
           km.MaKM, km.MucGiamTrenDonVi,
           ISNULL((SELECT SUM(t.SoLuongTon) FROM dbo.TON_KHO t
                   WHERE t.MaSP = sp.MaSP AND t.TrangThaiHang = N'Hàng bán được' AND (@KhoXem IS NULL OR t.MaKho = @KhoXem)), 0) AS TonKhaDung
    FROM dbo.SAN_PHAM sp
    JOIN dbo.DANH_MUC dm ON dm.MaDanhMuc = sp.MaDanhMuc
    OUTER APPLY dbo.fn_KhuyenMaiTotNhat(sp.MaSP, SYSDATETIME()) km
    WHERE (@TuKhoa IS NULL OR sp.MaSP LIKE N'%' + @TuKhoa + N'%' OR sp.TenSP LIKE N'%' + @TuKhoa + N'%')
      AND (@MaDanhMuc IS NULL OR sp.MaDanhMuc = @MaDanhMuc)
    ORDER BY sp.MaSP;
END;
GO
PRINT N'04_ThuTuc_HeThong: hoàn tất thủ tục hệ thống/danh mục.';
GO

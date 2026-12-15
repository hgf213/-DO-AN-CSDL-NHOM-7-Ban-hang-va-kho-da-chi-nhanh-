/* =====================================================================
   TV3 – FILE 05: STORED PROCEDURE NGHIỆP VỤ KHO / BÁN HÀNG / BÁO CÁO
   UC10-11 Nhập hàng · UC12 Bán hàng · UC13 Trả/đổi · UC15-17 Kiểm kê · UC18-20 Chuyển kho
   UC24 Hủy hàng · UC14/21/22/23 Tra cứu & báo cáo
   Viết trên đúng cấu trúc bảng của nhom7-do an CSDL.sql (không giả định cột nào khác).
   Quy ước chung:
   - Mỗi SP tự mở transaction nếu chưa có; nếu được gọi lồng thì dùng SAVE TRANSACTION.
   - Mọi thay đổi tồn kho đi qua sp_CapNhatTonKho (khóa dòng + ghi LICH_SU_BIEN_DONG_TON_KHO).
   - Phiếu cần xử lý được khóa bằng UPDLOCK/HOLDLOCK trong transaction => không xử lý lặp khi nhiều người thao tác cùng lúc.
   - Thứ tự khóa theo MaSP để tránh deadlock; nếu SQL Server chọn một giao dịch làm nạn nhân (lỗi 1205) thì client thử lại.
   - Lỗi nghiệp vụ dùng THROW 50001.
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   (Nội bộ) Cập nhật tồn kho + ghi lịch sử. Không cấp quyền EXECUTE cho role nào.
   KHO ĐANG KIỂM KÊ (có phiếu 'Đang kiểm kê' / 'Chờ phê duyệt'): TẠM DỪNG mọi nghiệp vụ làm thay đổi tồn của kho đó
   (chỉ riêng "Điều chỉnh kiểm kê" khi duyệt phiếu được phép) để số đếm không bị lệch với tồn hệ thống.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTonKho
    @MaKho VARCHAR(20),
    @MaSP VARCHAR(20),
    @TrangThaiHang NVARCHAR(50),
    @SoLuongThayDoi INT,
    @LoaiNghiepVu NVARCHAR(100),
    @MaChungTu VARCHAR(20),
    @NguoiThucHien VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF @SoLuongThayDoi = 0 RETURN;

    DECLARE @Truoc INT, @Sau INT, @Msg NVARCHAR(400);

    IF @LoaiNghiepVu <> N'Điều chỉnh kiểm kê' AND dbo.fn_KhoDangKiemKe(@MaKho) = 1
    BEGIN
        SET @Msg = N'Kho ' + @MaKho + N' đang kiểm kê: tạm dừng mọi nghiệp vụ làm thay đổi tồn kho cho đến khi đợt kiểm kê được phê duyệt hoặc từ chối.';
        THROW 50001, @Msg, 1;
    END

    -- Khóa dòng tồn (kể cả khoảng trống nếu chưa có dòng) để tránh bán vượt tồn khi nhiều người thao tác cùng lúc
    SELECT @Truoc = SoLuongTon
    FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK)
    WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHang;

    IF @Truoc IS NULL
    BEGIN
        IF @SoLuongThayDoi < 0
        BEGIN
            SET @Msg = N'Không đủ tồn kho: kho ' + @MaKho + N', sản phẩm ' + @MaSP + N' (' + @TrangThaiHang
                     + N') hiện có 0, cần ' + CAST(-@SoLuongThayDoi AS NVARCHAR(12)) + N'.';
            THROW 50001, @Msg, 1;
        END
        SET @Truoc = 0;
        INSERT INTO dbo.TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon, NgayCapNhat) VALUES (@MaKho, @MaSP, @TrangThaiHang, @SoLuongThayDoi, SYSDATETIME());
    END
    ELSE
    BEGIN
        IF @Truoc + @SoLuongThayDoi < 0
        BEGIN
            SET @Msg = N'Không đủ tồn kho: kho ' + @MaKho + N', sản phẩm ' + @MaSP + N' (' + @TrangThaiHang
                     + N') hiện có ' + CAST(@Truoc AS NVARCHAR(12)) + N', cần ' + CAST(-@SoLuongThayDoi AS NVARCHAR(12)) + N'.';
            THROW 50001, @Msg, 1;
        END
        UPDATE dbo.TON_KHO SET SoLuongTon = SoLuongTon + @SoLuongThayDoi, NgayCapNhat = SYSDATETIME()
        WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHang;
    END

    SET @Sau = @Truoc + @SoLuongThayDoi;
    INSERT INTO dbo.LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien)
    VALUES (@MaKho, @MaSP, @LoaiNghiepVu, @Truoc, @SoLuongThayDoi, @Sau, @TrangThaiHang, @MaChungTu, @NguoiThucHien);
END;
GO

/* =====================================================================
   NHẬP HÀNG (UC10, UC11)
   Bước 1: NV kho / Quản lý chi nhánh của kho lập phiếu (SoLuongDuKien)
   Bước 2: NV kho ghi nhận SoLuongThucNhan
   Bước 3: Admin (Tổng kho) / Quản lý chi nhánh (kho CN) duyệt -> cộng 'Hàng bán được', hoặc hủy phiếu
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuNhap
    @MaKho VARCHAR(20),
    @MaNCC VARCHAR(20),
    @NguoiTao VARCHAR(20),
    @ChiTiet dbo.DS_ChiTietNhap READONLY,
    @MaPN VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuNhap; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.NHA_CUNG_CAP WHERE MaNCC = @MaNCC) THROW 50001, N'Nhà cung cấp không tồn tại.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiTao, @MaKho) = 0 AND dbo.fn_QuanLyKho(@NguoiTao, @MaKho) = 0
            THROW 50001, N'Chỉ nhân viên kho hoặc quản lý chi nhánh của kho này mới được lập phiếu nhập.', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu nhập phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = c.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongDuKien <= 0 OR DonGiaNhap <= 0) THROW 50001, N'Số lượng dự kiến và đơn giá nhập phải lớn hơn 0.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PN;
        SET @MaPN = 'PN' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_NHAP (MaPN, MaKho, MaNCC, NguoiTao, TongTien) VALUES (@MaPN, @MaKho, @MaNCC, @NguoiTao, 0);
        INSERT INTO dbo.CHI_TIET_PHIEU_NHAP (MaPN, MaSP, SoLuongDuKien, SoLuongThucNhan, DonGiaNhap)
        SELECT @MaPN, MaSP, SoLuongDuKien, NULL, DonGiaNhap FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuNhap;
        SET @MaPN = NULL;
        THROW;
    END CATCH
END;
GO

-- NV kho ghi nhận số lượng thực nhận (chưa cộng tồn)
CREATE OR ALTER PROCEDURE dbo.sp_GhiNhanThucNhan
    @MaPN VARCHAR(20),
    @NguoiKiemNhan VARCHAR(20),
    @ThucNhan dbo.DS_ThucNhan READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_GhiNhanThucNhan; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = @MaPN;
        IF @MaKho IS NULL THROW 50001, N'Phiếu nhập không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu nhập không ở trạng thái chờ xác nhận.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiKiemNhan, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được ghi nhận thực nhận.', 1;
        IF EXISTS (SELECT MaSP FROM @ThucNhan GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách thực nhận bị trùng mã sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP c WHERE c.MaPN = @MaPN AND NOT EXISTS (SELECT 1 FROM @ThucNhan t WHERE t.MaSP = c.MaSP))
           OR EXISTS (SELECT 1 FROM @ThucNhan t WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP c WHERE c.MaPN = @MaPN AND c.MaSP = t.MaSP))
            THROW 50001, N'Phải nhập số lượng thực nhận đúng cho các sản phẩm có trên phiếu.', 1;
        IF EXISTS (SELECT 1 FROM @ThucNhan WHERE SoLuongThucNhan < 0) THROW 50001, N'Số lượng thực nhận không được âm.', 1;

        UPDATE c SET SoLuongThucNhan = t.SoLuongThucNhan,
                     SoLuongHangBanDuoc = t.SoLuongThucNhan,
                     SoLuongHangHong = 0,
                     SoLuongChoKiemTra = 0
        FROM dbo.CHI_TIET_PHIEU_NHAP c JOIN @ThucNhan t ON t.MaSP = c.MaSP
        WHERE c.MaPN = @MaPN;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_GhiNhanThucNhan;
        THROW;
    END CATCH
END;
GO

-- Duyệt (cộng tồn, tính TongTien theo thực nhận) hoặc hủy phiếu nhập
CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuNhap
    @MaPN VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50), @NguoiTao VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SL INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuNhap; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai, @NguoiTao = NguoiTao FROM dbo.PHIEU_NHAP WITH (UPDLOCK, HOLDLOCK) WHERE MaPN = @MaPN;
        IF @MaKho IS NULL THROW 50001, N'Phiếu nhập không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu nhập không ở trạng thái chờ xác nhận (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0
            THROW 50001, N'Người duyệt không có thẩm quyền (Admin duyệt kho tổng, Quản lý duyệt kho chi nhánh mình).', 1;

        IF @ChapNhan = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN AND SoLuongThucNhan IS NULL)
                THROW 50001, N'Nhân viên kho chưa ghi nhận đầy đủ số lượng thực nhận.', 1;

            INSERT INTO @Lines (MaSP, SL) SELECT MaSP, SoLuongThucNhan FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN AND SoLuongThucNhan > 0 ORDER BY MaSP;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);
            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @SL = SL FROM @Lines WHERE Id = @i;
                EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, N'Hàng bán được', @SL, N'Nhập hàng', @MaPN, @NguoiTao;
                SET @i += 1;
            END

            UPDATE dbo.PHIEU_NHAP
            SET TrangThai = N'Đã xác nhận', NguoiDuyet = @NguoiDuyet,
                TongTien = ISNULL((SELECT SUM(SoLuongThucNhan * DonGiaNhap) FROM dbo.CHI_TIET_PHIEU_NHAP WHERE MaPN = @MaPN), 0)
            WHERE MaPN = @MaPN;
        END
        ELSE
            UPDATE dbo.PHIEU_NHAP SET TrangThai = N'Đã hủy', NguoiDuyet = @NguoiDuyet WHERE MaPN = @MaPN;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuNhap;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   BÁN HÀNG (UC12) – NV bán hàng (VT03); trừ 'Hàng bán được' của kho chi nhánh mình
   - Giá lấy từ LICH_SU_GIA_BAN tại thời điểm lập; khuyến mãi còn hiệu lực chọn mức giảm lớn nhất
     (MucGiamGia = tiền giảm trên 1 đơn vị, không vượt giá; GiaBanSauGiam không âm)
   - Thiếu tồn bất kỳ dòng nào => hủy cả hóa đơn
   - Thanh toán 'Tiền mặt' có thể truyền @TienKhachDua để nhận @TienThua (không lưu vào bảng)
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_LapHoaDon
    @MaNV VARCHAR(20),
    @PhuongThucThanhToan NVARCHAR(50),
    @ChiTiet dbo.DS_HangBan READONLY,
    @MaHD VARCHAR(20) OUTPUT,
    @TienKhachDua DECIMAL(18,2) = NULL,
    @TienThua DECIMAL(18,2) = NULL OUTPUT,
    @TraVeDuLieu BIT = 1                    -- 1: trả dữ liệu in/hiển thị hóa đơn sau khi COMMIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @Now DATETIME2 = SYSDATETIME(), @MaChiNhanh VARCHAR(20), @MaKho VARCHAR(20), @n INT, @Tong DECIMAL(18,2);
    DECLARE @Lines TABLE (
        Id INT IDENTITY(1,1), MaSP VARCHAR(20) PRIMARY KEY, SoLuong INT NOT NULL,
        DonGia DECIMAL(18,2) NULL, MaKM VARCHAR(20) NULL, MucGiam DECIMAL(18,2) NOT NULL DEFAULT 0,
        GiaSau DECIMAL(18,2) NULL, ThanhTien DECIMAL(18,2) NULL);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_LapHoaDon; END

        IF dbo.fn_VaiTro(@MaNV) <> 'VT03' OR dbo.fn_VaiTro(@MaNV) IS NULL THROW 50001, N'Chỉ nhân viên bán hàng mới được lập hóa đơn.', 1;
        SELECT @MaChiNhanh = MaChiNhanh FROM dbo.NHAN_VIEN WHERE MaNV = @MaNV;
        IF NOT EXISTS (SELECT 1 FROM dbo.CHI_NHANH WHERE MaChiNhanh = @MaChiNhanh AND TrangThai = N'Đang hoạt động') THROW 50001, N'Chi nhánh không hoạt động.', 1;
        SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);
        IF @MaKho IS NULL OR NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Chi nhánh chưa có kho hoạt động.', 1;
        IF @PhuongThucThanhToan NOT IN (N'Tiền mặt', N'Chuyển khoản thủ công') THROW 50001, N'Phương thức thanh toán phải là "Tiền mặt" hoặc "Chuyển khoản thủ công".', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Hóa đơn phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuong <= 0) THROW 50001, N'Số lượng bán phải lớn hơn 0.', 1;

        INSERT INTO @Lines (MaSP, SoLuong) SELECT MaSP, SUM(SoLuong) FROM @ChiTiet GROUP BY MaSP ORDER BY MaSP;   -- thứ tự khóa cố định
        IF EXISTS (SELECT 1 FROM @Lines l LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = l.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;

        UPDATE l
        SET DonGia  = g.Gia,
            MaKM    = km.MaKM,
            MucGiam = ISNULL(CASE WHEN km.MucGiamTrenDonVi > g.Gia THEN g.Gia ELSE km.MucGiamTrenDonVi END, 0)
        FROM @Lines l
        CROSS APPLY (SELECT dbo.fn_GiaBanHienTai(l.MaSP, @Now) AS Gia) g
        OUTER APPLY dbo.fn_KhuyenMaiTotNhat(l.MaSP, @Now) km;

        IF EXISTS (SELECT 1 FROM @Lines WHERE DonGia IS NULL) THROW 50001, N'Có sản phẩm chưa có giá bán.', 1;

        UPDATE @Lines SET GiaSau = DonGia - MucGiam, ThanhTien = SoLuong * (DonGia - MucGiam);
        SELECT @Tong = SUM(ThanhTien) FROM @Lines;

        IF @PhuongThucThanhToan = N'Tiền mặt' AND @TienKhachDua IS NOT NULL
        BEGIN
            IF @TienKhachDua < @Tong THROW 50001, N'Tiền khách đưa chưa đủ để thanh toán.', 1;
            SET @TienThua = @TienKhachDua - @Tong;
        END
        ELSE
            SET @TienThua = NULL;

        SET @n = NEXT VALUE FOR dbo.seq_HD;
        SET @MaHD = 'HD' + FORMAT(@n, '00');

        INSERT INTO dbo.HOA_DON (MaHD, MaChiNhanh, MaNV, NgayLap, NgayThanhToan, PhuongThucThanhToan, TongTien) VALUES (@MaHD, @MaChiNhanh, @MaNV, @Now, @Now, @PhuongThucThanhToan, @Tong);
        INSERT INTO dbo.CT_HOA_DON (MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien)
        SELECT @MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiam, GiaSau, ThanhTien FROM @Lines;

        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SL = -SoLuong FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, N'Hàng bán được', @SL, N'Bán hàng', @MaHD, @MaNV;
            SET @i += 1;
        END

        IF @own = 1 COMMIT TRANSACTION;

        IF @TraVeDuLieu = 1
            SELECT MaHD, NgayLap, TenChiNhanh, TenNhanVien, PhuongThucThanhToan, MaSP, TenSP, SoLuong, DonGia, MucGiamGia, GiaBanSauGiam, ThanhTien, TongTien
            FROM dbo.vw_ChiTietHoaDon WHERE MaHD = @MaHD ORDER BY MaSP;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_LapHoaDon;
        SET @MaHD = NULL;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   TRẢ / ĐỔI HÀNG (UC13) – BR08
   - Mỗi dòng ghi nhận sản phẩm TRẢ (MaSP) và cách xử lý (CachXuLy). Với 'Đổi sản phẩm': ghi thêm sản phẩm ĐỔI (MaSPDoi),
     phải CÙNG DANH MỤC với sản phẩm trả (có thể khác mã), đổi 1-1 (SoLuongDoi = SoLuongTra).
     'Nhập lại kho': hàng trả nhập lại kho theo TinhTrangHang. 'Hủy/Loại bỏ': hàng trả bị loại, không nhập kho.
   - Thời hạn 3 ngày kể từ NgayLap hóa đơn, CỐ ĐỊNH trong dbo.fn_SoNgayDoiTra() (người gọi không thay đổi được)
   - SoLuongTra <= SoLuongCon (đã mua - tổng đã trả ở các phiếu 'Đã xác nhận')
   - Hàng đổi phải còn đủ 'Hàng bán được' (cộng dồn theo từng mã đổi)
   - Quản lý chi nhánh xác nhận: KHÓA hóa đơn -> kiểm tra lại số lượng + tồn -> trừ tồn hàng đổi ('Đổi hàng')
     -> nhập lại hàng khách trả theo tình trạng thực tế ('Trả hàng')
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuTraHang
    @MaHD VARCHAR(20),
    @MaNV VARCHAR(20),
    @ChiTiet dbo.DS_HangTra READONLY,
    @MaPTH VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaChiNhanh VARCHAR(20), @NgayLap DATETIME2, @MaKho VARCHAR(20), @n INT;
    DECLARE @Dong TABLE (MaSP VARCHAR(20) PRIMARY KEY, SoLuongTra INT NOT NULL, LyDoTra NVARCHAR(500) NULL,
                         TinhTrang NVARCHAR(100) NOT NULL, CachXuLy NVARCHAR(100) NOT NULL, MaSPDoi VARCHAR(20) NULL, SoLuongDoi INT NULL);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuTraHang; END

        SELECT @MaChiNhanh = MaChiNhanh, @NgayLap = NgayLap FROM dbo.HOA_DON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán';
        IF @MaChiNhanh IS NULL THROW 50001, N'Hóa đơn không tồn tại.', 1;
        IF dbo.fn_VaiTro(@MaNV) <> 'VT03' OR dbo.fn_VaiTro(@MaNV) IS NULL OR dbo.fn_ChiNhanhCuaNV(@MaNV) <> @MaChiNhanh
            THROW 50001, N'Chỉ nhân viên bán hàng của chi nhánh đã lập hóa đơn mới được tạo phiếu trả hàng.', 1;
        IF DATEDIFF(DAY, @NgayLap, SYSDATETIME()) > dbo.fn_SoNgayDoiTra() THROW 50001, N'Hóa đơn đã quá thời hạn đổi trả (3 ngày kể từ ngày lập).', 1;
        SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);

        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu trả hàng phải có ít nhất một dòng.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm trả bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongTra <= 0) THROW 50001, N'Số lượng trả phải lớn hơn 0.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE TinhTrangHang NOT IN (N'Hàng bán được', N'Hàng hỏng', N'Chờ kiểm tra', N'Hàng hết hạn'))
            THROW 50001, N'Tình trạng hàng trả không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy NOT IN (N'Đổi sản phẩm', N'Nhập lại kho', N'Hủy/Loại bỏ'))
            THROW 50001, N'Cách xử lý không hợp lệ.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy = N'Đổi sản phẩm' AND (MaSPDoi IS NULL OR ISNULL(SoLuongDoi, SoLuongTra) <> SoLuongTra))
            THROW 50001, N'Đổi sản phẩm phải có sản phẩm đổi và số lượng đổi bằng số lượng trả.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE CachXuLy <> N'Đổi sản phẩm' AND (MaSPDoi IS NOT NULL OR SoLuongDoi IS NOT NULL))
            THROW 50001, N'Chỉ dòng "Đổi sản phẩm" mới có sản phẩm đổi.', 1;

        INSERT INTO @Dong (MaSP, SoLuongTra, LyDoTra, TinhTrang, CachXuLy, MaSPDoi, SoLuongDoi)
        SELECT MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, CASE WHEN CachXuLy = N'Đổi sản phẩm' THEN SoLuongTra END FROM @ChiTiet;

        IF EXISTS (SELECT 1 FROM @Dong d LEFT JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = d.MaSP WHERE ct.MaSP IS NULL)
            THROW 50001, N'Có sản phẩm trả không nằm trong hóa đơn.', 1;
        IF EXISTS (
            SELECT 1
            FROM @Dong d
            JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = d.MaSP
            OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                         FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                         WHERE p.MaHD = @MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = d.MaSP) t
            WHERE d.SoLuongTra > ct.SoLuong - t.DaTra)
            THROW 50001, N'Số lượng trả vượt quá số lượng đã mua còn được phép trả.', 1;

        -- Sản phẩm đổi: tồn tại, cùng danh mục với sản phẩm trả, còn đủ 'Hàng bán được' (cộng dồn theo mã đổi)
        IF EXISTS (SELECT 1 FROM @Dong d LEFT JOIN dbo.SAN_PHAM sd ON sd.MaSP = d.MaSPDoi WHERE d.CachXuLy = N'Đổi sản phẩm' AND sd.MaSP IS NULL)
            THROW 50001, N'Sản phẩm đổi không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @Dong d JOIN dbo.SAN_PHAM st ON st.MaSP = d.MaSP JOIN dbo.SAN_PHAM sd ON sd.MaSP = d.MaSPDoi WHERE st.MaDanhMuc <> sd.MaDanhMuc)
            THROW 50001, N'Sản phẩm đổi phải cùng loại (danh mục) với sản phẩm khách trả.', 1;
        IF EXISTS (SELECT 1 FROM (SELECT MaSPDoi, SUM(SoLuongDoi) AS Can FROM @Dong WHERE CachXuLy = N'Đổi sản phẩm' GROUP BY MaSPDoi) x
                   WHERE x.Can > dbo.fn_TonKhaDung(@MaKho, x.MaSPDoi))
            THROW 50001, N'Kho chi nhánh không còn đủ hàng bán được của sản phẩm đổi.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PTH;
        SET @MaPTH = 'PTH' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_TRA_HANG (MaPTH, MaHD, MaChiNhanh, MaNV) VALUES (@MaPTH, @MaHD, @MaChiNhanh, @MaNV);
        INSERT INTO dbo.CHI_TIET_PHIEU_TRA_HANG (MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi)
        SELECT @MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrang, CachXuLy, MaSPDoi, SoLuongDoi FROM @Dong;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuTraHang;
        SET @MaPTH = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XacNhanPhieuTraHang
    @MaPTH VARCHAR(20),
    @NguoiXacNhan VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaHD VARCHAR(20), @MaChiNhanh VARCHAR(20), @TrangThai NVARCHAR(50), @MaNV VARCHAR(20), @MaKho VARCHAR(20), @Khoa VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SLTra INT, TinhTrang NVARCHAR(100), CachXuLy NVARCHAR(100), MaSPDoi VARCHAR(20), SLDoi INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @MaSPDoi VARCHAR(20), @SLTra INT, @SLDoiAm INT, @TinhTrang NVARCHAR(100), @Cach NVARCHAR(100);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XacNhanPhieuTraHang; END

        SELECT @MaHD = MaHD, @MaChiNhanh = MaChiNhanh, @TrangThai = TrangThai, @MaNV = MaNV
        FROM dbo.PHIEU_TRA_HANG WITH (UPDLOCK, HOLDLOCK) WHERE MaPTH = @MaPTH;

        IF @MaHD IS NULL THROW 50001, N'Phiếu trả hàng không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xác nhận' THROW 50001, N'Phiếu trả hàng không ở trạng thái chờ xác nhận (đã được xử lý).', 1;
        IF dbo.fn_QuanLyChiNhanh(@NguoiXacNhan, @MaChiNhanh) = 0 THROW 50001, N'Chỉ Quản lý chi nhánh của chi nhánh này mới được xác nhận phiếu trả hàng.', 1;

        IF @ChapNhan = 1
        BEGIN
            -- Tuần tự hóa các phiếu trả của CÙNG hóa đơn: khóa dòng hóa đơn + chi tiết hóa đơn đến hết transaction,
            -- để hai phiếu trả khác nhau không thể cùng vượt qua bước kiểm tra tổng số lượng đã trả
            SELECT @Khoa = MaHD FROM dbo.HOA_DON WITH (UPDLOCK, HOLDLOCK) WHERE MaHD = @MaHD;
            SELECT @Khoa = MIN(MaHD) FROM dbo.CT_HOA_DON WITH (UPDLOCK, HOLDLOCK) WHERE MaHD = @MaHD;

            SET @MaKho = dbo.fn_KhoCuaChiNhanh(@MaChiNhanh);

            IF EXISTS (
                SELECT 1
                FROM dbo.CHI_TIET_PHIEU_TRA_HANG c
                JOIN dbo.CT_HOA_DON ct ON ct.MaHD = @MaHD AND ct.MaSP = c.MaSP
                OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                             FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                             WHERE p.MaHD = @MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = c.MaSP AND p.MaPTH <> @MaPTH) t
                WHERE c.MaPTH = @MaPTH AND c.SoLuongTra > ct.SoLuong - t.DaTra)
                THROW 50001, N'Số lượng trả vượt quá số lượng còn được phép trả (đã có phiếu khác xác nhận trước).', 1;

            -- Kiểm tra lại tồn 'Hàng bán được' của hàng đổi TRƯỚC khi nhập hàng trả
            IF EXISTS (SELECT 1 FROM (SELECT MaSPDoi, SUM(SoLuongDoi) AS Can FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = @MaPTH AND CachXuLy = N'Đổi sản phẩm' GROUP BY MaSPDoi) x
                       WHERE x.Can > dbo.fn_TonKhaDung(@MaKho, x.MaSPDoi))
                THROW 50001, N'Kho chi nhánh không còn đủ hàng bán được của sản phẩm đổi.', 1;

            INSERT INTO @Lines (MaSP, SLTra, TinhTrang, CachXuLy, MaSPDoi, SLDoi)
            SELECT MaSP, SoLuongTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi FROM dbo.CHI_TIET_PHIEU_TRA_HANG WHERE MaPTH = @MaPTH ORDER BY MaSP;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);

            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @SLTra = SLTra, @TinhTrang = TinhTrang, @Cach = CachXuLy, @MaSPDoi = MaSPDoi, @SLDoiAm = -ISNULL(SLDoi, 0) FROM @Lines WHERE Id = @i;
                IF @Cach = N'Đổi sản phẩm'
                    EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSPDoi, N'Hàng bán được', @SLDoiAm, N'Đổi hàng', @MaPTH, @MaNV;          -- 1) xuất hàng đổi
                IF @Cach IN (N'Đổi sản phẩm', N'Nhập lại kho')
                    EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TinhTrang, @SLTra, N'Trả hàng', @MaPTH, @MaNV;                      -- 2) nhập hàng trả theo tình trạng
                SET @i += 1;
            END

            UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Đã xác nhận', NguoiXacNhan = @NguoiXacNhan WHERE MaPTH = @MaPTH;
        END
        ELSE
            UPDATE dbo.PHIEU_TRA_HANG SET TrangThai = N'Từ chối', NguoiXacNhan = @NguoiXacNhan WHERE MaPTH = @MaPTH;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XacNhanPhieuTraHang;
        THROW;
    END CATCH
END;
GO

-- Màn hình lập phiếu trả: kiểm tra hóa đơn (tồn tại, cùng chi nhánh, còn hạn 3 ngày) và hiển thị
--   Tập 1: số đã mua / đã trả trước đó (phiếu 'Đã xác nhận') / còn được trả
--   Tập 2: sản phẩm được phép dùng để ĐỔI cho từng dòng (cùng danh mục, còn 'Hàng bán được' tại kho chi nhánh)
CREATE OR ALTER PROCEDURE dbo.sp_ChiTietHoaDonDeTra
    @NguoiDung VARCHAR(20),
    @MaHD VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CNHD VARCHAR(20), @NgayLap DATETIME2, @CN VARCHAR(20), @MaKho VARCHAR(20);
    IF ISNULL(dbo.fn_VaiTro(@NguoiDung), '') <> 'VT03' THROW 50001, N'Chỉ nhân viên bán hàng mới tra cứu hóa đơn để lập phiếu trả.', 1;
    SELECT @CNHD = MaChiNhanh, @NgayLap = NgayLap FROM dbo.HOA_DON WHERE MaHD = @MaHD AND TrangThai = N'Đã thanh toán';
    IF @CNHD IS NULL THROW 50001, N'Hóa đơn không tồn tại.', 1;
    SET @CN = dbo.fn_ChiNhanhCuaNV(@NguoiDung);
    IF @CNHD <> @CN THROW 50001, N'Hóa đơn không được lập tại chi nhánh của bạn.', 1;
    IF DATEDIFF(DAY, @NgayLap, SYSDATETIME()) > dbo.fn_SoNgayDoiTra() THROW 50001, N'Hóa đơn đã quá thời hạn đổi trả (3 ngày kể từ ngày lập).', 1;
    SET @MaKho = dbo.fn_KhoCuaChiNhanh(@CN);

    SELECT ct.MaSP, sp.TenSP, sp.MaDanhMuc, ct.SoLuong AS SoLuongDaMua, t.DaTra AS SoLuongDaTraTruocDo,
           ct.SoLuong - t.DaTra AS SoLuongConDuocTra, ct.GiaBanSauGiam
    FROM dbo.CT_HOA_DON ct
    JOIN dbo.SAN_PHAM sp ON sp.MaSP = ct.MaSP
    OUTER APPLY (SELECT ISNULL(SUM(x.SoLuongTra), 0) AS DaTra
                 FROM dbo.PHIEU_TRA_HANG p JOIN dbo.CHI_TIET_PHIEU_TRA_HANG x ON x.MaPTH = p.MaPTH
                 WHERE p.MaHD = ct.MaHD AND p.TrangThai = N'Đã xác nhận' AND x.MaSP = ct.MaSP) t
    WHERE ct.MaHD = @MaHD
    ORDER BY ct.MaSP;

    SELECT ct.MaSP AS MaSPTra, sd.MaSP AS MaSPDoi, sd.TenSP AS TenSPDoi, dbo.fn_TonKhaDung(@MaKho, sd.MaSP) AS TonKhaDungDeDoi,
           dbo.fn_GiaBanHienTai(sd.MaSP, SYSDATETIME()) AS GiaHienHanh
    FROM dbo.CT_HOA_DON ct
    JOIN dbo.SAN_PHAM st ON st.MaSP = ct.MaSP
    JOIN dbo.SAN_PHAM sd ON sd.MaDanhMuc = st.MaDanhMuc
    WHERE ct.MaHD = @MaHD AND dbo.fn_TonKhaDung(@MaKho, sd.MaSP) > 0
    ORDER BY ct.MaSP, sd.MaSP;
END;
GO

/* =====================================================================
   KIỂM KÊ (UC15, UC16, UC17) – kiểm TOÀN BỘ hàng trong kho, theo từng trạng thái hàng
   Admin (Tổng kho) / Quản lý (kho CN mình) tạo đợt -> NV kho nhập thực tế -> Admin/Quản lý duyệt.
   Trong thời gian đợt kiểm kê chưa xong ('Đang kiểm kê' / 'Chờ phê duyệt'), mọi nghiệp vụ làm thay đổi tồn của kho đó
   bị TẠM DỪNG (sp_CapNhatTonKho) => số liệu hệ thống lúc chụp snapshot đúng bằng số liệu lúc duyệt, không mất biến động.
   Duyệt: đặt tồn = SoLuongThucTe, ghi 'Điều chỉnh kiểm kê'. Từ chối: phiếu chuyển sang 'Từ chối' (bảng yêu cầu có NguoiDuyet).
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuKiemKe
    @MaKho VARCHAR(20),
    @NguoiTao VARCHAR(20),
    @MaPKK VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuKiemKe; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiTao, @MaKho) = 0
            THROW 50001, N'Chỉ Admin (Tổng kho) hoặc Quản lý chi nhánh (kho chi nhánh mình) mới được tạo đợt kiểm kê.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PKK;
        SET @MaPKK = 'PKK' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_KIEM_KE (MaPKK, MaKho) VALUES (@MaPKK, @MaKho);

        -- Snapshot toàn bộ hàng trong kho theo từng trạng thái (giữ khóa phạm vi tới hết transaction)
        INSERT INTO dbo.CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong)
        SELECT @MaPKK, MaSP, TrangThaiHang, SoLuongTon FROM dbo.TON_KHO WITH (HOLDLOCK) WHERE MaKho = @MaKho;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuKiemKe;
        SET @MaPKK = NULL;
        THROW;
    END CATCH
END;
GO

-- NV kho nhập kết quả đếm: phải điền đủ mọi dòng (sản phẩm, trạng thái hàng); dòng chênh lệch phải có nguyên nhân -> 'Chờ phê duyệt'
CREATE OR ALTER PROCEDURE dbo.sp_GuiKetQuaKiemKe
    @MaPKK VARCHAR(20),
    @NguoiKiemKe VARCHAR(20),
    @KetQua dbo.DS_KiemKe READONLY
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_GuiKetQuaKiemKe; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai FROM dbo.PHIEU_KIEM_KE WITH (UPDLOCK, HOLDLOCK) WHERE MaPKK = @MaPKK;
        IF @MaKho IS NULL THROW 50001, N'Phiếu kiểm kê không tồn tại.', 1;
        IF @TrangThai <> N'Đang kiểm kê' THROW 50001, N'Phiếu không ở trạng thái đang kiểm kê.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiKiemKe, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được nhập kết quả kiểm kê.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua WHERE SoLuongThucTe < 0) THROW 50001, N'Số lượng thực tế không được âm.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua WHERE TrangThaiHang NOT IN (N'Hàng bán được', N'Hàng hỏng', N'Chờ kiểm tra', N'Hàng hết hạn'))
            THROW 50001, N'Trạng thái hàng kiểm kê không hợp lệ.', 1;
        IF EXISTS (SELECT MaSP, TrangThaiHang FROM @KetQua GROUP BY MaSP, TrangThaiHang HAVING COUNT(*) > 1) THROW 50001, N'Danh sách kiểm kê bị trùng (sản phẩm, trạng thái).', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = k.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;

        UPDATE ct SET SoLuongThucTe = k.SoLuongThucTe, NguyenNhan = k.NguyenNhan
        FROM dbo.CHI_TIET_KIEM_KE ct JOIN @KetQua k ON k.MaSP = ct.MaSP AND k.TrangThaiHang = ct.TrangThaiHang
        WHERE ct.MaPKK = @MaPKK;

        -- Hàng tìm thấy ngoài snapshot: kho đang tạm dừng nghiệp vụ nên lúc chụp chưa có dòng tồn này => SoLuongHeThong = 0
        INSERT INTO dbo.CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe, NguyenNhan)
        SELECT @MaPKK, k.MaSP, k.TrangThaiHang, 0, k.SoLuongThucTe, k.NguyenNhan
        FROM @KetQua k
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE ct WHERE ct.MaPKK = @MaPKK AND ct.MaSP = k.MaSP AND ct.TrangThaiHang = k.TrangThaiHang);

        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe IS NULL)
            THROW 50001, N'Còn dòng (sản phẩm, trạng thái hàng) chưa nhập số lượng thực tế.', 1;
        IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe <> SoLuongHeThong AND ISNULL(NguyenNhan, N'') = N'')
            THROW 50001, N'Dòng có chênh lệch bắt buộc phải nhập nguyên nhân.', 1;

        UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Chờ phê duyệt', NguoiKiemKe = @NguoiKiemKe WHERE MaPKK = @MaPKK;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_GuiKetQuaKiemKe;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DuyetKiemKe
    @MaPKK VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @TrangThai NVARCHAR(50), @NguoiKiemKe VARCHAR(20);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), TT NVARCHAR(50), ThucTe INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @TT NVARCHAR(50), @ThucTe INT, @Hien INT, @Delta INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetKiemKe; END

        SELECT @MaKho = MaKho, @TrangThai = TrangThai, @NguoiKiemKe = NguoiKiemKe FROM dbo.PHIEU_KIEM_KE WITH (UPDLOCK, HOLDLOCK) WHERE MaPKK = @MaPKK;
        IF @MaKho IS NULL THROW 50001, N'Phiếu kiểm kê không tồn tại.', 1;
        IF @TrangThai <> N'Chờ phê duyệt' THROW 50001, N'Phiếu không ở trạng thái chờ phê duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0 THROW 50001, N'Người duyệt không có thẩm quyền với kho này.', 1;

        IF @ChapNhan = 1
        BEGIN
            INSERT INTO @Lines (MaSP, TT, ThucTe)
            SELECT MaSP, TrangThaiHang, SoLuongThucTe FROM dbo.CHI_TIET_KIEM_KE WHERE MaPKK = @MaPKK AND SoLuongThucTe <> SoLuongHeThong ORDER BY MaSP, TrangThaiHang;
            SET @cnt = (SELECT COUNT(*) FROM @Lines);
            WHILE @i <= @cnt
            BEGIN
                SELECT @MaSP = MaSP, @TT = TT, @ThucTe = ThucTe FROM @Lines WHERE Id = @i;
                SELECT @Hien = ISNULL(MAX(SoLuongTon), 0) FROM dbo.TON_KHO WITH (UPDLOCK, HOLDLOCK) WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TT;
                SET @Delta = @ThucTe - @Hien;                          -- đặt tồn = số lượng thực tế
                EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TT, @Delta, N'Điều chỉnh kiểm kê', @MaPKK, @NguoiKiemKe;
                SET @i += 1;
            END
            UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Đã phê duyệt', NguoiDuyet = @NguoiDuyet WHERE MaPKK = @MaPKK;
        END
        ELSE
            UPDATE dbo.PHIEU_KIEM_KE SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet WHERE MaPKK = @MaPKK;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetKiemKe;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   CHUYỂN KHO (UC18–UC20) – BR07: không chuyển hàng về Tổng kho (Tổng kho -> Kho CN, Kho CN A -> Kho CN B)
   Chờ duyệt -> Đã duyệt -> Đang vận chuyển -> (Nhận một phần) -> Đã hoàn tất
                                              \-> Chờ xử lý chênh lệch -> Đã hoàn tất
   Tồn: xuất = trừ 'Hàng bán được' kho gửi, SoLuongDangVanChuyen = SoLuongXuat; nhận = cộng 'Hàng bán được' kho nhận,
        SoLuongNhan cộng dồn, SoLuongDangVanChuyen = SoLuongXuat - SoLuongNhan.
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_TaoPhieuChuyen
    @KhoGui VARCHAR(20),
    @KhoNhan VARCHAR(20),
    @NguoiLap VARCHAR(20),
    @ChiTiet dbo.DS_HangChuyen READONLY,
    @MaPC VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_TaoPhieuChuyen; END

        IF @KhoGui = @KhoNhan THROW 50001, N'Kho gửi và kho nhận phải khác nhau.', 1;
        IF (SELECT COUNT(*) FROM dbo.KHO WHERE MaKho IN (@KhoGui, @KhoNhan) AND TrangThai = N'Đang hoạt động') <> 2
            THROW 50001, N'Kho gửi hoặc kho nhận không tồn tại / không hoạt động.', 1;
        IF EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @KhoNhan AND LoaiKho = N'Tổng kho')
            THROW 50001, N'Tuyến vận chuyển không hợp lệ: không được chuyển hàng về Tổng kho.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiLap, @KhoGui) = 0 AND dbo.fn_QuanLyKho(@NguoiLap, @KhoGui) = 0 AND dbo.fn_QuanLyKho(@NguoiLap, @KhoNhan) = 0
            THROW 50001, N'Chỉ nhân viên kho của kho gửi hoặc quản lý chi nhánh liên quan mới được lập phiếu chuyển.', 1;
        IF NOT EXISTS (SELECT 1 FROM @ChiTiet) THROW 50001, N'Phiếu chuyển phải có ít nhất một sản phẩm.', 1;
        IF EXISTS (SELECT MaSP FROM @ChiTiet GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách sản phẩm bị trùng mã.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet WHERE SoLuongXuat <= 0) THROW 50001, N'Số lượng xuất phải lớn hơn 0.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c LEFT JOIN dbo.SAN_PHAM sp ON sp.MaSP = c.MaSP WHERE sp.MaSP IS NULL) THROW 50001, N'Có sản phẩm không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM @ChiTiet c WHERE c.SoLuongXuat > dbo.fn_TonKhaDung(@KhoGui, c.MaSP)) THROW 50001, N'Kho gửi không đủ hàng bán được để chuyển.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_PC;
        SET @MaPC = 'PC' + FORMAT(@n, '00');

        INSERT INTO dbo.PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap) VALUES (@MaPC, @KhoGui, @KhoNhan, @NguoiLap);
        INSERT INTO dbo.CHI_TIET_PHIEU_CHUYEN (MaPC, MaSP, SoLuongXuat) SELECT @MaPC, MaSP, SoLuongXuat FROM @ChiTiet;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_TaoPhieuChuyen;
        SET @MaPC = NULL;
        THROW;
    END CATCH
END;
GO

-- Admin hoặc Quản lý chi nhánh của kho gửi/kho nhận (chỉ cần 01 người). Phiếu được khóa trong toàn bộ quá trình kiểm tra + cập nhật.
CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuChuyen; END

        SELECT @KhoGui = KhoGui, @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Chờ duyệt' THROW 50001, N'Phiếu chuyển không ở trạng thái chờ duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetChuyenKho(@NguoiDuyet, @KhoGui, @KhoNhan) = 0 THROW 50001, N'Người duyệt không có thẩm quyền với phiếu chuyển này.', 1;

        IF @ChapNhan = 1
        BEGIN
            IF EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_CHUYEN c WHERE c.MaPC = @MaPC AND c.SoLuongXuat > dbo.fn_TonKhaDung(@KhoGui, c.MaSP))
                THROW 50001, N'Kho gửi không còn đủ hàng bán được cho phiếu này.', 1;
            UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đã duyệt', NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME() WHERE MaPC = @MaPC AND TrangThai = N'Chờ duyệt';
        END
        ELSE
            UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet, NgayDuyet = SYSDATETIME() WHERE MaPC = @MaPC AND TrangThai = N'Chờ duyệt';

        IF @@ROWCOUNT <> 1 THROW 50001, N'Phiếu chuyển đã bị xử lý bởi người khác.', 1;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- NV kho gửi xuất kho (xuất đúng SoLuongXuat): trừ 'Hàng bán được' kho gửi, đặt SoLuongDangVanChuyen
CREATE OR ALTER PROCEDURE dbo.sp_XuatKhoPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiXuat VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @TrangThai NVARCHAR(50);
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SLAm INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SLAm INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XuatKhoPhieuChuyen; END

        SELECT @KhoGui = KhoGui, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Đã duyệt' THROW 50001, N'Chỉ xuất kho được phiếu chuyển đã duyệt.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiXuat, @KhoGui) = 0 THROW 50001, N'Chỉ nhân viên kho của kho gửi mới được xuất kho.', 1;

        INSERT INTO @Lines (MaSP, SLAm) SELECT MaSP, -SoLuongXuat FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @MaPC ORDER BY MaSP;
        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SLAm = SLAm FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @KhoGui, @MaSP, N'Hàng bán được', @SLAm, N'Xuất chuyển kho', @MaPC, @NguoiXuat;
            SET @i += 1;
        END

        UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = SoLuongXuat, SoLuongNhan = 0, SoLuongChenhLech = NULL WHERE MaPC = @MaPC;
        UPDATE dbo.PHIEU_CHUYEN SET TrangThai = N'Đang vận chuyển', NguoiXuat = @NguoiXuat, NgayXuat = SYSDATETIME() WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XuatKhoPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- NV kho nhận: nhận nhiều đợt. @LaDotCuoi = 1: bên gửi đã giao hết đợt cuối; nếu vẫn thiếu => 'Chờ xử lý chênh lệch'
CREATE OR ALTER PROCEDURE dbo.sp_NhanHangPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiNhan VARCHAR(20),
    @KetQua dbo.DS_NhanChuyen READONLY,
    @LaDotCuoi BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50), @ConLai INT;
    DECLARE @Lines TABLE (Id INT IDENTITY(1,1), MaSP VARCHAR(20), SL INT);
    DECLARE @i INT = 1, @cnt INT, @MaSP VARCHAR(20), @SL INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_NhanHangPhieuChuyen; END

        SELECT @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoNhan IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai NOT IN (N'Đang vận chuyển', N'Nhận một phần') THROW 50001, N'Phiếu chuyển không ở trạng thái đang vận chuyển / nhận một phần.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiNhan, @KhoNhan) = 0 THROW 50001, N'Chỉ nhân viên kho của kho nhận mới được xác nhận nhận hàng.', 1;
        IF EXISTS (SELECT MaSP FROM @KetQua GROUP BY MaSP HAVING COUNT(*) > 1) THROW 50001, N'Danh sách nhận bị trùng mã sản phẩm.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k WHERE NOT EXISTS (SELECT 1 FROM dbo.CHI_TIET_PHIEU_CHUYEN c WHERE c.MaPC = @MaPC AND c.MaSP = k.MaSP))
            THROW 50001, N'Có sản phẩm không thuộc phiếu chuyển.', 1;
        IF EXISTS (SELECT 1 FROM @KetQua k JOIN dbo.CHI_TIET_PHIEU_CHUYEN c ON c.MaPC = @MaPC AND c.MaSP = k.MaSP
                   WHERE k.SoLuongNhanLanNay < 0 OR k.SoLuongNhanLanNay > c.SoLuongXuat - ISNULL(c.SoLuongNhan, 0))
            THROW 50001, N'Số lượng nhận lần này phải từ 0 đến số lượng còn chưa nhận.', 1;

        INSERT INTO @Lines (MaSP, SL) SELECT MaSP, SoLuongNhanLanNay FROM @KetQua WHERE SoLuongNhanLanNay > 0 ORDER BY MaSP;
        SET @cnt = (SELECT COUNT(*) FROM @Lines);
        WHILE @i <= @cnt
        BEGIN
            SELECT @MaSP = MaSP, @SL = SL FROM @Lines WHERE Id = @i;
            EXEC dbo.sp_CapNhatTonKho @KhoNhan, @MaSP, N'Hàng bán được', @SL, N'Nhận chuyển kho', @MaPC, @NguoiNhan;
            SET @i += 1;
        END

        UPDATE c SET SoLuongNhan = ISNULL(c.SoLuongNhan, 0) + k.SoLuongNhanLanNay
        FROM dbo.CHI_TIET_PHIEU_CHUYEN c JOIN @KetQua k ON k.MaSP = c.MaSP WHERE c.MaPC = @MaPC;

        SELECT @ConLai = SUM(SoLuongXuat - ISNULL(SoLuongNhan, 0)) FROM dbo.CHI_TIET_PHIEU_CHUYEN WHERE MaPC = @MaPC;

        IF @ConLai = 0
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = 0, SoLuongChenhLech = 0 WHERE MaPC = @MaPC;
            SET @TrangThai = N'Đã hoàn tất';
        END
        ELSE IF @LaDotCuoi = 1
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongChenhLech = SoLuongXuat - SoLuongNhan, SoLuongDangVanChuyen = 0 WHERE MaPC = @MaPC;
            SET @TrangThai = N'Chờ xử lý chênh lệch';
        END
        ELSE
        BEGIN
            UPDATE dbo.CHI_TIET_PHIEU_CHUYEN SET SoLuongDangVanChuyen = SoLuongXuat - SoLuongNhan WHERE MaPC = @MaPC;
            SET @TrangThai = N'Nhận một phần';
        END

        UPDATE dbo.PHIEU_CHUYEN SET TrangThai = @TrangThai, NguoiNhan = @NguoiNhan, NgayNhan = SYSDATETIME() WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_NhanHangPhieuChuyen;
        THROW;
    END CATCH
END;
GO

-- Chốt xử lý chênh lệch (Admin / Quản lý chi nhánh của kho gửi hoặc kho nhận): ghi người xử lý, thời điểm, nội dung
CREATE OR ALTER PROCEDURE dbo.sp_XuLyChenhLechPhieuChuyen
    @MaPC VARCHAR(20),
    @NguoiXuLy VARCHAR(20),
    @NoiDungXuLy NVARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @KhoGui VARCHAR(20), @KhoNhan VARCHAR(20), @TrangThai NVARCHAR(50);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_XuLyChenhLech; END

        SELECT @KhoGui = KhoGui, @KhoNhan = KhoNhan, @TrangThai = TrangThai FROM dbo.PHIEU_CHUYEN WITH (UPDLOCK, HOLDLOCK) WHERE MaPC = @MaPC;
        IF @KhoGui IS NULL THROW 50001, N'Phiếu chuyển không tồn tại.', 1;
        IF @TrangThai <> N'Chờ xử lý chênh lệch' THROW 50001, N'Phiếu không ở trạng thái chờ xử lý chênh lệch.', 1;
        IF dbo.fn_NguoiDuyetChuyenKho(@NguoiXuLy, @KhoGui, @KhoNhan) = 0 THROW 50001, N'Người xử lý không có thẩm quyền với phiếu này.', 1;
        IF ISNULL(@NoiDungXuLy, N'') = N'' THROW 50001, N'Phải nhập nội dung xử lý chênh lệch.', 1;

        UPDATE dbo.PHIEU_CHUYEN
        SET TrangThai = N'Đã hoàn tất', NguoiXuLyChenhLech = @NguoiXuLy, ThoiDiemXuLyChenhLech = SYSDATETIME(), NoiDungXuLyChenhLech = @NoiDungXuLy
        WHERE MaPC = @MaPC;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_XuLyChenhLech;
        THROW;
    END CATCH
END;
GO

/* =====================================================================
   HỦY HÀNG (UC24) – hủy đúng trạng thái hàng gốc (TrangThaiHangGoc: 'Hàng hỏng' hoặc 'Hàng hết hạn')
   NV kho lập phiếu -> Admin (Tổng kho) / Quản lý (kho CN mình) duyệt; chỉ khi duyệt mới trừ tồn
   ===================================================================== */
CREATE OR ALTER PROCEDURE dbo.sp_LapPhieuHuy
    @MaKho VARCHAR(20),
    @MaSP VARCHAR(20),
    @TrangThaiHangGoc NVARCHAR(50),
    @SoLuong INT,
    @LyDo NVARCHAR(500),
    @NguoiLap VARCHAR(20),
    @MaHH VARCHAR(20) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @n INT, @Ton INT;
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_LapPhieuHuy; END

        IF NOT EXISTS (SELECT 1 FROM dbo.KHO WHERE MaKho = @MaKho AND TrangThai = N'Đang hoạt động') THROW 50001, N'Kho không tồn tại hoặc không hoạt động.', 1;
        IF dbo.fn_LaNhanVienKho(@NguoiLap, @MaKho) = 0 THROW 50001, N'Chỉ nhân viên kho của kho này mới được lập phiếu hủy.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.SAN_PHAM WHERE MaSP = @MaSP) THROW 50001, N'Sản phẩm không tồn tại.', 1;
        IF @TrangThaiHangGoc NOT IN (N'Hàng hỏng', N'Hàng hết hạn') THROW 50001, N'Chỉ hủy hàng ở trạng thái "Hàng hỏng" hoặc "Hàng hết hạn".', 1;
        IF @SoLuong <= 0 THROW 50001, N'Số lượng hủy phải lớn hơn 0.', 1;
        IF ISNULL(@LyDo, N'') = N'' THROW 50001, N'Phải nhập lý do hủy.', 1;

        SELECT @Ton = ISNULL(SoLuongTon, 0) FROM dbo.TON_KHO WHERE MaKho = @MaKho AND MaSP = @MaSP AND TrangThaiHang = @TrangThaiHangGoc;
        IF ISNULL(@Ton, 0) < @SoLuong THROW 50001, N'Số lượng hủy vượt quá tồn của kho ở đúng trạng thái hàng đã chọn.', 1;

        SET @n = NEXT VALUE FOR dbo.seq_HH;
        SET @MaHH = 'HH' + FORMAT(@n, '00');

        INSERT INTO dbo.HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, LyDo, NguoiLap) VALUES (@MaHH, @MaKho, @MaSP, @TrangThaiHangGoc, @SoLuong, @LyDo, @NguoiLap);

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_LapPhieuHuy;
        SET @MaHH = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DuyetPhieuHuy
    @MaHH VARCHAR(20),
    @NguoiDuyet VARCHAR(20),
    @ChapNhan BIT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @own BIT = CASE WHEN @@TRANCOUNT = 0 THEN 1 ELSE 0 END;
    DECLARE @MaKho VARCHAR(20), @MaSP VARCHAR(20), @TT NVARCHAR(50), @SLAm INT, @TrangThai NVARCHAR(50), @NguoiLap VARCHAR(20);
    BEGIN TRY
        IF @own = 1 BEGIN BEGIN TRAN; END ELSE BEGIN SAVE TRANSACTION sv_DuyetPhieuHuy; END

        SELECT @MaKho = MaKho, @MaSP = MaSP, @TT = TrangThaiHangGoc, @SLAm = -SoLuong, @TrangThai = TrangThai, @NguoiLap = NguoiLap
        FROM dbo.HANG_HUY WITH (UPDLOCK, HOLDLOCK) WHERE MaHH = @MaHH;

        IF @MaKho IS NULL THROW 50001, N'Phiếu hủy không tồn tại.', 1;
        IF @TrangThai <> N'Chờ duyệt' THROW 50001, N'Phiếu hủy không ở trạng thái chờ duyệt (đã được xử lý).', 1;
        IF dbo.fn_NguoiDuyetKho(@NguoiDuyet, @MaKho) = 0 THROW 50001, N'Người duyệt không có thẩm quyền (Admin duyệt kho tổng, Quản lý duyệt kho chi nhánh mình).', 1;

        IF @ChapNhan = 1
        BEGIN
            EXEC dbo.sp_CapNhatTonKho @MaKho, @MaSP, @TT, @SLAm, N'Hủy hàng', @MaHH, @NguoiLap;
            UPDATE dbo.HANG_HUY SET TrangThai = N'Đã duyệt', NguoiDuyet = @NguoiDuyet WHERE MaHH = @MaHH;
        END
        ELSE
            UPDATE dbo.HANG_HUY SET TrangThai = N'Từ chối', NguoiDuyet = @NguoiDuyet WHERE MaHH = @MaHH;

        IF @own = 1 COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @own = 1
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        END
        ELSE IF XACT_STATE() = 1
            ROLLBACK TRANSACTION sv_DuyetPhieuHuy;
        THROW;
    END CATCH
END;
GO
PRINT N'05_ThuTuc_NghiepVu: hoàn tất thủ tục nghiệp vụ. Phần báo cáo nằm ở 06_BaoCao_TraCuu.sql.';
GO

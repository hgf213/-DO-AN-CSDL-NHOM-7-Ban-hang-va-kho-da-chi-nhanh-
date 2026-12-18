/* =====================================================================
   TV3 – FILE 10: TRIGGER NGHIỆP VỤ & BẢO VỆ TOÀN VẸN DỮ LIỆU
   ---------------------------------------------------------------------
   Bổ sung đầy đủ tầng Trigger theo phân công TV1 cho TV3, được thiết kế
   tương thích 100% (không trừ/cộng tồn trùng lặp) với cả Stored Procedure
   của TV3 và Backend Spring Boot của TV4:
   1. trg_TON_KHO_CapNhatNgayVaBaoVe: Tự động cập nhật NgayCapNhat & chặn
      biến động tồn tại kho đang Ngừng hoạt động.
   2. trg_CT_HOA_DON_KiemTraVaDongBoTongTien: Kiểm tra công thức thành tiền
      và tự động đồng bộ HOA_DON.TongTien khi chi tiết hóa đơn thay đổi.
   3. trg_CTPN_DongBoTongTienPhieuNhap: Tự động đồng bộ PHIEU_NHAP.TongTien
      khi chi tiết phiếu nhập thay đổi ở trạng thái Đã xác nhận.
   4. trg_CHI_NHANH_DongBoTrangThaiKho: Đồng bộ trạng thái hoạt động giữa
      CHI_NHANH và KHO chi nhánh tương ứng.
   5. trg_PHIEU_CHUYEN_KiemTraKhoHopLe: Chặn lập phiếu chuyển có kho ngừng
      hoạt động hoặc chuyển hàng ngược về Tổng kho.
   6. trg_LSBD_BaoVeNhatKyTonKho: Đảm bảo sổ nhật ký biến động tồn kho có
      SoLuongThayDoi <> 0 và bất biến (cấm UPDATE / DELETE nhật ký).
   ===================================================================== */
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- 1. Trigger trên TON_KHO: tự động cập nhật NgayCapNhat & chặn kho ngừng hoạt động
CREATE OR ALTER TRIGGER dbo.trg_TON_KHO_CapNhatNgayVaBaoVe
ON dbo.TON_KHO
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO k ON k.MaKho = i.MaKho
        WHERE k.TrangThai = N'Ngừng hoạt động'
    )
    BEGIN
        THROW 51001, N'Không thể thay đổi tồn kho của kho đang ở trạng thái Ngừng hoạt động.', 1;
    END;

    IF UPDATE(SoLuongTon) AND NOT UPDATE(NgayCapNhat)
    BEGIN
        UPDATE tk
        SET NgayCapNhat = SYSDATETIME()
        FROM dbo.TON_KHO tk
        JOIN inserted i
          ON tk.MaKho = i.MaKho
         AND tk.MaSP = i.MaSP
         AND tk.TrangThaiHang = i.TrangThaiHang;
    END;
END;
GO

-- 2. Trigger trên CT_HOA_DON: kiểm tra công thức thành tiền & đồng bộ HOA_DON.TongTien
CREATE OR ALTER TRIGGER dbo.trg_CT_HOA_DON_KiemTraVaDongBoTongTien
ON dbo.CT_HOA_DON
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted
        WHERE ABS(ThanhTien - (CAST(SoLuong AS DECIMAL(18,2)) * GiaBanSauGiam)) > 0.01
    )
    BEGIN
        THROW 51002, N'Chi tiết hóa đơn sai công thức: ThanhTien phải bằng SoLuong * GiaBanSauGiam.', 1;
    END;

    ;WITH Affected AS (
        SELECT MaHD FROM inserted
        UNION
        SELECT MaHD FROM deleted
    ),
    Totals AS (
        SELECT a.MaHD, ISNULL(SUM(ct.ThanhTien), 0) AS TongMoi
        FROM Affected a
        LEFT JOIN dbo.CT_HOA_DON ct ON ct.MaHD = a.MaHD
        GROUP BY a.MaHD
    )
    UPDATE hd
    SET TongTien = t.TongMoi
    FROM dbo.HOA_DON hd
    JOIN Totals t ON t.MaHD = hd.MaHD
    WHERE hd.TongTien <> t.TongMoi;
END;
GO

-- 3. Trigger trên CHI_TIET_PHIEU_NHAP: đồng bộ PHIEU_NHAP.TongTien với phiếu Đã xác nhận
CREATE OR ALTER TRIGGER dbo.trg_CTPN_DongBoTongTienPhieuNhap
ON dbo.CHI_TIET_PHIEU_NHAP
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Affected AS (
        SELECT MaPN FROM inserted
        UNION
        SELECT MaPN FROM deleted
    ),
    Totals AS (
        SELECT a.MaPN,
               ISNULL(SUM(CAST(ISNULL(ct.SoLuongThucNhan, 0) AS DECIMAL(18,2)) * ct.DonGiaNhap), 0) AS TongMoi
        FROM Affected a
        LEFT JOIN dbo.CHI_TIET_PHIEU_NHAP ct ON ct.MaPN = a.MaPN
        GROUP BY a.MaPN
    )
    UPDATE pn
    SET TongTien = t.TongMoi
    FROM dbo.PHIEU_NHAP pn
    JOIN Totals t ON t.MaPN = pn.MaPN
    WHERE pn.TrangThai = N'Đã xác nhận'
      AND pn.TongTien <> t.TongMoi;
END;
GO

-- 4. Trigger trên CHI_NHANH: tự động đồng bộ trạng thái KHO chi nhánh khi đổi trạng thái chi nhánh
CREATE OR ALTER TRIGGER dbo.trg_CHI_NHANH_DongBoTrangThaiKho
ON dbo.CHI_NHANH
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;

    UPDATE k
    SET TrangThai = i.TrangThai
    FROM dbo.KHO k
    JOIN inserted i ON i.MaChiNhanh = k.MaChiNhanh
    WHERE k.TrangThai <> i.TrangThai;
END;
GO

-- 5. Trigger trên PHIEU_CHUYEN: chặn lập phiếu chuyển với kho ngừng hoạt động hoặc chuyển về Tổng kho
CREATE OR ALTER TRIGGER dbo.trg_PHIEU_CHUYEN_KiemTraKhoHopLe
ON dbo.PHIEU_CHUYEN
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO kn ON kn.MaKho = i.KhoNhan
        WHERE kn.LoaiKho = N'Tổng kho'
    )
    BEGIN
        THROW 51003, N'Không được lập phiếu chuyển hàng về Tổng kho.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.KHO kg ON kg.MaKho = i.KhoGui
        JOIN dbo.KHO kn ON kn.MaKho = i.KhoNhan
        WHERE kg.TrangThai <> N'Đang hoạt động' OR kn.TrangThai <> N'Đang hoạt động'
    )
    BEGIN
        THROW 51004, N'Kho gửi và kho nhận đều phải ở trạng thái Đang hoạt động.', 1;
    END;
END;
GO

-- 6. Trigger trên LICH_SU_BIEN_DONG_TON_KHO: bảo vệ tính bất biến của sổ nhật ký biến động
CREATE OR ALTER TRIGGER dbo.trg_LSBD_BaoVeNhatKyTonKho
ON dbo.LICH_SU_BIEN_DONG_TON_KHO
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        THROW 51005, N'Nhật ký biến động tồn kho là bất biến: không được phép sửa hoặc xóa bản ghi đã ghi.', 1;
    END;

    IF EXISTS (SELECT 1 FROM inserted WHERE SoLuongThayDoi = 0)
    BEGIN
        THROW 51006, N'Không được ghi nhật ký biến động tồn kho với SoLuongThayDoi = 0.', 1;
    END;
END;
GO

PRINT N'10_Trigger_NghiepVu: hoàn tất tạo 6 Trigger nghiệp vụ & bảo vệ toàn vẹn.';
GO

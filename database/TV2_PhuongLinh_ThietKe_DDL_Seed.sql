/* ============================================================================
   TV2 – PHƯƠNG LINH (THIẾT KẾ & XÂY DỰNG CƠ SỞ DỮ LIỆU)
   File: TV2_PhuongLinh_ThietKe_DDL_Seed.sql
   Bao gồm:
     1. Khởi tạo CSDL & 24 bảng đạt chuẩn 3NF + PK, FK, UNIQUE, CHECK, Filtered Index
     2. Chèn dữ liệu mẫu chuẩn cho toàn bộ 24 bảng (gồm 10 NV, 10 TK, HD01..HD08)
     3. Bộ 10 kịch bản kiểm thử ràng buộc toàn vẹn cấu trúc (PK/UQ/Index/FK/CHECK)
   Lưu ý: Script đã xử lý idempotent, chạy an toàn nhiều lần mà không báo lỗi trùng.
   ============================================================================ */

-- =============================================
-- 01_schema_ddl_TV2_Linh.sql (Chuẩn hóa từ bản main của TV2)
-- Tạo CSDL, 24 bảng, ràng buộc PK/FK/UNIQUE/CHECK và Index
-- Hệ thống: Quản Lý Bán Hàng Đa Chi Nhánh (QuanLyBanHangDaChiNhanh)
-- Lưu ý: Không sử dụng FOR clause trong T-SQL; phần Trigger do thành viên khác phụ trách.
-- =============================================

IF DB_ID(N'QuanLyBanHangDaChiNhanh') IS NULL
BEGIN
    CREATE DATABASE QuanLyBanHangDaChiNhanh;
END
GO
USE QuanLyBanHangDaChiNhanh;
GO
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

-- 1. BẢNG DANH MỤC & ĐƠN VỊ TỔ CHỨC
IF OBJECT_ID(N'dbo.CHI_NHANH', N'U') IS NULL
BEGIN
CREATE TABLE CHI_NHANH (
    MaChiNhanh VARCHAR(20) PRIMARY KEY,
    TenChiNhanh NVARCHAR(200) NOT NULL,
    DiaChi NVARCHAR(500),
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Đang hoạt động'
        CONSTRAINT CHK_ChiNhanh_TrangThai CHECK (TrangThai IN (N'Đang hoạt động', N'Ngừng hoạt động'))
);
END;

IF OBJECT_ID(N'dbo.VAI_TRO', N'U') IS NULL
BEGIN
CREATE TABLE VAI_TRO (
    MaVaiTro VARCHAR(20) PRIMARY KEY,
    TenVaiTro NVARCHAR(100) NOT NULL
);
END;

IF OBJECT_ID(N'dbo.KHO', N'U') IS NULL
BEGIN
CREATE TABLE KHO (
    MaKho VARCHAR(20) PRIMARY KEY,
    TenKho NVARCHAR(200) NOT NULL,
    LoaiKho NVARCHAR(50) NOT NULL
        CONSTRAINT CHK_Kho_LoaiKho CHECK (LoaiKho IN (N'Tổng kho', N'Kho chi nhánh')),
    MaChiNhanh VARCHAR(20) NULL
        CONSTRAINT UQ_Kho_MaChiNhanh UNIQUE,
    DiaChiKho NVARCHAR(500),
    TrangThai NVARCHAR(50) NOT NULL
        CONSTRAINT DF_Kho_TrangThai DEFAULT N'Đang hoạt động'
        CONSTRAINT CHK_Kho_TrangThai CHECK (TrangThai IN (N'Đang hoạt động', N'Ngừng hoạt động')),
    CONSTRAINT FK_Kho_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES CHI_NHANH(MaChiNhanh),
    CONSTRAINT CHK_Logic_LoaiKho CHECK (
        (LoaiKho = N'Tổng kho' AND MaChiNhanh IS NULL) OR
        (LoaiKho = N'Kho chi nhánh' AND MaChiNhanh IS NOT NULL)
    )
);
END;
GO

-- Chặn không cho phép có bản ghi thứ 2 mang LoaiKho = N'Tổng kho'
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_ChiMotTongKho' AND object_id = OBJECT_ID('dbo.KHO'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_ChiMotTongKho ON KHO(LoaiKho) WHERE LoaiKho = N'Tổng kho';
GO

-- 2. BẢNG NHÂN SỰ & TÀI KHOẢN
IF OBJECT_ID(N'dbo.NHAN_VIEN', N'U') IS NULL
BEGIN
CREATE TABLE NHAN_VIEN (
    MaNV VARCHAR(20) PRIMARY KEY,
    HoTen NVARCHAR(100) NOT NULL,
    MaVaiTro VARCHAR(20) NOT NULL,
    MaChiNhanh VARCHAR(20) NULL,
    MaKho VARCHAR(20) NULL,
    CONSTRAINT FK_NhanVien_VaiTro FOREIGN KEY (MaVaiTro) REFERENCES VAI_TRO(MaVaiTro),
    CONSTRAINT FK_NhanVien_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES CHI_NHANH(MaChiNhanh),
    CONSTRAINT FK_NhanVien_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT CHK_NhanVien_VaiTro_DonVi CHECK (
        (MaVaiTro = 'VT01' AND MaChiNhanh IS NULL AND MaKho IS NULL) OR     -- Admin
        (MaVaiTro = 'VT02' AND MaChiNhanh IS NOT NULL AND MaKho IS NULL) OR -- QL Chi nhánh
        (MaVaiTro = 'VT03' AND MaChiNhanh IS NOT NULL AND MaKho IS NULL) OR -- NV Bán hàng
        (MaVaiTro = 'VT04' AND MaChiNhanh IS NULL AND MaKho IS NOT NULL)    -- NV Kho
    )
);
END;

IF OBJECT_ID(N'dbo.TAI_KHOAN', N'U') IS NULL
BEGIN
CREATE TABLE TAI_KHOAN (
    TenDangNhap VARCHAR(50) PRIMARY KEY,
    MatKhau VARCHAR(255) NOT NULL,
    MaNV VARCHAR(20) UNIQUE NOT NULL,
    TrangThaiHoatDong NVARCHAR(50) NOT NULL DEFAULT N'Đang hoạt động'
        CONSTRAINT CHK_TaiKhoan_TrangThai CHECK (TrangThaiHoatDong IN (N'Đang hoạt động', N'Bị khóa', N'Ngừng hoạt động')),
    SoLanDangNhapSai INT NOT NULL DEFAULT 0 CHECK (SoLanDangNhapSai >= 0),
    SoLanSaiSauMoKhoa INT NOT NULL DEFAULT 0 CHECK (SoLanSaiSauMoKhoa >= 0),
    ThoiDiemKhoa DATETIME2 NULL,
    CONSTRAINT FK_TaiKhoan_NhanVien FOREIGN KEY (MaNV) REFERENCES NHAN_VIEN(MaNV)
);
END;

-- 3. BẢNG SẢN PHẨM, GIÁ BÁN, TỒN KHO & KHUYẾN MÃI
IF OBJECT_ID(N'dbo.DANH_MUC', N'U') IS NULL
BEGIN
CREATE TABLE DANH_MUC (
    MaDanhMuc VARCHAR(20) PRIMARY KEY,
    TenDanhMuc NVARCHAR(200) NOT NULL
);
END;

IF OBJECT_ID(N'dbo.SAN_PHAM', N'U') IS NULL
BEGIN
CREATE TABLE SAN_PHAM (
    MaSP VARCHAR(20) PRIMARY KEY,
    TenSP NVARCHAR(255) NOT NULL,
    MaDanhMuc VARCHAR(20) NOT NULL,
    DonViTinh NVARCHAR(50) NOT NULL,
    CONSTRAINT FK_SanPham_DanhMuc FOREIGN KEY (MaDanhMuc) REFERENCES DANH_MUC(MaDanhMuc)
);
END;

IF OBJECT_ID(N'dbo.LICH_SU_GIA_BAN', N'U') IS NULL
BEGIN
CREATE TABLE LICH_SU_GIA_BAN (
    MaSP VARCHAR(20) NOT NULL,
    NgayBatDauApDung DATETIME2 NOT NULL,
    GiaCu DECIMAL(18,2) NOT NULL CHECK (GiaCu >= 0),
    GiaMoi DECIMAL(18,2) NOT NULL CHECK (GiaMoi >= 0),
    PRIMARY KEY (MaSP, NgayBatDauApDung),
    CONSTRAINT FK_LichSuGiaBan_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;

IF OBJECT_ID(N'dbo.TON_KHO', N'U') IS NULL
BEGIN
CREATE TABLE TON_KHO (
    MaKho VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    TrangThaiHang NVARCHAR(50) NOT NULL
        CHECK (TrangThaiHang IN (N'Hàng hỏng', N'Hàng bán được', N'Chờ kiểm tra', N'Hàng hết hạn')),
    SoLuongTon INT NOT NULL DEFAULT 0 CHECK (SoLuongTon >= 0),
    NgayCapNhat DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PRIMARY KEY (MaKho, MaSP, TrangThaiHang),
    CONSTRAINT FK_TonKho_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT FK_TonKho_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;

IF OBJECT_ID(N'dbo.KHUYEN_MAI', N'U') IS NULL
BEGIN
CREATE TABLE KHUYEN_MAI (
    MaKM VARCHAR(20) PRIMARY KEY,
    TenKM NVARCHAR(255) NOT NULL,
    NgayBatDau DATETIME2 NOT NULL,
    NgayKetThuc DATETIME2 NOT NULL,
    HinhThucGiamGia NVARCHAR(50) NOT NULL
        CHECK (HinhThucGiamGia IN (N'Phần trăm', N'Tiền mặt')),
    CONSTRAINT CHK_KhuyenMai_Ngay CHECK (NgayKetThuc > NgayBatDau)
);
END;

IF OBJECT_ID(N'dbo.CHI_TIET_KHUYEN_MAI', N'U') IS NULL
BEGIN
CREATE TABLE CHI_TIET_KHUYEN_MAI (
    MaKM VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    MucGiam DECIMAL(18,2) NOT NULL CHECK (MucGiam > 0),
    PRIMARY KEY (MaKM, MaSP),
    CONSTRAINT FK_CTKM_KhuyenMai FOREIGN KEY (MaKM) REFERENCES KHUYEN_MAI(MaKM),
    CONSTRAINT FK_CTKM_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;
GO

-- 4. BẢNG NHẬP HÀNG
IF OBJECT_ID(N'dbo.NHA_CUNG_CAP', N'U') IS NULL
BEGIN
CREATE TABLE NHA_CUNG_CAP (
    MaNCC VARCHAR(20) PRIMARY KEY,
    TenNCC NVARCHAR(255) NOT NULL,
    SoDienThoai VARCHAR(20),
    DiaChi NVARCHAR(500)
);
END;

IF OBJECT_ID(N'dbo.PHIEU_NHAP', N'U') IS NULL
BEGIN
CREATE TABLE PHIEU_NHAP (
    MaPN VARCHAR(20) PRIMARY KEY,
    MaKho VARCHAR(20) NOT NULL,
    MaNCC VARCHAR(20) NOT NULL,
    NgayTao DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NguoiTao VARCHAR(20) NOT NULL,
    NguoiDuyet VARCHAR(20) NULL,
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Chờ xác nhận'
        CHECK (TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận', N'Đã hủy')),
    TongTien DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (TongTien >= 0),
    CONSTRAINT FK_PhieuNhap_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT FK_PhieuNhap_NCC FOREIGN KEY (MaNCC) REFERENCES NHA_CUNG_CAP(MaNCC),
    CONSTRAINT FK_PhieuNhap_NguoiTao FOREIGN KEY (NguoiTao) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PhieuNhap_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_PhieuNhap_NguoiDuyet CHECK (
        (TrangThai = N'Chờ xác nhận' AND NguoiDuyet IS NULL) OR
        (TrangThai IN (N'Đã xác nhận', N'Đã hủy') AND NguoiDuyet IS NOT NULL)
    )
);
END;

IF OBJECT_ID(N'dbo.CHI_TIET_PHIEU_NHAP', N'U') IS NULL
BEGIN
CREATE TABLE CHI_TIET_PHIEU_NHAP (
    MaPN VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    SoLuongDuKien INT NOT NULL CHECK (SoLuongDuKien > 0),
    SoLuongThucNhan INT NULL CHECK (SoLuongThucNhan IS NULL OR SoLuongThucNhan >= 0),
    DonGiaNhap DECIMAL(18,2) NOT NULL CHECK (DonGiaNhap > 0),
    PRIMARY KEY (MaPN, MaSP),
    CONSTRAINT FK_CTPN_PhieuNhap FOREIGN KEY (MaPN) REFERENCES PHIEU_NHAP(MaPN),
    CONSTRAINT FK_CTPN_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;

-- 5. BẢNG BÁN HÀNG & TRẢ HÀNG
IF OBJECT_ID(N'dbo.HOA_DON', N'U') IS NULL
BEGIN
CREATE TABLE HOA_DON (
    MaHD VARCHAR(20) PRIMARY KEY,
    MaChiNhanh VARCHAR(20) NOT NULL,
    MaNV VARCHAR(20) NOT NULL,
    NgayLap DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    PhuongThucThanhToan NVARCHAR(50) NOT NULL
        CHECK (PhuongThucThanhToan IN (N'Tiền mặt', N'Chuyển khoản thủ công')),
    TongTien DECIMAL(18,2) NOT NULL CHECK (TongTien >= 0),
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Đã thanh toán'
        CONSTRAINT CHK_HoaDon_TrangThai CHECK (TrangThai IN (N'Đã thanh toán')),
    CONSTRAINT FK_HoaDon_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES CHI_NHANH(MaChiNhanh),
    CONSTRAINT FK_HoaDon_NhanVien FOREIGN KEY (MaNV) REFERENCES NHAN_VIEN(MaNV)
);
END;

IF OBJECT_ID(N'dbo.CT_HOA_DON', N'U') IS NULL
BEGIN
CREATE TABLE CT_HOA_DON (
    MaHD VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    SoLuong INT NOT NULL CHECK (SoLuong > 0),
    DonGia DECIMAL(18,2) NOT NULL CHECK (DonGia >= 0),
    MaKM VARCHAR(20) NULL,
    MucGiamGia DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (MucGiamGia >= 0),
    GiaBanSauGiam DECIMAL(18,2) NOT NULL CHECK (GiaBanSauGiam >= 0),
    ThanhTien DECIMAL(18,2) NOT NULL CHECK (ThanhTien >= 0),
    PRIMARY KEY (MaHD, MaSP),
    CONSTRAINT FK_CTHD_HoaDon FOREIGN KEY (MaHD) REFERENCES HOA_DON(MaHD),
    CONSTRAINT FK_CTHD_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP),
    CONSTRAINT FK_CTHD_KhuyenMai FOREIGN KEY (MaKM) REFERENCES KHUYEN_MAI(MaKM)
);
END;

IF OBJECT_ID(N'dbo.PHIEU_TRA_HANG', N'U') IS NULL
BEGIN
CREATE TABLE PHIEU_TRA_HANG (
    MaPTH VARCHAR(20) PRIMARY KEY,
    MaHD VARCHAR(20) NOT NULL,
    MaChiNhanh VARCHAR(20) NOT NULL,
    MaNV VARCHAR(20) NOT NULL,
    NguoiXacNhan VARCHAR(20) NULL,
    NgayTra DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Chờ xác nhận'
        CHECK (TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận', N'Từ chối')),
    CONSTRAINT FK_PTH_HoaDon FOREIGN KEY (MaHD) REFERENCES HOA_DON(MaHD),
    CONSTRAINT FK_PTH_ChiNhanh FOREIGN KEY (MaChiNhanh) REFERENCES CHI_NHANH(MaChiNhanh),
    CONSTRAINT FK_PTH_NhanVien FOREIGN KEY (MaNV) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PTH_NguoiXacNhan FOREIGN KEY (NguoiXacNhan) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_PTH_NguoiXacNhan CHECK (
        (TrangThai = N'Chờ xác nhận' AND NguoiXacNhan IS NULL) OR
        (TrangThai IN (N'Đã xác nhận', N'Từ chối') AND NguoiXacNhan IS NOT NULL)
    )
);
END;

IF OBJECT_ID(N'dbo.CHI_TIET_PHIEU_TRA_HANG', N'U') IS NULL
BEGIN
CREATE TABLE CHI_TIET_PHIEU_TRA_HANG (
    MaPTH VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    SoLuongTra INT NOT NULL CHECK (SoLuongTra > 0),
    LyDoTra NVARCHAR(500),
    TinhTrangHang NVARCHAR(100) NOT NULL
        CHECK (TinhTrangHang IN (N'Hàng bán được', N'Hàng hỏng', N'Chờ kiểm tra', N'Hàng hết hạn')),
    CachXuLy NVARCHAR(100) NOT NULL
        CHECK (CachXuLy IN (N'Đổi sản phẩm', N'Nhập lại kho', N'Hủy/Loại bỏ')),
    MaSPDoi VARCHAR(20) NULL,
    SoLuongDoi INT NULL CHECK (SoLuongDoi IS NULL OR SoLuongDoi > 0),
    PRIMARY KEY (MaPTH, MaSP),
    CONSTRAINT FK_CTPTH_PhieuTra FOREIGN KEY (MaPTH) REFERENCES PHIEU_TRA_HANG(MaPTH),
    CONSTRAINT FK_CTPTH_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP),
    CONSTRAINT FK_CTPTH_SanPhamDoi FOREIGN KEY (MaSPDoi) REFERENCES SAN_PHAM(MaSP),
    CONSTRAINT CHK_CTPTH_DoiHang CHECK (
    (CachXuLy <> N'Đổi sản phẩm' AND MaSPDoi IS NULL AND SoLuongDoi IS NULL) OR
    (CachXuLy = N'Đổi sản phẩm' AND MaSPDoi IS NOT NULL AND SoLuongDoi IS NOT NULL AND SoLuongDoi > 0)
)
);
END;
GO

-- 6. BẢNG HỦY HÀNG, KIỂM KÊ, CHUYỂN KHO & LỊCH SỬ BIẾN ĐỘNG
IF OBJECT_ID(N'dbo.HANG_HUY', N'U') IS NULL
BEGIN
CREATE TABLE HANG_HUY (
    MaHH VARCHAR(20) PRIMARY KEY,
    MaKho VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    TrangThaiHangGoc NVARCHAR(50) NOT NULL
        CHECK (TrangThaiHangGoc IN (N'Hàng hỏng', N'Hàng hết hạn')),
    SoLuong INT NOT NULL CHECK (SoLuong > 0),
    LyDo NVARCHAR(500),
    NgayHuy DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NguoiLap VARCHAR(20) NOT NULL,
    NguoiDuyet VARCHAR(20) NULL,
    TrangThai NVARCHAR(50) NOT NULL
        CONSTRAINT DF_HangHuy_TrangThai DEFAULT N'Chờ duyệt'
        CONSTRAINT CHK_HangHuy_TrangThai CHECK (TrangThai IN (N'Chờ duyệt', N'Đã duyệt', N'Từ chối')),
    CONSTRAINT FK_HangHuy_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT FK_HangHuy_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP),
    CONSTRAINT FK_HangHuy_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_HangHuy_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_HangHuy_NguoiDuyet CHECK (
        (TrangThai = N'Chờ duyệt' AND NguoiDuyet IS NULL) OR
        (TrangThai IN (N'Đã duyệt', N'Từ chối') AND NguoiDuyet IS NOT NULL)
    )
);
END;

IF OBJECT_ID(N'dbo.PHIEU_KIEM_KE', N'U') IS NULL
BEGIN
CREATE TABLE PHIEU_KIEM_KE (
    MaPKK VARCHAR(20) PRIMARY KEY,
    MaKho VARCHAR(20) NOT NULL,
    NgayKiemKe DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NguoiKiemKe VARCHAR(20) NULL,
    NguoiDuyet VARCHAR(20) NULL,
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Đang kiểm kê'
        CHECK (TrangThai IN (N'Đang kiểm kê', N'Chờ phê duyệt', N'Đã phê duyệt', N'Từ chối')),
    CONSTRAINT FK_PKK_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT FK_PKK_NguoiKiemKe FOREIGN KEY (NguoiKiemKe) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PKK_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_PKK_NguoiDuyet CHECK (
        (TrangThai IN (N'Đang kiểm kê', N'Chờ phê duyệt') AND NguoiDuyet IS NULL) OR
        (TrangThai IN (N'Đã phê duyệt', N'Từ chối') AND NguoiDuyet IS NOT NULL)
    )
);
END;

IF OBJECT_ID(N'dbo.CHI_TIET_KIEM_KE', N'U') IS NULL
BEGIN
CREATE TABLE CHI_TIET_KIEM_KE (
    MaPKK VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    TrangThaiHang NVARCHAR(50) NOT NULL
        CHECK (TrangThaiHang IN (N'Hàng hỏng', N'Hàng bán được', N'Chờ kiểm tra', N'Hàng hết hạn')),
    SoLuongHeThong INT NOT NULL CONSTRAINT CHK_CTKK_SoLuongHeThong CHECK (SoLuongHeThong >= 0),
    SoLuongThucTe INT NULL CHECK (SoLuongThucTe IS NULL OR SoLuongThucTe >= 0),
    NguyenNhan NVARCHAR(500),
    PRIMARY KEY (MaPKK, MaSP, TrangThaiHang),
    CONSTRAINT FK_CTKK_PhieuKiemKe FOREIGN KEY (MaPKK) REFERENCES PHIEU_KIEM_KE(MaPKK),
    CONSTRAINT FK_CTKK_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;

IF OBJECT_ID(N'dbo.PHIEU_CHUYEN', N'U') IS NULL
BEGIN
CREATE TABLE PHIEU_CHUYEN (
    MaPC VARCHAR(20) PRIMARY KEY,
    KhoGui VARCHAR(20) NOT NULL,
    KhoNhan VARCHAR(20) NOT NULL,
    NguoiLap VARCHAR(20) NOT NULL,
    NguoiDuyet VARCHAR(20) NULL,
    NguoiXuat VARCHAR(20) NULL,
    NguoiNhan VARCHAR(20) NULL,
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Chờ duyệt'
        CHECK (TrangThai IN (N'Chờ duyệt', N'Đã duyệt', N'Đang vận chuyển', N'Nhận một phần', N'Đã hoàn tất', N'Chờ xử lý chênh lệch', N'Từ chối', N'Đã hủy')),
    NgayLap DATETIME2 NOT NULL CONSTRAINT DF_PhieuChuyen_NgayLap DEFAULT SYSDATETIME(),
    NgayDuyet DATETIME2 NULL,
    NgayXuat DATETIME2 NULL,
    NgayNhan DATETIME2 NULL,
    NguoiXuLyChenhLech VARCHAR(20) NULL,
    ThoiDiemXuLyChenhLech DATETIME2 NULL,
    NoiDungXuLyChenhLech NVARCHAR(500) NULL,
    CONSTRAINT FK_PhieuChuyen_NguoiXuLyChenhLech FOREIGN KEY (NguoiXuLyChenhLech) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PhieuChuyen_KhoGui FOREIGN KEY (KhoGui) REFERENCES KHO(MaKho),
    CONSTRAINT FK_PhieuChuyen_KhoNhan FOREIGN KEY (KhoNhan) REFERENCES KHO(MaKho),
    CONSTRAINT FK_PhieuChuyen_NguoiLap FOREIGN KEY (NguoiLap) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PhieuChuyen_NguoiDuyet FOREIGN KEY (NguoiDuyet) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PhieuChuyen_NguoiXuat FOREIGN KEY (NguoiXuat) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT FK_PhieuChuyen_NguoiNhan FOREIGN KEY (NguoiNhan) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_KhoGui_KhoNhan CHECK (KhoGui <> KhoNhan),
    CONSTRAINT CHK_PhieuChuyen_MocThoiGian CHECK (
        (NgayDuyet IS NULL OR NgayDuyet >= NgayLap) AND
        (NgayXuat IS NULL OR NgayDuyet IS NULL OR NgayXuat >= NgayDuyet) AND
        (NgayNhan IS NULL OR NgayXuat IS NULL OR NgayNhan >= NgayXuat) AND
        (ThoiDiemXuLyChenhLech IS NULL OR NgayNhan IS NULL OR ThoiDiemXuLyChenhLech >= NgayNhan)
    ),
    CONSTRAINT CHK_PhieuChuyen_TrangThai_NghiepVu CHECK (
        (TrangThai = N'Chờ duyệt' AND NguoiDuyet IS NULL) OR
        (TrangThai IN (N'Đã duyệt', N'Đang vận chuyển', N'Nhận một phần', N'Đã hoàn tất', N'Chờ xử lý chênh lệch', N'Từ chối', N'Đã hủy') AND NguoiDuyet IS NOT NULL)
    )
);
END;
GO

IF OBJECT_ID(N'dbo.CHI_TIET_PHIEU_CHUYEN', N'U') IS NULL
BEGIN
CREATE TABLE CHI_TIET_PHIEU_CHUYEN (
    MaPC VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    SoLuongXuat INT NOT NULL CHECK (SoLuongXuat > 0),
    SoLuongDangVanChuyen INT NULL CHECK (SoLuongDangVanChuyen IS NULL OR SoLuongDangVanChuyen >= 0),
    SoLuongNhan INT NULL CHECK (SoLuongNhan IS NULL OR SoLuongNhan >= 0),
    SoLuongChenhLech INT NULL CHECK (SoLuongChenhLech IS NULL OR SoLuongChenhLech >= 0),
    PRIMARY KEY (MaPC, MaSP),
    CONSTRAINT FK_CTPC_PhieuChuyen FOREIGN KEY (MaPC) REFERENCES PHIEU_CHUYEN(MaPC),
    CONSTRAINT FK_CTPC_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
END;

IF OBJECT_ID(N'dbo.LICH_SU_BIEN_DONG_TON_KHO', N'U') IS NULL
BEGIN
CREATE TABLE LICH_SU_BIEN_DONG_TON_KHO (
    MaBD INT IDENTITY(1,1) PRIMARY KEY,
    MaKho VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    LoaiNghiepVu NVARCHAR(100) NOT NULL,
    SoLuongTruoc INT NOT NULL CHECK (SoLuongTruoc >= 0),
    SoLuongThayDoi INT NOT NULL,
    SoLuongSau INT NOT NULL CHECK (SoLuongSau >= 0),
    TrangThaiHang NVARCHAR(50) NOT NULL
        CHECK (TrangThaiHang IN (N'Hàng hỏng', N'Hàng bán được', N'Chờ kiểm tra', N'Hàng hết hạn')),
    MaChungTu VARCHAR(20) NOT NULL,
    ThoiGian DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NguoiThucHien VARCHAR(20) NOT NULL,
    CONSTRAINT FK_LSBD_Kho FOREIGN KEY (MaKho) REFERENCES KHO(MaKho),
    CONSTRAINT FK_LSBD_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP),
    CONSTRAINT FK_LSBD_NhanVien FOREIGN KEY (NguoiThucHien) REFERENCES NHAN_VIEN(MaNV),
    CONSTRAINT CHK_LSBD_TinhToan CHECK (SoLuongTruoc + SoLuongThayDoi = SoLuongSau)
);
END;
GO

-- ============================================================================
-- PHẦN 2: DỮ LIỆU MẪU CHUẨN 24 BẢNG (CHỈ CHÈN KHI BẢNG CÒN TRỐNG)
-- ============================================================================
USE QuanLyBanHangDaChiNhanh;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.VAI_TRO)
BEGIN
INSERT INTO VAI_TRO (MaVaiTro, TenVaiTro) VALUES
('VT01', N'Admin'),
('VT02', N'Quản lý chi nhánh'),
('VT03', N'Nhân viên bán hàng'),
('VT04', N'Nhân viên kho');

INSERT INTO CHI_NHANH (MaChiNhanh, TenChiNhanh, DiaChi, TrangThai) VALUES
('CN01', N'Chi nhánh Triều Khúc', N'Tân Triều, Thanh Trì, Hà Nội', N'Đang hoạt động'),
('CN02', N'Chi nhánh AEON Hà Đông', N'Dương Nội, Hà Đông, Hà Nội', N'Đang hoạt động'),
('CN03', N'Chi nhánh Trần Duy Hưng', N'Trung Hòa, Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('CN04', N'Chi nhánh Thái Hà', N'Trung Liệt, Đống Đa, Hà Nội', N'Đang hoạt động'),
('CN05', N'Chi nhánh Cầu Giấy', N'Dịch Vọng, Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('CN06', N'Chi nhánh Giải Phóng', N'Đồng Tâm, Hai Bà Trưng, Hà Nội', N'Đang hoạt động'),
('CN07', N'Chi nhánh Hồ Chí Minh', N'Quận 1, TP. HCM', N'Đang hoạt động'),
('CN08', N'Chi nhánh Đà Nẵng', N'Hải Châu, Đà Nẵng', N'Ngừng hoạt động');

INSERT INTO KHO (MaKho, TenKho, LoaiKho, MaChiNhanh, DiaChiKho, TrangThai) VALUES
('K00', N'Tổng Kho Hà Nội', N'Tổng kho', NULL, N'Bắc Từ Liêm, Hà Nội', N'Đang hoạt động'),
('K01', N'Kho Triều Khúc', N'Kho chi nhánh', 'CN01', N'Tân Triều, Thanh Trì', N'Đang hoạt động'),
('K02', N'Kho AEON Hà Đông', N'Kho chi nhánh', 'CN02', N'Dương Nội, Hà Đông', N'Đang hoạt động'),
('K03', N'Kho Trần Duy Hưng', N'Kho chi nhánh', 'CN03', N'Trung Hòa, Cầu Giấy', N'Đang hoạt động'),
('K04', N'Kho Thái Hà', N'Kho chi nhánh', 'CN04', N'Đống Đa, Hà Nội', N'Đang hoạt động'),
('K05', N'Kho Cầu Giấy', N'Kho chi nhánh', 'CN05', N'Cầu Giấy, Hà Nội', N'Đang hoạt động'),
('K06', N'Kho Giải Phóng', N'Kho chi nhánh', 'CN06', N'Hai Bà Trưng, Hà Nội', N'Đang hoạt động'),
('K07', N'Kho Quận 1 HCM', N'Kho chi nhánh', 'CN07', N'Quận 1, TP. HCM', N'Đang hoạt động');

INSERT INTO NHAN_VIEN (MaNV, HoTen, MaVaiTro, MaChiNhanh, MaKho) VALUES
('NV01', N'Nguyễn Văn A', 'VT01', NULL, NULL),
('NV02', N'Trần Thị B', 'VT02', 'CN01', NULL),
('NV03', N'Trịnh Văn C', 'VT03', 'CN01', NULL),
('NV04', N'Nguyễn Văn D', 'VT04', NULL, 'K01'),
('NV05', N'Nguyễn Văn E', 'VT04', NULL, 'K00'),
('NV06', N'Trần Văn H', 'VT02', 'CN02', NULL),
('NV07', N'Văn Thị K', 'VT03', 'CN02', NULL),
('NV08', N'Nguyễn Đình Q', 'VT04', NULL, 'K02'),
('NV09', N'Nhân viên kho Trần Duy Hưng', 'VT04', NULL, 'K03'),
('NV10', N'Quản lý chi nhánh Trần Duy Hưng', 'VT02', 'CN03', NULL);

INSERT INTO TAI_KHOAN (TenDangNhap, MatKhau, MaNV, TrangThaiHoatDong, SoLanDangNhapSai, SoLanSaiSauMoKhoa) VALUES
('admin_vana', 'hash_pass_123', 'NV01', N'Đang hoạt động', 0, 0),
('ql_thib', 'hash_pass_123', 'NV02', N'Đang hoạt động', 0, 0),
('bh_vanc', 'hash_pass_123', 'NV03', N'Đang hoạt động', 0, 0),
('kho_vand', 'hash_pass_123', 'NV04', N'Đang hoạt động', 0, 0),
('kho_vane', 'hash_pass_123', 'NV05', N'Đang hoạt động', 0, 0),
('ql_vanh', 'hash_pass_123', 'NV06', N'Đang hoạt động', 0, 0),
('bh_thik', 'hash_pass_123', 'NV07', N'Đang hoạt động', 0, 0),
('kho_dinhq', 'hash_pass_123', 'NV08', N'Đang hoạt động', 0, 0),
('kho_tdh', 'hash_pass_123', 'NV09', N'Đang hoạt động', 0, 0),
('ql_tdh', 'hash_pass_123', 'NV10', N'Đang hoạt động', 0, 0);

INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc) VALUES
('DM01', N'Cáp sạc bọc dù'),
('DM02', N'Củ sạc nhanh'),
('DM03', N'Ốp lưng điện thoại'),
('DM04', N'Kính cường lực'),
('DM05', N'Sạc dự phòng'),
('DM06', N'Giá đỡ / Tripod'),
('DM07', N'Tai nghe không dây'),
('DM08', N'Phụ kiện làm đẹp');

INSERT INTO SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh) VALUES
('SP01', N'Cáp sạc bọc dù Hoco Type-C 100W', 'DM01', N'Sợi'),
('SP02', N'Củ sạc nhanh Wekome 20W PD', 'DM02', N'Cái'),
('SP03', N'Ốp lưng trong suốt iPhone 15 Pro Max', 'DM03', N'Cái'),
('SP04', N'Kính cường lực chống nhìn trộm KingKong', 'DM04', N'Hộp'),
('SP05', N'Sạc dự phòng DViP 10000mAh', 'DM05', N'Cái'),
('SP06', N'Giá đỡ điện thoại 3 chân Tripod', 'DM06', N'Bộ'),
('SP07', N'Tai nghe Bluetooth KST 5.3', 'DM07', N'Hộp'),
('SP08', N'Cáp Lightning Hoco tự ngắt', 'DM01', N'Sợi'),
('SP09', N'Gương đèn LED trang điểm mini', 'DM08', N'Cái');

INSERT INTO LICH_SU_GIA_BAN (MaSP, NgayBatDauApDung, GiaCu, GiaMoi) VALUES
('SP01', '2026-01-01T00:00:00', 0, 150000),
('SP02', '2026-01-01T00:00:00', 0, 220000),
('SP03', '2026-01-01T00:00:00', 0, 90000),
('SP04', '2026-02-01T00:00:00', 0, 120000),
('SP05', '2026-02-01T00:00:00', 0, 350000),
('SP06', '2026-03-01T00:00:00', 0, 180000),
('SP07', '2026-03-01T00:00:00', 0, 290000),
('SP08', '2026-04-01T00:00:00', 100000, 110000),
('SP09', '2026-04-01T00:00:00', 0, 160000);

INSERT INTO TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon) VALUES
('K00', 'SP01', N'Hàng bán được', 1000),
('K00', 'SP02', N'Hàng bán được', 820),
('K00', 'SP03', N'Hàng bán được', 502),
('K00', 'SP04', N'Hàng hỏng', 15),
('K01', 'SP01', N'Hàng bán được', 149),
('K01', 'SP02', N'Hàng hỏng', 5),
('K01', 'SP03', N'Hàng bán được', 200),
('K01', 'SP04', N'Hàng hết hạn', 15),
('K01', 'SP04', N'Chờ kiểm tra', 30),
('K01', 'SP04', N'Hàng bán được', 100),
('K02', 'SP07', N'Hàng bán được', 50),
('K02', 'SP02', N'Hàng bán được', 30),
('K02', 'SP04', N'Chờ kiểm tra', 20),
('K02', 'SP04', N'Hàng bán được', 75),
('K02', 'SP05', N'Hàng bán được', 99),
('K02', 'SP05', N'Hàng hỏng', 1),
('K03', 'SP06', N'Hàng bán được', 50),
('K02', 'SP09', N'Hàng bán được', 40);

INSERT INTO KHUYEN_MAI (MaKM, TenKM, NgayBatDau, NgayKetThuc, HinhThucGiamGia) VALUES
('KM01', N'Flash Sale Mùa Hè', '2026-06-01T00:00:00', '2026-06-30T23:59:59', N'Tiền mặt'),
('KM02', N'Black Friday Phụ Kiện', '2026-11-20T00:00:00', '2026-11-30T23:59:59', N'Phần trăm'),
('KM03', N'Giảm giá Tân sinh viên', '2026-09-01T00:00:00', '2026-09-30T23:59:59', N'Tiền mặt'),
('KM04', N'Xả kho ốp lưng', '2026-12-01T00:00:00', '2026-12-31T23:59:59', N'Phần trăm'),
('KM05', N'Tuần lễ Wekome', '2026-08-01T00:00:00', '2026-08-10T23:59:59', N'Tiền mặt'),
('KM06', N'Sinh nhật Hoco', '2026-10-01T00:00:00', '2026-10-15T23:59:59', N'Phần trăm'),
('KM07', N'Tri ân khách hàng cũ', '2026-05-01T00:00:00', '2026-05-31T23:59:59', N'Tiền mặt'),
('KM08', N'Lễ hội sạc dự phòng', '2026-07-01T00:00:00', '2026-07-15T23:59:59', N'Phần trăm');

INSERT INTO CHI_TIET_KHUYEN_MAI (MaKM, MaSP, MucGiam) VALUES
('KM01', 'SP01', 20000),
('KM02', 'SP02', 10),
('KM03', 'SP05', 50000),
('KM04', 'SP03', 50),
('KM05', 'SP02', 30000),
('KM06', 'SP01', 15),
('KM07', 'SP07', 40000),
('KM08', 'SP05', 20);

INSERT INTO NHA_CUNG_CAP (MaNCC, TenNCC, SoDienThoai, DiaChi) VALUES
('NCC01', N'Công ty Hoco VN', '0901234567', N'Đống Đa, Hà Nội'),
('NCC02', N'Đại lý Wekome Store', '0987654321', N'Quận 10, TP.HCM'),
('NCC03', N'Kho Sỉ DViP Official', '0911222333', N'Thanh Trì, Hà Nội'),
('NCC04', N'Xưởng Ốp Lưng Quảng Châu', '0944555666', N'Thâm Quyến, TQ'),
('NCC05', N'Phân phối Kính KingKong', '0933777888', N'Hai Bà Trưng, Hà Nội'),
('NCC06', N'Tai Nghe KST', '0922111000', N'Cầu Giấy, Hà Nội'),
('NCC07', N'Phụ kiện Vinet', '0966444222', N'Thanh Xuân, Hà Nội'),
('NCC08', N'Tổng Kho Tripod SG', '0977888999', N'Bình Tân, TP.HCM');

INSERT INTO PHIEU_NHAP (MaPN, MaKho, MaNCC, NguoiTao, NguoiDuyet, TrangThai, TongTien) VALUES
('PN01', 'K00', 'NCC01', 'NV05', 'NV01', N'Đã xác nhận', 10000000),
('PN02', 'K00', 'NCC02', 'NV05', 'NV01', N'Đã xác nhận', 15000000),
('PN03', 'K01', 'NCC03', 'NV04', NULL, N'Chờ xác nhận', 0),
('PN04', 'K01', 'NCC04', 'NV04', 'NV02', N'Đã xác nhận', 5000000),
('PN05', 'K02', 'NCC05', 'NV08', 'NV06', N'Đã xác nhận', 4750000),
('PN06', 'K02', 'NCC06', 'NV08', NULL, N'Chờ xác nhận', 0),
('PN07', 'K00', 'NCC07', 'NV05', 'NV01', N'Đã hủy', 0),
('PN08', 'K03', 'NCC08', 'NV09', 'NV10', N'Đã xác nhận', 2000000);

INSERT INTO CHI_TIET_PHIEU_NHAP (MaPN, MaSP, SoLuongDuKien, SoLuongThucNhan, DonGiaNhap) VALUES
('PN01', 'SP01', 100, 100, 100000),
('PN02', 'SP02', 150, 150, 100000),
('PN03', 'SP05', 50, NULL, 200000),
('PN04', 'SP03', 200, 200, 25000),
('PN05', 'SP04', 100, 95, 50000),
('PN06', 'SP07', 30, NULL, 150000),
('PN07', 'SP08', 50, NULL, 40000),
('PN08', 'SP06', 40, 40, 50000);

INSERT INTO HOA_DON (MaHD, MaChiNhanh, MaNV, NgayLap, PhuongThucThanhToan, TongTien, TrangThai) VALUES
('HD01', 'CN01', 'NV03', '2026-06-15T10:00:00', N'Tiền mặt', 130000, N'Đã thanh toán'),
('HD02', 'CN01', 'NV03', '2026-11-25T14:30:00', N'Chuyển khoản thủ công', 396000, N'Đã thanh toán'),
('HD03', 'CN02', 'NV07', '2026-11-26T09:15:00', N'Tiền mặt', 90000, N'Đã thanh toán'),
('HD04', 'CN02', 'NV07', '2026-11-28T16:00:00', N'Chuyển khoản thủ công', 350000, N'Đã thanh toán'),
('HD05', 'CN01', 'NV03', '2026-12-01T11:20:00', N'Tiền mặt', 290000, N'Đã thanh toán'),
('HD06', 'CN01', 'NV03', '2026-12-03T15:45:00', N'Chuyển khoản thủ công', 180000, N'Đã thanh toán'),
('HD07', 'CN02', 'NV07', '2026-12-05T13:10:00', N'Tiền mặt', 120000, N'Đã thanh toán'),
('HD08', 'CN02', 'NV07', '2026-12-08T17:00:00', N'Chuyển khoản thủ công', 220000, N'Đã thanh toán');

INSERT INTO CT_HOA_DON (MaHD, MaSP, SoLuong, DonGia, MaKM, MucGiamGia, GiaBanSauGiam, ThanhTien) VALUES
('HD01', 'SP01', 1, 150000, 'KM01', 20000, 130000, 130000),
('HD02', 'SP02', 2, 220000, 'KM02', 22000, 198000, 396000),
('HD03', 'SP03', 1, 90000, NULL, 0, 90000, 90000),
('HD04', 'SP05', 1, 350000, NULL, 0, 350000, 350000),
('HD05', 'SP07', 1, 290000, NULL, 0, 290000, 290000),
('HD06', 'SP06', 1, 180000, NULL, 0, 180000, 180000),
('HD07', 'SP04', 1, 120000, NULL, 0, 120000, 120000),
('HD08', 'SP02', 1, 220000, NULL, 0, 220000, 220000);

INSERT INTO PHIEU_TRA_HANG (MaPTH, MaHD, MaChiNhanh, MaNV, NguoiXacNhan, TrangThai) VALUES
('PTH01', 'HD01', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH02', 'HD02', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH03', 'HD03', 'CN02', 'NV07', NULL, N'Chờ xác nhận'),
('PTH04', 'HD04', 'CN02', 'NV07', 'NV06', N'Đã xác nhận'),
('PTH05', 'HD05', 'CN01', 'NV03', 'NV02', N'Đã xác nhận'),
('PTH06', 'HD06', 'CN01', 'NV03', NULL, N'Chờ xác nhận'),
('PTH07', 'HD07', 'CN02', 'NV07', 'NV06', N'Đã xác nhận'),
('PTH08', 'HD08', 'CN02', 'NV07', 'NV06', N'Đã xác nhận');

INSERT INTO CHI_TIET_PHIEU_TRA_HANG (MaPTH, MaSP, SoLuongTra, LyDoTra, TinhTrangHang, CachXuLy, MaSPDoi, SoLuongDoi) VALUES
('PTH01', 'SP01', 1, N'Cáp sạc lỗi không nhận điện', N'Hàng hỏng', N'Đổi sản phẩm', 'SP08', 1),
('PTH02', 'SP02', 1, N'Củ sạc bị nứt vỏ', N'Hàng hỏng', N'Hủy/Loại bỏ', NULL, NULL),
('PTH03', 'SP03', 1, N'Đổi qua ốp màu khác', N'Chờ kiểm tra', N'Đổi sản phẩm', 'SP03', 1),
('PTH04', 'SP05', 1, N'Sạc dự phòng không lên pin', N'Hàng hỏng', N'Đổi sản phẩm', 'SP05', 1),
('PTH05', 'SP07', 1, N'Tai nghe rè', N'Hàng hỏng', N'Nhập lại kho', NULL, NULL),
('PTH06', 'SP06', 1, N'Tripod thiếu chân', N'Chờ kiểm tra', N'Nhập lại kho', NULL, NULL),
('PTH07', 'SP04', 1, N'Kính cường lực xước', N'Hàng hỏng', N'Đổi sản phẩm', 'SP04', 1),
('PTH08', 'SP02', 1, N'Sạc nóng', N'Hàng hỏng', N'Đổi sản phẩm', 'SP02', 1);

INSERT INTO HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, LyDo, NguoiLap, NguoiDuyet, TrangThai) VALUES
('HH01', 'K01', 'SP01', N'Hàng hỏng', 2, N'Cáp sạc đứt ngầm', 'NV04', 'NV02', N'Đã duyệt'),
('HH02', 'K01', 'SP02', N'Hàng hỏng', 1, N'Củ sạc cháy mạch', 'NV04', 'NV02', N'Đã duyệt'),
('HH03', 'K02', 'SP05', N'Hàng hỏng', 1, N'Pin phồng rộp', 'NV08', NULL, N'Chờ duyệt'),
('HH04', 'K00', 'SP04', N'Hàng hỏng', 5, N'Vỡ kính trong kho', 'NV05', 'NV01', N'Đã duyệt'),
('HH05', 'K01', 'SP07', N'Hàng hết hạn', 2, N'Lỗi pin do để quá lâu', 'NV04', 'NV02', N'Đã duyệt'),
('HH06', 'K02', 'SP08', N'Hàng hỏng', 3, N'Đứt dây', 'NV08', 'NV06', N'Đã duyệt'),
('HH07', 'K00', 'SP03', N'Hàng hỏng', 10, N'Ốp bị ố vàng', 'NV05', 'NV01', N'Đã duyệt'),
('HH08', 'K01', 'SP06', N'Hàng hỏng', 1, N'Gãy khớp nối', 'NV04', 'NV02', N'Đã duyệt');

INSERT INTO PHIEU_KIEM_KE (MaPKK, MaKho, NguoiKiemKe, NguoiDuyet, TrangThai) VALUES
('PKK01', 'K01', 'NV04', 'NV02', N'Đã phê duyệt'),
('PKK02', 'K02', 'NV08', 'NV06', N'Đã phê duyệt'),
('PKK03', 'K00', 'NV05', 'NV01', N'Đã phê duyệt'),
('PKK04', 'K01', 'NV04', NULL, N'Đang kiểm kê'),
('PKK05', 'K02', 'NV08', 'NV06', N'Đã phê duyệt'),
('PKK06', 'K00', 'NV05', 'NV01', N'Đã phê duyệt'),
('PKK07', 'K03', 'NV09', 'NV10', N'Đã phê duyệt'),
('PKK08', 'K01', 'NV04', 'NV02', N'Đã phê duyệt');

INSERT INTO CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe, NguyenNhan) VALUES
('PKK01', 'SP01', N'Hàng bán được', 150, 149, N'Thất thoát trong kho'),
('PKK02', 'SP02', N'Hàng bán được', 30, 30, N'Khớp'),
('PKK03', 'SP03', N'Hàng bán được', 502, 502, N'Khớp với tồn kho'),
('PKK04', 'SP04', N'Chờ kiểm tra', 30, NULL, NULL),
('PKK05', 'SP05', N'Hàng bán được', 100, 99, N'Mất tem mác'),
('PKK06', 'SP06', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho'),
('PKK07', 'SP07', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho'),
('PKK08', 'SP08', N'Hàng bán được', 0, 0, N'Chưa có hàng trong kho');

INSERT INTO PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, NguoiDuyet, NguoiXuat, NguoiNhan, TrangThai, NgayLap, NgayDuyet, NgayXuat, NgayNhan, NguoiXuLyChenhLech, ThoiDiemXuLyChenhLech, NoiDungXuLyChenhLech) VALUES
('PC01', 'K00', 'K01', 'NV05', 'NV01', 'NV05', 'NV04', N'Đã hoàn tất', '2026-11-01T08:00:00', '2026-11-01T10:00:00', '2026-11-02T09:00:00', '2026-11-03T14:00:00', NULL, NULL, NULL),
('PC02', 'K00', 'K02', 'NV05', 'NV01', 'NV05', 'NV08', N'Đã hoàn tất', '2026-11-01T08:30:00', '2026-11-01T11:00:00', '2026-11-02T09:30:00', '2026-11-03T15:00:00', NULL, NULL, NULL),
('PC03', 'K01', 'K02', 'NV04', 'NV02', 'NV04', NULL, N'Đang vận chuyển', '2026-11-05T08:00:00', '2026-11-05T10:00:00', '2026-11-06T09:00:00', NULL, NULL, NULL, NULL),
('PC04', 'K00', 'K01', 'NV05', 'NV01', 'NV05', 'NV04', N'Đã hoàn tất', '2026-11-10T08:00:00', '2026-11-10T10:00:00', '2026-11-11T09:00:00', '2026-11-12T14:00:00', NULL, NULL, NULL),
('PC05', 'K00', 'K01', 'NV05', NULL, NULL, NULL, N'Chờ duyệt', '2026-11-14T08:00:00', NULL, NULL, NULL, NULL, NULL, NULL),
('PC06', 'K02', 'K01', 'NV08', 'NV06', 'NV08', 'NV04', N'Chờ xử lý chênh lệch', '2026-11-15T08:00:00', '2026-11-15T10:00:00', '2026-11-16T09:00:00', '2026-11-17T14:00:00', 'NV06', '2026-11-17T16:00:00', N'Chờ đối chiếu camera xuất kho K02'),
('PC07', 'K00', 'K02', 'NV05', 'NV01', 'NV05', 'NV08', N'Đã hoàn tất', '2026-11-20T08:00:00', '2026-11-20T10:00:00', '2026-11-21T09:00:00', '2026-11-22T14:00:00', NULL, NULL, NULL),
('PC08', 'K00', 'K01', 'NV05', 'NV01', 'NV05', NULL, N'Đang vận chuyển', '2026-11-25T08:00:00', '2026-11-25T10:00:00', '2026-11-26T09:00:00', NULL, NULL, NULL, NULL);

INSERT INTO CHI_TIET_PHIEU_CHUYEN (MaPC, MaSP, SoLuongXuat, SoLuongDangVanChuyen, SoLuongNhan, SoLuongChenhLech) VALUES
('PC01', 'SP01', 50, 0, 50, 0),
('PC02', 'SP02', 30, 0, 30, 0),
('PC03', 'SP03', 20, 20, NULL, NULL),
('PC04', 'SP04', 100, 0, 100, 0),
('PC05', 'SP05', 40, NULL, NULL, NULL),
('PC06', 'SP06', 15, 0, 14, 1),
('PC07', 'SP07', 50, 0, 50, 0),
('PC08', 'SP08', 25, 25, NULL, NULL);

INSERT INTO LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien) VALUES
('K00', 'SP02', N'Nhập hàng', 700, 150, 850, N'Hàng bán được', 'PN02', 'NV05'),
('K00', 'SP02', N'Xuất chuyển kho', 850, -30, 820, N'Hàng bán được', 'PC02', 'NV05'),
('K00', 'SP01', N'Nhập hàng', 900, 100, 1000, N'Hàng bán được', 'PN01', 'NV05'),
('K01', 'SP01', N'Bán hàng', 150, -1, 149, N'Hàng bán được', 'HD01', 'NV03'),
('K01', 'SP02', N'Trả hàng', 4, 1, 5, N'Hàng hỏng', 'PTH02', 'NV03'),
('K01', 'SP03', N'Nhập hàng', 0, 200, 200, N'Hàng bán được', 'PN04', 'NV04'),
('K02', 'SP02', N'Nhận chuyển kho', 0, 30, 30, N'Hàng bán được', 'PC02', 'NV08'),
('K00', 'SP04', N'Hủy hàng', 20, -5, 15, N'Hàng hỏng', 'HH04', 'NV05');
PRINT N'02_seed_data: hoàn tất chèn dữ liệu mẫu chuẩn cho 24 bảng.';
END
ELSE
BEGIN
    PRINT N'02_seed_data: CSDL đã có dữ liệu mẫu, bỏ qua bước chèn lặp.';
END
GO

-- ============================================================================
-- PHẦN 3: KIỂM THỬ RÀNG BUỘC CẤU TRÚC (PK, UNIQUE, FILTERED INDEX, FK, CHECK)
-- ============================================================================
-- ============================================================================
-- 03_test_constraints.sql
-- Kiểm thử các ràng buộc cấu trúc: PRIMARY KEY, FOREIGN KEY, UNIQUE, INDEX, CHECK
-- Mỗi test case sử dụng TRY...CATCH và dọn sạch dữ liệu test sau khi chạy.
-- ============================================================================

USE QuanLyBanHangDaChiNhanh;
GO

PRINT N'=== BẮT ĐẦU KIỂM THỬ RÀNG BUỘC CẤU TRÚC ===';
GO

-- 1. TEST PRIMARY KEY (PK) - Trùng khóa chính
BEGIN TRY
    INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc)
    VALUES ('DM01', N'Danh mục trùng PK');
    PRINT N'[FAIL] PK_DANH_MUC: Không chặn được khóa chính trùng.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] PK_DANH_MUC: Đã chặn khóa chính trùng (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 2. TEST UNIQUE (UQ) - Trùng MaNV trong TAI_KHOAN (quan hệ 1-1)
BEGIN TRY
    INSERT INTO TAI_KHOAN (TenDangNhap, MatKhau, MaNV)
    VALUES ('test_uq', '123456', 'NV01');
    PRINT N'[FAIL] UQ_TAI_KHOAN_MaNV: Không chặn được MaNV trùng.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] UQ_TAI_KHOAN_MaNV: Đã chặn MaNV trùng (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 3. TEST UNIQUE INDEX (UX_ChiMotTongKho) - Không cho phép thêm Tổng kho thứ 2
BEGIN TRY
    INSERT INTO KHO (MaKho, TenKho, LoaiKho, MaChiNhanh)
    VALUES ('K99', N'Tổng Kho Test', N'Tổng kho', NULL);
    PRINT N'[FAIL] UX_ChiMotTongKho: Không chặn được Tổng kho thứ 2.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] UX_ChiMotTongKho: Đã chặn Tổng kho thứ 2 (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 4. TEST FOREIGN KEY (FK) - Tham chiếu đến khóa chính không tồn tại
BEGIN TRY
    INSERT INTO SAN_PHAM (MaSP, TenSP, MaDanhMuc, DonViTinh)
    VALUES ('SP_TEST_FK', N'Sản phẩm lỗi FK', 'DM_KHONG_TON_TAI', N'Cái');
    PRINT N'[FAIL] FK_SAN_PHAM_DanhMuc: Không chặn được khóa ngoại không tồn tại.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] FK_SAN_PHAM_DanhMuc: Đã chặn khóa ngoại không tồn tại (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5. TEST CHECK CONSTRAINT - Giá trị âm hoặc sai nghiệp vụ
-- 5a. CHECK SoLuongTon >= 0 trong TON_KHO
BEGIN TRY
    INSERT INTO TON_KHO (MaKho, MaSP, TrangThaiHang, SoLuongTon)
    VALUES ('K00', 'SP01', N'Hàng bán được', -10);
    PRINT N'[FAIL] CHK_TON_KHO_SoLuongTon: Không chặn được số lượng tồn âm.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_TON_KHO_SoLuongTon: Đã chặn số lượng tồn âm (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5b. CHECK KhoGui <> KhoNhan trong PHIEU_CHUYEN
BEGIN TRY
    INSERT INTO PHIEU_CHUYEN (MaPC, KhoGui, KhoNhan, NguoiLap, TrangThai)
    VALUES ('PC_TEST_KHO', 'K00', 'K00', 'NV05', N'Chờ duyệt');
    PRINT N'[FAIL] CHK_KhoGui_KhoNhan: Không chặn được chuyển kho cùng mã kho.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_KhoGui_KhoNhan: Đã chặn chuyển kho cùng mã kho (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5c. CHECK TrangThai trong HANG_HUY
BEGIN TRY
    INSERT INTO HANG_HUY (MaHH, MaKho, MaSP, TrangThaiHangGoc, SoLuong, NguoiLap, TrangThai)
    VALUES ('HH_TEST_CHK', 'K00', 'SP04', N'Hàng hỏng', 1, 'NV05', N'Trạng thái sai');
    PRINT N'[FAIL] CHK_HangHuy_TrangThai: Không chặn được trạng thái sai.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_HangHuy_TrangThai: Đã chặn trạng thái sai (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5d. CHECK SoLuongHeThong >= 0 trong CHI_TIET_KIEM_KE
BEGIN TRY
    INSERT INTO CHI_TIET_KIEM_KE (MaPKK, MaSP, TrangThaiHang, SoLuongHeThong, SoLuongThucTe)
    VALUES ('PKK01', 'SP09', N'Hàng bán được', -5, 0);
    PRINT N'[FAIL] CHK_CTKK_SoLuongHeThong: Không chặn được SoLuongHeThong âm.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_CTKK_SoLuongHeThong: Đã chặn SoLuongHeThong âm (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 5e. CHECK SoLuongTruoc + SoLuongThayDoi = SoLuongSau trong LICH_SU_BIEN_DONG_TON_KHO
BEGIN TRY
    INSERT INTO LICH_SU_BIEN_DONG_TON_KHO (MaKho, MaSP, LoaiNghiepVu, SoLuongTruoc, SoLuongThayDoi, SoLuongSau, TrangThaiHang, MaChungTu, NguoiThucHien)
    VALUES ('K00', 'SP01', N'Kiểm thử', 100, -10, 95, N'Hàng bán được', 'TEST01', 'NV05');
    PRINT N'[FAIL] CHK_LSBD_TinhToan: Không chặn được phép tính tồn kho sai.';
END TRY
BEGIN CATCH
    PRINT N'[PASS] CHK_LSBD_TinhToan: Đã chặn phép tính tồn kho sai (' + ERROR_MESSAGE() + N')';
END CATCH;
GO

-- 6. TEST INSERT HỢP LỆ VÀ DỌN SẠCH DỮ LIỆU TEST
BEGIN TRANSACTION;
    INSERT INTO DANH_MUC (MaDanhMuc, TenDanhMuc)
    VALUES ('DM_TEST_OK', N'Danh mục test hợp lệ');

    IF EXISTS (SELECT 1 FROM DANH_MUC WHERE MaDanhMuc = 'DM_TEST_OK')
        PRINT N'[PASS] INSERT hợp lệ thành công và đã dọn dữ liệu test.';
ROLLBACK TRANSACTION;
GO

PRINT N'=== HOÀN TẤT KIỂM THỬ RÀNG BUỘC CẤU TRÚC (DỮ LIỆU SẠCH) ===';
GO

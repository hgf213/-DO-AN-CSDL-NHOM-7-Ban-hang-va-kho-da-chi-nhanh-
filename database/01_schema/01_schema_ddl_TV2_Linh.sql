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
CREATE TABLE CHI_NHANH (
    MaChiNhanh VARCHAR(20) PRIMARY KEY,
    TenChiNhanh NVARCHAR(200) NOT NULL,
    DiaChi NVARCHAR(500),
    TrangThai NVARCHAR(50) NOT NULL DEFAULT N'Đang hoạt động'
        CONSTRAINT CHK_ChiNhanh_TrangThai CHECK (TrangThai IN (N'Đang hoạt động', N'Ngừng hoạt động'))
);

CREATE TABLE VAI_TRO (
    MaVaiTro VARCHAR(20) PRIMARY KEY,
    TenVaiTro NVARCHAR(100) NOT NULL
);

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
GO

-- Chặn không cho phép có bản ghi thứ 2 mang LoaiKho = N'Tổng kho'
CREATE UNIQUE NONCLUSTERED INDEX UX_ChiMotTongKho
ON KHO(LoaiKho)
WHERE LoaiKho = N'Tổng kho';
GO

-- 2. BẢNG NHÂN SỰ & TÀI KHOẢN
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

-- 3. BẢNG SẢN PHẨM, GIÁ BÁN, TỒN KHO & KHUYẾN MÃI
CREATE TABLE DANH_MUC (
    MaDanhMuc VARCHAR(20) PRIMARY KEY,
    TenDanhMuc NVARCHAR(200) NOT NULL
);

CREATE TABLE SAN_PHAM (
    MaSP VARCHAR(20) PRIMARY KEY,
    TenSP NVARCHAR(255) NOT NULL,
    MaDanhMuc VARCHAR(20) NOT NULL,
    DonViTinh NVARCHAR(50) NOT NULL,
    CONSTRAINT FK_SanPham_DanhMuc FOREIGN KEY (MaDanhMuc) REFERENCES DANH_MUC(MaDanhMuc)
);

CREATE TABLE LICH_SU_GIA_BAN (
    MaSP VARCHAR(20) NOT NULL,
    NgayBatDauApDung DATETIME2 NOT NULL,
    GiaCu DECIMAL(18,2) NOT NULL CHECK (GiaCu >= 0),
    GiaMoi DECIMAL(18,2) NOT NULL CHECK (GiaMoi >= 0),
    PRIMARY KEY (MaSP, NgayBatDauApDung),
    CONSTRAINT FK_LichSuGiaBan_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);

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

CREATE TABLE KHUYEN_MAI (
    MaKM VARCHAR(20) PRIMARY KEY,
    TenKM NVARCHAR(255) NOT NULL,
    NgayBatDau DATETIME2 NOT NULL,
    NgayKetThuc DATETIME2 NOT NULL,
    HinhThucGiamGia NVARCHAR(50) NOT NULL
        CHECK (HinhThucGiamGia IN (N'Phần trăm', N'Tiền mặt')),
    CONSTRAINT CHK_KhuyenMai_Ngay CHECK (NgayKetThuc > NgayBatDau)
);

CREATE TABLE CHI_TIET_KHUYEN_MAI (
    MaKM VARCHAR(20) NOT NULL,
    MaSP VARCHAR(20) NOT NULL,
    MucGiam DECIMAL(18,2) NOT NULL CHECK (MucGiam > 0),
    PRIMARY KEY (MaKM, MaSP),
    CONSTRAINT FK_CTKM_KhuyenMai FOREIGN KEY (MaKM) REFERENCES KHUYEN_MAI(MaKM),
    CONSTRAINT FK_CTKM_SanPham FOREIGN KEY (MaSP) REFERENCES SAN_PHAM(MaSP)
);
GO

-- 4. BẢNG NHẬP HÀNG
CREATE TABLE NHA_CUNG_CAP (
    MaNCC VARCHAR(20) PRIMARY KEY,
    TenNCC NVARCHAR(255) NOT NULL,
    SoDienThoai VARCHAR(20),
    DiaChi NVARCHAR(500)
);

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

-- 5. BẢNG BÁN HÀNG & TRẢ HÀNG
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
GO

-- 6. BẢNG HỦY HÀNG, KIỂM KÊ, CHUYỂN KHO & LỊCH SỬ BIẾN ĐỘNG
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
GO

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
GO

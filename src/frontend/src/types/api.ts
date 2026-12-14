export interface ApiResponse<T> {
  success: boolean;
  message: string;
  data: T;
}

export interface AuthUserResponse {
  tenDangNhap: string;
  maNV: string;
  hoTen: string;
  maVaiTro: string;
  tenVaiTro: string;
  maChiNhanh: string | null;
  maKho: string | null;
  trangThaiHoatDong: string;
}

export interface LoginRequest {
  tenDangNhap: string;
  matKhau: string;
}

export interface VaiTro {
  maVaiTro: string;
  tenVaiTro: string;
}

export interface ChiNhanh {
  maChiNhanh: string;
  tenChiNhanh: string;
  diaChi?: string | null;
  trangThai?: string | null;
}

export interface Kho {
  MaKho: string;
  TenKho: string;
  LoaiKho: string;
  MaChiNhanh: string | null;
  DiaChiKho?: string | null;
  TrangThai?: string | null;
}

export interface WarehouseRequest {
  maKho: string;
  tenKho: string;
  loaiKho: string;
  maChiNhanh?: string | null;
  diaChiKho?: string | null;
  trangThai?: string | null;
}

export interface NhanVien {
  maNV: string;
  hoTen: string;
  vaiTro?: VaiTro | null;
  chiNhanh?: ChiNhanh | null;
  kho?: { maKho: string; tenKho?: string; loaiKho?: string } | null;
}

export interface NhanVienRequest {
  maNV: string;
  hoTen: string;
  maVaiTro: string;
  maChiNhanh?: string | null;
  maKho?: string | null;
}

export interface TaiKhoanRequest {
  tenDangNhap: string;
  matKhau?: string;
  maNV: string;
  trangThaiHoatDong?: string;
}

export interface DanhMuc {
  maDanhMuc: string;
  tenDanhMuc: string;
}

export interface SanPham {
  maSP: string;
  tenSP: string;
  maDanhMuc: string;
  donViTinh?: string | null;
}

export interface LichSuGiaBan {
  MaSP: string;
  NgayBatDauApDung: string;
  GiaCu?: number | null;
  GiaMoi: number;
  TenSP?: string;
}

export interface KhuyenMai {
  MaKM: string;
  TenKM: string;
  NgayBatDau: string;
  NgayKetThuc: string;
  HinhThucGiamGia: string;
  chiTiet?: Array<{
    MaKM?: string;
    MaSP: string;
    MucGiam: number;
  }>;
}

export interface KhachHang {
  maKH: string;
  hoTen: string;
  soDienThoai?: string | null;
  email?: string | null;
  diaChi?: string | null;
}

export interface NhaCungCap {
  maNCC: string;
  tenNCC: string;
  soDienThoai?: string | null;
  diaChi?: string | null;
  trangThai: string;
}

export interface TonKho {
  MaKho: string;
  MaSP: string;
  TrangThaiHang: string;
  SoLuongTon: number;
  NgayCapNhat?: string;
}

export interface HoaDon {
  MaHD: string;
  MaChiNhanh: string;
  MaNV: string;
  NgayLap?: string;
  NgayThanhToan?: string | null;
  PhuongThucThanhToan: string;
  TongTien: number;
  TrangThai: string;
  MaKH?: string | null;
  chiTiet?: Array<{
    MaHD?: string;
    MaSP: string;
    SoLuong: number;
    DonGia?: number;
    MaKM?: string | null;
    MucGiamGia?: number;
    GiaBanSauGiam?: number;
    ThanhTien?: number;
  }>;
}

export interface CreateInvoiceRequest {
  maHD: string;
  maChiNhanh?: string;
  maKH?: string | null;
  phuongThucThanhToan: string;
  chiTiet: Array<{
    maSP: string;
    soLuong: number;
    maKM?: string | null;
  }>;
}

export interface PhieuNhap {
  MaPN: string;
  MaKho: string;
  MaNCC: string;
  NgayTao?: string;
  NguoiTao?: string;
  NguoiDuyet?: string | null;
  NguoiNhan?: string | null;
  ThoiDiemNhan?: string | null;
  TrangThai: string;
  TongTien?: number | null;
  LyDoTuChoi?: string | null;
  chiTiet?: Array<{
    MaPN?: string;
    MaSP: string;
    SoLuongDuKien: number;
    SoLuongThucNhan?: number | null;
    SoLuongHangBanDuoc?: number | null;
    SoLuongHangHong?: number | null;
    SoLuongChoKiemTra?: number | null;
    DonGiaNhap: number;
  }>;
}

export interface PhieuChuyen {
  MaPC: string;
  KhoGui: string;
  KhoNhan: string;
  NguoiLap?: string;
  NguoiDuyet?: string | null;
  NguoiXuat?: string | null;
  NguoiNhan?: string | null;
  TrangThai: string;
  NgayLap?: string;
  NgayDuyet?: string | null;
  NgayXuat?: string | null;
  NgayNhan?: string | null;
  NoiDungXuLyChenhLech?: string | null;
  LyDoTuChoi?: string | null;
  chiTiet?: Array<{
    MaPC?: string;
    MaSP: string;
    SoLuongXuat: number;
    SoLuongDangVanChuyen?: number | null;
    SoLuongNhan?: number | null;
    SoLuongChenhLech?: number | null;
  }>;
}

export interface PhieuTraHang {
  MaPTH: string;
  MaHD: string;
  MaChiNhanh: string;
  MaNV: string;
  NguoiXacNhan?: string | null;
  NgayTra?: string;
  TrangThai: string;
  TongTienHoan?: number;
  daHoanTatDoiHang?: boolean;
  LyDoTuChoi?: string | null;
  chiTiet?: Array<{
    MaPTH?: string;
    MaSP: string;
    SoLuongTra: number;
    LyDoTra?: string;
    TinhTrangHang: string;
    CachXuLy: string;
    MaSPDoi?: string | null;
    SoLuongDoi?: number | null;
  }>;
}

export interface PhieuKiemKe {
  MaPKK: string;
  MaKho: string;
  NgayKiemKe?: string;
  NguoiLap?: string | null;
  NguoiKiemKe?: string | null;
  NguoiDuyet?: string | null;
  TrangThai: string;
  LyDoTuChoi?: string | null;
  chiTiet?: Array<{
    MaPKK?: string;
    MaSP: string;
    TrangThaiHang: string;
    SoLuongHeThong?: number;
    SoLuongThucTe?: number | null;
    ChenhLech?: number | null;
    NguyenNhan?: string | null;
  }>;
}

export interface HangHuy {
  MaHH: string;
  MaKho: string;
  MaSP: string;
  TrangThaiHangGoc: string;
  SoLuong: number;
  LyDo?: string;
  NgayHuy?: string;
  NguoiLap?: string;
  NguoiDuyet?: string | null;
  TrangThai: string;
  LyDoTuChoi?: string | null;
}

export interface BienDongTonKho {
  MaBD: number;
  MaKho: string;
  MaSP: string;
  LoaiNghiepVu: string;
  SoLuongTruoc: number;
  SoLuongThayDoi: number;
  SoLuongSau: number;
  TrangThaiHang: string;
  MaChungTu: string;
  ThoiGian: string;
  NguoiThucHien: string;
}

export interface DoanhThuRow {
  Ngay: string;
  Ky: string;
  MaChiNhanh: string;
  TenChiNhanh: string;
  SoHoaDon: number;
  DoanhThu: number;
  TongGiamGia: number;
  DoanhThuTruocGiam: number;
  TienHoan: number;
  DoanhThuThuan: number;
}

export interface BestSellerRow {
  MaSP: string;
  TenSP: string;
  SoLuongBan: number;
  SoLuongTra: number;
  SoLuongBanThuan: number;
  DoanhThu: number;
}

export interface NhapXuatTonRow {
  MaKho: string;
  TenKho: string;
  MaChiNhanh: string | null;
  MaSP: string;
  TenSP: string;
  NhapMua: number;
  NhapChuyen: number;
  NhapTraHang: number;
  NhapKiemKe: number;
  TongNhap: number;
  XuatBan: number;
  XuatChuyen: number;
  XuatDoiHang: number;
  XuatKiemKe: number;
  XuatHangHuy: number;
  TongXuat: number;
  TonHangBanDuoc: number;
  TonHangHong: number;
  TonHangHetHan: number;
  TonChoKiemTra: number;
  TonHienTai: number;
  DangVanChuyen: number;
}

export interface ChiNhanhSummaryRow {
  MaChiNhanh: string;
  TenChiNhanh: string;
  SoHoaDon: number;
  SoLuongBan: number;
  DoanhThu: number;
  TongGiamGia: number;
  DoanhThuTruocGiam: number;
  TienHoan: number;
  DoanhThuThuan: number;
}

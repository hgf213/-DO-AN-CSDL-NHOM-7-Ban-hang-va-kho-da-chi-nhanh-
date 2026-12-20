import { apiRequest } from "./apiClient";
import type {
  AuthUserResponse,
  BestSellerRow,
  BienDongTonKho,
  ChiNhanh,
  ChiNhanhSummaryRow,
  CreateInvoiceRequest,
  DanhMuc,
  DoanhThuRow,
  HangHuy,
  HoaDon,
  KhachHang,
  Kho,
  KhuyenMai,
  LichSuGiaBan,
  LoginRequest,
  NhaCungCap,
  NhanVien,
  NhanVienRequest,
  NhapXuatTonRow,
  PhieuChuyen,
  PhieuKiemKe,
  PhieuNhap,
  PhieuTraHang,
  SanPham,
  TaiKhoanRequest,
  TonKho,
  VaiTro,
  WarehouseRequest,
} from "@/types/api";

function buildQuery(params?: Record<string, string | number | undefined | null>) {
  if (!params) return "";
  const qs = new URLSearchParams();
  for (const [key, val] of Object.entries(params)) {
    if (val !== undefined && val !== null && String(val).trim() !== "") {
      qs.set(key, String(val).trim());
    }
  }
  const str = qs.toString();
  return str ? `?${str}` : "";
}

export const authApi = {
  login: (data: LoginRequest) =>
    apiRequest<AuthUserResponse>("/api/auth/login", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  logout: () =>
    apiRequest<void>("/api/auth/logout", {
      method: "POST",
    }),
  getVaiTro: () => apiRequest<VaiTro[]>("/api/auth/vai-tro"),
  getNhanVien: () => apiRequest<NhanVien[]>("/api/auth/nhan-vien"),
  getTaiKhoan: () => apiRequest<AuthUserResponse[]>("/api/auth/tai-khoan"),
  createTaiKhoan: (data: TaiKhoanRequest) =>
    apiRequest<AuthUserResponse>("/api/auth/tai-khoan", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  updateTaiKhoan: (tenDangNhap: string, data: TaiKhoanRequest) =>
    apiRequest<AuthUserResponse>(
      `/api/auth/tai-khoan/${encodeURIComponent(tenDangNhap)}`,
      {
        method: "PUT",
        body: JSON.stringify(data),
      }
    ),
  deleteTaiKhoan: (tenDangNhap: string) =>
    apiRequest<void>(`/api/auth/tai-khoan/${encodeURIComponent(tenDangNhap)}`, {
      method: "DELETE",
    }),
};

export const nhanVienApi = {
  getAll: () => apiRequest<NhanVien[]>("/api/nhan-vien"),
  create: (data: NhanVienRequest) =>
    apiRequest<NhanVien>("/api/nhan-vien", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (maNV: string, data: NhanVienRequest) =>
    apiRequest<NhanVien>(`/api/nhan-vien/${encodeURIComponent(maNV)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (maNV: string) =>
    apiRequest<void>(`/api/nhan-vien/${encodeURIComponent(maNV)}`, {
      method: "DELETE",
    }),
};

export const chiNhanhApi = {
  getAll: () => apiRequest<ChiNhanh[]>("/api/chi-nhanh"),
  getById: (id: string) =>
    apiRequest<ChiNhanh>(`/api/chi-nhanh/${encodeURIComponent(id)}`),
  create: (data: Partial<ChiNhanh>) =>
    apiRequest<ChiNhanh>("/api/chi-nhanh", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: Partial<ChiNhanh>) =>
    apiRequest<ChiNhanh>(`/api/chi-nhanh/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/chi-nhanh/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
};

export const khoApi = {
  getAll: (trangThai?: string) =>
    apiRequest<Kho[]>(`/api/kho${buildQuery({ trangThai })}`),
  getById: (id: string) =>
    apiRequest<Kho>(`/api/kho/${encodeURIComponent(id)}`),
  create: (data: WarehouseRequest) =>
    apiRequest<Kho>("/api/kho", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: WarehouseRequest) =>
    apiRequest<Kho>(`/api/kho/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/kho/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
};

export const danhMucApi = {
  getAll: (keyword?: string) =>
    apiRequest<DanhMuc[]>(`/api/danh-muc${buildQuery({ keyword })}`),
  create: (data: Partial<DanhMuc>) =>
    apiRequest<DanhMuc>("/api/danh-muc", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: Partial<DanhMuc>) =>
    apiRequest<DanhMuc>(`/api/danh-muc/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/danh-muc/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
};

export const sanPhamApi = {
  getAll: (params?: { keyword?: string; maDanhMuc?: string; donViTinh?: string }) =>
    apiRequest<SanPham[]>(`/api/san-pham${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<SanPham>(`/api/san-pham/${encodeURIComponent(id)}`),
  create: (data: Partial<SanPham>) =>
    apiRequest<SanPham>("/api/san-pham", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: Partial<SanPham>) =>
    apiRequest<SanPham>(`/api/san-pham/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/san-pham/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
};

export const giaBanApi = {
  getAll: (params?: { maSP?: string; tuNgay?: string; denNgay?: string }) =>
    apiRequest<LichSuGiaBan[]>(`/api/lich-su-gia-ban${buildQuery(params)}`),
  getByProduct: (maSP: string) =>
    apiRequest<LichSuGiaBan[]>(
      `/api/lich-su-gia-ban/san-pham/${encodeURIComponent(maSP)}`
    ),
  create: (data: { maSP: string; ngayBatDauApDung?: string; giaMoi: number }) =>
    apiRequest<LichSuGiaBan>("/api/lich-su-gia-ban", {
      method: "POST",
      body: JSON.stringify(data),
    }),
};

export const khuyenMaiApi = {
  getAll: (keyword?: string) =>
    apiRequest<KhuyenMai[]>(`/api/khuyen-mai${buildQuery({ keyword })}`),
  getById: (id: string) =>
    apiRequest<KhuyenMai>(`/api/khuyen-mai/${encodeURIComponent(id)}`),
};

export const khachHangApi = {
  getAll: (keyword?: string) =>
    apiRequest<KhachHang[]>(`/api/khach-hang${buildQuery({ keyword })}`),
  create: (data: Partial<KhachHang>) =>
    apiRequest<KhachHang>("/api/khach-hang", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: Partial<KhachHang>) =>
    apiRequest<KhachHang>(`/api/khach-hang/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/khach-hang/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
};

export const nhaCungCapApi = {
  getAll: (keyword?: string) =>
    apiRequest<NhaCungCap[]>(`/api/nha-cung-cap${buildQuery({ keyword })}`),
  create: (data: Partial<NhaCungCap>) =>
    apiRequest<NhaCungCap>("/api/nha-cung-cap", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  update: (id: string, data: Partial<NhaCungCap>) =>
    apiRequest<NhaCungCap>(`/api/nha-cung-cap/${encodeURIComponent(id)}`, {
      method: "PUT",
      body: JSON.stringify(data),
    }),
  delete: (id: string) =>
    apiRequest<void>(`/api/nha-cung-cap/${encodeURIComponent(id)}`, {
      method: "DELETE",
    }),
  deactivate: (id: string) =>
    apiRequest<void>(
      `/api/nha-cung-cap/${encodeURIComponent(id)}/ngung-hoat-dong`,
      { method: "POST" }
    ),
};

export const tonKhoApi = {
  getAll: (params?: { maKho?: string; maSP?: string; trangThaiHang?: string }) =>
    apiRequest<TonKho[]>(`/api/ton-kho${buildQuery(params)}`),
};

export const bienDongTonKhoApi = {
  getAll: (params?: {
    maKho?: string;
    maSP?: string;
    loaiNghiepVu?: string;
    tuNgay?: string;
    denNgay?: string;
    limit?: number;
  }) => apiRequest<BienDongTonKho[]>(`/api/lich-su-bien-dong-ton-kho${buildQuery(params)}`),
};

export const hoaDonApi = {
  getAll: (params?: {
    maHD?: string;
    maChiNhanh?: string;
    maKH?: string;
    trangThai?: string;
    tuNgay?: string;
    denNgay?: string;
  }) => apiRequest<HoaDon[]>(`/api/hoa-don${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<HoaDon>(`/api/hoa-don/${encodeURIComponent(id)}`),
  create: (data: CreateInvoiceRequest) =>
    apiRequest<HoaDon>("/api/hoa-don", {
      method: "POST",
      body: JSON.stringify(data),
    }),
};

export const phieuNhapApi = {
  getAll: (params?: { maKho?: string; maNCC?: string; trangThai?: string }) =>
    apiRequest<PhieuNhap[]>(`/api/phieu-nhap${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<PhieuNhap>(`/api/phieu-nhap/${encodeURIComponent(id)}`),
  create: (data: {
    maPN: string;
    maKho: string;
    maNCC: string;
    chiTiet: Array<{ maSP: string; soLuongDuKien: number; donGiaNhap: number }>;
  }) =>
    apiRequest<PhieuNhap>("/api/phieu-nhap", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  thucNhan: (
    id: string,
    data: {
      chiTiet: Array<{
        maSP: string;
        soLuongThucNhan?: number;
        soLuongHangBanDuoc?: number;
        soLuongHangHong?: number;
        soLuongChoKiemTra?: number;
      }>;
    }
  ) =>
    apiRequest<PhieuNhap>(`/api/phieu-nhap/${encodeURIComponent(id)}/thuc-nhan`, {
      method: "POST",
      body: JSON.stringify(data),
    }),
  pheDuyet: (id: string) =>
    apiRequest<PhieuNhap>(`/api/phieu-nhap/${encodeURIComponent(id)}/phe-duyet`, {
      method: "POST",
    }),
  tuChoi: (id: string, lyDo: string) =>
    apiRequest<PhieuNhap>(`/api/phieu-nhap/${encodeURIComponent(id)}/tu-choi`, {
      method: "POST",
      body: JSON.stringify({ lyDo }),
    }),
  huy: (id: string) =>
    apiRequest<PhieuNhap>(`/api/phieu-nhap/${encodeURIComponent(id)}/huy`, {
      method: "POST",
    }),
};

export const phieuChuyenApi = {
  getAll: (params?: { kho?: string; trangThai?: string }) =>
    apiRequest<PhieuChuyen[]>(`/api/phieu-chuyen${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<PhieuChuyen>(`/api/phieu-chuyen/${encodeURIComponent(id)}`),
  getHistory: (id: string) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/phieu-chuyen/${encodeURIComponent(id)}/lich-su`
    ),
  create: (data: {
    maPC: string;
    khoGui: string;
    khoNhan: string;
    chiTiet: Array<{ maSP: string; soLuongXuat: number }>;
  }) =>
    apiRequest<PhieuChuyen>("/api/phieu-chuyen", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  duyet: (id: string) =>
    apiRequest<PhieuChuyen>(`/api/phieu-chuyen/${encodeURIComponent(id)}/duyet`, {
      method: "POST",
    }),
  xacNhanXuat: (
    id: string,
    data: { chiTiet: Array<{ maSP: string; soLuongThucXuat: number }> }
  ) =>
    apiRequest<PhieuChuyen>(
      `/api/phieu-chuyen/${encodeURIComponent(id)}/xac-nhan-xuat`,
      {
        method: "POST",
        body: JSON.stringify(data),
      }
    ),
  xacNhanNhan: (
    id: string,
    data: {
      chiTiet: Array<{ maSP: string; soLuongNhan: number }>;
      ketThucNhan?: boolean;
    }
  ) =>
    apiRequest<PhieuChuyen>(
      `/api/phieu-chuyen/${encodeURIComponent(id)}/xac-nhan-nhan`,
      {
        method: "POST",
        body: JSON.stringify(data),
      }
    ),
  xuLyChenhLech: (id: string, noiDung: string) =>
    apiRequest<PhieuChuyen>(
      `/api/phieu-chuyen/${encodeURIComponent(id)}/xu-ly-chenh-lech`,
      {
        method: "POST",
        body: JSON.stringify({ noiDung }),
      }
    ),
  tuChoi: (id: string, lyDo: string) =>
    apiRequest<PhieuChuyen>(`/api/phieu-chuyen/${encodeURIComponent(id)}/tu-choi`, {
      method: "POST",
      body: JSON.stringify({ lyDo }),
    }),
  huy: (id: string) =>
    apiRequest<PhieuChuyen>(`/api/phieu-chuyen/${encodeURIComponent(id)}/huy`, {
      method: "POST",
    }),
};

export const phieuTraHangApi = {
  getAll: (params?: { maHD?: string; maChiNhanh?: string; trangThai?: string }) =>
    apiRequest<PhieuTraHang[]>(`/api/phieu-tra-hang${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<PhieuTraHang>(`/api/phieu-tra-hang/${encodeURIComponent(id)}`),
  create: (data: {
    maPTH: string;
    maHD: string;
    chiTiet: Array<{
      maSP: string;
      soLuongTra: number;
      lyDoTra: string;
      tinhTrangHang: string;
      cachXuLy: string;
      maSPDoi: string;
      soLuongDoi: number;
    }>;
  }) =>
    apiRequest<PhieuTraHang>("/api/phieu-tra-hang", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  xacNhan: (id: string) =>
    apiRequest<PhieuTraHang>(
      `/api/phieu-tra-hang/${encodeURIComponent(id)}/xac-nhan`,
      { method: "POST" }
    ),
  hoanTat: (id: string) =>
    apiRequest<PhieuTraHang>(
      `/api/phieu-tra-hang/${encodeURIComponent(id)}/hoan-tat`,
      { method: "POST" }
    ),
  tuChoi: (id: string, lyDo: string) =>
    apiRequest<PhieuTraHang>(
      `/api/phieu-tra-hang/${encodeURIComponent(id)}/tu-choi`,
      {
        method: "POST",
        body: JSON.stringify({ lyDo }),
      }
    ),
  huy: (id: string) =>
    apiRequest<PhieuTraHang>(`/api/phieu-tra-hang/${encodeURIComponent(id)}/huy`, {
      method: "POST",
    }),
};

export const phieuKiemKeApi = {
  getAll: (params?: { maKho?: string; trangThai?: string }) =>
    apiRequest<PhieuKiemKe[]>(`/api/phieu-kiem-ke${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<PhieuKiemKe>(`/api/phieu-kiem-ke/${encodeURIComponent(id)}`),
  create: (data: {
    maPKK: string;
    maKho: string;
    chiTiet: Array<{ maSP: string; trangThaiHang: string }>;
  }) =>
    apiRequest<PhieuKiemKe>("/api/phieu-kiem-ke", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  ghiNhan: (
    id: string,
    data: {
      chiTiet: Array<{
        maSP: string;
        trangThaiHang: string;
        soLuongThucTe: number;
        nguyenNhan?: string;
      }>;
    }
  ) =>
    apiRequest<PhieuKiemKe>(
      `/api/phieu-kiem-ke/${encodeURIComponent(id)}/ghi-nhan`,
      {
        method: "POST",
        body: JSON.stringify(data),
      }
    ),
  pheDuyet: (id: string) =>
    apiRequest<PhieuKiemKe>(
      `/api/phieu-kiem-ke/${encodeURIComponent(id)}/phe-duyet`,
      { method: "POST" }
    ),
  tuChoi: (id: string, lyDo: string) =>
    apiRequest<PhieuKiemKe>(
      `/api/phieu-kiem-ke/${encodeURIComponent(id)}/tu-choi`,
      {
        method: "POST",
        body: JSON.stringify({ lyDo }),
      }
    ),
  huy: (id: string) =>
    apiRequest<PhieuKiemKe>(`/api/phieu-kiem-ke/${encodeURIComponent(id)}/huy`, {
      method: "POST",
    }),
};

export const hangHuyApi = {
  getAll: (params?: { maKho?: string; trangThai?: string }) =>
    apiRequest<HangHuy[]>(`/api/hang-huy${buildQuery(params)}`),
  getById: (id: string) =>
    apiRequest<HangHuy>(`/api/hang-huy/${encodeURIComponent(id)}`),
  create: (data: {
    maHH: string;
    maKho: string;
    maSP: string;
    trangThaiHangGoc: string;
    soLuong: number;
    lyDo: string;
  }) =>
    apiRequest<HangHuy>("/api/hang-huy", {
      method: "POST",
      body: JSON.stringify(data),
    }),
  pheDuyet: (id: string) =>
    apiRequest<HangHuy>(`/api/hang-huy/${encodeURIComponent(id)}/phe-duyet`, {
      method: "POST",
    }),
  tuChoi: (id: string, lyDo: string) =>
    apiRequest<HangHuy>(`/api/hang-huy/${encodeURIComponent(id)}/tu-choi`, {
      method: "POST",
      body: JSON.stringify({ lyDo }),
    }),
  huy: (id: string) =>
    apiRequest<HangHuy>(`/api/hang-huy/${encodeURIComponent(id)}/huy`, {
      method: "POST",
    }),
};

export const thongKeApi = {
  doanhThu: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maChiNhanh?: string;
    nhomTheo?: "ngay" | "thang" | "nam";
  }) => apiRequest<DoanhThuRow[]>(`/api/thong-ke/doanh-thu${buildQuery(params)}`),
  sanPhamBanChay: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maChiNhanh?: string;
    limit?: number;
  }) =>
    apiRequest<BestSellerRow[]>(
      `/api/thong-ke/san-pham-ban-chay${buildQuery(params)}`
    ),
  nhapXuatTon: (params?: { tuNgay?: string; denNgay?: string; maKho?: string }) =>
    apiRequest<NhapXuatTonRow[]>(
      `/api/thong-ke/nhap-xuat-ton${buildQuery(params)}`
    ),
  nhapHang: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maChiNhanh?: string;
    maKho?: string;
    maNCC?: string;
    maSP?: string;
  }) =>
    apiRequest<{
      tongHop: {
        TongSoPhieu: number;
        TongThucNhan: number;
        TongGiaTriNhap: number;
      };
      theoNhaCungCap: Array<Record<string, unknown>>;
      theoSanPham: Array<Record<string, unknown>>;
      theoKho: Array<Record<string, unknown>>;
    }>(`/api/thong-ke/nhap-hang${buildQuery(params)}`),
  chiNhanh: (params?: { tuNgay?: string; denNgay?: string; maChiNhanh?: string }) =>
    apiRequest<ChiNhanhSummaryRow[]>(
      `/api/thong-ke/chi-nhanh${buildQuery(params)}`
    ),
  canhBaoTonKho: (params?: { maKho?: string }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/canh-bao-ton-kho${buildQuery(params)}`
    ),
  tonKhoSp: (params?: { maKho?: string; maSP?: string }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/ton-kho-sp${buildQuery(params)}`
    ),
  viewSanPhamBanChay: (params?: { limit?: number }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/view/san-pham-ban-chay${buildQuery(params)}`
    ),
  spDoanhThuChiNhanh: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maChiNhanh?: string;
  }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/sp/doanh-thu-chi-nhanh${buildQuery(params)}`
    ),
  spSanPhamBanChay: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maChiNhanh?: string;
    limit?: number;
  }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/sp/san-pham-ban-chay${buildQuery(params)}`
    ),
  spNhapXuatTon: (params?: {
    tuNgay?: string;
    denNgay?: string;
    maKho?: string;
    maSP?: string;
  }) =>
    apiRequest<Array<Record<string, unknown>>>(
      `/api/thong-ke/sp/nhap-xuat-ton${buildQuery(params)}`
    ),
};

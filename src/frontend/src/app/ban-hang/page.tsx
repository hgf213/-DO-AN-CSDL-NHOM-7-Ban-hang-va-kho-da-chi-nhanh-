"use client";

import React, { useCallback, useDeferredValue, useEffect, useMemo, useState } from "react";
import {
  Search,
  ShoppingCart,
  Plus,
  Minus,
  Trash2,
  CreditCard,
  Banknote,
  Receipt,
  CheckCircle2,
  Eye,
  Tag,
  Package,
} from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import {
  chiNhanhApi,
  danhMucApi,
  giaBanApi,
  hoaDonApi,
  khachHangApi,
  khoApi,
  khuyenMaiApi,
  sanPhamApi,
  tonKhoApi,
} from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDate, formatDateTime, formatNumber, formatVnd, generateDocCode } from "@/utils/format";
import type {
  ChiNhanh,
  DanhMuc,
  HoaDon,
  KhachHang,
  Kho,
  KhuyenMai,
  LichSuGiaBan,
  SanPham,
  TonKho,
} from "@/types/api";

interface CartLine {
  maSP: string;
  tenSP: string;
  donGia: number;
  mucGiam: number;
  maKM?: string | null;
  tenKM?: string | null;
  soLuong: number;
  tonKhaDung: number;
}

/** Matches backend SQL check: GETDATE() >= NgayBatDau AND GETDATE() < DATEADD(day, 1, CONVERT(date, NgayKetThuc)). */
function getPromoStatus(km: KhuyenMai, nowMs: number): "active" | "upcoming" | "expired" {
  if (nowMs <= 0) return "active";
  const start = new Date(km.NgayBatDau).getTime();
  if (!Number.isNaN(start) && start > nowMs) return "upcoming";
  const endDate = new Date(km.NgayKetThuc);
  if (!Number.isNaN(endDate.getTime())) {
    const nextDayStart = new Date(
      endDate.getFullYear(),
      endDate.getMonth(),
      endDate.getDate() + 1
    ).getTime();
    if (nowMs >= nextDayStart) return "expired";
  }
  return "active";
}

export default function BanHangPage() {
  const { user, hasRole } = useAuth();
  const { showToast } = useToast();
  const canSell = hasRole("VT03");

  const [tab, setTab] = useState<"pos" | "history">(canSell ? "pos" : "history");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [loadedAt, setLoadedAt] = useState<number>(0);

  const [products, setProducts] = useState<SanPham[]>([]);
  const [categories, setCategories] = useState<DanhMuc[]>([]);
  const [prices, setPrices] = useState<LichSuGiaBan[]>([]);
  const [promotions, setPromotions] = useState<KhuyenMai[]>([]);
  const [stock, setStock] = useState<TonKho[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [branches, setBranches] = useState<ChiNhanh[]>([]);
  const [customers, setCustomers] = useState<KhachHang[]>([]);
  const [invoices, setInvoices] = useState<HoaDon[]>([]);

  const [searchTerm, setSearchTerm] = useState("");
  const deferredSearch = useDeferredValue(searchTerm);
  const [selectedCategory, setSelectedCategory] = useState("");

  const [cart, setCart] = useState<CartLine[]>([]);
  const [maKH, setMaKH] = useState("");
  const [phuongThuc, setPhuongThuc] = useState<"Tiền mặt" | "Chuyển khoản thủ công">("Tiền mặt");
  const [submitting, setSubmitting] = useState(false);

  const [detailInvoice, setDetailInvoice] = useState<HoaDon | null>(null);
  const [promoModalOpen, setPromoModalOpen] = useState(false);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [sp, dm, gb, km, tk, khList, hdList, cnList, kList] = await Promise.all([
        sanPhamApi.getAll(),
        danhMucApi.getAll(),
        giaBanApi.getAll().catch(() => [] as LichSuGiaBan[]),
        khuyenMaiApi.getAll().catch(() => [] as KhuyenMai[]),
        tonKhoApi.getAll({ trangThaiHang: "Hàng bán được" }).catch(() => [] as TonKho[]),
        khachHangApi.getAll().catch(() => [] as KhachHang[]),
        hoaDonApi.getAll().catch(() => [] as HoaDon[]),
        chiNhanhApi.getAll().catch(() => [] as ChiNhanh[]),
        khoApi.getAll().catch(() => [] as Kho[]),
      ]);
      const kmWithItems = await Promise.all(
        km.map((item) => khuyenMaiApi.getById(item.MaKM).catch(() => item))
      );
      setProducts(sp);
      setCategories(dm);
      setPrices(gb);
      setPromotions(kmWithItems);
      setStock(tk);
      setCustomers(khList);
      setInvoices(hdList);
      setBranches(cnList);
      setWarehouses(kList);
      setLoadedAt(Date.now());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Không thể tải dữ liệu bán hàng");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    const id = setTimeout(() => {
      void loadData();
    }, 0);
    return () => clearTimeout(id);
  }, [loadData]);

  // Determine branch warehouse for stock display
  const branchWarehouseId = useMemo(() => {
    if (user?.maKho) return user.maKho;
    if (user?.maChiNhanh) {
      const found = warehouses.find((w) => w.MaChiNhanh === user.maChiNhanh);
      return found?.MaKho || null;
    }
    return null;
  }, [user, warehouses]);

  const latestPriceByProduct = useMemo(() => {
    const map = new Map<string, number>();
    const sorted = [...prices].sort((a, b) =>
      String(b.NgayBatDauApDung).localeCompare(String(a.NgayBatDauApDung))
    );
    for (const row of sorted) {
      if (!map.has(row.MaSP)) {
        const dt = new Date(row.NgayBatDauApDung).getTime();
        if (Number.isNaN(dt) || loadedAt === 0 || dt <= loadedAt) {
          map.set(row.MaSP, Number(row.GiaMoi || 0));
        }
      }
    }
    return map;
  }, [prices, loadedAt]);

  const stockByProduct = useMemo(() => {
    const map = new Map<string, number>();
    for (const s of stock) {
      if (branchWarehouseId && s.MaKho !== branchWarehouseId) continue;
      map.set(s.MaSP, (map.get(s.MaSP) || 0) + Number(s.SoLuongTon || 0));
    }
    return map;
  }, [stock, branchWarehouseId]);

  const bestPromoByProduct = useMemo(() => {
    const map = new Map<string, { maKM: string; tenKM: string; mucGiam: number }>();
    for (const km of promotions) {
      if (getPromoStatus(km, loadedAt) !== "active") continue;
      for (const ct of km.chiTiet || []) {
        const price = latestPriceByProduct.get(ct.MaSP) || 0;
        const discount =
          km.HinhThucGiamGia === "Phần trăm"
            ? Math.round((price * Number(ct.MucGiam || 0)) / 100)
            : Number(ct.MucGiam || 0);
        const current = map.get(ct.MaSP);
        if (!current || discount > current.mucGiam) {
          map.set(ct.MaSP, { maKM: km.MaKM, tenKM: km.TenKM, mucGiam: discount });
        }
      }
    }
    return map;
  }, [promotions, latestPriceByProduct, loadedAt]);

  const productNameById = useMemo(() => {
    const map = new Map<string, string>();
    for (const p of products) {
      map.set(p.maSP, p.tenSP);
    }
    return map;
  }, [products]);

  const activePromoIds = useMemo(() => {
    const set = new Set<string>();
    for (const km of promotions) {
      if (getPromoStatus(km, loadedAt) === "active") {
        set.add(km.MaKM);
      }
    }
    return set;
  }, [promotions, loadedAt]);

  const catalogCards = useMemo(() => {
    const q = deferredSearch.trim().toLowerCase();
    return products
      .filter((p) => {
        if (selectedCategory && p.maDanhMuc !== selectedCategory) return false;
        if (!q) return true;
        return (
          p.maSP.toLowerCase().includes(q) ||
          p.tenSP.toLowerCase().includes(q)
        );
      })
      .map((p) => {
        const donGia = latestPriceByProduct.get(p.maSP) || 0;
        const tonKhaDung = stockByProduct.get(p.maSP) || 0;
        const promo = bestPromoByProduct.get(p.maSP);
        return {
          ...p,
          donGia,
          tonKhaDung,
          promo,
        };
      });
  }, [products, deferredSearch, selectedCategory, latestPriceByProduct, stockByProduct, bestPromoByProduct]);

  const addToCart = (item: (typeof catalogCards)[number]) => {
    if (!canSell) {
      showToast("Chỉ nhân viên bán hàng (VT03) mới được lập hóa đơn.", "error");
      return;
    }
    if (item.tonKhaDung <= 0) {
      showToast(`Sản phẩm ${item.tenSP} đã hết hàng khả dụng.`, "error");
      return;
    }
    if (item.donGia <= 0) {
      showToast(`Sản phẩm ${item.tenSP} chưa có giá bán hợp lệ.`, "error");
      return;
    }
    setCart((prev) => {
      const existing = prev.find((c) => c.maSP === item.maSP);
      if (existing) {
        if (existing.soLuong >= item.tonKhaDung) {
          showToast(`Đã đạt tối đa tồn kho (${item.tonKhaDung}).`, "info");
          return prev;
        }
        return prev.map((c) =>
          c.maSP === item.maSP ? { ...c, soLuong: c.soLuong + 1 } : c
        );
      }
      return [
        ...prev,
        {
          maSP: item.maSP,
          tenSP: item.tenSP,
          donGia: item.donGia,
          mucGiam: item.promo?.mucGiam || 0,
          maKM: item.promo?.maKM || null,
          tenKM: item.promo?.tenKM || null,
          soLuong: 1,
          tonKhaDung: item.tonKhaDung,
        },
      ];
    });
  };

  const updateCartQty = (maSP: string, delta: number) => {
    setCart((prev) =>
      prev
        .map((c) => {
          if (c.maSP !== maSP) return c;
          const next = c.soLuong + delta;
          if (next <= 0) return null;
          if (next > c.tonKhaDung) {
            showToast(`Vượt quá tồn kho khả dụng (${c.tonKhaDung}).`, "info");
            return c;
          }
          return { ...c, soLuong: next };
        })
        .filter((x): x is CartLine => x !== null)
    );
  };

  const totals = useMemo(() => {
    let subTotal = 0;
    let discountTotal = 0;
    for (const item of cart) {
      subTotal += item.donGia * item.soLuong;
      discountTotal += Math.min(item.donGia, item.mucGiam) * item.soLuong;
    }
    return {
      subTotal,
      discountTotal,
      grandTotal: Math.max(0, subTotal - discountTotal),
    };
  }, [cart]);

  const appliedPromos = useMemo(() => {
    const map = new Map<string, string>();
    for (const item of cart) {
      if (item.maKM && item.mucGiam > 0) {
        map.set(item.maKM, item.tenKM || item.maKM);
      }
    }
    return Array.from(map.entries()).map(([maKM, tenKM]) => ({ maKM, tenKM }));
  }, [cart]);

  const handleCheckout = async () => {
    if (cart.length === 0) {
      showToast("Giỏ hàng đang trống.", "error");
      return;
    }
    setSubmitting(true);
    try {
      const maHD = generateDocCode("HD");
      await hoaDonApi.create({
        maHD,
        maChiNhanh: user?.maChiNhanh || branches[0]?.maChiNhanh,
        maKH: maKH || null,
        phuongThucThanhToan: phuongThuc,
        chiTiet: cart.map((c) => ({
          maSP: c.maSP,
          soLuong: c.soLuong,
          maKM: c.maKM || null,
        })),
      });
      showToast(`Thanh toán thành công hóa đơn ${maHD}!`, "success");
      setCart([]);
      setMaKH("");
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thanh toán thất bại", "error");
    } finally {
      setSubmitting(false);
    }
  };

  const openInvoiceDetail = async (maHD: string) => {
    try {
      const full = await hoaDonApi.getById(maHD);
      setDetailInvoice(full);
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải chi tiết hóa đơn", "error");
    }
  };

  const invoiceCols: Column<HoaDon & Record<string, unknown>>[] = [
    {
      key: "MaHD",
      header: "Mã hóa đơn",
      render: (item) => <span className="font-mono font-semibold">{item.MaHD}</span>,
    },
    {
      key: "NgayLap",
      header: "Thời gian lập",
      render: (item) => <span className="text-xs text-[#475569]">{formatDateTime(item.NgayLap)}</span>,
    },
    { key: "MaChiNhanh", header: "Chi nhánh" },
    { key: "MaKH", header: "Khách hàng", render: (item) => item.MaKH || "Khách lẻ" },
    { key: "PhuongThucThanhToan", header: "Thanh toán" },
    {
      key: "TongTien",
      header: "Tổng tiền",
      className: "text-right",
      render: (item) => (
        <span className="font-bold text-[#0F172A] tabular-nums">
          {formatVnd(item.TongTien)}
        </span>
      ),
    },
    {
      key: "TrangThai",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.TrangThai} />,
    },
    {
      key: "actions",
      header: "",
      className: "text-right",
      render: (item) => (
        <button
          type="button"
          onClick={() => openInvoiceDetail(item.MaHD)}
          className="inline-flex items-center gap-1 rounded-lg border border-[#E2E8F0] px-2.5 py-1 text-xs font-medium text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
        >
          <Eye className="h-3.5 w-3.5" />
          Chi tiết
        </button>
      ),
    },
  ];

  return (
    <AppShell title="Bán hàng (POS)">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Bán hàng POS" }]}
        title="Quầy bán hàng & Hóa đơn"
        description="Tìm nhanh sản phẩm, áp dụng khuyến mãi tự động và thanh toán tại quầy."
        actions={
          <div className="inline-flex rounded-lg border border-[#E2E8F0] bg-white p-1">
            {canSell && (
              <button
                type="button"
                onClick={() => setTab("pos")}
                className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-semibold transition-colors cursor-pointer ${
                  tab === "pos"
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                <ShoppingCart className="h-3.5 w-3.5" />
                Màn hình POS
              </button>
            )}
            <button
              type="button"
              onClick={() => setTab("history")}
              className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-semibold transition-colors cursor-pointer ${
                tab === "history"
                  ? "bg-[#0F2942] text-white"
                  : "text-[#475569] hover:bg-[#F1F5F9]"
              }`}
            >
              <Receipt className="h-3.5 w-3.5" />
              Lịch sử hóa đơn ({invoices.length})
            </button>
          </div>
        }
      />

      {tab === "pos" && canSell ? (
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-12 items-start">
          {/* Left: Product Catalog Grid */}
          <div className="lg:col-span-7 xl:col-span-8 space-y-4">
            <div className="flex flex-col gap-3 rounded-xl border border-[#E2E8F0] bg-white p-4 sm:flex-row sm:items-center shadow-[var(--shadow-xs)]">
              <div className="relative flex-1">
                <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-[#64748B]" />
                <input
                  type="text"
                  value={searchTerm}
                  onChange={(e) => setSearchTerm(e.target.value)}
                  placeholder="Tìm theo tên hoặc mã sản phẩm..."
                  className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-2 pl-9 pr-3 text-sm text-[#0F172A] focus:border-[#1D4ED8] focus:bg-white focus:outline-none"
                />
              </div>
              <select
                value={selectedCategory}
                onChange={(e) => setSelectedCategory(e.target.value)}
                aria-label="Lọc theo danh mục"
                className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-2 text-sm text-[#0F172A] focus:border-[#1D4ED8] focus:outline-none cursor-pointer"
              >
                <option value="">Tất cả danh mục</option>
                {categories.map((c) => (
                  <option key={c.maDanhMuc} value={c.maDanhMuc}>
                    {c.tenDanhMuc}
                  </option>
                ))}
              </select>
              <button
                type="button"
                onClick={() => setPromoModalOpen(true)}
                className="inline-flex items-center justify-center gap-1.5 rounded-lg border border-emerald-200 bg-emerald-50 px-3 py-2 text-xs font-semibold text-[#059669] hover:bg-emerald-100 transition-colors cursor-pointer shrink-0"
              >
                <Tag className="h-3.5 w-3.5" />
                <span>Khuyến mãi ({activePromoIds.size} đang chạy)</span>
              </button>
            </div>

            {loading ? (
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-3">
                {Array.from({ length: 6 }).map((_, i) => (
                  <div
                    key={i}
                    className="h-36 animate-pulse rounded-xl border border-[#E2E8F0] bg-white p-4"
                  />
                ))}
              </div>
            ) : catalogCards.length === 0 ? (
              <div className="rounded-xl border border-dashed border-[#E2E8F0] bg-white p-12 text-center text-sm text-[#64748B]">
                Không tìm thấy sản phẩm phù hợp.
              </div>
            ) : (
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-2 xl:grid-cols-3">
                {catalogCards.map((item) => {
                  const outOfStock = item.tonKhaDung <= 0;
                  return (
                    <button
                      key={item.maSP}
                      type="button"
                      disabled={outOfStock}
                      onClick={() => addToCart(item)}
                      className={`group flex flex-col justify-between rounded-xl border p-4 text-left transition-all ${
                        outOfStock
                          ? "border-[#E2E8F0] bg-slate-50 opacity-60 cursor-not-allowed"
                          : "border-[#E2E8F0] bg-white shadow-[var(--shadow-xs)] hover:border-[#1D4ED8] hover:shadow-[var(--shadow-sm)] cursor-pointer"
                      }`}
                    >
                      <div>
                        <div className="flex items-start justify-between gap-2">
                          <span className="rounded bg-[#F1F5F9] px-2 py-0.5 font-mono text-[11px] font-semibold text-[#475569]">
                            {item.maSP}
                          </span>
                          <span
                            className={`rounded-full px-2 py-0.5 text-[11px] font-semibold tabular-nums ${
                              outOfStock
                                ? "bg-rose-50 text-[#E11D48]"
                                : item.tonKhaDung <= 10
                                ? "bg-amber-50 text-[#D97706]"
                                : "bg-emerald-50 text-[#059669]"
                            }`}
                          >
                            Tồn: {formatNumber(item.tonKhaDung)}
                          </span>
                        </div>

                        <div className="mt-2.5 flex items-start gap-2">
                          <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-blue-50 text-[#1D4ED8]">
                            <Package className="h-4 w-4" />
                          </div>
                          <div className="min-w-0">
                            <h3 className="text-sm font-semibold text-[#0F172A] line-clamp-2 group-hover:text-[#1D4ED8]">
                              {item.tenSP}
                            </h3>
                            <p className="text-xs text-[#64748B]">
                              ĐVT: {item.donViTinh || "Cái"}
                            </p>
                          </div>
                        </div>
                      </div>

                      <div className="mt-4 flex items-end justify-between border-t border-[#E2E8F0] pt-3">
                        <div>
                          <div className="text-base font-bold text-[#0F172A] tabular-nums">
                            {item.donGia > 0 ? formatVnd(item.donGia) : "Chưa có giá"}
                          </div>
                          {item.promo && (
                            <div className="mt-0.5 inline-flex items-center gap-1 text-[11px] font-medium text-[#059669]">
                              <Tag className="h-3 w-3" />
                              Giảm {formatVnd(item.promo.mucGiam)}
                            </div>
                          )}
                        </div>
                        {!outOfStock && (
                          <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-[#EFF6FF] text-[#1D4ED8] group-hover:bg-[#1D4ED8] group-hover:text-white transition-colors">
                            <Plus className="h-4 w-4" />
                          </span>
                        )}
                      </div>
                    </button>
                  );
                })}
              </div>
            )}
          </div>

          {/* Right: Dedicated POS Cart Panel */}
          <div className="lg:col-span-5 xl:col-span-4 rounded-xl border border-[#E2E8F0] bg-white shadow-[var(--shadow-sm)] lg:sticky lg:top-20">
            <div className="flex items-center justify-between border-b border-[#E2E8F0] px-5 py-4">
              <div className="flex items-center gap-2">
                <ShoppingCart className="h-4 w-4 text-[#1D4ED8]" />
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Giỏ hàng thanh toán
                </h2>
              </div>
              <span className="rounded-full bg-[#EFF6FF] px-2.5 py-0.5 text-xs font-bold text-[#1D4ED8] tabular-nums">
                {cart.reduce((s, c) => s + c.soLuong, 0)} SP
              </span>
            </div>

            <div className="p-5 space-y-4">
              {/* Customer Selection */}
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-[#475569]">
                  Khách hàng
                </label>
                <select
                  value={maKH}
                  onChange={(e) => setMaKH(e.target.value)}
                  className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-2 text-sm text-[#0F172A] focus:border-[#1D4ED8] focus:bg-white focus:outline-none cursor-pointer"
                >
                  <option value="">Khách lẻ tại quầy</option>
                  {customers.map((c) => (
                    <option key={c.maKH} value={c.maKH}>
                      {c.hoTen} {c.soDienThoai ? `(${c.soDienThoai})` : ""}
                    </option>
                  ))}
                </select>
              </div>

              {/* Cart Items */}
              <div className="max-h-72 overflow-y-auto divide-y divide-[#E2E8F0] rounded-xl border border-[#E2E8F0]">
                {cart.length === 0 ? (
                  <div className="py-10 text-center text-xs text-[#64748B]">
                    Chưa có sản phẩm trong giỏ. Nhấn vào sản phẩm bên trái để thêm.
                  </div>
                ) : (
                  cart.map((c) => {
                    const lineFinal = Math.max(0, c.donGia - c.mucGiam) * c.soLuong;
                    return (
                      <div key={c.maSP} className="p-3 space-y-2">
                        <div className="flex items-start justify-between gap-2">
                          <div className="min-w-0">
                            <div className="text-sm font-semibold text-[#0F172A] truncate">
                              {c.tenSP}
                            </div>
                            <div className="text-xs text-[#64748B] tabular-nums">
                              {formatVnd(c.donGia)}
                              {c.mucGiam > 0 && (
                                <span className="ml-1.5 text-[#059669] font-medium">
                                  (-{formatVnd(c.mucGiam)}/SP{c.maKM ? ` • ${c.maKM}` : ""})
                                </span>
                              )}
                            </div>
                          </div>
                          <button
                            type="button"
                            onClick={() => updateCartQty(c.maSP, -c.soLuong)}
                            aria-label={`Xóa ${c.tenSP}`}
                            className="rounded p-1 text-slate-400 hover:bg-rose-50 hover:text-[#E11D48] cursor-pointer"
                          >
                            <Trash2 className="h-3.5 w-3.5" />
                          </button>
                        </div>

                        <div className="flex items-center justify-between">
                          <div className="inline-flex items-center rounded-lg border border-[#E2E8F0] bg-[#F8FAFC]">
                            <button
                              type="button"
                              onClick={() => updateCartQty(c.maSP, -1)}
                              aria-label="Giảm số lượng"
                              className="p-1.5 text-[#475569] hover:text-[#0F172A] cursor-pointer"
                            >
                              <Minus className="h-3.5 w-3.5" />
                            </button>
                            <span className="w-8 text-center text-xs font-bold tabular-nums">
                              {c.soLuong}
                            </span>
                            <button
                              type="button"
                              onClick={() => updateCartQty(c.maSP, 1)}
                              aria-label="Tăng số lượng"
                              className="p-1.5 text-[#475569] hover:text-[#0F172A] cursor-pointer"
                            >
                              <Plus className="h-3.5 w-3.5" />
                            </button>
                          </div>
                          <span className="text-sm font-bold text-[#0F172A] tabular-nums">
                            {formatVnd(lineFinal)}
                          </span>
                        </div>
                      </div>
                    );
                  })
                )}
              </div>

              {/* Payment Method */}
              <div>
                <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-[#475569]">
                  Phương thức thanh toán
                </label>
                <div className="grid grid-cols-2 gap-2">
                  {(["Tiền mặt", "Chuyển khoản thủ công"] as const).map((method) => {
                    const active = phuongThuc === method;
                    return (
                      <button
                        key={method}
                        type="button"
                        onClick={() => setPhuongThuc(method)}
                        className={`flex items-center justify-center gap-1.5 rounded-lg border px-3 py-2 text-xs font-semibold transition-colors cursor-pointer ${
                          active
                            ? "border-[#1D4ED8] bg-[#EFF6FF] text-[#1D4ED8]"
                            : "border-[#E2E8F0] bg-white text-[#475569] hover:bg-[#F8FAFC]"
                        }`}
                      >
                        {method === "Tiền mặt" ? (
                          <Banknote className="h-3.5 w-3.5" />
                        ) : (
                          <CreditCard className="h-3.5 w-3.5" />
                        )}
                        <span>{method === "Tiền mặt" ? "Tiền mặt" : "Chuyển khoản"}</span>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Totals Summary */}
              <div className="space-y-2 rounded-xl bg-[#F8FAFC] p-4 border border-[#E2E8F0] text-sm">
                <div className="flex justify-between text-[#475569]">
                  <span>Tạm tính</span>
                  <span className="tabular-nums">{formatVnd(totals.subTotal)}</span>
                </div>
                <div className="space-y-1">
                  <div className="flex items-center justify-between text-[#059669]">
                    <div className="flex items-center gap-1.5">
                      <span>Khuyến mãi áp dụng</span>
                      <button
                        type="button"
                        onClick={() => setPromoModalOpen(true)}
                        className="inline-flex items-center gap-0.5 rounded bg-emerald-100/80 px-1.5 py-0.5 text-[11px] font-semibold text-[#059669] hover:bg-emerald-200/70 transition-colors cursor-pointer"
                        title="Xem danh sách chương trình khuyến mãi"
                      >
                        <Tag className="h-3 w-3" />
                        Xem
                      </button>
                    </div>
                    <span className="tabular-nums font-medium">-{formatVnd(totals.discountTotal)}</span>
                  </div>
                  {appliedPromos.length > 0 && (
                    <div className="flex flex-wrap gap-1 pt-0.5">
                      {appliedPromos.map((p) => (
                        <span
                          key={p.maKM}
                          className="inline-flex items-center gap-1 rounded-md bg-emerald-50 border border-emerald-200 px-2 py-0.5 text-[11px] font-medium text-[#059669]"
                        >
                          <span className="font-mono font-semibold">{p.maKM}</span>
                          <span>• {p.tenKM}</span>
                        </span>
                      ))}
                    </div>
                  )}
                </div>
                <div className="flex justify-between border-t border-[#E2E8F0] pt-2 text-base font-bold text-[#0F172A]">
                  <span>Tổng thanh toán</span>
                  <span className="text-[#1D4ED8] tabular-nums">
                    {formatVnd(totals.grandTotal)}
                  </span>
                </div>
              </div>

              <button
                type="button"
                disabled={submitting || cart.length === 0}
                onClick={handleCheckout}
                className="flex w-full items-center justify-center gap-2 rounded-xl bg-[#059669] py-3 text-sm font-bold text-white shadow-xs hover:bg-emerald-700 transition-colors cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed"
              >
                <CheckCircle2 className="h-4 w-4" />
                <span>{submitting ? "Đang xử lý..." : "Xác nhận bán hàng"}</span>
              </button>
            </div>
          </div>
        </div>
      ) : (
        <DataTable
          data={invoices as (HoaDon & Record<string, unknown>)[]}
          columns={invoiceCols}
          loading={loading}
          error={error}
          onRetry={loadData}
          searchPlaceholder="Tìm mã hóa đơn, khách hàng, chi nhánh..."
          searchKeys={["MaHD", "MaKH", "MaChiNhanh", "PhuongThucThanhToan"]}
          filterKey="PhuongThucThanhToan"
          filterLabel="Tất cả phương thức"
          filterOptions={[
            { label: "Tiền mặt", value: "Tiền mặt" },
            { label: "Chuyển khoản thủ công", value: "Chuyển khoản thủ công" },
          ]}
          getRowKey={(item) => item.MaHD}
        />
      )}

      {/* Invoice Detail Modal */}
      <Modal
        open={!!detailInvoice}
        onClose={() => setDetailInvoice(null)}
        title={`Chi tiết hóa đơn ${detailInvoice?.MaHD || ""}`}
        subtitle={`Chi nhánh ${detailInvoice?.MaChiNhanh || ""} • ${formatDateTime(
          detailInvoice?.NgayLap
        )}`}
        size="lg"
      >
        {detailInvoice && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 gap-3 rounded-xl bg-[#F8FAFC] p-4 border border-[#E2E8F0] text-xs sm:grid-cols-4">
              <div>
                <div className="text-[#64748B]">Nhân viên lập</div>
                <div className="mt-0.5 font-semibold text-[#0F172A]">{detailInvoice.MaNV}</div>
              </div>
              <div>
                <div className="text-[#64748B]">Khách hàng</div>
                <div className="mt-0.5 font-semibold text-[#0F172A]">
                  {detailInvoice.MaKH || "Khách lẻ"}
                </div>
              </div>
              <div>
                <div className="text-[#64748B]">Thanh toán</div>
                <div className="mt-0.5 font-semibold text-[#0F172A]">
                  {detailInvoice.PhuongThucThanhToan}
                </div>
              </div>
              <div>
                <div className="text-[#64748B]">Trạng thái</div>
                <div className="mt-0.5">
                  <StatusBadge status={detailInvoice.TrangThai} />
                </div>
              </div>
            </div>

            <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold text-[#64748B]">
                  <tr>
                    <th className="px-4 py-2.5">Mã SP</th>
                    <th className="px-4 py-2.5 text-right">SL</th>
                    <th className="px-4 py-2.5 text-right">Đơn giá</th>
                    <th className="px-4 py-2.5 text-right">Giảm giá</th>
                    <th className="px-4 py-2.5 text-right">Thành tiền</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {(detailInvoice.chiTiet || []).map((ct, i) => (
                    <tr key={`${ct.MaSP}-${i}`}>
                      <td className="px-4 py-2.5 font-mono text-xs font-semibold">
                        {ct.MaSP}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {ct.SoLuong}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {formatVnd(ct.DonGia)}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums text-[#059669]">
                        -{formatVnd(ct.MucGiamGia)}
                        {ct.MaKM && (
                          <span className="ml-1.5 rounded bg-emerald-50 px-1.5 py-0.5 font-mono text-[10px] font-semibold">
                            {ct.MaKM}
                          </span>
                        )}
                      </td>
                      <td className="px-4 py-2.5 text-right font-semibold tabular-nums">
                        {formatVnd(ct.ThanhTien)}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            <div className="flex justify-end text-base font-bold text-[#0F172A]">
              Tổng cộng: <span className="ml-2 text-[#1D4ED8]">{formatVnd(detailInvoice.TongTien)}</span>
            </div>
          </div>
        )}
      </Modal>

      {/* Active & All Promotions Modal */}
      <Modal
        open={promoModalOpen}
        onClose={() => setPromoModalOpen(false)}
        title="Chương trình khuyến mãi"
        subtitle="Hệ thống tự động áp dụng mức giảm tốt nhất đang có hiệu lực cho từng sản phẩm trong giỏ hàng."
        size="lg"
      >
        {promotions.length === 0 ? (
          <div className="py-10 text-center text-sm text-[#64748B]">
            Hiện chưa có chương trình khuyến mãi nào trong hệ thống.
          </div>
        ) : (
          <div className="space-y-3 max-h-[65vh] overflow-y-auto pr-1">
            {promotions.map((km) => {
              const status = getPromoStatus(km, loadedAt);
              const statusText =
                status === "upcoming"
                  ? "Sắp diễn ra"
                  : status === "expired"
                  ? "Đã kết thúc"
                  : "Đang áp dụng";
              const statusClass =
                status === "upcoming"
                  ? "bg-blue-50 text-[#1D4ED8] border-blue-200"
                  : status === "expired"
                  ? "bg-slate-100 text-[#64748B] border-slate-200"
                  : "bg-emerald-50 text-[#059669] border-emerald-200";

              return (
                <div
                  key={km.MaKM}
                  className="rounded-xl border border-[#E2E8F0] bg-white p-4 space-y-3"
                >
                  <div className="flex flex-wrap items-start justify-between gap-2">
                    <div>
                      <div className="flex items-center gap-2">
                        <span className="rounded bg-[#F1F5F9] px-2 py-0.5 font-mono text-xs font-bold text-[#0F172A]">
                          {km.MaKM}
                        </span>
                        <h3 className="text-sm font-bold text-[#0F172A]">{km.TenKM}</h3>
                      </div>
                      <p className="mt-1 text-xs text-[#64748B]">
                        Thời gian: {formatDate(km.NgayBatDau)} – {formatDate(km.NgayKetThuc)} • Hình thức:{" "}
                        <span className="font-semibold text-[#334155]">{km.HinhThucGiamGia}</span>
                      </p>
                    </div>
                    <span
                      className={`inline-flex items-center rounded-full border px-2.5 py-0.5 text-xs font-semibold ${statusClass}`}
                    >
                      {statusText}
                    </span>
                  </div>

                  {km.chiTiet && km.chiTiet.length > 0 ? (
                    <div className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] divide-y divide-[#E2E8F0]">
                      {km.chiTiet.map((ct) => {
                        const tenSP = productNameById.get(ct.MaSP);
                        const discountText =
                          km.HinhThucGiamGia === "Phần trăm"
                            ? `Giảm ${ct.MucGiam}%`
                            : `Giảm ${formatVnd(ct.MucGiam)}`;
                        return (
                          <div
                            key={`${km.MaKM}-${ct.MaSP}`}
                            className="flex items-center justify-between gap-2 px-3 py-2 text-xs"
                          >
                            <div className="min-w-0">
                              <span className="font-mono font-semibold text-[#334155]">{ct.MaSP}</span>
                              {tenSP && (
                                <span className="ml-2 text-[#0F172A] font-medium">{tenSP}</span>
                              )}
                            </div>
                            <span className="shrink-0 font-semibold text-[#059669] tabular-nums">
                              {discountText}
                            </span>
                          </div>
                        );
                      })}
                    </div>
                  ) : (
                    <div className="text-xs text-[#64748B] italic">
                      Chưa có sản phẩm chi tiết trong chương trình này.
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        )}
      </Modal>
    </AppShell>
  );
}

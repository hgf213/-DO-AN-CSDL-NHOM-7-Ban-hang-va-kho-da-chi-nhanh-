"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import Link from "next/link";
import {
  DollarSign,
  Receipt,
  Package,
  Building2,
  Warehouse,
  AlertTriangle,
  TrendingUp,
  Activity,
  ShoppingCart,
  ArrowDownToLine,
  ArrowLeftRight,
  ClipboardCheck,
  Calendar,
} from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { StatCard } from "@/components/ui/StatCard";
import { StatusBadge } from "@/components/ui/Badge";
import { RevenueTrendChart, HorizontalBarChart } from "@/components/ui/Charts";
import {
  bienDongTonKhoApi,
  chiNhanhApi,
  hoaDonApi,
  sanPhamApi,
  thongKeApi,
  tonKhoApi,
} from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { formatDate, formatDateTime, formatNumber, formatVnd } from "@/utils/format";
import type {
  BestSellerRow,
  BienDongTonKho,
  ChiNhanhSummaryRow,
  DoanhThuRow,
  HoaDon,
  TonKho,
} from "@/types/api";

type DatePreset = "7d" | "30d" | "month" | "all";

function computeRange(preset: DatePreset): { tuNgay?: string; denNgay?: string } {
  if (preset === "all") return {};
  const today = new Date();
  const to = today.toISOString().slice(0, 10);
  if (preset === "month") {
    const first = new Date(today.getFullYear(), today.getMonth(), 1);
    return { tuNgay: first.toISOString().slice(0, 10), denNgay: to };
  }
  const days = preset === "7d" ? 6 : 29;
  const from = new Date(today);
  from.setDate(today.getDate() - days);
  return { tuNgay: from.toISOString().slice(0, 10), denNgay: to };
}

export default function DashboardPage() {
  const { user, hasRole } = useAuth();
  const [preset, setPreset] = useState<DatePreset>("30d");
  const [loading, setLoading] = useState(true);

  const [branchCount, setBranchCount] = useState(0);
  const [productCount, setProductCount] = useState(0);
  const [stockRows, setStockRows] = useState<TonKho[]>([]);
  const [invoices, setInvoices] = useState<HoaDon[]>([]);
  const [revenueRows, setRevenueRows] = useState<DoanhThuRow[]>([]);
  const [branchSummary, setBranchSummary] = useState<ChiNhanhSummaryRow[]>([]);
  const [bestSellers, setBestSellers] = useState<BestSellerRow[]>([]);
  const [activities, setActivities] = useState<BienDongTonKho[]>([]);

  const canViewFinance = hasRole("ADMIN", "VT01", "VT02");
  const canViewInvoices = hasRole("ADMIN", "VT01", "VT02", "VT03");
  const canViewMovements = hasRole("ADMIN", "VT01", "VT02", "VT04");

  const loadDashboard = useCallback(async () => {
    if (!user) return;
    setLoading(true);
    const range = computeRange(preset);

    const [cn, sp, tk, hd, dt, bSum, best, act] = await Promise.allSettled([
      chiNhanhApi.getAll(),
      sanPhamApi.getAll(),
      tonKhoApi.getAll(),
      canViewInvoices ? hoaDonApi.getAll(range) : Promise.resolve([] as HoaDon[]),
      canViewFinance ? thongKeApi.doanhThu(range) : Promise.resolve([] as DoanhThuRow[]),
      canViewFinance
        ? thongKeApi.chiNhanh(range)
        : Promise.resolve([] as ChiNhanhSummaryRow[]),
      canViewFinance
        ? thongKeApi.sanPhamBanChay({ ...range, limit: 6 })
        : Promise.resolve([] as BestSellerRow[]),
      canViewMovements
        ? bienDongTonKhoApi.getAll({ ...range, limit: 8 })
        : Promise.resolve([] as BienDongTonKho[]),
    ]);

    setBranchCount(cn.status === "fulfilled" ? cn.value.length : 0);
    setProductCount(sp.status === "fulfilled" ? sp.value.length : 0);
    setStockRows(tk.status === "fulfilled" ? tk.value : []);
    setInvoices(hd.status === "fulfilled" ? hd.value : []);
    setRevenueRows(dt.status === "fulfilled" ? dt.value : []);
    setBranchSummary(bSum.status === "fulfilled" ? bSum.value : []);
    setBestSellers(best.status === "fulfilled" ? best.value : []);
    setActivities(act.status === "fulfilled" ? act.value : []);
    setLoading(false);
  }, [user, preset, canViewFinance, canViewInvoices, canViewMovements]);

  useEffect(() => {
    const id = setTimeout(() => {
      void loadDashboard();
    }, 0);
    return () => clearTimeout(id);
  }, [loadDashboard]);

  const totalRevenue = useMemo(
    () => revenueRows.reduce((sum, r) => sum + Number(r.DoanhThuThuan || 0), 0),
    [revenueRows]
  );

  const stockSummary = useMemo(() => {
    let sellable = 0;
    let damaged = 0;
    let pending = 0;
    for (const row of stockRows) {
      if (row.TrangThaiHang === "Hàng bán được") sellable += row.SoLuongTon || 0;
      else if (row.TrangThaiHang === "Hàng hỏng" || row.TrangThaiHang === "Hàng hết hạn")
        damaged += row.SoLuongTon || 0;
      else pending += row.SoLuongTon || 0;
    }
    return {
      total: sellable + damaged + pending,
      sellable,
      damaged,
      pending,
    };
  }, [stockRows]);

  const lowStockItems = useMemo(
    () =>
      stockRows
        .filter((s) => s.TrangThaiHang === "Hàng bán được" && s.SoLuongTon <= 15)
        .sort((a, b) => a.SoLuongTon - b.SoLuongTon)
        .slice(0, 6),
    [stockRows]
  );

  const trendPoints = useMemo(() => {
    const byDate = new Map<string, number>();
    for (const r of revenueRows) {
      const key = String(r.Ngay || r.Ky || "").slice(0, 10);
      byDate.set(key, (byDate.get(key) || 0) + Number(r.DoanhThuThuan || 0));
    }
    return Array.from(byDate.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([date, val]) => ({
        label: formatDate(date),
        value: val,
      }));
  }, [revenueRows]);

  const branchBars = useMemo(
    () =>
      branchSummary.map((b) => ({
        label: b.TenChiNhanh,
        secondaryLabel: `${formatNumber(b.SoHoaDon)} hóa đơn • ${formatNumber(
          b.SoLuongBan
        )} SP`,
        value: Number(b.DoanhThuThuan || 0),
      })),
    [branchSummary]
  );

  return (
    <AppShell title="Tổng quan hệ thống">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan" }]}
        title="Bảng điều khiển vận hành"
        description="Theo dõi doanh thu, tình hình tồn kho và hoạt động giao dịch thực tế toàn hệ thống."
        actions={
          <div className="inline-flex items-center gap-1 rounded-lg border border-[#E2E8F0] bg-white p-1">
            <Calendar className="ml-2 h-4 w-4 text-[#64748B]" />
            {(
              [
                { id: "7d", label: "7 ngày" },
                { id: "30d", label: "30 ngày" },
                { id: "month", label: "Tháng này" },
                { id: "all", label: "Tất cả" },
              ] as const
            ).map((opt) => (
              <button
                key={opt.id}
                type="button"
                onClick={() => setPreset(opt.id)}
                className={`rounded-md px-3 py-1.5 text-xs font-semibold transition-colors cursor-pointer ${
                  preset === opt.id
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                {opt.label}
              </button>
            ))}
          </div>
        }
      />

      {/* Primary KPI Strip */}
      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 xl:grid-cols-5">
        <StatCard
          label="Doanh thu thuần"
          value={canViewFinance ? formatVnd(totalRevenue) : "Theo phân quyền"}
          subtext={canViewFinance ? `${invoices.length} hóa đơn trong kỳ` : "Giới hạn vai trò"}
          icon={DollarSign}
          tone="emerald"
          href={canViewFinance ? "/bao-cao" : undefined}
          loading={loading}
        />
        <StatCard
          label="Hóa đơn bán hàng"
          value={canViewInvoices ? formatNumber(invoices.length) : "Theo phân quyền"}
          subtext="Giao dịch đã thanh toán"
          icon={Receipt}
          tone="royal"
          href={canViewInvoices ? "/ban-hang" : undefined}
          loading={loading}
        />
        <StatCard
          label="Tồn kho khả dụng"
          value={formatNumber(stockSummary.sellable)}
          subtext={`Tổng ${formatNumber(stockSummary.total)} ĐV (${formatNumber(
            stockSummary.damaged
          )} hỏng/hết hạn)`}
          icon={Warehouse}
          tone="navy"
          href="/ton-kho"
          loading={loading}
        />
        <StatCard
          label="Danh mục sản phẩm"
          value={formatNumber(productCount)}
          subtext="Sản phẩm đang quản lý"
          icon={Package}
          tone="amber"
          href="/san-pham"
          loading={loading}
        />
        <StatCard
          label="Chi nhánh hệ thống"
          value={formatNumber(branchCount)}
          subtext="Đơn vị đang vận hành"
          icon={Building2}
          tone="navy"
          href="/chi-nhanh"
          loading={loading}
        />
      </div>

      {/* Charts Row */}
      {canViewFinance && (
        <div className="mt-6 grid grid-cols-1 gap-6 lg:grid-cols-12">
          <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] lg:col-span-7">
            <div className="mb-4 flex items-center justify-between">
              <div>
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Doanh thu theo thời gian
                </h2>
                <p className="text-xs text-[#64748B]">
                  Tổng hợp từ hóa đơn đã thanh toán trong kỳ lọc
                </p>
              </div>
              <TrendingUp className="h-5 w-5 text-[#1D4ED8]" />
            </div>
            <RevenueTrendChart data={trendPoints} />
          </div>

          <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] lg:col-span-5">
            <div className="mb-4 flex items-center justify-between">
              <div>
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Doanh thu theo chi nhánh
                </h2>
                <p className="text-xs text-[#64748B]">
                  Xếp hạng đóng góp doanh thu thuần
                </p>
              </div>
              <Building2 className="h-5 w-5 text-[#0F2942]" />
            </div>
            <HorizontalBarChart data={branchBars} />
          </div>
        </div>
      )}

      {/* Middle Row: Best Sellers & Low Stock */}
      <div className="mt-6 grid grid-cols-1 gap-6 lg:grid-cols-12">
        {canViewFinance && (
          <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] lg:col-span-6">
            <div className="mb-4 flex items-center justify-between">
              <div>
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Sản phẩm bán chạy
                </h2>
                <p className="text-xs text-[#64748B]">
                  Xếp hạng theo số lượng bán thuần thực tế
                </p>
              </div>
              <Link
                href="/bao-cao"
                className="text-xs font-semibold text-[#1D4ED8] hover:underline"
              >
                Xem báo cáo
              </Link>
            </div>
            {bestSellers.length === 0 ? (
              <p className="py-8 text-center text-sm text-[#64748B]">
                Chưa có dữ liệu sản phẩm bán chạy trong kỳ.
              </p>
            ) : (
              <div className="divide-y divide-[#E2E8F0]">
                {bestSellers.map((item, idx) => (
                  <div
                    key={item.MaSP}
                    className="flex items-center justify-between gap-3 py-3"
                  >
                    <div className="flex items-center gap-3 min-w-0">
                      <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-[#F1F5F9] text-xs font-bold text-[#0F2942]">
                        #{idx + 1}
                      </span>
                      <div className="min-w-0">
                        <div className="text-sm font-medium text-[#0F172A] truncate">
                          {item.TenSP}
                        </div>
                        <div className="text-xs text-[#64748B] font-mono">
                          {item.MaSP}
                        </div>
                      </div>
                    </div>
                    <div className="text-right shrink-0">
                      <div className="text-sm font-semibold text-[#0F172A] tabular-nums">
                        {formatNumber(item.SoLuongBanThuan)} SP
                      </div>
                      <div className="text-xs text-[#059669] tabular-nums">
                        {formatVnd(item.DoanhThu)}
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        <div
          className={`rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] ${
            canViewFinance ? "lg:col-span-6" : "lg:col-span-12"
          }`}
        >
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2">
              <AlertTriangle className="h-4 w-4 text-[#D97706]" />
              <div>
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Cảnh báo tồn kho thấp (≤ 15)
                </h2>
                <p className="text-xs text-[#64748B]">
                  Mặt hàng bán được có số lượng tồn kho thấp cần bổ sung
                </p>
              </div>
            </div>
            <Link
              href="/ton-kho"
              className="text-xs font-semibold text-[#1D4ED8] hover:underline"
            >
              Xem tồn kho
            </Link>
          </div>
          {lowStockItems.length === 0 ? (
            <p className="py-8 text-center text-sm text-[#64748B]">
              Hiện không có mặt hàng nào dưới ngưỡng 15 đơn vị.
            </p>
          ) : (
            <div className="divide-y divide-[#E2E8F0]">
              {lowStockItems.map((s) => (
                <div
                  key={`${s.MaKho}-${s.MaSP}`}
                  className="flex items-center justify-between gap-3 py-3"
                >
                  <div className="min-w-0">
                    <div className="text-sm font-medium text-[#0F172A] font-mono">
                      {s.MaSP}
                    </div>
                    <div className="text-xs text-[#64748B]">
                      Kho {s.MaKho} • Cập nhật {formatDateTime(s.NgayCapNhat)}
                    </div>
                  </div>
                  <span
                    className={`rounded-full px-2.5 py-0.5 text-xs font-bold tabular-nums ${
                      s.SoLuongTon <= 5
                        ? "bg-rose-50 text-[#E11D48] border border-rose-200"
                        : "bg-amber-50 text-[#D97706] border border-amber-200"
                    }`}
                  >
                    Còn {formatNumber(s.SoLuongTon)}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>

      {/* Bottom Row: Latest Invoices & Recent Stock Activity + Quick Shortcuts */}
      <div className="mt-6 grid grid-cols-1 gap-6 lg:grid-cols-12">
        {canViewInvoices && (
          <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] lg:col-span-6">
            <div className="mb-4 flex items-center justify-between">
              <div>
                <h2 className="text-base font-semibold text-[#0F172A]">
                  Giao dịch bán hàng mới nhất
                </h2>
                <p className="text-xs text-[#64748B]">5 hóa đơn gần nhất</p>
              </div>
              <Link
                href="/ban-hang"
                className="text-xs font-semibold text-[#1D4ED8] hover:underline"
              >
                Mở POS
              </Link>
            </div>
            {invoices.length === 0 ? (
              <p className="py-8 text-center text-sm text-[#64748B]">
                Chưa có giao dịch bán hàng.
              </p>
            ) : (
              <div className="divide-y divide-[#E2E8F0]">
                {invoices.slice(0, 5).map((inv) => (
                  <div
                    key={inv.MaHD}
                    className="flex items-center justify-between gap-3 py-3"
                  >
                    <div className="min-w-0">
                      <div className="flex items-center gap-2">
                        <span className="text-sm font-semibold text-[#0F172A] font-mono">
                          {inv.MaHD}
                        </span>
                        <StatusBadge status={inv.TrangThai} showIcon={false} />
                      </div>
                      <div className="text-xs text-[#64748B] mt-0.5">
                        CN {inv.MaChiNhanh} • {inv.PhuongThucThanhToan} •{" "}
                        {formatDateTime(inv.NgayLap)}
                      </div>
                    </div>
                    <div className="text-sm font-bold text-[#0F172A] tabular-nums shrink-0">
                      {formatVnd(inv.TongTien)}
                    </div>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}

        {canViewMovements && (
          <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 shadow-[var(--shadow-xs)] lg:col-span-6">
            <div className="mb-4 flex items-center justify-between">
              <div className="flex items-center gap-2">
                <Activity className="h-4 w-4 text-[#1D4ED8]" />
                <div>
                  <h2 className="text-base font-semibold text-[#0F172A]">
                    Hoạt động biến động kho gần đây
                  </h2>
                  <p className="text-xs text-[#64748B]">
                    Nhật ký nhập, xuất, chuyển, kiểm kê mới nhất
                  </p>
                </div>
              </div>
              <Link
                href="/ton-kho"
                className="text-xs font-semibold text-[#1D4ED8] hover:underline"
              >
                Chi tiết
              </Link>
            </div>
            {activities.length === 0 ? (
              <p className="py-8 text-center text-sm text-[#64748B]">
                Chưa ghi nhận biến động tồn kho trong kỳ.
              </p>
            ) : (
              <div className="divide-y divide-[#E2E8F0]">
                {activities.slice(0, 6).map((act) => (
                  <div
                    key={act.MaBD}
                    className="flex items-center justify-between gap-3 py-2.5"
                  >
                    <div className="min-w-0">
                      <div className="text-sm font-medium text-[#0F172A] truncate">
                        {act.LoaiNghiepVu} •{" "}
                        <span className="font-mono text-xs">{act.MaChungTu}</span>
                      </div>
                      <div className="text-xs text-[#64748B]">
                        Kho {act.MaKho} • SP {act.MaSP} • {formatDateTime(act.ThoiGian)}
                      </div>
                    </div>
                    <span
                      className={`text-sm font-bold tabular-nums shrink-0 ${
                        act.SoLuongThayDoi >= 0
                          ? "text-[#059669]"
                          : "text-[#E11D48]"
                      }`}
                    >
                      {act.SoLuongThayDoi > 0
                        ? `+${act.SoLuongThayDoi}`
                        : act.SoLuongThayDoi}
                    </span>
                  </div>
                ))}
              </div>
            )}
          </div>
        )}
      </div>

      {/* Quick Action Strip */}
      <div className="mt-6 grid grid-cols-2 gap-3 sm:grid-cols-4">
        {[
          { href: "/ban-hang", label: "Bán hàng POS", icon: ShoppingCart, roles: ["ADMIN", "VT01", "VT02", "VT03"] },
          { href: "/nhap-hang", label: "Lập phiếu nhập", icon: ArrowDownToLine, roles: ["ADMIN", "VT01", "VT02", "VT04"] },
          { href: "/chuyen-kho", label: "Chuyển kho", icon: ArrowLeftRight, roles: ["ADMIN", "VT01", "VT02", "VT04"] },
          { href: "/kiem-ke", label: "Kiểm kê kho", icon: ClipboardCheck, roles: ["ADMIN", "VT01", "VT02", "VT04"] },
        ]
          .filter((a) => hasRole(...a.roles))
          .map((action) => (
            <Link
              key={action.href}
              href={action.href}
              className="flex items-center gap-3 rounded-xl border border-[#E2E8F0] bg-white px-4 py-3 text-sm font-semibold text-[#0F172A] shadow-[var(--shadow-xs)] hover:border-[#1D4ED8] hover:text-[#1D4ED8] transition-colors"
            >
              <action.icon className="h-4 w-4 text-[#1D4ED8]" />
              <span>{action.label}</span>
            </Link>
          ))}
      </div>
    </AppShell>
  );
}

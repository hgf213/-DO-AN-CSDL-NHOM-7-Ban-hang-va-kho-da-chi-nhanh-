"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import { BarChart3, TrendingUp, Warehouse, Award, ArrowDownToLine } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { StatCard } from "@/components/ui/StatCard";
import { DataTable, Column } from "@/components/DataTable";
import { HorizontalBarChart, RevenueTrendChart } from "@/components/ui/Charts";
import { chiNhanhApi, khoApi, thongKeApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { formatDate, formatNumber, formatVnd } from "@/utils/format";
import type {
  BestSellerRow,
  ChiNhanh,
  ChiNhanhSummaryRow,
  DoanhThuRow,
  Kho,
  NhapXuatTonRow,
} from "@/types/api";

export default function BaoCaoPage() {
  const { hasRole } = useAuth();
  const canFinance = hasRole("ADMIN", "VT01", "VT02");

  const [tab, setTab] = useState<"doanh-thu" | "nhap-xuat-ton" | "ban-chay" | "nhap-hang">(
    canFinance ? "doanh-thu" : "nhap-xuat-ton"
  );
  const [tuNgay, setTuNgay] = useState("");
  const [denNgay, setDenNgay] = useState("");
  const [maChiNhanh, setMaChiNhanh] = useState("");
  const [maKho, setMaKho] = useState("");
  const [nhomTheo, setNhomTheo] = useState<"ngay" | "thang" | "nam">("ngay");

  const [branches, setBranches] = useState<ChiNhanh[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [doanhThu, setDoanhThu] = useState<DoanhThuRow[]>([]);
  const [branchSummary, setBranchSummary] = useState<ChiNhanhSummaryRow[]>([]);
  const [bestSellers, setBestSellers] = useState<BestSellerRow[]>([]);
  const [nxt, setNxt] = useState<NhapXuatTonRow[]>([]);
  const [importSummary, setImportSummary] = useState<{
    tongHop: { TongSoPhieu: number; TongThucNhan: number; TongGiaTriNhap: number };
    theoNhaCungCap: Array<Record<string, unknown>>;
    theoSanPham: Array<Record<string, unknown>>;
    theoKho: Array<Record<string, unknown>>;
  } | null>(null);

  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadReports = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [cn, k, dt, bs, bSum, inv, imp] = await Promise.allSettled([
        chiNhanhApi.getAll(),
        khoApi.getAll(),
        canFinance
          ? thongKeApi.doanhThu({
              tuNgay: tuNgay || undefined,
              denNgay: denNgay || undefined,
              maChiNhanh: maChiNhanh || undefined,
              nhomTheo,
            })
          : Promise.resolve([] as DoanhThuRow[]),
        canFinance
          ? thongKeApi.sanPhamBanChay({
              tuNgay: tuNgay || undefined,
              denNgay: denNgay || undefined,
              maChiNhanh: maChiNhanh || undefined,
              limit: 20,
            })
          : Promise.resolve([] as BestSellerRow[]),
        canFinance
          ? thongKeApi.chiNhanh({
              tuNgay: tuNgay || undefined,
              denNgay: denNgay || undefined,
              maChiNhanh: maChiNhanh || undefined,
            })
          : Promise.resolve([] as ChiNhanhSummaryRow[]),
        thongKeApi.nhapXuatTon({
          tuNgay: tuNgay || undefined,
          denNgay: denNgay || undefined,
          maKho: maKho || undefined,
        }),
        thongKeApi.nhapHang({
          tuNgay: tuNgay || undefined,
          denNgay: denNgay || undefined,
          maChiNhanh: maChiNhanh || undefined,
          maKho: maKho || undefined,
        }),
      ]);

      if (cn.status === "fulfilled") setBranches(cn.value);
      if (k.status === "fulfilled") setWarehouses(k.value);
      if (dt.status === "fulfilled") setDoanhThu(dt.value);
      if (bs.status === "fulfilled") setBestSellers(bs.value);
      if (bSum.status === "fulfilled") setBranchSummary(bSum.value);
      if (inv.status === "fulfilled") setNxt(inv.value);
      if (imp.status === "fulfilled") setImportSummary(imp.value);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải báo cáo");
    } finally {
      setLoading(false);
    }
  }, [tuNgay, denNgay, maChiNhanh, maKho, nhomTheo, canFinance]);

  useEffect(() => {
    const id = setTimeout(() => {
      void loadReports();
    }, 0);
    return () => clearTimeout(id);
  }, [loadReports]);

  const trendData = useMemo(() => {
    const map = new Map<string, number>();
    for (const r of doanhThu) {
      const k = String(r.Ky || r.Ngay || "").slice(0, 10);
      map.set(k, (map.get(k) || 0) + Number(r.DoanhThuThuan || 0));
    }
    return Array.from(map.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .map(([k, value]) => ({ label: formatDate(k), value }));
  }, [doanhThu]);

  const nxtCols: Column<NhapXuatTonRow & Record<string, unknown>>[] = [
    { key: "MaKho", header: "Kho" },
    {
      key: "MaSP",
      header: "Sản phẩm",
      render: (r) => (
        <div>
          <div className="font-medium text-[#0F172A]">{r.TenSP}</div>
          <div className="font-mono text-xs text-[#64748B]">{r.MaSP}</div>
        </div>
      ),
    },
    { key: "NhapMua", header: "Nhập mua", className: "text-right", render: (r) => formatNumber(r.NhapMua) },
    { key: "NhapChuyen", header: "Nhập chuyển", className: "text-right", render: (r) => formatNumber(r.NhapChuyen) },
    { key: "TongNhap", header: "Tổng nhập", className: "text-right", render: (r) => <strong>{formatNumber(r.TongNhap)}</strong> },
    { key: "XuatBan", header: "Xuất bán", className: "text-right", render: (r) => formatNumber(r.XuatBan) },
    { key: "XuatChuyen", header: "Xuất chuyển", className: "text-right", render: (r) => formatNumber(r.XuatChuyen) },
    {
      key: "XuatHangHuy",
      header: "Hàng hủy",
      className: "text-right",
      render: (r) => (
        <span className={r.XuatHangHuy > 0 ? "font-semibold text-[#E11D48]" : ""}>
          {formatNumber(r.XuatHangHuy)}
        </span>
      ),
    },
    { key: "TongXuat", header: "Tổng xuất", className: "text-right", render: (r) => <strong>{formatNumber(r.TongXuat)}</strong> },
    {
      key: "TonHangBanDuoc",
      header: "Tồn bán được",
      className: "text-right",
      render: (r) => (
        <span className="font-medium text-[#059669] tabular-nums">
          {formatNumber(r.TonHangBanDuoc)}
        </span>
      ),
    },
    {
      key: "TonChoKiemTra",
      header: "Chờ kiểm tra",
      className: "text-right",
      render: (r) => (
        <span className={r.TonChoKiemTra > 0 ? "font-semibold text-[#D97706] tabular-nums" : "tabular-nums"}>
          {formatNumber(r.TonChoKiemTra)}
        </span>
      ),
    },
    {
      key: "TonHangHong",
      header: "Hàng hỏng",
      className: "text-right",
      render: (r) => (
        <span className={r.TonHangHong > 0 ? "font-semibold text-[#E11D48] tabular-nums" : "tabular-nums"}>
          {formatNumber(r.TonHangHong)}
        </span>
      ),
    },
    {
      key: "TonHangHetHan",
      header: "Hàng hết hạn",
      className: "text-right",
      render: (r) => (
        <span className={r.TonHangHetHan > 0 ? "font-semibold text-[#E11D48] tabular-nums" : "tabular-nums"}>
          {formatNumber(r.TonHangHetHan)}
        </span>
      ),
    },
    {
      key: "TonHienTai",
      header: "Tồn hiện tại",
      className: "text-right",
      render: (r) => (
        <span className="font-bold text-[#1D4ED8] tabular-nums">
          {formatNumber(r.TonHienTai)}
        </span>
      ),
    },
    {
      key: "DangVanChuyen",
      header: "Đang vận chuyển",
      className: "text-right",
      render: (r) => (
        <span className={r.DangVanChuyen > 0 ? "font-semibold text-[#0284C7] tabular-nums" : "tabular-nums"}>
          {formatNumber(r.DangVanChuyen)}
        </span>
      ),
    },
  ];

  const revCols: Column<DoanhThuRow & Record<string, unknown>>[] = [
    { key: "Ky", header: "Kỳ", render: (r) => formatDate(r.Ky || r.Ngay) },
    { key: "TenChiNhanh", header: "Chi nhánh" },
    { key: "SoHoaDon", header: "Số HĐ", className: "text-right", render: (r) => formatNumber(r.SoHoaDon) },
    { key: "TongGiamGia", header: "Giảm giá", className: "text-right", render: (r) => formatVnd(r.TongGiamGia) },
    {
      key: "DoanhThuThuan",
      header: "Doanh thu thuần",
      className: "text-right",
      render: (r) => <span className="font-bold text-[#059669]">{formatVnd(r.DoanhThuThuan)}</span>,
    },
  ];

  const bestCols: Column<BestSellerRow & Record<string, unknown>>[] = [
    { key: "MaSP", header: "Mã SP", render: (r) => <span className="font-mono font-semibold">{r.MaSP}</span> },
    { key: "TenSP", header: "Tên sản phẩm" },
    { key: "SoLuongBan", header: "SL Bán", className: "text-right", render: (r) => formatNumber(r.SoLuongBan) },
    { key: "SoLuongTra", header: "SL Trả", className: "text-right", render: (r) => formatNumber(r.SoLuongTra) },
    { key: "SoLuongBanThuan", header: "Bán thuần", className: "text-right", render: (r) => <strong>{formatNumber(r.SoLuongBanThuan)}</strong> },
    { key: "DoanhThu", header: "Doanh thu", className: "text-right", render: (r) => formatVnd(r.DoanhThu) },
  ];

  return (
    <AppShell title="Báo cáo & Thống kê">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Báo cáo & Thống kê" }]}
        title="Báo cáo & Phân tích kinh doanh"
        description="Tổng hợp doanh thu, hiệu suất chi nhánh, sản phẩm bán chạy và báo cáo Nhập - Xuất - Tồn (bao gồm hàng hủy)."
      />

      {/* Filter Bar */}
      <div className="mb-6 flex flex-wrap items-end gap-3 rounded-xl border border-[#E2E8F0] bg-white p-4 shadow-[var(--shadow-xs)]">
        <div>
          <label className="mb-1 block text-xs font-semibold text-[#64748B]">Từ ngày</label>
          <input
            type="date"
            value={tuNgay}
            onChange={(e) => setTuNgay(e.target.value)}
            className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1.5 text-sm"
          />
        </div>
        <div>
          <label className="mb-1 block text-xs font-semibold text-[#64748B]">Đến ngày</label>
          <input
            type="date"
            value={denNgay}
            onChange={(e) => setDenNgay(e.target.value)}
            className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1.5 text-sm"
          />
        </div>
        {canFinance && (
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#64748B]">Chi nhánh</label>
            <select
              value={maChiNhanh}
              onChange={(e) => setMaChiNhanh(e.target.value)}
              className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1.5 text-sm"
            >
              <option value="">Tất cả chi nhánh</option>
              {branches.map((b) => (
                <option key={b.maChiNhanh} value={b.maChiNhanh}>
                  {b.tenChiNhanh}
                </option>
              ))}
            </select>
          </div>
        )}
        <div>
          <label className="mb-1 block text-xs font-semibold text-[#64748B]">Kho hàng</label>
          <select
            value={maKho}
            onChange={(e) => setMaKho(e.target.value)}
            className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1.5 text-sm"
          >
            <option value="">Tất cả kho</option>
            {warehouses.map((w) => (
              <option key={w.MaKho} value={w.MaKho}>
                {w.TenKho}
              </option>
            ))}
          </select>
        </div>
        {tab === "doanh-thu" && (
          <div>
            <label className="mb-1 block text-xs font-semibold text-[#64748B]">Nhóm theo</label>
            <select
              value={nhomTheo}
              onChange={(e) => setNhomTheo(e.target.value as "ngay" | "thang" | "nam")}
              className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1.5 text-sm"
            >
              <option value="ngay">Theo ngày</option>
              <option value="thang">Theo tháng</option>
              <option value="nam">Theo năm</option>
            </select>
          </div>
        )}
      </div>

      {/* Report Tabs */}
      <div className="mb-6 flex flex-wrap gap-2 border-b border-[#E2E8F0]">
        {[
          ...(canFinance
            ? [
                { id: "doanh-thu" as const, label: "Doanh thu & Chi nhánh", icon: TrendingUp },
                { id: "ban-chay" as const, label: "Sản phẩm bán chạy", icon: Award },
              ]
            : []),
          { id: "nhap-xuat-ton" as const, label: "Nhập - Xuất - Tồn", icon: Warehouse },
          { id: "nhap-hang" as const, label: "Thống kê nhập hàng", icon: ArrowDownToLine },
        ].map((t) => (
          <button
            key={t.id}
            type="button"
            onClick={() => setTab(t.id)}
            className={`inline-flex items-center gap-2 border-b-2 px-4 py-2.5 text-sm font-semibold transition-colors cursor-pointer ${
              tab === t.id
                ? "border-[#1D4ED8] text-[#1D4ED8]"
                : "border-transparent text-[#475569] hover:text-[#0F172A]"
            }`}
          >
            <t.icon className="h-4 w-4" />
            {t.label}
          </button>
        ))}
      </div>

      {tab === "doanh-thu" && canFinance && (
        <div className="space-y-6">
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-12">
            <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 lg:col-span-7">
              <h2 className="mb-4 text-base font-semibold text-[#0F172A]">
                Xu hướng doanh thu thuần
              </h2>
              <RevenueTrendChart data={trendData} />
            </div>
            <div className="rounded-xl border border-[#E2E8F0] bg-white p-6 lg:col-span-5">
              <h2 className="mb-4 text-base font-semibold text-[#0F172A]">
                So sánh doanh thu chi nhánh
              </h2>
              <HorizontalBarChart
                data={branchSummary.map((b) => ({
                  label: b.TenChiNhanh,
                  secondaryLabel: `${b.SoHoaDon} hóa đơn`,
                  value: Number(b.DoanhThuThuan || 0),
                }))}
              />
            </div>
          </div>

          <DataTable
            data={doanhThu as (DoanhThuRow & Record<string, unknown>)[]}
            columns={revCols}
            loading={loading}
            error={error}
            onRetry={loadReports}
            searchPlaceholder="Tìm theo chi nhánh..."
            searchKeys={["TenChiNhanh", "MaChiNhanh"]}
          />
        </div>
      )}

      {tab === "nhap-xuat-ton" && (
        <DataTable
          data={nxt as (NhapXuatTonRow & Record<string, unknown>)[]}
          columns={nxtCols}
          loading={loading}
          error={error}
          onRetry={loadReports}
          searchPlaceholder="Tìm theo kho, mã hoặc tên sản phẩm..."
          searchKeys={["MaKho", "TenKho", "MaSP", "TenSP"]}
          getRowKey={(r) => `${r.MaKho}-${r.MaSP}`}
        />
      )}

      {tab === "ban-chay" && canFinance && (
        <DataTable
          data={bestSellers as (BestSellerRow & Record<string, unknown>)[]}
          columns={bestCols}
          loading={loading}
          error={error}
          onRetry={loadReports}
          searchPlaceholder="Tìm sản phẩm bán chạy..."
          searchKeys={["MaSP", "TenSP"]}
          getRowKey={(r) => r.MaSP}
        />
      )}

      {tab === "nhap-hang" && (
        <div className="space-y-6">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <StatCard
              label="Tổng số phiếu nhập"
              value={formatNumber(importSummary?.tongHop?.TongSoPhieu)}
              icon={BarChart3}
              tone="navy"
              loading={loading}
            />
            <StatCard
              label="Tổng SL thực nhận"
              value={formatNumber(importSummary?.tongHop?.TongThucNhan)}
              icon={ArrowDownToLine}
              tone="royal"
              loading={loading}
            />
            <StatCard
              label="Tổng giá trị nhập"
              value={formatVnd(importSummary?.tongHop?.TongGiaTriNhap)}
              icon={TrendingUp}
              tone="emerald"
              loading={loading}
            />
          </div>

          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <div className="rounded-xl border border-[#E2E8F0] bg-white p-6">
              <h3 className="mb-4 text-base font-semibold text-[#0F172A]">
                Giá trị nhập theo Nhà cung cấp
              </h3>
              <HorizontalBarChart
                data={(importSummary?.theoNhaCungCap || []).map((r) => ({
                  label: String(r.TenNCC || r.MaNCC),
                  secondaryLabel: `${r.SoPhieuNhap} phiếu • ${r.TongThucNhan} SP`,
                  value: Number(r.TongGiaTriNhap || 0),
                }))}
                accentColor="#0F2942"
              />
            </div>

            <div className="rounded-xl border border-[#E2E8F0] bg-white p-6">
              <h3 className="mb-4 text-base font-semibold text-[#0F172A]">
                Giá trị nhập theo Kho
              </h3>
              <HorizontalBarChart
                data={(importSummary?.theoKho || []).map((r) => ({
                  label: String(r.TenKho || r.MaKho),
                  secondaryLabel: `${r.SoPhieuNhap} phiếu • ${r.TongThucNhan} SP`,
                  value: Number(r.TongGiaTriNhap || 0),
                }))}
                accentColor="#059669"
              />
            </div>
          </div>
        </div>
      )}
    </AppShell>
  );
}

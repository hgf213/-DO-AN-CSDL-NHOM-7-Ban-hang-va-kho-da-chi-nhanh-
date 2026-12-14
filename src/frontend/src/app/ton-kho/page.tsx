"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import { Warehouse, History, AlertTriangle, CheckCircle2, Clock } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { StatCard } from "@/components/ui/StatCard";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { bienDongTonKhoApi, khoApi, sanPhamApi, tonKhoApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { formatDateTime, formatNumber } from "@/utils/format";
import type { BienDongTonKho, Kho, SanPham, TonKho } from "@/types/api";

export default function TonKhoPage() {
  const { hasRole } = useAuth();
  const canViewHistory = hasRole("ADMIN", "VT01", "VT02", "VT04");

  const [tab, setTab] = useState<"stock" | "history">("stock");
  const [items, setItems] = useState<TonKho[]>([]);
  const [history, setHistory] = useState<BienDongTonKho[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [products, setProducts] = useState<SanPham[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [filterKho, setFilterKho] = useState("");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [tk, k, sp, hist] = await Promise.all([
        tonKhoApi.getAll(filterKho ? { maKho: filterKho } : undefined),
        khoApi.getAll().catch(() => [] as Kho[]),
        sanPhamApi.getAll().catch(() => [] as SanPham[]),
        canViewHistory
          ? bienDongTonKhoApi.getAll({ maKho: filterKho || undefined, limit: 200 }).catch(() => [])
          : Promise.resolve([] as BienDongTonKho[]),
      ]);
      setItems(tk);
      setWarehouses(k);
      setProducts(sp);
      setHistory(hist);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải tồn kho");
    } finally {
      setLoading(false);
    }
  }, [filterKho, canViewHistory]);

  useEffect(() => {
    const id = setTimeout(() => {
      void loadData();
    }, 0);
    return () => clearTimeout(id);
  }, [loadData]);

  const productNameMap = useMemo(() => {
    const m = new Map<string, string>();
    for (const p of products) m.set(p.maSP, p.tenSP);
    return m;
  }, [products]);

  const warehouseNameMap = useMemo(() => {
    const m = new Map<string, string>();
    for (const w of warehouses) m.set(w.MaKho, w.TenKho);
    return m;
  }, [warehouses]);

  const summary = useMemo(() => {
    let sellable = 0;
    let damaged = 0;
    let pending = 0;
    for (const i of items) {
      if (i.TrangThaiHang === "Hàng bán được") sellable += i.SoLuongTon || 0;
      else if (i.TrangThaiHang === "Chờ kiểm tra") pending += i.SoLuongTon || 0;
      else damaged += i.SoLuongTon || 0;
    }
    return { sellable, damaged, pending, total: sellable + damaged + pending };
  }, [items]);

  const enrichedStock = useMemo(
    () =>
      items.map((i) => ({
        ...i,
        TenSP: productNameMap.get(i.MaSP) || i.MaSP,
        TenKho: warehouseNameMap.get(i.MaKho) || i.MaKho,
      })),
    [items, productNameMap, warehouseNameMap]
  );

  const stockColumns: Column<(typeof enrichedStock)[number] & Record<string, unknown>>[] = [
    {
      key: "MaKho",
      header: "Kho hàng",
      render: (item) => (
        <div>
          <div className="font-medium text-[#0F172A]">{item.TenKho}</div>
          <div className="font-mono text-xs text-[#64748B]">{item.MaKho}</div>
        </div>
      ),
    },
    {
      key: "MaSP",
      header: "Sản phẩm",
      render: (item) => (
        <div>
          <div className="font-medium text-[#0F172A]">{item.TenSP}</div>
          <div className="font-mono text-xs text-[#64748B]">{item.MaSP}</div>
        </div>
      ),
    },
    {
      key: "TrangThaiHang",
      header: "Phân loại tồn",
      render: (item) => <StatusBadge status={item.TrangThaiHang} />,
    },
    {
      key: "SoLuongTon",
      header: "Số lượng tồn",
      className: "text-right",
      render: (item) => (
        <span
          className={`text-sm font-bold tabular-nums ${
            item.TrangThaiHang === "Hàng bán được" && item.SoLuongTon <= 10
              ? "text-[#E11D48]"
              : "text-[#0F172A]"
          }`}
        >
          {formatNumber(item.SoLuongTon)}
        </span>
      ),
    },
    {
      key: "NgayCapNhat",
      header: "Cập nhật gần nhất",
      render: (item) => (
        <span className="text-xs text-[#64748B]">{formatDateTime(item.NgayCapNhat)}</span>
      ),
    },
  ];

  const historyColumns: Column<BienDongTonKho & Record<string, unknown>>[] = [
    {
      key: "ThoiGian",
      header: "Thời gian",
      render: (item) => (
        <span className="text-xs text-[#475569]">{formatDateTime(item.ThoiGian)}</span>
      ),
    },
    { key: "MaKho", header: "Kho" },
    {
      key: "MaSP",
      header: "Mã SP",
      render: (item) => <span className="font-mono text-xs font-semibold">{item.MaSP}</span>,
    },
    { key: "LoaiNghiepVu", header: "Nghiệp vụ" },
    {
      key: "MaChungTu",
      header: "Chứng từ",
      render: (item) => <span className="font-mono text-xs">{item.MaChungTu}</span>,
    },
    {
      key: "TrangThaiHang",
      header: "Loại hàng",
      render: (item) => <StatusBadge status={item.TrangThaiHang} />,
    },
    {
      key: "SoLuongThayDoi",
      header: "Biến động",
      className: "text-right",
      render: (item) => (
        <span
          className={`font-bold tabular-nums ${
            item.SoLuongThayDoi >= 0 ? "text-[#059669]" : "text-[#E11D48]"
          }`}
        >
          {item.SoLuongThayDoi > 0 ? `+${item.SoLuongThayDoi}` : item.SoLuongThayDoi}
        </span>
      ),
    },
    {
      key: "SoLuongSau",
      header: "Tồn sau",
      className: "text-right",
      render: (item) => <span className="font-semibold tabular-nums">{item.SoLuongSau}</span>,
    },
    { key: "NguoiThucHien", header: "Thực hiện" },
  ];

  return (
    <AppShell title="Kho & Tồn kho">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Kho & Tồn kho" }]}
        title="Quản lý Kho & Tồn kho"
        description="Giám sát số lượng tồn theo từng trạng thái chất lượng và nhật ký biến động chi tiết."
        actions={
          canViewHistory && (
            <div className="inline-flex rounded-lg border border-[#E2E8F0] bg-white p-1">
              <button
                type="button"
                onClick={() => setTab("stock")}
                className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-semibold cursor-pointer ${
                  tab === "stock"
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                <Warehouse className="h-3.5 w-3.5" />
                Tồn kho hiện tại
              </button>
              <button
                type="button"
                onClick={() => setTab("history")}
                className={`inline-flex items-center gap-1.5 rounded-md px-3.5 py-1.5 text-xs font-semibold cursor-pointer ${
                  tab === "history"
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                <History className="h-3.5 w-3.5" />
                Lịch sử biến động ({history.length})
              </button>
            </div>
          )
        }
      />

      <div className="mb-6 grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard
          label="Tổng tồn kho"
          value={formatNumber(summary.total)}
          icon={Warehouse}
          tone="navy"
          loading={loading}
        />
        <StatCard
          label="Hàng bán được"
          value={formatNumber(summary.sellable)}
          icon={CheckCircle2}
          tone="emerald"
          loading={loading}
        />
        <StatCard
          label="Chờ kiểm tra"
          value={formatNumber(summary.pending)}
          icon={Clock}
          tone="amber"
          loading={loading}
        />
        <StatCard
          label="Hàng hỏng / Hết hạn"
          value={formatNumber(summary.damaged)}
          icon={AlertTriangle}
          tone="rose"
          loading={loading}
        />
      </div>

      {tab === "stock" ? (
        <DataTable
          data={enrichedStock as ((typeof enrichedStock)[number] & Record<string, unknown>)[]}
          columns={stockColumns}
          loading={loading}
          error={error}
          onRetry={loadData}
          searchPlaceholder="Tìm theo mã SP, tên sản phẩm, mã kho..."
          searchKeys={["MaSP", "TenSP", "MaKho", "TenKho"]}
          filterKey="TrangThaiHang"
          filterLabel="Tất cả phân loại"
          filterOptions={[
            { label: "Hàng bán được", value: "Hàng bán được" },
            { label: "Hàng hỏng", value: "Hàng hỏng" },
            { label: "Hàng hết hạn", value: "Hàng hết hạn" },
            { label: "Chờ kiểm tra", value: "Chờ kiểm tra" },
          ]}
          extraFilters={
            warehouses.length > 0 && (
              <select
                value={filterKho}
                onChange={(e) => setFilterKho(e.target.value)}
                aria-label="Lọc theo kho"
                className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-2 text-sm text-[#0F172A] cursor-pointer"
              >
                <option value="">Tất cả kho</option>
                {warehouses.map((w) => (
                  <option key={w.MaKho} value={w.MaKho}>
                    {w.TenKho} ({w.MaKho})
                  </option>
                ))}
              </select>
            )
          }
          getRowKey={(item) => `${item.MaKho}-${item.MaSP}-${item.TrangThaiHang}`}
        />
      ) : (
        <DataTable
          data={history as (BienDongTonKho & Record<string, unknown>)[]}
          columns={historyColumns}
          loading={loading}
          error={error}
          onRetry={loadData}
          searchPlaceholder="Tìm mã SP, chứng từ, nghiệp vụ..."
          searchKeys={["MaSP", "MaChungTu", "LoaiNghiepVu", "NguoiThucHien", "MaKho"]}
          getRowKey={(item) => String(item.MaBD)}
        />
      )}
    </AppShell>
  );
}

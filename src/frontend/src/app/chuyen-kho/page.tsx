"use client";

import React, { useCallback, useEffect, useState } from "react";
import {
  Plus,
  Check,
  Truck,
  PackageCheck,
  AlertTriangle,
  XCircle,
  Ban,
  Eye,
  Trash2,
} from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { khoApi, phieuChuyenApi, sanPhamApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, generateDocCode } from "@/utils/format";
import type { Kho, PhieuChuyen, SanPham } from "@/types/api";

export default function ChuyenKhoPage() {
  const { user, hasRole } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<PhieuChuyen[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [products, setProducts] = useState<SanPham[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [detail, setDetail] = useState<PhieuChuyen | null>(null);
  const [history, setHistory] = useState<Array<Record<string, unknown>>>([]);
  const [createOpen, setCreateOpen] = useState(false);
  const [saving, setSaving] = useState(false);

  // Create form
  const [maPC, setMaPC] = useState("");
  const [khoGui, setKhoGui] = useState("");
  const [khoNhan, setKhoNhan] = useState("");
  const [lines, setLines] = useState<Array<{ maSP: string; soLuongXuat: number }>>([]);

  // Export / Receipt modals
  const [exportTarget, setExportTarget] = useState<PhieuChuyen | null>(null);
  const [exportQtys, setExportQtys] = useState<Record<string, number>>({});

  const [receiptTarget, setReceiptTarget] = useState<PhieuChuyen | null>(null);
  const [receiptQtys, setReceiptQtys] = useState<Record<string, number>>({});
  const [ketThucNhan, setKetThucNhan] = useState(false);

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "duyet" | "tu-choi" | "huy" | "xu-ly-chenh-lech";
  } | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const canCreate = hasRole("VT02", "VT04");
  const canApprove = hasRole("ADMIN", "VT01", "VT02");
  const isWarehouseStaff = hasRole("VT04");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [pc, k, sp] = await Promise.all([
        phieuChuyenApi.getAll(),
        khoApi.getAll().catch(() => [] as Kho[]),
        sanPhamApi.getAll().catch(() => [] as SanPham[]),
      ]);
      setList(pc);
      setWarehouses(k);
      setProducts(sp);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải phiếu chuyển kho");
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

  const branchWarehouses = warehouses.filter((w) => w.LoaiKho !== "Tổng kho");

  const openCreate = () => {
    setMaPC(generateDocCode("PC"));
    const defaultSrc = user?.maKho || warehouses[0]?.MaKho || "";
    const defaultDest =
      branchWarehouses.find((w) => w.MaKho !== defaultSrc)?.MaKho ||
      branchWarehouses[0]?.MaKho ||
      "";
    setKhoGui(defaultSrc);
    setKhoNhan(defaultDest);
    setLines([{ maSP: products[0]?.maSP || "", soLuongXuat: 1 }]);
    setCreateOpen(true);
  };

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!maPC.trim() || !khoGui || !khoNhan || khoGui === khoNhan) {
      showToast("Kho gửi và kho nhận phải hợp lệ và khác nhau.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuChuyenApi.create({ maPC: maPC.trim(), khoGui, khoNhan, chiTiet: lines });
      showToast(`Đã lập phiếu chuyển kho ${maPC}.`, "success");
      setCreateOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lập phiếu chuyển thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const openExport = async (id: string) => {
    try {
      const full = await phieuChuyenApi.getById(id);
      const q: Record<string, number> = {};
      for (const c of full.chiTiet || []) q[c.MaSP] = c.SoLuongXuat;
      setExportQtys(q);
      setExportTarget(full);
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lỗi tải phiếu", "error");
    }
  };

  const handleExportSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!exportTarget) return;
    setSaving(true);
    try {
      await phieuChuyenApi.xacNhanXuat(exportTarget.MaPC, {
        chiTiet: (exportTarget.chiTiet || []).map((c) => ({
          maSP: c.MaSP,
          soLuongThucXuat: exportQtys[c.MaSP] ?? 0,
        })),
      });
      showToast(`Đã xác nhận xuất kho cho ${exportTarget.MaPC}.`, "success");
      setExportTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Xuất kho thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const openReceipt = async (id: string) => {
    try {
      const full = await phieuChuyenApi.getById(id);
      const q: Record<string, number> = {};
      for (const c of full.chiTiet || []) {
        q[c.MaSP] = Math.max(
          0,
          (c.SoLuongDangVanChuyen || 0) - (c.SoLuongNhan || 0)
        );
      }
      setReceiptQtys(q);
      setKetThucNhan(false);
      setReceiptTarget(full);
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lỗi tải phiếu", "error");
    }
  };

  const handleReceiptSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!receiptTarget) return;
    const chiTiet = Object.entries(receiptQtys)
      .filter(([, qty]) => qty > 0)
      .map(([maSP, soLuongNhan]) => ({ maSP, soLuongNhan }));
    if (chiTiet.length === 0) {
      showToast("Nhập ít nhất 1 sản phẩm có số lượng nhận > 0.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuChuyenApi.xacNhanNhan(receiptTarget.MaPC, {
        chiTiet,
        ketThucNhan,
      });
      showToast(`Đã xác nhận nhận hàng cho ${receiptTarget.MaPC}.`, "success");
      setReceiptTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Nhận kho thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleConfirmAction = async (text?: string) => {
    if (!confirmAction) return;
    setActionBusy(true);
    try {
      if (confirmAction.type === "duyet") {
        await phieuChuyenApi.duyet(confirmAction.id);
        showToast("Đã duyệt phiếu chuyển kho.", "success");
      } else if (confirmAction.type === "xu-ly-chenh-lech") {
        await phieuChuyenApi.xuLyChenhLech(confirmAction.id, text || "Đã xử lý chênh lệch");
        showToast("Đã xử lý chênh lệch và hoàn tất phiếu chuyển.", "success");
      } else if (confirmAction.type === "tu-choi") {
        await phieuChuyenApi.tuChoi(confirmAction.id, text || "Từ chối");
        showToast("Đã từ chối phiếu chuyển kho.", "info");
      } else {
        await phieuChuyenApi.huy(confirmAction.id);
        showToast("Đã hủy phiếu chuyển kho.", "info");
      }
      setConfirmAction(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setActionBusy(false);
    }
  };

  const openDetail = async (id: string) => {
    try {
      const [full, hist] = await Promise.all([
        phieuChuyenApi.getById(id),
        phieuChuyenApi.getHistory(id).catch(() => []),
      ]);
      setDetail(full);
      setHistory(hist);
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải chi tiết", "error");
    }
  };

  const columns: Column<PhieuChuyen & Record<string, unknown>>[] = [
    {
      key: "MaPC",
      header: "Mã PC",
      render: (item) => <span className="font-mono font-semibold">{item.MaPC}</span>,
    },
    { key: "KhoGui", header: "Kho gửi" },
    { key: "KhoNhan", header: "Kho nhận" },
    {
      key: "NgayLap",
      header: "Ngày lập",
      render: (item) => <span className="text-xs text-[#475569]">{formatDateTime(item.NgayLap)}</span>,
    },
    {
      key: "TrangThai",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.TrangThai} />,
    },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) => (
        <div className="inline-flex items-center justify-end gap-1.5">
          <button
            type="button"
            title="Chi tiết & lịch sử"
            onClick={() => openDetail(item.MaPC)}
            className="rounded-lg border border-[#E2E8F0] p-1.5 text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
          >
            <Eye className="h-3.5 w-3.5" />
          </button>
          {item.TrangThai === "Chờ duyệt" && canApprove && (
            <button
              type="button"
              onClick={() => setConfirmAction({ id: item.MaPC, type: "duyet" })}
              className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
            >
              <Check className="h-3.5 w-3.5" />
              Duyệt
            </button>
          )}
          {item.TrangThai === "Đã duyệt" && isWarehouseStaff && (
            <button
              type="button"
              onClick={() => openExport(item.MaPC)}
              className="inline-flex items-center gap-1 rounded-lg bg-blue-50 px-2.5 py-1 text-xs font-semibold text-[#1D4ED8] hover:bg-blue-100 cursor-pointer"
            >
              <Truck className="h-3.5 w-3.5" />
              Xuất kho
            </button>
          )}
          {["Đang vận chuyển", "Nhận một phần"].includes(item.TrangThai) &&
            isWarehouseStaff && (
              <button
                type="button"
                onClick={() => openReceipt(item.MaPC)}
                className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
              >
                <PackageCheck className="h-3.5 w-3.5" />
                Nhận kho
              </button>
            )}
          {item.TrangThai === "Chờ xử lý chênh lệch" && canApprove && (
            <button
              type="button"
              onClick={() =>
                setConfirmAction({ id: item.MaPC, type: "xu-ly-chenh-lech" })
              }
              className="inline-flex items-center gap-1 rounded-lg bg-amber-50 px-2.5 py-1 text-xs font-semibold text-[#D97706] hover:bg-amber-100 cursor-pointer"
            >
              <AlertTriangle className="h-3.5 w-3.5" />
              Xử lý CL
            </button>
          )}
          {["Chờ duyệt", "Đã duyệt"].includes(item.TrangThai) && canApprove && (
            <button
              type="button"
              title="Từ chối"
              onClick={() => setConfirmAction({ id: item.MaPC, type: "tu-choi" })}
              className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
            >
              <XCircle className="h-4 w-4" />
            </button>
          )}
          {["Chờ duyệt", "Đã duyệt"].includes(item.TrangThai) && canCreate && (
            <button
              type="button"
              title="Hủy"
              onClick={() => setConfirmAction({ id: item.MaPC, type: "huy" })}
              className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 cursor-pointer"
            >
              <Ban className="h-4 w-4" />
            </button>
          )}
        </div>
      ),
    },
  ];

  return (
    <AppShell title="Chuyển kho">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Chuyển kho" }]}
        title="Điều chuyển hàng hóa nội bộ"
        description="Hỗ trợ chuyển từ Tổng kho → Kho chi nhánh hoặc Kho chi nhánh → Kho chi nhánh; theo dõi vận chuyển từng phần & xử lý chênh lệch."
        actions={
          canCreate && (
            <button
              type="button"
              onClick={openCreate}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Lập phiếu chuyển
            </button>
          )
        }
      />

      <DataTable
        data={list as (PhieuChuyen & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã phiếu chuyển, kho gửi, kho nhận..."
        searchKeys={["MaPC", "KhoGui", "KhoNhan", "TrangThai"]}
        filterKey="TrangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Chờ duyệt", value: "Chờ duyệt" },
          { label: "Đã duyệt", value: "Đã duyệt" },
          { label: "Đang vận chuyển", value: "Đang vận chuyển" },
          { label: "Nhận một phần", value: "Nhận một phần" },
          { label: "Chờ xử lý chênh lệch", value: "Chờ xử lý chênh lệch" },
          { label: "Đã hoàn tất", value: "Đã hoàn tất" },
          { label: "Từ chối", value: "Từ chối" },
          { label: "Đã hủy", value: "Đã hủy" },
        ]}
        getRowKey={(item) => item.MaPC}
      />

      {/* Create Transfer Modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Lập phiếu chuyển kho"
        subtitle="Chỉ hỗ trợ chiều Tổng kho → Kho chi nhánh hoặc Kho chi nhánh → Kho chi nhánh."
        size="lg"
        footer={
          <>
            <button
              type="button"
              onClick={() => setCreateOpen(false)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="create-transfer-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer disabled:opacity-50"
            >
              {saving ? "Đang tạo..." : "Tạo phiếu chuyển"}
            </button>
          </>
        }
      >
        <form id="create-transfer-form" onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã phiếu chuyển
              </label>
              <input
                type="text"
                required
                value={maPC}
                onChange={(e) => setMaPC(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho gửi
              </label>
              <select
                value={khoGui}
                onChange={(e) => setKhoGui(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {warehouses.map((w) => (
                  <option key={w.MaKho} value={w.MaKho}>
                    {w.TenKho} ({w.LoaiKho})
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho nhận (Kho chi nhánh)
              </label>
              <select
                value={khoNhan}
                onChange={(e) => setKhoNhan(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {branchWarehouses.map((w) => (
                  <option key={w.MaKho} value={w.MaKho}>
                    {w.TenKho} ({w.MaKho})
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="space-y-2">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase text-[#475569]">
                Sản phẩm điều chuyển
              </span>
              <button
                type="button"
                onClick={() =>
                  setLines([...lines, { maSP: products[0]?.maSP || "", soLuongXuat: 1 }])
                }
                className="text-xs font-semibold text-[#1D4ED8] hover:underline cursor-pointer"
              >
                + Thêm sản phẩm
              </button>
            </div>
            {lines.map((row, idx) => (
              <div key={idx} className="grid grid-cols-12 gap-2 items-center">
                <select
                  value={row.maSP}
                  onChange={(e) => {
                    const next = [...lines];
                    next[idx] = { ...row, maSP: e.target.value };
                    setLines(next);
                  }}
                  className="col-span-8 rounded-lg border border-[#E2E8F0] px-2.5 py-2 text-sm"
                >
                  {products.map((p) => (
                    <option key={p.maSP} value={p.maSP}>
                      {p.maSP} — {p.tenSP}
                    </option>
                  ))}
                </select>
                <input
                  type="number"
                  min={1}
                  value={row.soLuongXuat}
                  onChange={(e) => {
                    const next = [...lines];
                    next[idx] = { ...row, soLuongXuat: Number(e.target.value) };
                    setLines(next);
                  }}
                  className="col-span-3 rounded-lg border border-[#E2E8F0] px-2.5 py-2 text-sm"
                />
                <button
                  type="button"
                  disabled={lines.length === 1}
                  onClick={() => setLines(lines.filter((_, i) => i !== idx))}
                  className="col-span-1 flex justify-center p-1.5 text-slate-400 hover:text-[#E11D48] disabled:opacity-30 cursor-pointer"
                >
                  <Trash2 className="h-4 w-4" />
                </button>
              </div>
            ))}
          </div>
        </form>
      </Modal>

      {/* Export Modal */}
      <Modal
        open={!!exportTarget}
        onClose={() => setExportTarget(null)}
        title={`Xác nhận xuất kho — ${exportTarget?.MaPC || ""}`}
        size="md"
        footer={
          <>
            <button
              type="button"
              onClick={() => setExportTarget(null)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="export-transfer-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang xuất..." : "Xác nhận xuất kho"}
            </button>
          </>
        }
      >
        <form id="export-transfer-form" onSubmit={handleExportSubmit} className="space-y-3">
          {(exportTarget?.chiTiet || []).map((c) => (
            <div
              key={c.MaSP}
              className="flex items-center justify-between gap-4 rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] p-3"
            >
              <div>
                <div className="font-mono text-xs font-bold">{c.MaSP}</div>
                <div className="text-xs text-[#64748B]">Dự kiến xuất: {c.SoLuongXuat}</div>
              </div>
              <input
                type="number"
                min={0}
                max={c.SoLuongXuat}
                value={exportQtys[c.MaSP] ?? 0}
                onChange={(e) =>
                  setExportQtys({ ...exportQtys, [c.MaSP]: Number(e.target.value) })
                }
                className="w-24 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm text-right"
              />
            </div>
          ))}
        </form>
      </Modal>

      {/* Receipt Modal */}
      <Modal
        open={!!receiptTarget}
        onClose={() => setReceiptTarget(null)}
        title={`Xác nhận nhận kho — ${receiptTarget?.MaPC || ""}`}
        size="md"
        footer={
          <>
            <button
              type="button"
              onClick={() => setReceiptTarget(null)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="receipt-transfer-form"
              disabled={saving}
              className="rounded-lg bg-[#059669] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang nhận..." : "Xác nhận nhận hàng"}
            </button>
          </>
        }
      >
        <form id="receipt-transfer-form" onSubmit={handleReceiptSubmit} className="space-y-3">
          {(receiptTarget?.chiTiet || []).map((c) => {
            const remaining = Math.max(
              0,
              (c.SoLuongDangVanChuyen || 0) - (c.SoLuongNhan || 0)
            );
            return (
              <div
                key={c.MaSP}
                className="flex items-center justify-between gap-4 rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] p-3"
              >
                <div>
                  <div className="font-mono text-xs font-bold">{c.MaSP}</div>
                  <div className="text-xs text-[#64748B]">
                    Đang vận chuyển còn lại: {remaining}
                  </div>
                </div>
                <input
                  type="number"
                  min={0}
                  max={remaining}
                  value={receiptQtys[c.MaSP] ?? 0}
                  onChange={(e) =>
                    setReceiptQtys({ ...receiptQtys, [c.MaSP]: Number(e.target.value) })
                  }
                  className="w-24 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm text-right"
                />
              </div>
            );
          })}
          <label className="flex items-center gap-2 pt-2 text-xs font-medium text-[#475569] cursor-pointer">
            <input
              type="checkbox"
              checked={ketThucNhan}
              onChange={(e) => setKetThucNhan(e.target.checked)}
              className="rounded border-[#E2E8F0]"
            />
            Kết thúc nhận hàng (nếu thiếu sẽ chuyển sang Chờ xử lý chênh lệch)
          </label>
        </form>
      </Modal>

      {/* Detail + Status History Modal */}
      <Modal
        open={!!detail}
        onClose={() => setDetail(null)}
        title={`Phiếu chuyển kho ${detail?.MaPC || ""}`}
        subtitle={`${detail?.KhoGui || ""} → ${detail?.KhoNhan || ""}`}
        size="lg"
      >
        {detail && (
          <div className="space-y-5">
            <StatusBadge status={detail.TrangThai} />
            <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold text-[#64748B]">
                  <tr>
                    <th className="px-4 py-2.5">Mã SP</th>
                    <th className="px-4 py-2.5 text-right">Kế hoạch</th>
                    <th className="px-4 py-2.5 text-right">Thực xuất</th>
                    <th className="px-4 py-2.5 text-right">Đã nhận</th>
                    <th className="px-4 py-2.5 text-right">Chênh lệch</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {(detail.chiTiet || []).map((c) => (
                    <tr key={c.MaSP}>
                      <td className="px-4 py-2.5 font-mono text-xs font-semibold">{c.MaSP}</td>
                      <td className="px-4 py-2.5 text-right tabular-nums">{c.SoLuongXuat}</td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongDangVanChuyen ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongNhan ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right font-semibold text-[#D97706] tabular-nums">
                        {c.SoLuongChenhLech ?? 0}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {history.length > 0 && (
              <div>
                <h4 className="mb-2 text-xs font-semibold uppercase tracking-wide text-[#64748B]">
                  Lịch sử trạng thái
                </h4>
                <div className="space-y-2 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3 text-xs">
                  {history.map((h, idx) => (
                    <div key={idx} className="flex justify-between gap-2">
                      <span>
                        <strong>{String(h.TrangThaiCu || "Mới")}</strong> →{" "}
                        <strong className="text-[#1D4ED8]">{String(h.TrangThaiMoi)}</strong> (
                        {String(h.NguoiThucHien)})
                      </span>
                      <span className="text-[#64748B]">
                        {formatDateTime(String(h.ThoiDiem || ""))}
                      </span>
                    </div>
                  ))}
                </div>
              </div>
            )}
          </div>
        )}
      </Modal>

      <ConfirmModal
        open={!!confirmAction}
        title={
          confirmAction?.type === "duyet"
            ? "Duyệt phiếu chuyển kho"
            : confirmAction?.type === "xu-ly-chenh-lech"
            ? "Xử lý chênh lệch chuyển kho"
            : confirmAction?.type === "tu-choi"
            ? "Từ chối phiếu chuyển kho"
            : "Hủy phiếu chuyển kho"
        }
        message={`Xác nhận thực hiện thao tác cho phiếu chuyển "${confirmAction?.id}"?`}
        destructive={confirmAction?.type === "tu-choi" || confirmAction?.type === "huy"}
        requireReason={
          confirmAction?.type === "tu-choi" ||
          confirmAction?.type === "xu-ly-chenh-lech"
        }
        reasonLabel={
          confirmAction?.type === "xu-ly-chenh-lech"
            ? "Nội dung xử lý chênh lệch"
            : "Lý do từ chối"
        }
        loading={actionBusy}
        onConfirm={handleConfirmAction}
        onCancel={() => setConfirmAction(null)}
      />
    </AppShell>
  );
}

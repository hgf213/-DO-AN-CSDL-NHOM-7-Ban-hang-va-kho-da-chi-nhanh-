"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Check, XCircle, Ban } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { hangHuyApi, khoApi, sanPhamApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, generateDocCode } from "@/utils/format";
import type { HangHuy, Kho, SanPham } from "@/types/api";

export default function HangHuyPage() {
  const { user, hasRole } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<HangHuy[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [products, setProducts] = useState<SanPham[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [createOpen, setCreateOpen] = useState(false);
  const [saving, setSaving] = useState(false);
  const [maHH, setMaHH] = useState("");
  const [maKho, setMaKho] = useState("");
  const [maSP, setMaSP] = useState("");
  const [trangThaiHangGoc, setTrangThaiHangGoc] = useState("Hàng hỏng");
  const [soLuong, setSoLuong] = useState(1);
  const [lyDo, setLyDo] = useState("");

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "phe-duyet" | "tu-choi" | "huy";
  } | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const canCreate = hasRole("VT04");
  const canApprove = hasRole("ADMIN", "VT01", "VT02");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [hh, k, sp] = await Promise.all([
        hangHuyApi.getAll(),
        khoApi.getAll().catch(() => [] as Kho[]),
        sanPhamApi.getAll().catch(() => [] as SanPham[]),
      ]);
      setList(hh);
      setWarehouses(k);
      setProducts(sp);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh sách hàng hủy");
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

  const openCreate = () => {
    setMaHH(generateDocCode("HH"));
    setMaKho(user?.maKho || warehouses[0]?.MaKho || "");
    setMaSP(products[0]?.maSP || "");
    setTrangThaiHangGoc("Hàng hỏng");
    setSoLuong(1);
    setLyDo("");
    setCreateOpen(true);
  };

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!maHH.trim() || !maKho || !maSP || !lyDo.trim()) {
      showToast("Vui lòng điền đầy đủ thông tin phiếu hủy.", "error");
      return;
    }
    setSaving(true);
    try {
      await hangHuyApi.create({
        maHH: maHH.trim(),
        maKho,
        maSP,
        trangThaiHangGoc,
        soLuong,
        lyDo: lyDo.trim(),
      });
      showToast(`Đã lập phiếu hủy ${maHH}.`, "success");
      setCreateOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lập phiếu thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleConfirmAction = async (reason?: string) => {
    if (!confirmAction) return;
    setActionBusy(true);
    try {
      if (confirmAction.type === "phe-duyet") {
        await hangHuyApi.pheDuyet(confirmAction.id);
        showToast("Đã phê duyệt hủy hàng và trừ tồn kho.", "success");
      } else if (confirmAction.type === "tu-choi") {
        await hangHuyApi.tuChoi(confirmAction.id, reason || "Từ chối");
        showToast("Đã từ chối phiếu hủy hàng.", "info");
      } else {
        await hangHuyApi.huy(confirmAction.id);
        showToast("Đã hủy phiếu yêu cầu.", "info");
      }
      setConfirmAction(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setActionBusy(false);
    }
  };

  const columns: Column<HangHuy & Record<string, unknown>>[] = [
    {
      key: "MaHH",
      header: "Mã HH",
      render: (item) => <span className="font-mono font-semibold">{item.MaHH}</span>,
    },
    { key: "MaKho", header: "Kho" },
    {
      key: "MaSP",
      header: "Mã SP",
      render: (item) => <span className="font-mono text-xs">{item.MaSP}</span>,
    },
    {
      key: "TrangThaiHangGoc",
      header: "Nguồn hàng",
      render: (item) => <StatusBadge status={item.TrangThaiHangGoc} />,
    },
    {
      key: "SoLuong",
      header: "SL hủy",
      className: "text-right",
      render: (item) => <span className="font-bold tabular-nums">{item.SoLuong}</span>,
    },
    { key: "LyDo", header: "Lý do" },
    {
      key: "NgayHuy",
      header: "Ngày lập",
      render: (item) => <span className="text-xs text-[#475569]">{formatDateTime(item.NgayHuy)}</span>,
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
      render: (item) =>
        item.TrangThai === "Chờ duyệt" ? (
          <div className="inline-flex items-center justify-end gap-1.5">
            {canApprove && (
              <>
                <button
                  type="button"
                  onClick={() => setConfirmAction({ id: item.MaHH, type: "phe-duyet" })}
                  className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
                >
                  <Check className="h-3.5 w-3.5" />
                  Duyệt hủy
                </button>
                <button
                  type="button"
                  title="Từ chối"
                  onClick={() => setConfirmAction({ id: item.MaHH, type: "tu-choi" })}
                  className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
                >
                  <XCircle className="h-4 w-4" />
                </button>
              </>
            )}
            <button
              type="button"
              title="Hủy phiếu"
              onClick={() => setConfirmAction({ id: item.MaHH, type: "huy" })}
              className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 cursor-pointer"
            >
              <Ban className="h-4 w-4" />
            </button>
          </div>
        ) : (
          <span className="text-xs text-[#94A3B8]">—</span>
        ),
    },
  ];

  return (
    <AppShell title="Quản lý Hàng hủy">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Hàng hủy" }]}
        title="Phiếu hủy hàng hỏng / hết hạn"
        description="Nhân viên kho lập đề xuất hủy từ tồn Hàng hỏng hoặc Hàng hết hạn; Quản lý phê duyệt để xuất hủy."
        actions={
          canCreate && (
            <button
              type="button"
              onClick={openCreate}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Lập phiếu hủy
            </button>
          )
        }
      />

      <DataTable
        data={list as (HangHuy & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã phiếu hủy, mã kho, mã SP..."
        searchKeys={["MaHH", "MaKho", "MaSP", "LyDo"]}
        filterKey="TrangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Chờ duyệt", value: "Chờ duyệt" },
          { label: "Đã duyệt", value: "Đã duyệt" },
          { label: "Từ chối", value: "Từ chối" },
          { label: "Đã hủy phiếu", value: "Đã hủy phiếu" },
        ]}
        getRowKey={(item) => item.MaHH}
      />

      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Lập phiếu hủy hàng"
        size="md"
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
              form="create-disposal-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang tạo..." : "Gửi đề xuất"}
            </button>
          </>
        }
      >
        <form id="create-disposal-form" onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã phiếu hủy
              </label>
              <input
                type="text"
                required
                value={maHH}
                onChange={(e) => setMaHH(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho
              </label>
              <select
                value={maKho}
                onChange={(e) => setMaKho(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {warehouses.map((w) => (
                  <option key={w.MaKho} value={w.MaKho}>
                    {w.TenKho} ({w.MaKho})
                  </option>
                ))}
              </select>
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Sản phẩm
              </label>
              <select
                value={maSP}
                onChange={(e) => setMaSP(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {products.map((p) => (
                  <option key={p.maSP} value={p.maSP}>
                    {p.maSP} — {p.tenSP}
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Nguồn hàng gốc
              </label>
              <select
                value={trangThaiHangGoc}
                onChange={(e) => setTrangThaiHangGoc(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                <option value="Hàng hỏng">Hàng hỏng</option>
                <option value="Hàng hết hạn">Hàng hết hạn</option>
              </select>
            </div>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Số lượng hủy
            </label>
            <input
              type="number"
              min={1}
              value={soLuong}
              onChange={(e) => setSoLuong(Number(e.target.value))}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Lý do hủy
            </label>
            <textarea
              rows={2}
              required
              value={lyDo}
              onChange={(e) => setLyDo(e.target.value)}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
        </form>
      </Modal>

      <ConfirmModal
        open={!!confirmAction}
        title={
          confirmAction?.type === "phe-duyet"
            ? "Phê duyệt hủy hàng"
            : confirmAction?.type === "tu-choi"
            ? "Từ chối phiếu hủy hàng"
            : "Hủy phiếu đề xuất"
        }
        message={`Xác nhận thực hiện thao tác cho phiếu "${confirmAction?.id}"?`}
        destructive={confirmAction?.type !== "phe-duyet"}
        requireReason={confirmAction?.type === "tu-choi"}
        reasonLabel="Lý do từ chối"
        loading={actionBusy}
        onConfirm={handleConfirmAction}
        onCancel={() => setConfirmAction(null)}
      />
    </AppShell>
  );
}

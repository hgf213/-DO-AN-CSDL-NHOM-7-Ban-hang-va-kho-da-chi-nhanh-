"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, ClipboardEdit, Check, XCircle, Ban, Eye } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { khoApi, phieuKiemKeApi, tonKhoApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, generateDocCode } from "@/utils/format";
import type { Kho, PhieuKiemKe } from "@/types/api";

export default function KiemKePage() {
  const { user, hasRole } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<PhieuKiemKe[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [detail, setDetail] = useState<PhieuKiemKe | null>(null);
  const [createOpen, setCreateOpen] = useState(false);
  const [recordTarget, setRecordTarget] = useState<PhieuKiemKe | null>(null);
  const [saving, setSaving] = useState(false);

  const [maPKK, setMaPKK] = useState("");
  const [maKho, setMaKho] = useState("");
  const [planItems, setPlanItems] = useState<
    Array<{ maSP: string; trangThaiHang: string; soLuongTon: number }>
  >([]);

  const [recordRows, setRecordRows] = useState<
    Array<{
      maSP: string;
      trangThaiHang: string;
      soLuongHeThong: number;
      soLuongThucTe: number;
      nguyenNhan: string;
    }>
  >([]);

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "phe-duyet" | "tu-choi" | "huy";
  } | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const canCreateOrApprove = hasRole("ADMIN", "VT01", "VT02");
  const canRecord = hasRole("VT04");
  const canCancel = hasRole("VT02", "VT04");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [pkk, k] = await Promise.all([
        phieuKiemKeApi.getAll(),
        khoApi.getAll().catch(() => [] as Kho[]),
      ]);
      setList(pkk);
      setWarehouses(k);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải phiếu kiểm kê");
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

  const loadPlanStockForWarehouse = async (whId: string) => {
    if (!whId) {
      setPlanItems([]);
      return;
    }
    try {
      const rows = await tonKhoApi.getAll({ maKho: whId });
      setPlanItems(
        rows
          .filter((r) => r.SoLuongTon > 0)
          .map((r) => ({
            maSP: r.MaSP,
            trangThaiHang: r.TrangThaiHang,
            soLuongTon: r.SoLuongTon,
          }))
      );
    } catch {
      setPlanItems([]);
    }
  };

  const openCreate = () => {
    const defaultWh =
      (user?.maChiNhanh
        ? warehouses.find((w) => w.MaChiNhanh === user.maChiNhanh)?.MaKho
        : warehouses[0]?.MaKho) || "";
    setMaPKK(generateDocCode("PKK"));
    setMaKho(defaultWh);
    setCreateOpen(true);
    void loadPlanStockForWarehouse(defaultWh);
  };

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!maPKK.trim() || !maKho || planItems.length === 0) {
      showToast("Kho kiểm kê phải có ít nhất 1 mặt hàng đang tồn kho > 0.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuKiemKeApi.create({
        maPKK: maPKK.trim(),
        maKho,
        chiTiet: planItems.map((i) => ({
          maSP: i.maSP,
          trangThaiHang: i.trangThaiHang,
        })),
      });
      showToast(`Đã lập phiếu kiểm kê ${maPKK}.`, "success");
      setCreateOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lập phiếu thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const openRecord = async (id: string) => {
    try {
      const full = await phieuKiemKeApi.getById(id);
      setRecordTarget(full);
      setRecordRows(
        (full.chiTiet || []).map((c) => ({
          maSP: c.MaSP,
          trangThaiHang: c.TrangThaiHang,
          soLuongHeThong: c.SoLuongHeThong ?? 0,
          soLuongThucTe: c.SoLuongThucTe ?? c.SoLuongHeThong ?? 0,
          nguyenNhan: c.NguyenNhan || "",
        }))
      );
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lỗi tải phiếu kiểm kê", "error");
    }
  };

  const handleRecordSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!recordTarget) return;
    setSaving(true);
    try {
      await phieuKiemKeApi.ghiNhan(recordTarget.MaPKK, {
        chiTiet: recordRows.map((r) => ({
          maSP: r.maSP,
          trangThaiHang: r.trangThaiHang,
          soLuongThucTe: r.soLuongThucTe,
          nguyenNhan: r.nguyenNhan.trim() || undefined,
        })),
      });
      showToast(`Đã ghi nhận số lượng thực tế cho ${recordTarget.MaPKK}.`, "success");
      setRecordTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Ghi nhận thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleConfirmAction = async (reason?: string) => {
    if (!confirmAction) return;
    setActionBusy(true);
    try {
      if (confirmAction.type === "phe-duyet") {
        await phieuKiemKeApi.pheDuyet(confirmAction.id);
        showToast("Đã phê duyệt kiểm kê và điều chỉnh tồn kho.", "success");
      } else if (confirmAction.type === "tu-choi") {
        await phieuKiemKeApi.tuChoi(confirmAction.id, reason || "Từ chối");
        showToast("Đã từ chối phiếu kiểm kê.", "info");
      } else {
        await phieuKiemKeApi.huy(confirmAction.id);
        showToast("Đã hủy phiếu kiểm kê.", "info");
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
      setDetail(await phieuKiemKeApi.getById(id));
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải chi tiết", "error");
    }
  };

  const columns: Column<PhieuKiemKe & Record<string, unknown>>[] = [
    {
      key: "MaPKK",
      header: "Mã PKK",
      render: (item) => <span className="font-mono font-semibold">{item.MaPKK}</span>,
    },
    { key: "MaKho", header: "Kho kiểm kê" },
    {
      key: "NgayKiemKe",
      header: "Ngày kiểm kê",
      render: (item) => (
        <span className="text-xs text-[#475569]">{formatDateTime(item.NgayKiemKe)}</span>
      ),
    },
    { key: "NguoiKiemKe", header: "NV kiểm kê", render: (item) => item.NguoiKiemKe || "—" },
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
            title="Chi tiết"
            onClick={() => openDetail(item.MaPKK)}
            className="rounded-lg border border-[#E2E8F0] p-1.5 text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
          >
            <Eye className="h-3.5 w-3.5" />
          </button>
          {item.TrangThai === "Đang kiểm kê" && canRecord && (
            <button
              type="button"
              onClick={() => openRecord(item.MaPKK)}
              className="inline-flex items-center gap-1 rounded-lg bg-blue-50 px-2.5 py-1 text-xs font-semibold text-[#1D4ED8] hover:bg-blue-100 cursor-pointer"
            >
              <ClipboardEdit className="h-3.5 w-3.5" />
              Ghi nhận
            </button>
          )}
          {item.TrangThai === "Chờ phê duyệt" && canCreateOrApprove && (
            <button
              type="button"
              onClick={() => setConfirmAction({ id: item.MaPKK, type: "phe-duyet" })}
              className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
            >
              <Check className="h-3.5 w-3.5" />
              Phê duyệt
            </button>
          )}
          {["Đang kiểm kê", "Chờ phê duyệt"].includes(item.TrangThai) &&
            canCreateOrApprove && (
              <button
                type="button"
                title="Từ chối"
                onClick={() => setConfirmAction({ id: item.MaPKK, type: "tu-choi" })}
                className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
              >
                <XCircle className="h-4 w-4" />
              </button>
            )}
          {item.TrangThai === "Đang kiểm kê" && canCancel && (
            <button
              type="button"
              title="Hủy"
              onClick={() => setConfirmAction({ id: item.MaPKK, type: "huy" })}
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
    <AppShell title="Kiểm kê kho">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Kiểm kê kho" }]}
        title="Quản lý Kiểm kê kho"
        description="Lập kế hoạch kiểm kê toàn bộ mặt hàng đang tồn trong kho, ghi nhận thực tế và phê duyệt điều chỉnh."
        actions={
          canCreateOrApprove && (
            <button
              type="button"
              onClick={openCreate}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Lập phiếu kiểm kê
            </button>
          )
        }
      />

      <DataTable
        data={list as (PhieuKiemKe & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã phiếu kiểm kê, mã kho..."
        searchKeys={["MaPKK", "MaKho", "TrangThai"]}
        filterKey="TrangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Đang kiểm kê", value: "Đang kiểm kê" },
          { label: "Chờ phê duyệt", value: "Chờ phê duyệt" },
          { label: "Đã phê duyệt", value: "Đã phê duyệt" },
          { label: "Từ chối", value: "Từ chối" },
          { label: "Đã hủy", value: "Đã hủy" },
        ]}
        getRowKey={(item) => item.MaPKK}
      />

      {/* Create Stocktake Modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Lập phiếu kiểm kê kho"
        subtitle="Hệ thống tự động nạp đầy đủ các mặt hàng đang có tồn kho > 0 của kho được chọn."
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
              form="create-stocktake-form"
              disabled={saving || planItems.length === 0}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer disabled:opacity-50"
            >
              {saving ? "Đang lập..." : `Tạo phiếu (${planItems.length} dòng)`}
            </button>
          </>
        }
      >
        <form id="create-stocktake-form" onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã phiếu kiểm kê
              </label>
              <input
                type="text"
                required
                value={maPKK}
                onChange={(e) => setMaPKK(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho kiểm kê
              </label>
              <select
                value={maKho}
                onChange={(e) => {
                  setMaKho(e.target.value);
                  void loadPlanStockForWarehouse(e.target.value);
                }}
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

          <div className="max-h-60 overflow-y-auto rounded-xl border border-[#E2E8F0]">
            {planItems.length === 0 ? (
              <p className="py-8 text-center text-xs text-[#64748B]">
                Kho này hiện không có mặt hàng tồn &gt; 0.
              </p>
            ) : (
              <table className="w-full text-left text-xs">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-[#64748B]">
                  <tr>
                    <th className="px-3 py-2">Mã SP</th>
                    <th className="px-3 py-2">Trạng thái hàng</th>
                    <th className="px-3 py-2 text-right">Tồn hệ thống</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {planItems.map((i) => (
                    <tr key={`${i.maSP}-${i.trangThaiHang}`}>
                      <td className="px-3 py-2 font-mono font-semibold">{i.maSP}</td>
                      <td className="px-3 py-2">
                        <StatusBadge status={i.trangThaiHang} />
                      </td>
                      <td className="px-3 py-2 text-right font-semibold tabular-nums">
                        {i.soLuongTon}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            )}
          </div>
        </form>
      </Modal>

      {/* Record Counts Modal */}
      <Modal
        open={!!recordTarget}
        onClose={() => setRecordTarget(null)}
        title={`Ghi nhận thực tế — ${recordTarget?.MaPKK || ""}`}
        size="xl"
        footer={
          <>
            <button
              type="button"
              onClick={() => setRecordTarget(null)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="record-stocktake-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Gửi kết quả kiểm kê"}
            </button>
          </>
        }
      >
        <form id="record-stocktake-form" onSubmit={handleRecordSubmit} className="space-y-3">
          {recordRows.map((row, idx) => {
            const diff = row.soLuongThucTe - row.soLuongHeThong;
            return (
              <div
                key={`${row.maSP}-${row.trangThaiHang}`}
                className="grid grid-cols-1 gap-3 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3 sm:grid-cols-12 sm:items-center"
              >
                <div className="sm:col-span-4">
                  <div className="font-mono text-xs font-bold">{row.maSP}</div>
                  <div className="mt-1">
                    <StatusBadge status={row.trangThaiHang} />
                  </div>
                </div>
                <div className="sm:col-span-2 text-xs">
                  <div className="text-[#64748B]">Hệ thống</div>
                  <div className="font-bold tabular-nums">{row.soLuongHeThong}</div>
                </div>
                <div className="sm:col-span-2">
                  <label className="mb-1 block text-[11px] text-[#64748B]">Thực tế</label>
                  <input
                    type="number"
                    min={0}
                    value={row.soLuongThucTe}
                    onChange={(e) => {
                      const next = [...recordRows];
                      next[idx] = { ...row, soLuongThucTe: Number(e.target.value) };
                      setRecordRows(next);
                    }}
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm"
                  />
                </div>
                <div className="sm:col-span-4">
                  <label className="mb-1 block text-[11px] text-[#64748B]">
                    Nguyên nhân {diff !== 0 && "(bắt buộc khi lệch)"}
                  </label>
                  <input
                    type="text"
                    required={diff !== 0}
                    value={row.nguyenNhan}
                    onChange={(e) => {
                      const next = [...recordRows];
                      next[idx] = { ...row, nguyenNhan: e.target.value };
                      setRecordRows(next);
                    }}
                    placeholder={diff !== 0 ? "Nhập nguyên nhân chênh lệch..." : "Không chênh lệch"}
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm"
                  />
                </div>
              </div>
            );
          })}
        </form>
      </Modal>

      {/* Detail Modal */}
      <Modal
        open={!!detail}
        onClose={() => setDetail(null)}
        title={`Chi tiết kiểm kê ${detail?.MaPKK || ""}`}
        subtitle={`Kho ${detail?.MaKho || ""}`}
        size="lg"
      >
        {detail && (
          <div className="space-y-4">
            <StatusBadge status={detail.TrangThai} />
            <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold text-[#64748B]">
                  <tr>
                    <th className="px-4 py-2.5">Mã SP</th>
                    <th className="px-4 py-2.5">Trạng thái</th>
                    <th className="px-4 py-2.5 text-right">Hệ thống</th>
                    <th className="px-4 py-2.5 text-right">Thực tế</th>
                    <th className="px-4 py-2.5 text-right">Chênh lệch</th>
                    <th className="px-4 py-2.5">Nguyên nhân</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {(detail.chiTiet || []).map((c) => (
                    <tr key={`${c.MaSP}-${c.TrangThaiHang}`}>
                      <td className="px-4 py-2.5 font-mono text-xs font-semibold">{c.MaSP}</td>
                      <td className="px-4 py-2.5">
                        <StatusBadge status={c.TrangThaiHang} />
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongHeThong ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongThucTe ?? "—"}
                      </td>
                      <td className="px-4 py-2.5 text-right font-semibold tabular-nums">
                        {c.ChenhLech ?? "—"}
                      </td>
                      <td className="px-4 py-2.5 text-xs text-[#475569]">
                        {c.NguyenNhan || "—"}
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </Modal>

      <ConfirmModal
        open={!!confirmAction}
        title={
          confirmAction?.type === "phe-duyet"
            ? "Phê duyệt phiếu kiểm kê"
            : confirmAction?.type === "tu-choi"
            ? "Từ chối phiếu kiểm kê"
            : "Hủy phiếu kiểm kê"
        }
        message={`Xác nhận thực hiện thao tác cho phiếu kiểm kê "${confirmAction?.id}"?`}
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

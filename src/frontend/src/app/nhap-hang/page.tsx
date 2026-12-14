"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, PackageCheck, Check, XCircle, Ban, Eye, Trash2 } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { khoApi, nhaCungCapApi, phieuNhapApi, sanPhamApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, formatVnd, generateDocCode } from "@/utils/format";
import type { Kho, NhaCungCap, PhieuNhap, SanPham } from "@/types/api";

export default function NhapHangPage() {
  const { user, hasRole } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<PhieuNhap[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [suppliers, setSuppliers] = useState<NhaCungCap[]>([]);
  const [products, setProducts] = useState<SanPham[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [detail, setDetail] = useState<PhieuNhap | null>(null);
  const [createOpen, setCreateOpen] = useState(false);
  const [receiveTarget, setReceiveTarget] = useState<PhieuNhap | null>(null);
  const [saving, setSaving] = useState(false);

  // Create Form
  const [maPN, setMaPN] = useState("");
  const [maKho, setMaKho] = useState("");
  const [maNCC, setMaNCC] = useState("");
  const [lines, setLines] = useState<
    Array<{ maSP: string; soLuongDuKien: number; donGiaNhap: number }>
  >([]);

  // Receive Form
  const [receiveLines, setReceiveLines] = useState<
    Array<{
      maSP: string;
      remaining: number;
      banDuoc: number;
      hong: number;
      choKiemTra: number;
    }>
  >([]);

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "phe-duyet" | "tu-choi" | "huy";
  } | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const canCreate = hasRole("VT02", "VT04");
  const canReceive = hasRole("VT04");
  const canApprove = hasRole("ADMIN", "VT01", "VT02");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [pn, k, ncc, sp] = await Promise.all([
        phieuNhapApi.getAll(),
        khoApi.getAll().catch(() => [] as Kho[]),
        nhaCungCapApi.getAll().catch(() => [] as NhaCungCap[]),
        sanPhamApi.getAll().catch(() => [] as SanPham[]),
      ]);
      setList(pn);
      setWarehouses(k);
      setSuppliers(ncc);
      setProducts(sp);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh sách phiếu nhập");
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
    setMaPN(generateDocCode("PN"));
    setMaKho(user?.maKho || warehouses[0]?.MaKho || "");
    const activeSupplier = suppliers.find((s) => s.trangThai === "Đang hoạt động");
    setMaNCC(activeSupplier?.maNCC || suppliers[0]?.maNCC || "");
    setLines([
      {
        maSP: products[0]?.maSP || "",
        soLuongDuKien: 10,
        donGiaNhap: 100000,
      },
    ]);
    setCreateOpen(true);
  };

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!maPN.trim() || !maKho || !maNCC || lines.length === 0) {
      showToast("Vui lòng nhập đầy đủ thông tin phiếu nhập.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuNhapApi.create({
        maPN: maPN.trim(),
        maKho,
        maNCC,
        chiTiet: lines,
      });
      showToast(`Đã lập phiếu nhập ${maPN}.`, "success");
      setCreateOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Lập phiếu nhập thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const openReceive = async (id: string) => {
    try {
      const full = await phieuNhapApi.getById(id);
      setReceiveTarget(full);
      setReceiveLines(
        (full.chiTiet || []).map((c) => {
          const rem = Math.max(0, (c.SoLuongDuKien || 0) - (c.SoLuongThucNhan || 0));
          return {
            maSP: c.MaSP,
            remaining: rem,
            banDuoc: rem,
            hong: 0,
            choKiemTra: 0,
          };
        })
      );
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải phiếu nhập", "error");
    }
  };

  const handleReceiveSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!receiveTarget) return;
    const payload = receiveLines
      .filter((r) => r.banDuoc + r.hong + r.choKiemTra > 0)
      .map((r) => ({
        maSP: r.maSP,
        soLuongHangBanDuoc: r.banDuoc,
        soLuongHangHong: r.hong,
        soLuongChoKiemTra: r.choKiemTra,
      }));
    if (payload.length === 0) {
      showToast("Nhập ít nhất 1 sản phẩm có số lượng thực nhận > 0.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuNhapApi.thucNhan(receiveTarget.MaPN, { chiTiet: payload });
      showToast(`Đã ghi nhận thực nhận cho ${receiveTarget.MaPN}.`, "success");
      setReceiveTarget(null);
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
        await phieuNhapApi.pheDuyet(confirmAction.id);
        showToast("Đã phê duyệt phiếu nhập và cập nhật tồn kho.", "success");
      } else if (confirmAction.type === "tu-choi") {
        await phieuNhapApi.tuChoi(confirmAction.id, reason || "Từ chối");
        showToast("Đã từ chối phiếu nhập.", "info");
      } else {
        await phieuNhapApi.huy(confirmAction.id);
        showToast("Đã hủy phiếu nhập.", "info");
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
      setDetail(await phieuNhapApi.getById(id));
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải chi tiết", "error");
    }
  };

  const columns: Column<PhieuNhap & Record<string, unknown>>[] = [
    {
      key: "MaPN",
      header: "Mã PN",
      render: (item) => <span className="font-mono font-semibold">{item.MaPN}</span>,
    },
    { key: "MaKho", header: "Kho nhập" },
    { key: "MaNCC", header: "Nhà cung cấp" },
    {
      key: "NgayTao",
      header: "Ngày tạo",
      render: (item) => <span className="text-xs text-[#475569]">{formatDateTime(item.NgayTao)}</span>,
    },
    {
      key: "TongTien",
      header: "Tổng giá trị",
      className: "text-right",
      render: (item) => (
        <span className="font-semibold tabular-nums">{formatVnd(item.TongTien)}</span>
      ),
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
            title="Chi tiết"
            onClick={() => openDetail(item.MaPN)}
            className="rounded-lg border border-[#E2E8F0] p-1.5 text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
          >
            <Eye className="h-3.5 w-3.5" />
          </button>
          {["Chờ xác nhận", "Nhận một phần"].includes(item.TrangThai) && canReceive && (
            <button
              type="button"
              title="Ghi nhận thực nhận"
              onClick={() => openReceive(item.MaPN)}
              className="inline-flex items-center gap-1 rounded-lg bg-blue-50 px-2.5 py-1 text-xs font-semibold text-[#1D4ED8] hover:bg-blue-100 cursor-pointer"
            >
              <PackageCheck className="h-3.5 w-3.5" />
              Thực nhận
            </button>
          )}
          {item.TrangThai === "Nhận một phần" && canApprove && (
            <button
              type="button"
              title="Phê duyệt nhập kho"
              onClick={() => setConfirmAction({ id: item.MaPN, type: "phe-duyet" })}
              className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
            >
              <Check className="h-3.5 w-3.5" />
              Duyệt
            </button>
          )}
          {["Chờ xác nhận", "Nhận một phần"].includes(item.TrangThai) && canApprove && (
            <button
              type="button"
              title="Từ chối"
              onClick={() => setConfirmAction({ id: item.MaPN, type: "tu-choi" })}
              className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
            >
              <XCircle className="h-4 w-4" />
            </button>
          )}
          {item.TrangThai === "Chờ xác nhận" && canCreate && (
            <button
              type="button"
              title="Hủy phiếu"
              onClick={() => setConfirmAction({ id: item.MaPN, type: "huy" })}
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
    <AppShell title="Phiếu nhập kho">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Phiếu nhập" }]}
        title="Quản lý Phiếu nhập kho"
        description="Lập phiếu nhập từ nhà cung cấp, ghi nhận hàng thực nhận nhiều đợt và phê duyệt cộng tồn kho."
        actions={
          canCreate && (
            <button
              type="button"
              onClick={openCreate}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Lập phiếu nhập
            </button>
          )
        }
      />

      <DataTable
        data={list as (PhieuNhap & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã phiếu nhập, kho, nhà cung cấp..."
        searchKeys={["MaPN", "MaKho", "MaNCC", "TrangThai"]}
        filterKey="TrangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Chờ xác nhận", value: "Chờ xác nhận" },
          { label: "Nhận một phần", value: "Nhận một phần" },
          { label: "Đã xác nhận", value: "Đã xác nhận" },
          { label: "Từ chối", value: "Từ chối" },
          { label: "Đã hủy", value: "Đã hủy" },
        ]}
        getRowKey={(item) => item.MaPN}
      />

      {/* Create Receipt Modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Lập phiếu nhập kho mới"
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
              form="create-receipt-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer disabled:opacity-50"
            >
              {saving ? "Đang tạo..." : "Lưu phiếu nhập"}
            </button>
          </>
        }
      >
        <form id="create-receipt-form" onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã phiếu nhập
              </label>
              <input
                type="text"
                required
                value={maPN}
                onChange={(e) => setMaPN(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho nhận hàng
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
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Nhà cung cấp
              </label>
              <select
                value={maNCC}
                onChange={(e) => setMaNCC(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {suppliers.map((s) => (
                  <option key={s.maNCC} value={s.maNCC}>
                    {s.tenNCC}
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="space-y-2">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold uppercase text-[#475569]">
                Chi tiết hàng nhập
              </span>
              <button
                type="button"
                onClick={() =>
                  setLines([
                    ...lines,
                    { maSP: products[0]?.maSP || "", soLuongDuKien: 1, donGiaNhap: 50000 },
                  ])
                }
                className="text-xs font-semibold text-[#1D4ED8] hover:underline cursor-pointer"
              >
                + Thêm dòng sản phẩm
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
                  className="col-span-6 rounded-lg border border-[#E2E8F0] px-2.5 py-2 text-sm"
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
                  placeholder="SL dự kiến"
                  value={row.soLuongDuKien}
                  onChange={(e) => {
                    const next = [...lines];
                    next[idx] = { ...row, soLuongDuKien: Number(e.target.value) };
                    setLines(next);
                  }}
                  className="col-span-2 rounded-lg border border-[#E2E8F0] px-2.5 py-2 text-sm"
                />
                <input
                  type="number"
                  min={1}
                  placeholder="Đơn giá nhập"
                  value={row.donGiaNhap}
                  onChange={(e) => {
                    const next = [...lines];
                    next[idx] = { ...row, donGiaNhap: Number(e.target.value) };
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

      {/* Receive Modal */}
      <Modal
        open={!!receiveTarget}
        onClose={() => setReceiveTarget(null)}
        title={`Ghi nhận thực nhận — ${receiveTarget?.MaPN || ""}`}
        subtitle="Phân loại số lượng nhận đợt này theo tình trạng; có thể nhận nhiều lần."
        size="lg"
        footer={
          <>
            <button
              type="button"
              onClick={() => setReceiveTarget(null)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="receive-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer disabled:opacity-50"
            >
              {saving ? "Đang lưu..." : "Xác nhận thực nhận"}
            </button>
          </>
        }
      >
        <form id="receive-form" onSubmit={handleReceiveSubmit} className="space-y-3">
          {receiveLines.map((row, idx) => (
            <div
              key={row.maSP}
              className="rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3.5 space-y-2"
            >
              <div className="flex items-center justify-between text-xs">
                <span className="font-mono font-bold text-[#0F172A]">{row.maSP}</span>
                <span className="text-[#475569]">Còn lại tối đa: {row.remaining}</span>
              </div>
              <div className="grid grid-cols-3 gap-3">
                <div>
                  <label className="mb-1 block text-[11px] font-medium text-[#059669]">
                    Hàng bán được
                  </label>
                  <input
                    type="number"
                    min={0}
                    value={row.banDuoc}
                    onChange={(e) => {
                      const next = [...receiveLines];
                      next[idx] = { ...row, banDuoc: Number(e.target.value) };
                      setReceiveLines(next);
                    }}
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-[11px] font-medium text-[#E11D48]">
                    Hàng hỏng
                  </label>
                  <input
                    type="number"
                    min={0}
                    value={row.hong}
                    onChange={(e) => {
                      const next = [...receiveLines];
                      next[idx] = { ...row, hong: Number(e.target.value) };
                      setReceiveLines(next);
                    }}
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-[11px] font-medium text-[#D97706]">
                    Chờ kiểm tra
                  </label>
                  <input
                    type="number"
                    min={0}
                    value={row.choKiemTra}
                    onChange={(e) => {
                      const next = [...receiveLines];
                      next[idx] = { ...row, choKiemTra: Number(e.target.value) };
                      setReceiveLines(next);
                    }}
                    className="w-full rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-sm"
                  />
                </div>
              </div>
            </div>
          ))}
        </form>
      </Modal>

      {/* Detail Modal */}
      <Modal
        open={!!detail}
        onClose={() => setDetail(null)}
        title={`Chi tiết phiếu nhập ${detail?.MaPN || ""}`}
        subtitle={`Kho ${detail?.MaKho || ""} • NCC ${detail?.MaNCC || ""}`}
        size="lg"
      >
        {detail && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center gap-3">
              <StatusBadge status={detail.TrangThai} />
              <span className="text-xs text-[#64748B]">
                Người tạo: <strong>{detail.NguoiTao}</strong> • Người nhận:{" "}
                <strong>{detail.NguoiNhan || "—"}</strong> • Người duyệt:{" "}
                <strong>{detail.NguoiDuyet || "—"}</strong>
              </span>
            </div>
            <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold text-[#64748B]">
                  <tr>
                    <th className="px-4 py-2.5">Mã SP</th>
                    <th className="px-4 py-2.5 text-right">Dự kiến</th>
                    <th className="px-4 py-2.5 text-right">Thực nhận</th>
                    <th className="px-4 py-2.5 text-right">Bán được</th>
                    <th className="px-4 py-2.5 text-right">Hỏng</th>
                    <th className="px-4 py-2.5 text-right">Đơn giá</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {(detail.chiTiet || []).map((c) => (
                    <tr key={c.MaSP}>
                      <td className="px-4 py-2.5 font-mono text-xs font-semibold">{c.MaSP}</td>
                      <td className="px-4 py-2.5 text-right tabular-nums">{c.SoLuongDuKien}</td>
                      <td className="px-4 py-2.5 text-right font-semibold tabular-nums">
                        {c.SoLuongThucNhan ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongHangBanDuoc ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {c.SoLuongHangHong ?? 0}
                      </td>
                      <td className="px-4 py-2.5 text-right tabular-nums">
                        {formatVnd(c.DonGiaNhap)}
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
            ? "Phê duyệt phiếu nhập kho"
            : confirmAction?.type === "tu-choi"
            ? "Từ chối phiếu nhập kho"
            : "Hủy phiếu nhập kho"
        }
        message={`Xác nhận thực hiện thao tác cho phiếu nhập "${confirmAction?.id}"?`}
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

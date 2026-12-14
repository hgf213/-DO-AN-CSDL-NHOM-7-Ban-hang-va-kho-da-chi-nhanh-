"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Check, CheckCheck, XCircle, Ban, Eye } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { hoaDonApi, phieuTraHangApi, sanPhamApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, generateDocCode } from "@/utils/format";
import type { HoaDon, PhieuTraHang, SanPham } from "@/types/api";

export default function TraHangPage() {
  const { hasRole } = useAuth();
  const { showToast } = useToast();
  const [list, setList] = useState<PhieuTraHang[]>([]);
  const [invoices, setInvoices] = useState<HoaDon[]>([]);
  const [products, setProducts] = useState<SanPham[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [detailItem, setDetailItem] = useState<PhieuTraHang | null>(null);
  const [createOpen, setCreateOpen] = useState(false);
  const [saving, setSaving] = useState(false);

  // Create form state
  const [maPTH, setMaPTH] = useState("");
  const [maHD, setMaHD] = useState("");
  const [maSP, setMaSP] = useState("");
  const [soLuongTra, setSoLuongTra] = useState(1);
  const [tinhTrangHang, setTinhTrangHang] = useState("Hàng bán được");
  const [maSPDoi, setMaSPDoi] = useState("");
  const [soLuongDoi, setSoLuongDoi] = useState(1);
  const [lyDoTra, setLyDoTra] = useState("");

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "xac-nhan" | "hoan-tat" | "tu-choi" | "huy";
  } | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const canCreate = hasRole("VT02", "VT03");
  const isManager = hasRole("VT02");
  const isSales = hasRole("VT03");
  const canReject = hasRole("ADMIN", "VT01", "VT02");

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [pth, hd, sp] = await Promise.all([
        phieuTraHangApi.getAll(),
        hoaDonApi.getAll().catch(() => [] as HoaDon[]),
        sanPhamApi.getAll().catch(() => [] as SanPham[]),
      ]);
      setList(pth);
      setInvoices(hd);
      setProducts(sp);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải phiếu trả hàng");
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
    setMaPTH(generateDocCode("PTH"));
    setMaHD(invoices[0]?.MaHD || "");
    const firstSp = products[0]?.maSP || "";
    setMaSP(firstSp);
    setMaSPDoi(firstSp);
    setSoLuongTra(1);
    setSoLuongDoi(1);
    setTinhTrangHang("Hàng bán được");
    setLyDoTra("");
    setCreateOpen(true);
  };

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!maPTH.trim() || !maHD.trim() || !maSP.trim() || !maSPDoi.trim() || !lyDoTra.trim()) {
      showToast("Vui lòng điền đầy đủ thông tin phiếu đổi trả.", "error");
      return;
    }
    setSaving(true);
    try {
      await phieuTraHangApi.create({
        maPTH: maPTH.trim(),
        maHD: maHD.trim(),
        chiTiet: [
          {
            maSP: maSP.trim(),
            soLuongTra,
            lyDoTra: lyDoTra.trim(),
            tinhTrangHang,
            cachXuLy: "Đổi sản phẩm",
            maSPDoi: maSPDoi.trim(),
            soLuongDoi,
          },
        ],
      });
      showToast(`Đã lập phiếu trả hàng ${maPTH}.`, "success");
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
      if (confirmAction.type === "xac-nhan") {
        await phieuTraHangApi.xacNhan(confirmAction.id);
        showToast("Đã xác nhận phiếu trả hàng (chờ NV bán hàng hoàn tất đổi hàng).", "success");
      } else if (confirmAction.type === "hoan-tat") {
        await phieuTraHangApi.hoanTat(confirmAction.id);
        showToast("Đã hoàn tất đổi sản phẩm và cập nhật tồn kho.", "success");
      } else if (confirmAction.type === "tu-choi") {
        await phieuTraHangApi.tuChoi(confirmAction.id, reason || "Từ chối");
        showToast("Đã từ chối phiếu trả hàng.", "info");
      } else {
        await phieuTraHangApi.huy(confirmAction.id);
        showToast("Đã hủy phiếu trả hàng.", "info");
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
      setDetailItem(await phieuTraHangApi.getById(id));
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Không thể tải chi tiết", "error");
    }
  };

  const columns: Column<PhieuTraHang & Record<string, unknown>>[] = [
    {
      key: "MaPTH",
      header: "Mã PTH",
      render: (item) => <span className="font-mono font-semibold">{item.MaPTH}</span>,
    },
    {
      key: "MaHD",
      header: "Mã hóa đơn",
      render: (item) => <span className="font-mono text-xs">{item.MaHD}</span>,
    },
    { key: "MaChiNhanh", header: "Chi nhánh" },
    { key: "MaNV", header: "Người lập" },
    {
      key: "NgayTra",
      header: "Ngày lập",
      render: (item) => <span className="text-xs text-[#475569]">{formatDateTime(item.NgayTra)}</span>,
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
            onClick={() => openDetail(item.MaPTH)}
            className="rounded-lg border border-[#E2E8F0] p-1.5 text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
          >
            <Eye className="h-3.5 w-3.5" />
          </button>
          {item.TrangThai === "Chờ xác nhận" && isManager && (
            <button
              type="button"
              title="Quản lý chi nhánh xác nhận"
              onClick={() => setConfirmAction({ id: item.MaPTH, type: "xac-nhan" })}
              className="inline-flex items-center gap-1 rounded-lg bg-blue-50 px-2.5 py-1 text-xs font-semibold text-[#1D4ED8] hover:bg-blue-100 cursor-pointer"
            >
              <Check className="h-3.5 w-3.5" />
              Xác nhận
            </button>
          )}
          {item.TrangThai === "Đã xác nhận" && isSales && (
            <button
              type="button"
              title="Nhân viên bán hàng hoàn tất đổi sản phẩm"
              onClick={() => setConfirmAction({ id: item.MaPTH, type: "hoan-tat" })}
              className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
            >
              <CheckCheck className="h-3.5 w-3.5" />
              Hoàn tất đổi
            </button>
          )}
          {item.TrangThai === "Chờ xác nhận" && canReject && (
            <button
              type="button"
              title="Từ chối"
              onClick={() => setConfirmAction({ id: item.MaPTH, type: "tu-choi" })}
              className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
            >
              <XCircle className="h-4 w-4" />
            </button>
          )}
          {item.TrangThai === "Chờ xác nhận" && canCreate && (
            <button
              type="button"
              title="Hủy phiếu"
              onClick={() => setConfirmAction({ id: item.MaPTH, type: "huy" })}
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
    <AppShell title="Trả & Đổi hàng">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Trả & Đổi hàng" }]}
        title="Quản lý Phiếu trả & Đổi hàng"
        description="Quy trình 2 bước: Quản lý chi nhánh xác nhận phiếu → Nhân viên bán hàng hoàn tất đổi sản phẩm và cập nhật tồn kho."
        actions={
          canCreate && (
            <button
              type="button"
              onClick={openCreate}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Lập phiếu đổi trả
            </button>
          )
        }
      />

      <DataTable
        data={list as (PhieuTraHang & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã phiếu trả, mã hóa đơn..."
        searchKeys={["MaPTH", "MaHD", "MaChiNhanh", "TrangThai"]}
        filterKey="TrangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Chờ xác nhận", value: "Chờ xác nhận" },
          { label: "Đã xác nhận", value: "Đã xác nhận" },
          { label: "Từ chối", value: "Từ chối" },
          { label: "Đã hủy", value: "Đã hủy" },
        ]}
        getRowKey={(item) => item.MaPTH}
      />

      {/* Create Modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Lập phiếu đổi sản phẩm"
        subtitle="Áp dụng trong vòng 3 ngày kể từ ngày thanh toán hóa đơn; sản phẩm đổi phải cùng danh mục."
        size="lg"
        footer={
          <>
            <button
              type="button"
              onClick={() => setCreateOpen(false)}
              className="rounded-lg border border-[#E2E8F0] bg-white px-4 py-2 text-sm font-medium text-[#334155] hover:bg-[#F1F5F9] cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="create-return-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer disabled:opacity-50"
            >
              {saving ? "Đang lập..." : "Tạo phiếu"}
            </button>
          </>
        }
      >
        <form id="create-return-form" onSubmit={handleCreate} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã phiếu trả hàng
              </label>
              <input
                type="text"
                required
                value={maPTH}
                onChange={(e) => setMaPTH(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Hóa đơn gốc
              </label>
              <select
                value={maHD}
                onChange={(e) => setMaHD(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {invoices.map((hd) => (
                  <option key={hd.MaHD} value={hd.MaHD}>
                    {hd.MaHD} ({formatDateTime(hd.NgayLap)})
                  </option>
                ))}
              </select>
            </div>
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <div className="sm:col-span-2">
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Sản phẩm khách trả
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
                Số lượng trả
              </label>
              <input
                type="number"
                min={1}
                value={soLuongTra}
                onChange={(e) => setSoLuongTra(Number(e.target.value))}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              />
            </div>
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Tình trạng hàng trả
              </label>
              <select
                value={tinhTrangHang}
                onChange={(e) => setTinhTrangHang(e.target.value)}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                <option value="Hàng bán được">Hàng bán được</option>
                <option value="Hàng hỏng">Hàng hỏng</option>
                <option value="Chờ kiểm tra">Chờ kiểm tra</option>
                <option value="Hàng hết hạn">Hàng hết hạn</option>
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Sản phẩm đổi (cùng danh mục)
              </label>
              <select
                value={maSPDoi}
                onChange={(e) => setMaSPDoi(e.target.value)}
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
                Số lượng đổi
              </label>
              <input
                type="number"
                min={1}
                value={soLuongDoi}
                onChange={(e) => setSoLuongDoi(Number(e.target.value))}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              />
            </div>
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Lý do trả hàng
            </label>
            <textarea
              rows={2}
              required
              value={lyDoTra}
              onChange={(e) => setLyDoTra(e.target.value)}
              placeholder="Ví dụ: Sản phẩm lỗi kết nối, khách đổi sang mẫu khác..."
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
        </form>
      </Modal>

      {/* Detail Modal */}
      <Modal
        open={!!detailItem}
        onClose={() => setDetailItem(null)}
        title={`Chi tiết phiếu trả hàng ${detailItem?.MaPTH || ""}`}
        subtitle={`Hóa đơn ${detailItem?.MaHD || ""} • Chi nhánh ${detailItem?.MaChiNhanh || ""}`}
        size="lg"
      >
        {detailItem && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center gap-3">
              <StatusBadge status={detailItem.TrangThai} />
              <span
                className={`rounded-full px-2.5 py-0.5 text-xs font-semibold border ${
                  detailItem.daHoanTatDoiHang
                    ? "bg-emerald-50 text-[#059669] border-emerald-200"
                    : "bg-slate-100 text-[#475569] border-slate-200"
                }`}
              >
                {detailItem.daHoanTatDoiHang
                  ? "Đã hoàn tất đổi hàng & cập nhật tồn kho"
                  : "Chưa cập nhật tồn kho đổi hàng"}
              </span>
            </div>

            <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
              <table className="w-full text-left text-sm">
                <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold text-[#64748B]">
                  <tr>
                    <th className="px-4 py-2.5">SP Trả</th>
                    <th className="px-4 py-2.5">SL Trả</th>
                    <th className="px-4 py-2.5">Tình trạng</th>
                    <th className="px-4 py-2.5">SP Đổi</th>
                    <th className="px-4 py-2.5">SL Đổi</th>
                    <th className="px-4 py-2.5">Lý do</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-[#E2E8F0]">
                  {(detailItem.chiTiet || []).map((ct, idx) => (
                    <tr key={`${ct.MaSP}-${idx}`}>
                      <td className="px-4 py-2.5 font-mono text-xs font-semibold">{ct.MaSP}</td>
                      <td className="px-4 py-2.5">{ct.SoLuongTra}</td>
                      <td className="px-4 py-2.5">
                        <StatusBadge status={ct.TinhTrangHang} />
                      </td>
                      <td className="px-4 py-2.5 font-mono text-xs">{ct.MaSPDoi || "—"}</td>
                      <td className="px-4 py-2.5">{ct.SoLuongDoi ?? "—"}</td>
                      <td className="px-4 py-2.5 text-xs text-[#475569]">{ct.LyDoTra}</td>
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
          confirmAction?.type === "xac-nhan"
            ? "Xác nhận phiếu trả hàng"
            : confirmAction?.type === "hoan-tat"
            ? "Hoàn tất đổi sản phẩm"
            : confirmAction?.type === "tu-choi"
            ? "Từ chối phiếu trả hàng"
            : "Hủy phiếu trả hàng"
        }
        message={
          confirmAction?.type === "xac-nhan"
            ? `Xác nhận phiếu "${confirmAction.id}"? Lưu ý: tồn kho chỉ được cập nhật khi nhân viên bán hàng hoàn tất đổi hàng.`
            : confirmAction?.type === "hoan-tat"
            ? `Ghi nhận hoàn tất đổi sản phẩm cho phiếu "${confirmAction.id}"? Thao tác này sẽ cộng hàng trả và trừ hàng đổi vào tồn kho.`
            : `Xác nhận thực hiện thao tác với phiếu "${confirmAction?.id}"?`
        }
        destructive={confirmAction?.type === "tu-choi" || confirmAction?.type === "huy"}
        requireReason={confirmAction?.type === "tu-choi"}
        reasonLabel="Lý do từ chối"
        loading={actionBusy}
        onConfirm={handleConfirmAction}
        onCancel={() => setConfirmAction(null)}
      />
    </AppShell>
  );
}

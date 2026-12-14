"use client";

import React, { useCallback, useEffect, useMemo, useState } from "react";
import { Plus, Pencil, Trash2, DollarSign } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { danhMucApi, giaBanApi, sanPhamApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import { formatDateTime, formatVnd } from "@/utils/format";
import type { DanhMuc, LichSuGiaBan, SanPham } from "@/types/api";

export default function SanPhamPage() {
  const { isAdmin } = useAuth();
  const { showToast } = useToast();

  const [products, setProducts] = useState<SanPham[]>([]);
  const [categories, setCategories] = useState<DanhMuc[]>([]);
  const [prices, setPrices] = useState<LichSuGiaBan[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [loadedAt, setLoadedAt] = useState<number>(0);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<Partial<SanPham>>({});
  const [saving, setSaving] = useState(false);

  const [priceTarget, setPriceTarget] = useState<SanPham | null>(null);
  const [newPrice, setNewPrice] = useState<number>(0);
  const [productPriceHistory, setProductPriceHistory] = useState<LichSuGiaBan[]>([]);

  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [sp, dm, gb] = await Promise.all([
        sanPhamApi.getAll(),
        danhMucApi.getAll(),
        giaBanApi.getAll().catch(() => [] as LichSuGiaBan[]),
      ]);
      setProducts(sp);
      setCategories(dm);
      setPrices(gb);
      setLoadedAt(Date.now());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải sản phẩm");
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

  const categoryMap = useMemo(() => {
    const m = new Map<string, string>();
    for (const c of categories) m.set(c.maDanhMuc, c.tenDanhMuc);
    return m;
  }, [categories]);

  const currentPriceMap = useMemo(() => {
    const m = new Map<string, number>();
    const sorted = [...prices].sort((a, b) =>
      String(b.NgayBatDauApDung).localeCompare(String(a.NgayBatDauApDung))
    );
    for (const r of sorted) {
      if (!m.has(r.MaSP)) {
        const dt = new Date(r.NgayBatDauApDung).getTime();
        if (Number.isNaN(dt) || loadedAt === 0 || dt <= loadedAt) {
          m.set(r.MaSP, Number(r.GiaMoi || 0));
        }
      }
    }
    return m;
  }, [prices, loadedAt]);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.maSP?.trim() || !form.tenSP?.trim() || !form.maDanhMuc) {
      showToast("Vui lòng điền mã sản phẩm, tên sản phẩm và danh mục.", "error");
      return;
    }
    setSaving(true);
    try {
      const payload = {
        maSP: form.maSP.trim(),
        tenSP: form.tenSP.trim(),
        maDanhMuc: form.maDanhMuc,
        donViTinh: form.donViTinh?.trim() || "Cái",
      };
      if (editingId) {
        await sanPhamApi.update(editingId, payload);
        showToast("Cập nhật sản phẩm thành công.", "success");
      } else {
        await sanPhamApi.create(payload);
        showToast("Thêm sản phẩm thành công.", "success");
      }
      setModalOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const openPriceModal = async (sp: SanPham) => {
    setPriceTarget(sp);
    setNewPrice(currentPriceMap.get(sp.maSP) || 0);
    try {
      setProductPriceHistory(await giaBanApi.getByProduct(sp.maSP));
    } catch {
      setProductPriceHistory([]);
    }
  };

  const handleSavePrice = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!priceTarget || newPrice <= 0) {
      showToast("Giá bán mới phải lớn hơn 0.", "error");
      return;
    }
    setSaving(true);
    try {
      await giaBanApi.create({ maSP: priceTarget.maSP, giaMoi: newPrice });
      showToast(`Đã cập nhật giá bán mới cho ${priceTarget.tenSP}.`, "success");
      setPriceTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Cập nhật giá thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    try {
      await sanPhamApi.delete(deleteTarget);
      showToast("Đã xóa sản phẩm.", "success");
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Xóa thất bại", "error");
    }
  };

  const columns: Column<SanPham & Record<string, unknown>>[] = [
    {
      key: "maSP",
      header: "Mã SP",
      render: (item) => <span className="font-mono font-semibold">{item.maSP}</span>,
    },
    { key: "tenSP", header: "Tên sản phẩm" },
    {
      key: "maDanhMuc",
      header: "Danh mục",
      render: (item) => (
        <span className="rounded-md bg-[#F1F5F9] px-2 py-0.5 text-xs font-medium text-[#334155]">
          {categoryMap.get(item.maDanhMuc) || item.maDanhMuc}
        </span>
      ),
    },
    { key: "donViTinh", header: "ĐVT", render: (item) => item.donViTinh || "Cái" },
    {
      key: "giaBan",
      header: "Giá bán hiện tại",
      className: "text-right",
      render: (item) => {
        const p = currentPriceMap.get(item.maSP);
        return (
          <span className="font-semibold text-[#0F172A] tabular-nums">
            {p !== undefined ? formatVnd(p) : "Chưa thiết lập"}
          </span>
        );
      },
    },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) =>
        isAdmin ? (
          <div className="inline-flex items-center justify-end gap-1.5">
            <button
              type="button"
              title="Lịch sử & cập nhật giá bán"
              onClick={() => openPriceModal(item)}
              className="inline-flex items-center gap-1 rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-[#059669] hover:bg-emerald-100 cursor-pointer"
            >
              <DollarSign className="h-3.5 w-3.5" />
              Giá bán
            </button>
            <button
              type="button"
              title="Sửa"
              onClick={() => {
                setEditingId(item.maSP);
                setForm(item);
                setModalOpen(true);
              }}
              className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
            >
              <Pencil className="h-4 w-4" />
            </button>
            <button
              type="button"
              title="Xóa"
              onClick={() => setDeleteTarget(item.maSP)}
              className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
            >
              <Trash2 className="h-4 w-4" />
            </button>
          </div>
        ) : (
          <button
            type="button"
            onClick={() => openPriceModal(item)}
            className="text-xs font-semibold text-[#1D4ED8] hover:underline cursor-pointer"
          >
            Xem lịch sử giá
          </button>
        ),
    },
  ];

  return (
    <AppShell title="Sản phẩm & Giá bán">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Sản phẩm & Giá bán" }]}
        title="Quản lý Sản phẩm & Bảng giá"
        description="Quản trị thông tin sản phẩm, đơn vị tính, phân loại danh mục và lịch sử điều chỉnh giá bán."
        actions={
          isAdmin && (
            <button
              type="button"
              onClick={() => {
                setEditingId(null);
                setForm({
                  maSP: "",
                  tenSP: "",
                  maDanhMuc: categories[0]?.maDanhMuc || "",
                  donViTinh: "Cái",
                });
                setModalOpen(true);
              }}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white shadow-xs hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Thêm sản phẩm
            </button>
          )
        }
      />

      <DataTable
        data={products as (SanPham & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm theo mã hoặc tên sản phẩm..."
        searchKeys={["maSP", "tenSP", "donViTinh"]}
        filterKey="maDanhMuc"
        filterLabel="Tất cả danh mục"
        filterOptions={categories.map((c) => ({
          label: c.tenDanhMuc,
          value: c.maDanhMuc,
        }))}
        getRowKey={(item) => item.maSP}
      />

      {/* Product Modal */}
      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingId ? "Cập nhật sản phẩm" : "Thêm sản phẩm mới"}
        size="md"
        footer={
          <>
            <button
              type="button"
              onClick={() => setModalOpen(false)}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="product-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu sản phẩm"}
            </button>
          </>
        }
      >
        <form id="product-form" onSubmit={handleSave} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã sản phẩm
              </label>
              <input
                type="text"
                required
                disabled={!!editingId}
                value={form.maSP || ""}
                onChange={(e) => setForm({ ...form, maSP: e.target.value })}
                placeholder="SP09"
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Danh mục
              </label>
              <select
                value={form.maDanhMuc || ""}
                onChange={(e) => setForm({ ...form, maDanhMuc: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {categories.map((c) => (
                  <option key={c.maDanhMuc} value={c.maDanhMuc}>
                    {c.tenDanhMuc}
                  </option>
                ))}
              </select>
            </div>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Tên sản phẩm
            </label>
            <input
              type="text"
              required
              value={form.tenSP || ""}
              onChange={(e) => setForm({ ...form, tenSP: e.target.value })}
              placeholder="Ví dụ: Cáp sạc nhanh USB-C"
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Đơn vị tính
            </label>
            <input
              type="text"
              value={form.donViTinh || ""}
              onChange={(e) => setForm({ ...form, donViTinh: e.target.value })}
              placeholder="Cái / Hộp / Bộ"
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
        </form>
      </Modal>

      {/* Price History Modal */}
      <Modal
        open={!!priceTarget}
        onClose={() => setPriceTarget(null)}
        title={`Bảng giá bán — ${priceTarget?.tenSP || ""}`}
        subtitle={`Mã SP: ${priceTarget?.maSP || ""}`}
        size="md"
      >
        <div className="space-y-4">
          {isAdmin && (
            <form
              onSubmit={handleSavePrice}
              className="flex items-end gap-2 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] p-3"
            >
              <div className="flex-1">
                <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                  Thiết lập giá mới (VNĐ)
                </label>
                <input
                  type="number"
                  min={1}
                  value={newPrice}
                  onChange={(e) => setNewPrice(Number(e.target.value))}
                  className="w-full rounded-lg border border-[#E2E8F0] bg-white px-3 py-2 text-sm"
                />
              </div>
              <button
                type="submit"
                disabled={saving}
                className="rounded-lg bg-[#059669] px-4 py-2 text-sm font-semibold text-white hover:bg-emerald-700 cursor-pointer"
              >
                Áp dụng giá
              </button>
            </form>
          )}
          <div className="overflow-x-auto rounded-xl border border-[#E2E8F0]">
            <table className="w-full text-left text-xs">
              <thead className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-[#64748B]">
                <tr>
                  <th className="px-3 py-2">Ngày áp dụng</th>
                  <th className="px-3 py-2 text-right">Giá cũ</th>
                  <th className="px-3 py-2 text-right">Giá mới</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E2E8F0]">
                {productPriceHistory.length === 0 ? (
                  <tr>
                    <td colSpan={3} className="px-3 py-4 text-center text-[#64748B]">
                      Chưa có lịch sử giá bán.
                    </td>
                  </tr>
                ) : (
                  productPriceHistory.map((h, i) => (
                    <tr key={i}>
                      <td className="px-3 py-2">{formatDateTime(h.NgayBatDauApDung)}</td>
                      <td className="px-3 py-2 text-right tabular-nums text-[#64748B]">
                        {formatVnd(h.GiaCu)}
                      </td>
                      <td className="px-3 py-2 text-right font-semibold tabular-nums text-[#059669]">
                        {formatVnd(h.GiaMoi)}
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      </Modal>

      <ConfirmModal
        open={!!deleteTarget}
        title="Xác nhận xóa sản phẩm"
        message={`Bạn có chắc muốn xóa sản phẩm "${deleteTarget}"?`}
        destructive
        onConfirm={handleDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2, Ban } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { nhaCungCapApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import type { NhaCungCap } from "@/types/api";

export default function NhaCungCapPage() {
  const { isAdmin } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<NhaCungCap[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<Partial<NhaCungCap>>({});
  const [saving, setSaving] = useState(false);

  const [confirmAction, setConfirmAction] = useState<{
    id: string;
    type: "delete" | "deactivate";
  } | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setList(await nhaCungCapApi.getAll());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải nhà cung cấp");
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

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.maNCC?.trim() || !form.tenNCC?.trim()) {
      showToast("Vui lòng nhập mã và tên nhà cung cấp.", "error");
      return;
    }
    setSaving(true);
    try {
      if (editingId) {
        await nhaCungCapApi.update(editingId, form);
        showToast("Cập nhật nhà cung cấp thành công.", "success");
      } else {
        await nhaCungCapApi.create(form);
        showToast("Thêm nhà cung cấp thành công.", "success");
      }
      setModalOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleConfirm = async () => {
    if (!confirmAction) return;
    try {
      if (confirmAction.type === "delete") {
        await nhaCungCapApi.delete(confirmAction.id);
        showToast("Đã xóa nhà cung cấp.", "success");
      } else {
        await nhaCungCapApi.deactivate(confirmAction.id);
        showToast("Đã ngừng hoạt động nhà cung cấp.", "info");
      }
      setConfirmAction(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    }
  };

  const columns: Column<NhaCungCap & Record<string, unknown>>[] = [
    {
      key: "maNCC",
      header: "Mã NCC",
      render: (item) => <span className="font-mono font-semibold">{item.maNCC}</span>,
    },
    { key: "tenNCC", header: "Tên nhà cung cấp" },
    { key: "soDienThoai", header: "Điện thoại", render: (item) => item.soDienThoai || "—" },
    { key: "diaChi", header: "Địa chỉ", render: (item) => item.diaChi || "—" },
    {
      key: "trangThai",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.trangThai} />,
    },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) =>
        isAdmin ? (
          <div className="inline-flex justify-end gap-1.5">
            <button
              type="button"
              title="Sửa"
              onClick={() => {
                setEditingId(item.maNCC);
                setForm(item);
                setModalOpen(true);
              }}
              className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
            >
              <Pencil className="h-4 w-4" />
            </button>
            {item.trangThai === "Đang hoạt động" && (
              <button
                type="button"
                title="Ngừng hoạt động"
                onClick={() => setConfirmAction({ id: item.maNCC, type: "deactivate" })}
                className="rounded-lg p-1.5 text-amber-600 hover:bg-amber-50 cursor-pointer"
              >
                <Ban className="h-4 w-4" />
              </button>
            )}
            <button
              type="button"
              title="Xóa"
              onClick={() => setConfirmAction({ id: item.maNCC, type: "delete" })}
              className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
            >
              <Trash2 className="h-4 w-4" />
            </button>
          </div>
        ) : (
          <span className="text-xs text-[#94A3B8]">—</span>
        ),
    },
  ];

  return (
    <AppShell title="Nhà cung cấp">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Nhà cung cấp" }]}
        title="Quản lý Nhà cung cấp"
        description="Danh bạ đối tác cung ứng và trạng thái hợp tác nhập hàng."
        actions={
          isAdmin && (
            <button
              type="button"
              onClick={() => {
                setEditingId(null);
                setForm({ maNCC: "", tenNCC: "", trangThai: "Đang hoạt động" });
                setModalOpen(true);
              }}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Thêm nhà cung cấp
            </button>
          )
        }
      />

      <DataTable
        data={list as (NhaCungCap & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã, tên, số điện thoại NCC..."
        searchKeys={["maNCC", "tenNCC", "soDienThoai", "diaChi"]}
        filterKey="trangThai"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Đang hoạt động", value: "Đang hoạt động" },
          { label: "Ngừng hoạt động", value: "Ngừng hoạt động" },
        ]}
        getRowKey={(item) => item.maNCC}
      />

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingId ? "Cập nhật nhà cung cấp" : "Thêm nhà cung cấp mới"}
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
              form="supplier-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu"}
            </button>
          </>
        }
      >
        <form id="supplier-form" onSubmit={handleSave} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã NCC
              </label>
              <input
                type="text"
                required
                disabled={!!editingId}
                value={form.maNCC || ""}
                onChange={(e) => setForm({ ...form, maNCC: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Số điện thoại
              </label>
              <input
                type="text"
                value={form.soDienThoai || ""}
                onChange={(e) => setForm({ ...form, soDienThoai: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              />
            </div>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Tên nhà cung cấp
            </label>
            <input
              type="text"
              required
              value={form.tenNCC || ""}
              onChange={(e) => setForm({ ...form, tenNCC: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Địa chỉ
            </label>
            <input
              type="text"
              value={form.diaChi || ""}
              onChange={(e) => setForm({ ...form, diaChi: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
        </form>
      </Modal>

      <ConfirmModal
        open={!!confirmAction}
        title={
          confirmAction?.type === "delete"
            ? "Xác nhận xóa nhà cung cấp"
            : "Ngừng hoạt động nhà cung cấp"
        }
        message={`Bạn có chắc muốn thực hiện thao tác này cho nhà cung cấp "${confirmAction?.id}"?`}
        destructive
        onConfirm={handleConfirm}
        onCancel={() => setConfirmAction(null)}
      />
    </AppShell>
  );
}

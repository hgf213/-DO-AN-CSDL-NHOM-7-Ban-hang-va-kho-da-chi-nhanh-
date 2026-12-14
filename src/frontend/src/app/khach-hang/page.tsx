"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2 } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { khachHangApi } from "@/services/api";
import { useToast } from "@/context/ToastContext";
import type { KhachHang } from "@/types/api";

export default function KhachHangPage() {
  const { showToast } = useToast();

  const [list, setList] = useState<KhachHang[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<Partial<KhachHang>>({});
  const [saving, setSaving] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setList(await khachHangApi.getAll());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh sách khách hàng");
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
    if (!form.maKH?.trim() || !form.hoTen?.trim()) {
      showToast("Vui lòng nhập mã và họ tên khách hàng.", "error");
      return;
    }
    setSaving(true);
    try {
      if (editingId) {
        await khachHangApi.update(editingId, form);
        showToast("Cập nhật khách hàng thành công.", "success");
      } else {
        await khachHangApi.create(form);
        showToast("Thêm khách hàng thành công.", "success");
      }
      setModalOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async () => {
    if (!deleteTarget) return;
    try {
      await khachHangApi.delete(deleteTarget);
      showToast("Đã xóa khách hàng.", "success");
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Xóa thất bại", "error");
    }
  };

  const columns: Column<KhachHang & Record<string, unknown>>[] = [
    {
      key: "maKH",
      header: "Mã KH",
      render: (item) => <span className="font-mono font-semibold">{item.maKH}</span>,
    },
    { key: "hoTen", header: "Họ và tên" },
    { key: "soDienThoai", header: "Số điện thoại", render: (item) => item.soDienThoai || "—" },
    { key: "email", header: "Email", render: (item) => item.email || "—" },
    { key: "diaChi", header: "Địa chỉ", render: (item) => item.diaChi || "—" },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) => (
        <div className="inline-flex justify-end gap-1.5">
          <button
            type="button"
            onClick={() => {
              setEditingId(item.maKH);
              setForm(item);
              setModalOpen(true);
            }}
            className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
          >
            <Pencil className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => setDeleteTarget(item.maKH)}
            className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
          >
            <Trash2 className="h-4 w-4" />
          </button>
        </div>
      ),
    },
  ];

  return (
    <AppShell title="Khách hàng">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Khách hàng" }]}
        title="Quản lý Khách hàng"
        description="Lưu trữ thông tin khách hàng phục vụ bán hàng tại quầy và tra cứu lịch sử giao dịch."
        actions={
          <button
            type="button"
            onClick={() => {
              setEditingId(null);
              setForm({ maKH: "", hoTen: "", soDienThoai: "", email: "", diaChi: "" });
              setModalOpen(true);
            }}
            className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
          >
            <Plus className="h-4 w-4" />
            Thêm khách hàng
          </button>
        }
      />

      <DataTable
        data={list as (KhachHang & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã, họ tên, số điện thoại, email..."
        searchKeys={["maKH", "hoTen", "soDienThoai", "email", "diaChi"]}
        getRowKey={(item) => item.maKH}
      />

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingId ? "Cập nhật khách hàng" : "Thêm khách hàng mới"}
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
              form="customer-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu"}
            </button>
          </>
        }
      >
        <form id="customer-form" onSubmit={handleSave} className="space-y-4">
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã khách hàng
              </label>
              <input
                type="text"
                required
                disabled={!!editingId}
                value={form.maKH || ""}
                onChange={(e) => setForm({ ...form, maKH: e.target.value })}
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
              Họ và tên
            </label>
            <input
              type="text"
              required
              value={form.hoTen || ""}
              onChange={(e) => setForm({ ...form, hoTen: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Email
            </label>
            <input
              type="email"
              value={form.email || ""}
              onChange={(e) => setForm({ ...form, email: e.target.value })}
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
        open={!!deleteTarget}
        title="Xác nhận xóa khách hàng"
        message={`Bạn có chắc muốn xóa khách hàng "${deleteTarget}"?`}
        destructive
        onConfirm={handleDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

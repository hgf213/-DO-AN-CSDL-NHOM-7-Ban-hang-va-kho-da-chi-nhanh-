"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2 } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { danhMucApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import type { DanhMuc } from "@/types/api";

export default function DanhMucPage() {
  const { isAdmin } = useAuth();
  const { showToast } = useToast();

  const [list, setList] = useState<DanhMuc[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<Partial<DanhMuc>>({});
  const [saving, setSaving] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      setList(await danhMucApi.getAll());
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh mục");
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
    if (!form.maDanhMuc?.trim() || !form.tenDanhMuc?.trim()) {
      showToast("Vui lòng nhập đầy đủ mã và tên danh mục.", "error");
      return;
    }
    setSaving(true);
    try {
      if (editingId) {
        await danhMucApi.update(editingId, form);
        showToast("Cập nhật danh mục thành công.", "success");
      } else {
        await danhMucApi.create(form);
        showToast("Thêm danh mục thành công.", "success");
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
      await danhMucApi.delete(deleteTarget);
      showToast("Đã xóa danh mục.", "success");
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Xóa thất bại", "error");
    }
  };

  const columns: Column<DanhMuc & Record<string, unknown>>[] = [
    {
      key: "maDanhMuc",
      header: "Mã danh mục",
      render: (item) => <span className="font-mono font-semibold">{item.maDanhMuc}</span>,
    },
    { key: "tenDanhMuc", header: "Tên danh mục" },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) =>
        isAdmin ? (
          <div className="inline-flex justify-end gap-1.5">
            <button
              type="button"
              onClick={() => {
                setEditingId(item.maDanhMuc);
                setForm(item);
                setModalOpen(true);
              }}
              className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
            >
              <Pencil className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={() => setDeleteTarget(item.maDanhMuc)}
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
    <AppShell title="Danh mục sản phẩm">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Danh mục" }]}
        title="Quản lý Danh mục sản phẩm"
        description="Phân nhóm sản phẩm phục vụ thống kê và đối chiếu điều kiện đổi hàng cùng danh mục."
        actions={
          isAdmin && (
            <button
              type="button"
              onClick={() => {
                setEditingId(null);
                setForm({ maDanhMuc: "", tenDanhMuc: "" });
                setModalOpen(true);
              }}
              className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
            >
              <Plus className="h-4 w-4" />
              Thêm danh mục
            </button>
          )
        }
      />

      <DataTable
        data={list as (DanhMuc & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã hoặc tên danh mục..."
        searchKeys={["maDanhMuc", "tenDanhMuc"]}
        getRowKey={(item) => item.maDanhMuc}
      />

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingId ? "Cập nhật danh mục" : "Thêm danh mục mới"}
        size="sm"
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
              form="cat-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu"}
            </button>
          </>
        }
      >
        <form id="cat-form" onSubmit={handleSave} className="space-y-4">
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Mã danh mục
            </label>
            <input
              type="text"
              required
              disabled={!!editingId}
              value={form.maDanhMuc || ""}
              onChange={(e) => setForm({ ...form, maDanhMuc: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Tên danh mục
            </label>
            <input
              type="text"
              required
              value={form.tenDanhMuc || ""}
              onChange={(e) => setForm({ ...form, tenDanhMuc: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
        </form>
      </Modal>

      <ConfirmModal
        open={!!deleteTarget}
        title="Xác nhận xóa danh mục"
        message={`Bạn có chắc muốn xóa danh mục "${deleteTarget}"?`}
        destructive
        onConfirm={handleDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

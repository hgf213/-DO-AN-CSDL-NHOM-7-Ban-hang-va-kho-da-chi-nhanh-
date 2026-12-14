"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2 } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { authApi, chiNhanhApi, khoApi, nhanVienApi } from "@/services/api";
import { useToast } from "@/context/ToastContext";
import type { ChiNhanh, Kho, NhanVien, NhanVienRequest, VaiTro } from "@/types/api";

export default function NhanVienPage() {
  const { showToast } = useToast();

  const [list, setList] = useState<NhanVien[]>([]);
  const [roles, setRoles] = useState<VaiTro[]>([]);
  const [branches, setBranches] = useState<ChiNhanh[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [form, setForm] = useState<NhanVienRequest>({
    maNV: "",
    hoTen: "",
    maVaiTro: "VT03",
    maChiNhanh: "",
    maKho: "",
  });
  const [saving, setSaving] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [nv, r, cn, k] = await Promise.all([
        nhanVienApi.getAll(),
        authApi.getVaiTro().catch(() => [] as VaiTro[]),
        chiNhanhApi.getAll().catch(() => [] as ChiNhanh[]),
        khoApi.getAll().catch(() => [] as Kho[]),
      ]);
      setList(nv);
      setRoles(r);
      setBranches(cn);
      setWarehouses(k);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh sách nhân viên");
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
    if (!form.maNV.trim() || !form.hoTen.trim() || !form.maVaiTro) {
      showToast("Vui lòng điền mã nhân viên, họ tên và vai trò.", "error");
      return;
    }
    setSaving(true);
    try {
      const payload: NhanVienRequest = {
        maNV: form.maNV.trim(),
        hoTen: form.hoTen.trim(),
        maVaiTro: form.maVaiTro,
        maChiNhanh:
          form.maVaiTro === "VT02" || form.maVaiTro === "VT03"
            ? form.maChiNhanh || null
            : null,
        maKho: form.maVaiTro === "VT04" ? form.maKho || null : null,
      };
      if (editingId) {
        await nhanVienApi.update(editingId, payload);
        showToast("Cập nhật nhân viên thành công.", "success");
      } else {
        await nhanVienApi.create(payload);
        showToast("Thêm nhân viên thành công.", "success");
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
      await nhanVienApi.delete(deleteTarget);
      showToast("Đã xóa nhân viên.", "success");
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Xóa thất bại", "error");
    }
  };

  const rows = list.map((nv) => ({
    ...nv,
    tenVaiTro: nv.vaiTro?.tenVaiTro || nv.vaiTro?.maVaiTro || "—",
    noiCongTac: nv.chiNhanh?.tenChiNhanh || nv.kho?.tenKho || "Toàn hệ thống",
  }));

  const columns: Column<(typeof rows)[number] & Record<string, unknown>>[] = [
    {
      key: "maNV",
      header: "Mã NV",
      render: (item) => <span className="font-mono font-semibold">{item.maNV}</span>,
    },
    { key: "hoTen", header: "Họ và tên" },
    {
      key: "tenVaiTro",
      header: "Vai trò",
      render: (item) => (
        <span className="rounded-md bg-[#EFF6FF] px-2.5 py-0.5 text-xs font-semibold text-[#1D4ED8]">
          {item.tenVaiTro}
        </span>
      ),
    },
    { key: "noiCongTac", header: "Đơn vị công tác" },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) => (
        <div className="inline-flex justify-end gap-1.5">
          <button
            type="button"
            onClick={() => {
              setEditingId(item.maNV);
              setForm({
                maNV: item.maNV,
                hoTen: item.hoTen,
                maVaiTro: item.vaiTro?.maVaiTro || "VT03",
                maChiNhanh: item.chiNhanh?.maChiNhanh || "",
                maKho: item.kho?.maKho || "",
              });
              setModalOpen(true);
            }}
            className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
          >
            <Pencil className="h-4 w-4" />
          </button>
          <button
            type="button"
            onClick={() => setDeleteTarget(item.maNV)}
            className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
          >
            <Trash2 className="h-4 w-4" />
          </button>
        </div>
      ),
    },
  ];

  return (
    <AppShell title="Quản lý Nhân viên">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Nhân viên" }]}
        title="Quản lý Nhân viên"
        description="Phân công nhân viên theo vai trò, chi nhánh hoặc kho hàng trực thuộc."
        actions={
          <button
            type="button"
            onClick={() => {
              setEditingId(null);
              setForm({
                maNV: "",
                hoTen: "",
                maVaiTro: roles[0]?.maVaiTro || "VT03",
                maChiNhanh: branches[0]?.maChiNhanh || "",
                maKho: warehouses[0]?.MaKho || "",
              });
              setModalOpen(true);
            }}
            className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
          >
            <Plus className="h-4 w-4" />
            Thêm nhân viên
          </button>
        }
      />

      <DataTable
        data={rows as ((typeof rows)[number] & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm mã NV, họ tên, vai trò..."
        searchKeys={["maNV", "hoTen", "tenVaiTro", "noiCongTac"]}
        getRowKey={(item) => item.maNV}
      />

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingId ? "Cập nhật nhân viên" : "Thêm nhân viên mới"}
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
              form="employee-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu"}
            </button>
          </>
        }
      >
        <form id="employee-form" onSubmit={handleSave} className="space-y-4">
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Mã nhân viên
              </label>
              <input
                type="text"
                required
                disabled={!!editingId}
                value={form.maNV}
                onChange={(e) => setForm({ ...form, maNV: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
              />
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Vai trò
              </label>
              <select
                value={form.maVaiTro}
                onChange={(e) => setForm({ ...form, maVaiTro: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {roles.map((r) => (
                  <option key={r.maVaiTro} value={r.maVaiTro}>
                    {r.tenVaiTro} ({r.maVaiTro})
                  </option>
                ))}
              </select>
            </div>
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Họ và tên
            </label>
            <input
              type="text"
              required
              value={form.hoTen}
              onChange={(e) => setForm({ ...form, hoTen: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
            />
          </div>
          {(form.maVaiTro === "VT02" || form.maVaiTro === "VT03") && (
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Chi nhánh công tác
              </label>
              <select
                value={form.maChiNhanh || ""}
                onChange={(e) => setForm({ ...form, maChiNhanh: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {branches.map((b) => (
                  <option key={b.maChiNhanh} value={b.maChiNhanh}>
                    {b.tenChiNhanh} ({b.maChiNhanh})
                  </option>
                ))}
              </select>
            </div>
          )}
          {form.maVaiTro === "VT04" && (
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Kho phụ trách
              </label>
              <select
                value={form.maKho || ""}
                onChange={(e) => setForm({ ...form, maKho: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {warehouses.map((w) => (
                  <option key={w.MaKho} value={w.MaKho}>
                    {w.TenKho} ({w.MaKho})
                  </option>
                ))}
              </select>
            </div>
          )}
        </form>
      </Modal>

      <ConfirmModal
        open={!!deleteTarget}
        title="Xác nhận xóa nhân viên"
        message={`Bạn có chắc muốn xóa nhân viên "${deleteTarget}"?`}
        destructive
        onConfirm={handleDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

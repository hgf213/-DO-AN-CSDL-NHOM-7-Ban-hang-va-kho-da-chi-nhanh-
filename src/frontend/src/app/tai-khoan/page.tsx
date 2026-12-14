"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2, Eye, EyeOff } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { authApi } from "@/services/api";
import { useToast } from "@/context/ToastContext";
import type { AuthUserResponse, NhanVien, TaiKhoanRequest } from "@/types/api";

export default function TaiKhoanPage() {
  const { showToast } = useToast();

  const [accounts, setAccounts] = useState<AuthUserResponse[]>([]);
  const [employees, setEmployees] = useState<NhanVien[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingUser, setEditingUser] = useState<string | null>(null);
  const [form, setForm] = useState<TaiKhoanRequest>({
    tenDangNhap: "",
    matKhau: "",
    maNV: "",
    trangThaiHoatDong: "Đang hoạt động",
  });
  const [saving, setSaving] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [acc, emp] = await Promise.all([
        authApi.getTaiKhoan(),
        authApi.getNhanVien(),
      ]);
      setAccounts(acc);
      setEmployees(emp);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải danh sách tài khoản");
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
    if (!form.tenDangNhap.trim() || !form.maNV) {
      showToast("Vui lòng nhập tên đăng nhập và chọn nhân viên.", "error");
      return;
    }
    setSaving(true);
    try {
      if (editingUser) {
        await authApi.updateTaiKhoan(editingUser, form);
        showToast("Cập nhật tài khoản thành công.", "success");
      } else {
        await authApi.createTaiKhoan(form);
        showToast("Thêm tài khoản thành công.", "success");
      }
      setModalOpen(false);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    } finally {
      setSaving(false);
    }
  };

  const handleDisable = async () => {
    if (!deleteTarget) return;
    try {
      await authApi.deleteTaiKhoan(deleteTarget);
      showToast("Đã vô hiệu hóa tài khoản.", "info");
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    }
  };

  const columns: Column<AuthUserResponse & Record<string, unknown>>[] = [
    {
      key: "tenDangNhap",
      header: "Tên đăng nhập",
      render: (item) => <span className="font-mono font-semibold">{item.tenDangNhap}</span>,
    },
    { key: "hoTen", header: "Nhân viên" },
    { key: "tenVaiTro", header: "Vai trò" },
    {
      key: "maChiNhanh",
      header: "Phạm vi",
      render: (item) => item.maChiNhanh || item.maKho || "Toàn hệ thống",
    },
    {
      key: "trangThaiHoatDong",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.trangThaiHoatDong} />,
    },
    {
      key: "actions",
      header: "Thao tác",
      className: "text-right",
      render: (item) => (
        <div className="inline-flex justify-end gap-1.5">
          <button
            type="button"
            title="Sửa / Mở khóa"
            onClick={() => {
              setEditingUser(item.tenDangNhap);
              setForm({
                tenDangNhap: item.tenDangNhap,
                matKhau: "",
                maNV: item.maNV,
                trangThaiHoatDong:
                  item.trangThaiHoatDong === "Bị khóa"
                    ? "Đang hoạt động"
                    : item.trangThaiHoatDong,
              });
              setShowPassword(false);
              setModalOpen(true);
            }}
            className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
          >
            <Pencil className="h-4 w-4" />
          </button>
          <button
            type="button"
            title="Vô hiệu hóa"
            onClick={() => setDeleteTarget(item.tenDangNhap)}
            className="rounded-lg p-1.5 text-[#E11D48] hover:bg-rose-50 cursor-pointer"
          >
            <Trash2 className="h-4 w-4" />
          </button>
        </div>
      ),
    },
  ];

  return (
    <AppShell title="Quản lý Tài khoản">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Tài khoản" }]}
        title="Quản lý Tài khoản đăng nhập"
        description="Cấp tài khoản cho nhân viên, đổi mật khẩu, mở khóa tài khoản bị khóa và kiểm soát trạng thái hoạt động."
        actions={
          <button
            type="button"
            onClick={() => {
              setEditingUser(null);
              setForm({
                tenDangNhap: "",
                matKhau: "",
                maNV: employees[0]?.maNV || "",
                trangThaiHoatDong: "Đang hoạt động",
              });
              setShowPassword(false);
              setModalOpen(true);
            }}
            className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
          >
            <Plus className="h-4 w-4" />
            Tạo tài khoản
          </button>
        }
      />

      <DataTable
        data={accounts as (AuthUserResponse & Record<string, unknown>)[]}
        columns={columns}
        loading={loading}
        error={error}
        onRetry={loadData}
        searchPlaceholder="Tìm tên đăng nhập, họ tên, vai trò..."
        searchKeys={["tenDangNhap", "hoTen", "tenVaiTro", "maChiNhanh"]}
        filterKey="trangThaiHoatDong"
        filterLabel="Tất cả trạng thái"
        filterOptions={[
          { label: "Đang hoạt động", value: "Đang hoạt động" },
          { label: "Bị khóa", value: "Bị khóa" },
          { label: "Ngừng hoạt động", value: "Ngừng hoạt động" },
        ]}
        getRowKey={(item) => item.tenDangNhap}
      />

      <Modal
        open={modalOpen}
        onClose={() => {
          setShowPassword(false);
          setModalOpen(false);
        }}
        title={editingUser ? `Cập nhật tài khoản ${editingUser}` : "Tạo tài khoản mới"}
        size="md"
        footer={
          <>
            <button
              type="button"
              onClick={() => {
                setShowPassword(false);
                setModalOpen(false);
              }}
              className="rounded-lg border border-[#E2E8F0] px-4 py-2 text-sm font-medium cursor-pointer"
            >
              Hủy
            </button>
            <button
              type="submit"
              form="account-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu tài khoản"}
            </button>
          </>
        }
      >
        <form id="account-form" onSubmit={handleSave} className="space-y-4">
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Tên đăng nhập
            </label>
            <input
              type="text"
              required
              disabled={!!editingUser}
              value={form.tenDangNhap}
              onChange={(e) => setForm({ ...form, tenDangNhap: e.target.value })}
              className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
            />
          </div>
          <div>
            <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
              Mật khẩu {editingUser && "(bỏ trống nếu giữ nguyên)"}
            </label>
            <div className="relative">
              <input
                type={showPassword ? "text" : "password"}
                required={!editingUser}
                value={form.matKhau || ""}
                onChange={(e) => setForm({ ...form, matKhau: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] py-2 pl-3 pr-10 text-sm"
              />
              <button
                type="button"
                onClick={() => setShowPassword((prev) => !prev)}
                aria-label={showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu"}
                title={showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu"}
                className="absolute right-2.5 top-1/2 -translate-y-1/2 rounded-md p-1 text-[#64748B] hover:bg-slate-100 hover:text-[#0F172A] transition-colors cursor-pointer"
              >
                {showPassword ? (
                  <EyeOff className="h-4 w-4" />
                ) : (
                  <Eye className="h-4 w-4" />
                )}
              </button>
            </div>
          </div>
          <div className="grid grid-cols-2 gap-3">
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Nhân viên
              </label>
              <select
                value={form.maNV}
                onChange={(e) => setForm({ ...form, maNV: e.target.value })}
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                {employees.map((emp) => (
                  <option key={emp.maNV} value={emp.maNV}>
                    {emp.hoTen} ({emp.maNV})
                  </option>
                ))}
              </select>
            </div>
            <div>
              <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                Trạng thái
              </label>
              <select
                value={form.trangThaiHoatDong || "Đang hoạt động"}
                onChange={(e) =>
                  setForm({ ...form, trangThaiHoatDong: e.target.value })
                }
                className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
              >
                <option value="Đang hoạt động">Đang hoạt động</option>
                <option value="Ngừng hoạt động">Ngừng hoạt động</option>
              </select>
            </div>
          </div>
        </form>
      </Modal>

      <ConfirmModal
        open={!!deleteTarget}
        title="Vô hiệu hóa tài khoản"
        message={`Bạn có chắc muốn ngừng hoạt động tài khoản "${deleteTarget}"?`}
        destructive
        onConfirm={handleDisable}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

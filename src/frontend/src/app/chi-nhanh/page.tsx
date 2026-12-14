"use client";

import React, { useCallback, useEffect, useState } from "react";
import { Plus, Pencil, Trash2, Building2, Warehouse } from "lucide-react";
import { AppShell } from "@/components/AppShell";
import { PageHeader } from "@/components/ui/PageHeader";
import { DataTable, Column } from "@/components/DataTable";
import { StatusBadge } from "@/components/ui/Badge";
import { Modal } from "@/components/ui/Modal";
import { ConfirmModal } from "@/components/ConfirmModal";
import { chiNhanhApi, khoApi } from "@/services/api";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";
import type { ChiNhanh, Kho, WarehouseRequest } from "@/types/api";

export default function ChiNhanhPage() {
  const { isAdmin } = useAuth();
  const { showToast } = useToast();

  const [tab, setTab] = useState<"chi-nhanh" | "kho">("chi-nhanh");
  const [branches, setBranches] = useState<ChiNhanh[]>([]);
  const [warehouses, setWarehouses] = useState<Kho[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [modalOpen, setModalOpen] = useState(false);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [branchForm, setBranchForm] = useState<Partial<ChiNhanh>>({});
  const [khoForm, setKhoForm] = useState<Partial<WarehouseRequest>>({});
  const [saving, setSaving] = useState(false);

  const [deleteTarget, setDeleteTarget] = useState<string | null>(null);

  const loadData = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [cn, k] = await Promise.all([
        chiNhanhApi.getAll(),
        khoApi.getAll().catch(() => [] as Kho[]),
      ]);
      setBranches(cn);
      setWarehouses(k);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Lỗi tải chi nhánh & kho");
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
    setSaving(true);
    try {
      if (tab === "chi-nhanh") {
        if (editingId) {
          await chiNhanhApi.update(editingId, branchForm);
          showToast("Cập nhật chi nhánh thành công.", "success");
        } else {
          await chiNhanhApi.create(branchForm);
          showToast("Thêm chi nhánh thành công.", "success");
        }
      } else {
        const payload: WarehouseRequest = {
          maKho: (khoForm.maKho || "").trim(),
          tenKho: (khoForm.tenKho || "").trim(),
          loaiKho: khoForm.loaiKho || "Kho chi nhánh",
          maChiNhanh:
            khoForm.loaiKho === "Tổng kho" ? null : khoForm.maChiNhanh || null,
          diaChiKho: khoForm.diaChiKho || "",
          trangThai: khoForm.trangThai || "Đang hoạt động",
        };
        if (editingId) {
          await khoApi.update(editingId, payload);
          showToast("Cập nhật kho thành công.", "success");
        } else {
          await khoApi.create(payload);
          showToast("Thêm kho thành công.", "success");
        }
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
      if (tab === "chi-nhanh") {
        await chiNhanhApi.delete(deleteTarget);
        showToast("Đã ngừng hoạt động chi nhánh.", "info");
      } else {
        await khoApi.delete(deleteTarget);
        showToast("Đã xóa kho hàng.", "success");
      }
      setDeleteTarget(null);
      await loadData();
    } catch (err) {
      showToast(err instanceof Error ? err.message : "Thao tác thất bại", "error");
    }
  };

  const branchCols: Column<ChiNhanh & Record<string, unknown>>[] = [
    {
      key: "maChiNhanh",
      header: "Mã CN",
      render: (item) => <span className="font-mono font-semibold">{item.maChiNhanh}</span>,
    },
    { key: "tenChiNhanh", header: "Tên chi nhánh" },
    { key: "diaChi", header: "Địa chỉ", render: (item) => item.diaChi || "—" },
    {
      key: "trangThai",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.trangThai || "Đang hoạt động"} />,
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
              onClick={() => {
                setEditingId(item.maChiNhanh);
                setBranchForm(item);
                setModalOpen(true);
              }}
              className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
            >
              <Pencil className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={() => setDeleteTarget(item.maChiNhanh)}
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

  const khoCols: Column<Kho & Record<string, unknown>>[] = [
    {
      key: "MaKho",
      header: "Mã kho",
      render: (item) => <span className="font-mono font-semibold">{item.MaKho}</span>,
    },
    { key: "TenKho", header: "Tên kho" },
    { key: "LoaiKho", header: "Loại kho" },
    { key: "MaChiNhanh", header: "Chi nhánh", render: (item) => item.MaChiNhanh || "Tổng kho" },
    { key: "DiaChiKho", header: "Địa chỉ", render: (item) => item.DiaChiKho || "—" },
    {
      key: "TrangThai",
      header: "Trạng thái",
      render: (item) => <StatusBadge status={item.TrangThai || "Đang hoạt động"} />,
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
              onClick={() => {
                setEditingId(item.MaKho);
                setKhoForm({
                  maKho: item.MaKho,
                  tenKho: item.TenKho,
                  loaiKho: item.LoaiKho,
                  maChiNhanh: item.MaChiNhanh,
                  diaChiKho: item.DiaChiKho,
                  trangThai: item.TrangThai,
                });
                setModalOpen(true);
              }}
              className="rounded-lg p-1.5 text-slate-600 hover:bg-slate-100 cursor-pointer"
            >
              <Pencil className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={() => setDeleteTarget(item.MaKho)}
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
    <AppShell title="Chi nhánh & Kho">
      <PageHeader
        breadcrumbs={[{ label: "Tổng quan", href: "/" }, { label: "Chi nhánh & Kho" }]}
        title="Quản lý Chi nhánh & Kho hàng"
        description="Cấu hình mạng lưới chi nhánh bán hàng và hệ thống Tổng kho / Kho chi nhánh."
        actions={
          <div className="flex flex-wrap items-center gap-2">
            <div className="inline-flex rounded-lg border border-[#E2E8F0] bg-white p-1">
              <button
                type="button"
                onClick={() => setTab("chi-nhanh")}
                className={`inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-xs font-semibold cursor-pointer ${
                  tab === "chi-nhanh"
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                <Building2 className="h-3.5 w-3.5" />
                Chi nhánh ({branches.length})
              </button>
              <button
                type="button"
                onClick={() => setTab("kho")}
                className={`inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-xs font-semibold cursor-pointer ${
                  tab === "kho"
                    ? "bg-[#0F2942] text-white"
                    : "text-[#475569] hover:bg-[#F1F5F9]"
                }`}
              >
                <Warehouse className="h-3.5 w-3.5" />
                Kho ({warehouses.length})
              </button>
            </div>
            {isAdmin && (
              <button
                type="button"
                onClick={() => {
                  setEditingId(null);
                  if (tab === "chi-nhanh") {
                    setBranchForm({ maChiNhanh: "", tenChiNhanh: "", diaChi: "", trangThai: "Đang hoạt động" });
                  } else {
                    setKhoForm({
                      maKho: "",
                      tenKho: "",
                      loaiKho: "Kho chi nhánh",
                      maChiNhanh: branches[0]?.maChiNhanh || "",
                      diaChiKho: "",
                      trangThai: "Đang hoạt động",
                    });
                  }
                  setModalOpen(true);
                }}
                className="inline-flex items-center gap-2 rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white hover:bg-[#1E40AF] cursor-pointer"
              >
                <Plus className="h-4 w-4" />
                {tab === "chi-nhanh" ? "Thêm chi nhánh" : "Thêm kho"}
              </button>
            )}
          </div>
        }
      />

      {tab === "chi-nhanh" ? (
        <DataTable
          data={branches as (ChiNhanh & Record<string, unknown>)[]}
          columns={branchCols}
          loading={loading}
          error={error}
          onRetry={loadData}
          searchPlaceholder="Tìm mã hoặc tên chi nhánh..."
          searchKeys={["maChiNhanh", "tenChiNhanh", "diaChi"]}
          filterKey="trangThai"
          filterLabel="Tất cả trạng thái"
          filterOptions={[
            { label: "Đang hoạt động", value: "Đang hoạt động" },
            { label: "Ngừng hoạt động", value: "Ngừng hoạt động" },
          ]}
          getRowKey={(item) => item.maChiNhanh}
        />
      ) : (
        <DataTable
          data={warehouses as (Kho & Record<string, unknown>)[]}
          columns={khoCols}
          loading={loading}
          error={error}
          onRetry={loadData}
          searchPlaceholder="Tìm mã kho, tên kho, chi nhánh..."
          searchKeys={["MaKho", "TenKho", "MaChiNhanh", "DiaChiKho"]}
          filterKey="LoaiKho"
          filterLabel="Tất cả loại kho"
          filterOptions={[
            { label: "Tổng kho", value: "Tổng kho" },
            { label: "Kho chi nhánh", value: "Kho chi nhánh" },
          ]}
          getRowKey={(item) => item.MaKho}
        />
      )}

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={`${editingId ? "Cập nhật" : "Thêm mới"} ${
          tab === "chi-nhanh" ? "chi nhánh" : "kho hàng"
        }`}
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
              form="branch-kho-form"
              disabled={saving}
              className="rounded-lg bg-[#1D4ED8] px-4 py-2 text-sm font-semibold text-white cursor-pointer"
            >
              {saving ? "Đang lưu..." : "Lưu"}
            </button>
          </>
        }
      >
        <form id="branch-kho-form" onSubmit={handleSave} className="space-y-4">
          {tab === "chi-nhanh" ? (
            <>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                    Mã chi nhánh
                  </label>
                  <input
                    type="text"
                    required
                    disabled={!!editingId}
                    value={branchForm.maChiNhanh || ""}
                    onChange={(e) =>
                      setBranchForm({ ...branchForm, maChiNhanh: e.target.value })
                    }
                    className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                    Trạng thái
                  </label>
                  <select
                    value={branchForm.trangThai || "Đang hoạt động"}
                    onChange={(e) =>
                      setBranchForm({ ...branchForm, trangThai: e.target.value })
                    }
                    className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                  >
                    <option value="Đang hoạt động">Đang hoạt động</option>
                    <option value="Ngừng hoạt động">Ngừng hoạt động</option>
                  </select>
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                  Tên chi nhánh
                </label>
                <input
                  type="text"
                  required
                  value={branchForm.tenChiNhanh || ""}
                  onChange={(e) =>
                    setBranchForm({ ...branchForm, tenChiNhanh: e.target.value })
                  }
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                  Địa chỉ
                </label>
                <input
                  type="text"
                  value={branchForm.diaChi || ""}
                  onChange={(e) =>
                    setBranchForm({ ...branchForm, diaChi: e.target.value })
                  }
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                />
              </div>
            </>
          ) : (
            <>
              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                    Mã kho
                  </label>
                  <input
                    type="text"
                    required
                    disabled={!!editingId}
                    value={khoForm.maKho || ""}
                    onChange={(e) => setKhoForm({ ...khoForm, maKho: e.target.value })}
                    className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm font-mono disabled:bg-slate-100"
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                    Loại kho
                  </label>
                  <select
                    value={khoForm.loaiKho || "Kho chi nhánh"}
                    onChange={(e) => setKhoForm({ ...khoForm, loaiKho: e.target.value })}
                    className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                  >
                    <option value="Kho chi nhánh">Kho chi nhánh</option>
                    <option value="Tổng kho">Tổng kho</option>
                  </select>
                </div>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                  Tên kho
                </label>
                <input
                  type="text"
                  required
                  value={khoForm.tenKho || ""}
                  onChange={(e) => setKhoForm({ ...khoForm, tenKho: e.target.value })}
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                />
              </div>
              {khoForm.loaiKho !== "Tổng kho" && (
                <div>
                  <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                    Chi nhánh trực thuộc
                  </label>
                  <select
                    value={khoForm.maChiNhanh || ""}
                    onChange={(e) =>
                      setKhoForm({ ...khoForm, maChiNhanh: e.target.value })
                    }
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
              <div>
                <label className="mb-1 block text-xs font-semibold uppercase text-[#475569]">
                  Địa chỉ kho
                </label>
                <input
                  type="text"
                  value={khoForm.diaChiKho || ""}
                  onChange={(e) =>
                    setKhoForm({ ...khoForm, diaChiKho: e.target.value })
                  }
                  className="w-full rounded-lg border border-[#E2E8F0] px-3 py-2 text-sm"
                />
              </div>
            </>
          )}
        </form>
      </Modal>

      <ConfirmModal
        open={!!deleteTarget}
        title="Xác nhận thao tác"
        message={`Bạn có chắc muốn ${
          tab === "chi-nhanh" ? "ngừng hoạt động chi nhánh" : "xóa kho"
        } "${deleteTarget}"?`}
        destructive
        onConfirm={handleDelete}
        onCancel={() => setDeleteTarget(null)}
      />
    </AppShell>
  );
}

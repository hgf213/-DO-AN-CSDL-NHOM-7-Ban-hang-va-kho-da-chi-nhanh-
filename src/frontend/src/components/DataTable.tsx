"use client";

import React, { useDeferredValue, useMemo, useState } from "react";
import {
  Search,
  ChevronLeft,
  ChevronRight,
  AlertCircle,
  RefreshCw,
  Inbox,
} from "lucide-react";

export interface Column<T> {
  key: string;
  header: string;
  render?: (item: T) => React.ReactNode;
  className?: string;
}

interface DataTableProps<T> {
  data: T[];
  columns: Column<T>[];
  searchPlaceholder?: string;
  searchKeys?: (keyof T)[];
  filterOptions?: { label: string; value: string }[];
  filterKey?: keyof T;
  filterLabel?: string;
  extraFilters?: React.ReactNode;
  pageSize?: number;
  loading?: boolean;
  error?: string | null;
  onRetry?: () => void;
  emptyMessage?: string;
  emptyHint?: string;
  actions?: React.ReactNode;
  getRowKey?: (item: T, index: number) => string;
}

export function DataTable<T extends Record<string, unknown>>({
  data,
  columns,
  searchPlaceholder = "Tìm kiếm nhanh...",
  searchKeys = [],
  filterOptions,
  filterKey,
  filterLabel = "Tất cả trạng thái",
  extraFilters,
  pageSize = 10,
  loading = false,
  error = null,
  onRetry,
  emptyMessage = "Không có dữ liệu phù hợp.",
  emptyHint = "Thử thay đổi bộ lọc tìm kiếm hoặc thêm bản ghi mới.",
  actions,
  getRowKey,
}: DataTableProps<T>) {
  const [search, setSearch] = useState("");
  const deferredSearch = useDeferredValue(search);
  const [filter, setFilter] = useState("");
  const [page, setPage] = useState(1);

  const filtered = useMemo(() => {
    const q = deferredSearch.trim().toLowerCase();
    return data.filter((item) => {
      if (filter && filterKey && String(item[filterKey] ?? "") !== filter) {
        return false;
      }
      if (!q) return true;
      if (searchKeys.length === 0) {
        return JSON.stringify(item).toLowerCase().includes(q);
      }
      return searchKeys.some((k) =>
        String(item[k] ?? "")
          .toLowerCase()
          .includes(q)
      );
    });
  }, [data, deferredSearch, filter, filterKey, searchKeys]);

  const totalPages = Math.max(1, Math.ceil(filtered.length / pageSize));
  const safePage = Math.min(page, totalPages);
  const paginated = filtered.slice(
    (safePage - 1) * pageSize,
    safePage * pageSize
  );

  return (
    <div className="rounded-xl border border-[#E2E8F0] bg-white shadow-[var(--shadow-xs)] overflow-hidden">
      {/* Toolbar */}
      <div className="flex flex-col gap-3 border-b border-[#E2E8F0] bg-white p-4 lg:flex-row lg:items-center lg:justify-between">
        <div className="flex flex-1 flex-wrap items-center gap-2.5">
          <div className="relative flex-1 min-w-[220px] max-w-sm">
            <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-[#64748B]" />
            <input
              type="text"
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                setPage(1);
              }}
              placeholder={searchPlaceholder}
              className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-2 pl-9 pr-3 text-sm text-[#0F172A] placeholder:text-[#94A3B8] transition-colors focus:border-[#1D4ED8] focus:bg-white focus:outline-none"
            />
          </div>

          {filterOptions && filterKey && (
            <select
              value={filter}
              onChange={(e) => {
                setFilter(e.target.value);
                setPage(1);
              }}
              aria-label={filterLabel}
              className="rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-2 text-sm text-[#0F172A] transition-colors focus:border-[#1D4ED8] focus:bg-white focus:outline-none cursor-pointer"
            >
              <option value="">{filterLabel}</option>
              {filterOptions.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          )}

          {extraFilters}
        </div>

        {actions && (
          <div className="flex flex-wrap items-center gap-2">{actions}</div>
        )}
      </div>

      {/* Table Body */}
      <div className="overflow-x-auto">
        <table className="w-full border-collapse text-left text-sm">
          <thead>
            <tr className="border-b border-[#E2E8F0] bg-[#F8FAFC] text-xs font-semibold uppercase tracking-wider text-[#64748B]">
              {columns.map((col) => (
                <th
                  key={col.key}
                  className={`px-4 py-3 whitespace-nowrap ${col.className || ""}`}
                >
                  {col.header}
                </th>
              ))}
            </tr>
          </thead>

          <tbody className="divide-y divide-[#E2E8F0]">
            {loading ? (
              Array.from({ length: 5 }).map((_, rIdx) => (
                <tr key={`sk-${rIdx}`}>
                  {columns.map((col) => (
                    <td key={col.key} className="px-4 py-3.5">
                      <div className="h-4 w-full max-w-[140px] animate-pulse rounded bg-slate-100" />
                    </td>
                  ))}
                </tr>
              ))
            ) : error ? (
              <tr>
                <td colSpan={columns.length} className="px-4 py-12 text-center">
                  <div className="mx-auto flex max-w-md flex-col items-center">
                    <div className="flex h-11 w-11 items-center justify-center rounded-full bg-rose-50 text-[#E11D48]">
                      <AlertCircle className="h-5 w-5" />
                    </div>
                    <p className="mt-3 text-sm font-semibold text-[#0F172A]">
                      Không thể tải dữ liệu
                    </p>
                    <p className="mt-1 text-xs text-[#64748B]">{error}</p>
                    {onRetry && (
                      <button
                        type="button"
                        onClick={onRetry}
                        className="mt-4 inline-flex items-center gap-1.5 rounded-lg border border-[#E2E8F0] bg-white px-3.5 py-2 text-xs font-semibold text-[#0F172A] hover:bg-[#F1F5F9] cursor-pointer"
                      >
                        <RefreshCw className="h-3.5 w-3.5" />
                        Thử lại
                      </button>
                    )}
                  </div>
                </td>
              </tr>
            ) : paginated.length === 0 ? (
              <tr>
                <td colSpan={columns.length} className="px-4 py-12 text-center">
                  <div className="mx-auto flex max-w-sm flex-col items-center">
                    <div className="flex h-11 w-11 items-center justify-center rounded-full bg-slate-100 text-[#64748B]">
                      <Inbox className="h-5 w-5" />
                    </div>
                    <p className="mt-3 text-sm font-semibold text-[#0F172A]">
                      {emptyMessage}
                    </p>
                    <p className="mt-1 text-xs text-[#64748B]">{emptyHint}</p>
                  </div>
                </td>
              </tr>
            ) : (
              paginated.map((item, idx) => (
                <tr
                  key={getRowKey ? getRowKey(item, idx) : idx}
                  className="transition-colors hover:bg-[#F8FAFC]"
                >
                  {columns.map((col) => (
                    <td
                      key={col.key}
                      className={`px-4 py-3 text-[#0F172A] align-middle ${
                        col.className || ""
                      }`}
                    >
                      {col.render
                        ? col.render(item)
                        : String(item[col.key] ?? "—")}
                    </td>
                  ))}
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination Footer */}
      <div className="flex flex-col items-center justify-between gap-2 border-t border-[#E2E8F0] bg-[#F8FAFC] px-4 py-3 text-xs text-[#475569] sm:flex-row">
        <span className="tabular-nums">
          Hiển thị{" "}
          <strong className="font-semibold text-[#0F172A]">
            {filtered.length === 0 ? 0 : (safePage - 1) * pageSize + 1}–
            {Math.min(safePage * pageSize, filtered.length)}
          </strong>{" "}
          trên{" "}
          <strong className="font-semibold text-[#0F172A]">
            {filtered.length}
          </strong>{" "}
          bản ghi
        </span>
        <div className="flex items-center gap-1.5">
          <button
            type="button"
            disabled={safePage <= 1}
            onClick={() => setPage((p) => Math.max(1, p - 1))}
            aria-label="Trang trước"
            className="inline-flex items-center justify-center rounded-lg border border-[#E2E8F0] bg-white p-1.5 text-[#334155] hover:bg-[#F1F5F9] disabled:opacity-40 cursor-pointer disabled:cursor-not-allowed"
          >
            <ChevronLeft className="h-4 w-4" />
          </button>
          <span className="px-2.5 font-medium text-[#0F172A] tabular-nums">
            Trang {safePage} / {totalPages}
          </span>
          <button
            type="button"
            disabled={safePage >= totalPages}
            onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
            aria-label="Trang sau"
            className="inline-flex items-center justify-center rounded-lg border border-[#E2E8F0] bg-white p-1.5 text-[#334155] hover:bg-[#F1F5F9] disabled:opacity-40 cursor-pointer disabled:cursor-not-allowed"
          >
            <ChevronRight className="h-4 w-4" />
          </button>
        </div>
      </div>
    </div>
  );
}

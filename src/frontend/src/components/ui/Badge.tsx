"use client";

import React from "react";
import {
  CheckCircle2,
  Clock,
  AlertTriangle,
  XCircle,
  Truck,
  Ban,
} from "lucide-react";

type BadgeVariant = "success" | "warning" | "danger" | "info" | "neutral";

const VARIANT_CLASSES: Record<BadgeVariant, string> = {
  success: "bg-emerald-50 text-emerald-700 border-emerald-200",
  warning: "bg-amber-50 text-amber-800 border-amber-200",
  danger: "bg-rose-50 text-rose-700 border-rose-200",
  info: "bg-blue-50 text-blue-700 border-blue-200",
  neutral: "bg-slate-100 text-slate-700 border-slate-200",
};

const STATUS_MAP: Record<
  string,
  { variant: BadgeVariant; icon?: React.ComponentType<{ className?: string }> }
> = {
  "Đang hoạt động": { variant: "success", icon: CheckCircle2 },
  "Đã thanh toán": { variant: "success", icon: CheckCircle2 },
  "Đã xác nhận": { variant: "success", icon: CheckCircle2 },
  "Đã hoàn tất": { variant: "success", icon: CheckCircle2 },
  "Đã phê duyệt": { variant: "success", icon: CheckCircle2 },
  "Đã duyệt": { variant: "info", icon: CheckCircle2 },
  "Hàng bán được": { variant: "success", icon: CheckCircle2 },
  "Đang vận chuyển": { variant: "info", icon: Truck },
  "Chờ duyệt": { variant: "warning", icon: Clock },
  "Chờ xác nhận": { variant: "warning", icon: Clock },
  "Chờ phê duyệt": { variant: "warning", icon: Clock },
  "Nhận một phần": { variant: "warning", icon: Clock },
  "Đang kiểm kê": { variant: "info", icon: Clock },
  "Chờ kiểm tra": { variant: "warning", icon: AlertTriangle },
  "Chờ xử lý chênh lệch": { variant: "warning", icon: AlertTriangle },
  "Hàng hỏng": { variant: "danger", icon: AlertTriangle },
  "Hàng hết hạn": { variant: "danger", icon: AlertTriangle },
  "Từ chối": { variant: "danger", icon: XCircle },
  "Bị khóa": { variant: "danger", icon: Ban },
  "Ngừng hoạt động": { variant: "neutral", icon: Ban },
  "Đã hủy": { variant: "neutral", icon: Ban },
  "Đã hủy phiếu": { variant: "neutral", icon: Ban },
};

export function StatusBadge({
  status,
  variant,
  showIcon = true,
}: {
  status: string | null | undefined;
  variant?: BadgeVariant;
  showIcon?: boolean;
}) {
  const label = status || "-";
  const mapped = STATUS_MAP[label];
  const resolvedVariant = variant || mapped?.variant || "neutral";
  const Icon = mapped?.icon;

  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-xs font-medium whitespace-nowrap ${VARIANT_CLASSES[resolvedVariant]}`}
    >
      {showIcon && Icon && <Icon className="h-3 w-3 shrink-0" />}
      <span>{label}</span>
    </span>
  );
}

"use client";

import React, { useState } from "react";
import { AlertTriangle } from "lucide-react";
import { Modal } from "@/components/ui/Modal";

interface ConfirmModalProps {
  open: boolean;
  title: string;
  message: string;
  confirmLabel?: string;
  cancelLabel?: string;
  destructive?: boolean;
  loading?: boolean;
  requireReason?: boolean;
  reasonLabel?: string;
  reasonPlaceholder?: string;
  onConfirm: (reason?: string) => void;
  onCancel: () => void;
}

export function ConfirmModal({
  open,
  title,
  message,
  confirmLabel = "Xác nhận",
  cancelLabel = "Hủy",
  destructive = false,
  loading = false,
  requireReason = false,
  reasonLabel = "Lý do",
  reasonPlaceholder = "Nhập lý do cụ thể...",
  onConfirm,
  onCancel,
}: ConfirmModalProps) {
  const [reason, setReason] = useState("");
  const [error, setError] = useState("");

  const handleClose = () => {
    setReason("");
    setError("");
    onCancel();
  };

  const handleSubmit = () => {
    if (requireReason && !reason.trim()) {
      setError(`Vui lòng nhập ${reasonLabel.toLowerCase()}.`);
      return;
    }
    setError("");
    const value = reason.trim();
    setReason("");
    onConfirm(value);
  };

  return (
    <Modal
      open={open}
      onClose={handleClose}
      title={title}
      size="sm"
      footer={
        <>
          <button
            type="button"
            onClick={handleClose}
            disabled={loading}
            className="rounded-lg border border-[#E2E8F0] bg-white px-4 py-2 text-sm font-medium text-[#334155] hover:bg-[#F1F5F9] transition-colors cursor-pointer disabled:opacity-50"
          >
            {cancelLabel}
          </button>
          <button
            type="button"
            onClick={handleSubmit}
            disabled={loading}
            className={`rounded-lg px-4 py-2 text-sm font-semibold text-white transition-colors cursor-pointer disabled:opacity-50 ${
              destructive
                ? "bg-[#E11D48] hover:bg-rose-700"
                : "bg-[#1D4ED8] hover:bg-[#1E40AF]"
            }`}
          >
            {loading ? "Đang xử lý..." : confirmLabel}
          </button>
        </>
      }
    >
      <div className="flex items-start gap-3.5">
        <div
          className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-xl ${
            destructive
              ? "bg-rose-50 text-[#E11D48]"
              : "bg-blue-50 text-[#1D4ED8]"
          }`}
        >
          <AlertTriangle className="h-5 w-5" />
        </div>
        <div className="flex-1">
          <p className="text-sm text-[#475569] leading-relaxed">{message}</p>
          {requireReason && (
            <div className="mt-4">
              <label className="mb-1.5 block text-xs font-semibold uppercase tracking-wide text-[#475569]">
                {reasonLabel} <span className="text-[#E11D48]">*</span>
              </label>
              <textarea
                rows={3}
                value={reason}
                onChange={(e) => {
                  setReason(e.target.value);
                  if (error) setError("");
                }}
                placeholder={reasonPlaceholder}
                className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-2 text-sm text-[#0F172A] placeholder:text-slate-400 focus:border-[#1D4ED8] focus:bg-white focus:outline-none"
              />
              {error && (
                <p className="mt-1 text-xs font-medium text-[#E11D48]">
                  {error}
                </p>
              )}
            </div>
          )}
        </div>
      </div>
    </Modal>
  );
}

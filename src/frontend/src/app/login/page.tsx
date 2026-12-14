"use client";

import React, { useState } from "react";
import { Layers, Lock, User, ArrowRight, ShieldCheck, Building2, Warehouse, Eye, EyeOff } from "lucide-react";
import { useAuth } from "@/context/AuthContext";
import { useToast } from "@/context/ToastContext";

export default function LoginPage() {
  const { login } = useAuth();
  const { showToast } = useToast();
  const [tenDangNhap, setTenDangNhap] = useState("");
  const [matKhau, setMatKhau] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [fieldError, setFieldError] = useState<{ user?: string; pass?: string }>({});
  const [submitting, setSubmitting] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const nextErr: { user?: string; pass?: string } = {};
    if (!tenDangNhap.trim()) nextErr.user = "Vui lòng nhập tên đăng nhập.";
    if (!matKhau) nextErr.pass = "Vui lòng nhập mật khẩu.";
    if (nextErr.user || nextErr.pass) {
      setFieldError(nextErr);
      return;
    }
    setFieldError({});
    setSubmitting(true);
    try {
      await login({ tenDangNhap: tenDangNhap.trim(), matKhau });
      showToast("Đăng nhập hệ thống thành công.", "success");
    } catch (err) {
      showToast(
        err instanceof Error ? err.message : "Đăng nhập thất bại",
        "error"
      );
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="grid min-h-screen grid-cols-1 lg:grid-cols-12 bg-[#F8FAFC]">
      {/* Left Enterprise Brand Panel */}
      <div className="hidden lg:flex lg:col-span-4 flex-col justify-between bg-[#0F2942] p-8 xl:p-9 text-white">
        <div className="flex items-center gap-3">
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#1D4ED8] shadow-sm">
            <Layers className="h-5 w-5" />
          </div>
          <div>
            <div className="text-[15px] font-bold leading-snug tracking-tight">Quản Lý Bán Hàng Đa Chi Nhánh</div>
            <div className="text-xs text-slate-300">Hệ thống quản lý bán hàng & kho</div>
          </div>
        </div>

        <div className="space-y-5 max-w-md">
          <h2 className="text-2xl xl:text-[26px] font-bold leading-tight tracking-tight">
            Vận hành bán hàng & kho đa chi nhánh tập trung.
          </h2>
          <p className="text-sm text-slate-300 leading-relaxed">
            Kiểm soát tồn kho theo thời gian thực, điều chuyển nội bộ minh bạch,
            bán hàng POS tốc độ cao và báo cáo tài chính chính xác theo từng chi nhánh.
          </p>
          <div className="space-y-3 pt-2">
            {[
              { icon: Building2, text: "Phân quyền chặt chẽ theo Tổng kho & Chi nhánh" },
              { icon: Warehouse, text: "Theo dõi tồn kho khả dụng, hàng hỏng, chờ kiểm tra" },
              { icon: ShieldCheck, text: "Bảo mật phiên làm việc Spring Security & CSRF" },
            ].map((item) => (
              <div key={item.text} className="flex items-center gap-3 text-sm text-slate-200">
                <div className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-white/10 text-blue-300">
                  <item.icon className="h-4 w-4" />
                </div>
                <span>{item.text}</span>
              </div>
            ))}
          </div>
        </div>

        <div className="text-xs text-slate-400">
          © 2026 Nhóm 7 • Đồ án Quản lý bán hàng & kho đa chi nhánh
        </div>
      </div>

      {/* Right Login Card */}
      <div className="flex items-center justify-center p-6 sm:p-10 lg:col-span-8">
        <div className="w-full max-w-lg rounded-2xl border border-[#E2E8F0] bg-white p-9 sm:p-10 shadow-[var(--shadow-sm)]">
          <div className="mb-8">
            <div className="mb-4 flex h-11 w-11 items-center justify-center rounded-xl bg-[#0F2942] text-white lg:hidden">
              <Layers className="h-5 w-5" />
            </div>
            <h1 className="text-2xl sm:text-[26px] font-bold text-[#0F172A]">
              Đăng nhập hệ thống
            </h1>
            <p className="mt-2 text-[15px] text-[#475569]">
              Nhập tài khoản được cấp để bắt đầu làm việc.
            </p>
          </div>

          <form onSubmit={handleSubmit} className="space-y-6" noValidate>
            <div>
              <label
                htmlFor="tenDangNhap"
                className="mb-2 block text-sm font-semibold text-[#0F172A]"
              >
                Tên đăng nhập
              </label>
              <div className="relative">
                <User className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-[#64748B]" />
                <input
                  id="tenDangNhap"
                  type="text"
                  autoComplete="username"
                  value={tenDangNhap}
                  onChange={(e) => {
                    setTenDangNhap(e.target.value);
                    if (fieldError.user) setFieldError((f) => ({ ...f, user: undefined }));
                  }}
                  placeholder="Ví dụ: admin.vana"
                  className={`w-full rounded-lg border bg-[#F8FAFC] py-3 pl-10 pr-4 text-[15px] text-[#0F172A] placeholder:text-[#94A3B8] transition-colors focus:bg-white focus:outline-none ${
                    fieldError.user
                      ? "border-[#E11D48] focus:border-[#E11D48]"
                      : "border-[#E2E8F0] focus:border-[#1D4ED8]"
                  }`}
                />
              </div>
              {fieldError.user && (
                <p className="mt-1.5 text-xs font-medium text-[#E11D48]">
                  {fieldError.user}
                </p>
              )}
            </div>

            <div>
              <label
                htmlFor="matKhau"
                className="mb-2 block text-sm font-semibold text-[#0F172A]"
              >
                Mật khẩu
              </label>
              <div className="relative">
                <Lock className="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-[#64748B]" />
                <input
                  id="matKhau"
                  type={showPassword ? "text" : "password"}
                  autoComplete="current-password"
                  value={matKhau}
                  onChange={(e) => {
                    setMatKhau(e.target.value);
                    if (fieldError.pass) setFieldError((f) => ({ ...f, pass: undefined }));
                  }}
                  placeholder="Nhập mật khẩu"
                  className={`w-full rounded-lg border bg-[#F8FAFC] py-3 pl-10 pr-11 text-[15px] text-[#0F172A] placeholder:text-[#94A3B8] transition-colors focus:bg-white focus:outline-none ${
                    fieldError.pass
                      ? "border-[#E11D48] focus:border-[#E11D48]"
                      : "border-[#E2E8F0] focus:border-[#1D4ED8]"
                  }`}
                />
                <button
                  type="button"
                  onClick={() => setShowPassword((prev) => !prev)}
                  aria-label={showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu"}
                  title={showPassword ? "Ẩn mật khẩu" : "Hiện mật khẩu"}
                  className="absolute right-3 top-1/2 -translate-y-1/2 rounded-md p-1 text-[#64748B] hover:bg-slate-200/60 hover:text-[#0F172A] transition-colors cursor-pointer"
                >
                  {showPassword ? (
                    <EyeOff className="h-4 w-4" />
                  ) : (
                    <Eye className="h-4 w-4" />
                  )}
                </button>
              </div>
              {fieldError.pass && (
                <p className="mt-1.5 text-xs font-medium text-[#E11D48]">
                  {fieldError.pass}
                </p>
              )}
            </div>

            <button
              type="submit"
              disabled={submitting}
              className="flex w-full items-center justify-center gap-2 rounded-lg bg-[#1D4ED8] py-3 text-[15px] font-semibold text-white shadow-xs hover:bg-[#1E40AF] transition-colors cursor-pointer disabled:opacity-60"
            >
              <span>{submitting ? "Đang xác thực..." : "Đăng nhập"}</span>
              {!submitting && <ArrowRight className="h-4 w-4" />}
            </button>
          </form>
        </div>
      </div>
    </div>
  );
}

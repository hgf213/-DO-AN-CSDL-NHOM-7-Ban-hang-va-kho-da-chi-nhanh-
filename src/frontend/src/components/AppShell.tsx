"use client";

import React, { useEffect, useMemo, useState } from "react";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import {
  LayoutDashboard,
  ShoppingCart,
  RotateCcw,
  UserCheck,
  Warehouse,
  ArrowDownToLine,
  ArrowLeftRight,
  ClipboardCheck,
  Trash2,
  Truck,
  Package,
  Tags,
  Building2,
  IdCard,
  ShieldCheck,
  BarChart3,
  LogOut,
  Menu,
  X,
  PanelLeftClose,
  PanelLeftOpen,
  Bell,
  ChevronDown,
  MapPin,
  Search,
  Layers,
} from "lucide-react";
import { useAuth } from "@/context/AuthContext";

interface NavItem {
  href: string;
  label: string;
  icon: React.ComponentType<{ className?: string }>;
  roles?: string[];
}

interface NavGroup {
  title: string;
  items: NavItem[];
}

const NAV_GROUPS: NavGroup[] = [
  {
    title: "Tổng quan",
    items: [{ href: "/", label: "Trang chủ", icon: LayoutDashboard }],
  },
  {
    title: "Bán hàng & Đối tác",
    items: [
      {
        href: "/ban-hang",
        label: "Bán hàng (POS)",
        icon: ShoppingCart,
        roles: ["ADMIN", "VT01", "VT02", "VT03"],
      },
      {
        href: "/tra-hang",
        label: "Trả & Đổi hàng",
        icon: RotateCcw,
        roles: ["ADMIN", "VT01", "VT02", "VT03"],
      },
      {
        href: "/khach-hang",
        label: "Khách hàng",
        icon: UserCheck,
        roles: ["ADMIN", "VT01", "VT02", "VT03"],
      },
    ],
  },
  {
    title: "Kho & Cung ứng",
    items: [
      { href: "/ton-kho", label: "Kho & Tồn kho", icon: Warehouse },
      {
        href: "/nhap-hang",
        label: "Phiếu nhập",
        icon: ArrowDownToLine,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
      {
        href: "/chuyen-kho",
        label: "Chuyển kho",
        icon: ArrowLeftRight,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
      {
        href: "/kiem-ke",
        label: "Kiểm kê kho",
        icon: ClipboardCheck,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
      {
        href: "/hang-huy",
        label: "Hàng hủy",
        icon: Trash2,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
      {
        href: "/nha-cung-cap",
        label: "Nhà cung cấp",
        icon: Truck,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
    ],
  },
  {
    title: "Sản phẩm & Giá",
    items: [
      { href: "/san-pham", label: "Sản phẩm & Giá bán", icon: Package },
      { href: "/danh-muc", label: "Danh mục", icon: Tags },
    ],
  },
  {
    title: "Hệ thống & Báo cáo",
    items: [
      { href: "/chi-nhanh", label: "Chi nhánh & Kho", icon: Building2 },
      {
        href: "/nhan-vien",
        label: "Nhân viên",
        icon: IdCard,
        roles: ["ADMIN", "VT01", "VT02"],
      },
      {
        href: "/tai-khoan",
        label: "Tài khoản",
        icon: ShieldCheck,
        roles: ["ADMIN", "VT01"],
      },
      {
        href: "/bao-cao",
        label: "Báo cáo thống kê",
        icon: BarChart3,
        roles: ["ADMIN", "VT01", "VT02", "VT04"],
      },
    ],
  },
];

export function AppShell({
  title,
  children,
}: {
  title?: string;
  children: React.ReactNode;
}) {
  const { user, loading, logout, hasRole } = useAuth();
  const pathname = usePathname();
  const router = useRouter();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [collapsed, setCollapsed] = useState(false);
  const [userMenuOpen, setUserMenuOpen] = useState(false);
  const [notifOpen, setNotifOpen] = useState(false);
  const [quickJump, setQuickJump] = useState("");

  useEffect(() => {
    if (!loading && !user) {
      router.replace("/login");
    }
  }, [loading, user, router]);

  const visibleGroups = useMemo(() => {
    return NAV_GROUPS.map((group) => ({
      ...group,
      items: group.items.filter(
        (item) => !item.roles || hasRole(...item.roles)
      ),
    })).filter((group) => group.items.length > 0);
  }, [hasRole]);

  const flatItems = useMemo(
    () => visibleGroups.flatMap((g) => g.items),
    [visibleGroups]
  );

  const jumpMatches = useMemo(() => {
    const q = quickJump.trim().toLowerCase();
    if (!q) return [];
    return flatItems
      .filter((i) => i.label.toLowerCase().includes(q))
      .slice(0, 6);
  }, [flatItems, quickJump]);

  if (loading || !user) {
    return (
      <div className="flex min-h-screen items-center justify-center bg-[#F8FAFC]">
        <div className="flex flex-col items-center gap-3">
          <div className="h-8 w-8 animate-spin rounded-full border-2 border-[#E2E8F0] border-t-[#1D4ED8]" />
          <p className="text-sm font-medium text-[#475569]">
            Đang xác thực phiên làm việc...
          </p>
        </div>
      </div>
    );
  }

  const scopeLabel = user.maChiNhanh
    ? `Chi nhánh ${user.maChiNhanh}`
    : user.maKho
    ? `Kho ${user.maKho}`
    : "Toàn hệ thống";

  const initials = (user.hoTen || user.tenDangNhap || "U")
    .split(" ")
    .filter(Boolean)
    .slice(-2)
    .map((p) => p[0]?.toUpperCase())
    .join("");

  const renderSidebarContent = (isMobile = false) => {
    const isMini = collapsed && !isMobile;
    return (
      <div className="flex h-full flex-col bg-[#0F2942] text-slate-100 select-none">
        {/* Brand Header */}
        <div
          className={`flex h-16 shrink-0 items-center border-b border-white/10 ${
            isMini ? "justify-center px-2" : "justify-between px-4"
          }`}
        >
          <Link
            href="/"
            className="flex items-center gap-2.5 font-semibold text-white min-w-0"
            title="Quản Lý Bán Hàng Đa Chi Nhánh"
          >
            <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-[#1D4ED8] text-white shadow-sm">
              <Layers className="h-5 w-5" />
            </div>
            {!isMini && (
              <div className="min-w-0">
                <div className="text-[13px] font-bold leading-tight tracking-tight">
                  Quản Lý Bán Hàng Đa Chi Nhánh
                </div>
                <div className="text-[11px] font-medium text-slate-300/80 truncate mt-0.5">
                  Hệ thống quản trị & kho
                </div>
              </div>
            )}
          </Link>
          {isMobile && (
            <button
              type="button"
              onClick={() => setSidebarOpen(false)}
              aria-label="Đóng thanh điều hướng"
              className="rounded-lg p-1.5 text-slate-300 hover:bg-white/10 hover:text-white cursor-pointer"
            >
              <X className="h-5 w-5" />
            </button>
          )}
        </div>

        {/* Navigation Groups */}
        <nav
          aria-label="Điều hướng chính"
          className="flex-1 overflow-y-auto no-scrollbar px-2.5 py-2.5 space-y-2.5"
        >
          {visibleGroups.map((group) => (
            <div key={group.title}>
              {!isMini ? (
                <div className="mb-1 px-3 text-[11px] font-semibold uppercase tracking-wider text-slate-400">
                  {group.title}
                </div>
              ) : (
                <div className="my-1.5 mx-2 border-t border-white/10" />
              )}
              <div className="space-y-0.5">
                {group.items.map((item) => {
                  const Icon = item.icon;
                  const active = pathname === item.href;
                  return (
                    <Link
                      key={item.href}
                      href={item.href}
                      title={isMini ? item.label : undefined}
                      onClick={() => setSidebarOpen(false)}
                      className={`group relative flex items-center gap-3 rounded-lg px-3 py-1.5 text-[13px] font-medium transition-colors ${
                        isMini ? "justify-center px-2 py-2" : ""
                      } ${
                        active
                          ? "bg-[#1D4ED8] text-white shadow-xs"
                          : "text-slate-300 hover:bg-white/10 hover:text-white"
                      }`}
                    >
                      <Icon className="h-4 w-4 shrink-0" />
                      {!isMini && <span className="truncate">{item.label}</span>}
                      {isMini && (
                        <span className="pointer-events-none absolute left-full ml-3 z-50 whitespace-nowrap rounded-md bg-slate-900 px-2.5 py-1 text-xs font-medium text-white opacity-0 shadow-md transition-opacity group-hover:opacity-100">
                          {item.label}
                        </span>
                      )}
                    </Link>
                  );
                })}
              </div>
            </div>
          ))}
        </nav>

        {/* User Footer */}
        <div className="border-t border-white/10 p-2.5">
          {!isMini ? (
            <div className="flex items-center gap-3 rounded-xl bg-white/5 px-3 py-2">
              <div className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#1D4ED8] text-xs font-bold text-white">
                {initials}
              </div>
              <div className="min-w-0 flex-1">
                <div className="text-xs font-semibold text-white truncate">
                  {user.hoTen}
                </div>
                <div className="text-[11px] text-slate-300 truncate">
                  {user.tenVaiTro}
                </div>
              </div>
              <button
                type="button"
                onClick={logout}
                title="Đăng xuất"
                aria-label="Đăng xuất"
                className="rounded-lg p-1.5 text-slate-300 hover:bg-rose-500/20 hover:text-rose-200 transition-colors cursor-pointer"
              >
                <LogOut className="h-4 w-4" />
              </button>
            </div>
          ) : (
            <button
              type="button"
              onClick={logout}
              title="Đăng xuất"
              aria-label="Đăng xuất"
              className="flex w-full items-center justify-center rounded-lg p-2 text-slate-300 hover:bg-rose-500/20 hover:text-rose-200 transition-colors cursor-pointer"
            >
              <LogOut className="h-4 w-4" />
            </button>
          )}
        </div>
      </div>
    );
  };

  const currentNav = flatItems.find((i) => i.href === pathname);

  return (
    <div className="flex min-h-screen bg-[#F8FAFC]">
      {/* Desktop Sidebar */}
      <aside
        className={`hidden shrink-0 lg:block transition-all duration-200 ${
          collapsed ? "w-[72px]" : "w-64"
        }`}
      >
        <div className="sticky top-0 h-screen">{renderSidebarContent(false)}</div>
      </aside>

      {/* Mobile Drawer */}
      {sidebarOpen && (
        <div className="fixed inset-0 z-50 flex lg:hidden">
          <div
            className="fixed inset-0 bg-slate-900/50 backdrop-blur-[1px]"
            onClick={() => setSidebarOpen(false)}
          />
          <aside className="relative z-10 w-64 max-w-[82vw] h-full shadow-xl">
            {renderSidebarContent(true)}
          </aside>
        </div>
      )}

      {/* Main Column */}
      <div className="flex flex-1 flex-col min-w-0">
        {/* Top Navbar */}
        <header className="sticky top-0 z-30 flex h-16 items-center justify-between gap-3 border-b border-[#E2E8F0] bg-white/95 backdrop-blur-sm px-4 sm:px-6">
          <div className="flex items-center gap-3 min-w-0">
            <button
              type="button"
              onClick={() => setSidebarOpen(true)}
              aria-label="Mở menu"
              className="rounded-lg border border-[#E2E8F0] p-2 text-[#334155] hover:bg-[#F1F5F9] lg:hidden cursor-pointer"
            >
              <Menu className="h-5 w-5" />
            </button>
            <button
              type="button"
              onClick={() => setCollapsed((c) => !c)}
              aria-label={collapsed ? "Mở rộng menu" : "Thu gọn menu"}
              title={collapsed ? "Mở rộng menu" : "Thu gọn menu"}
              className="hidden rounded-lg border border-[#E2E8F0] p-2 text-[#475569] hover:bg-[#F1F5F9] hover:text-[#0F172A] lg:inline-flex cursor-pointer"
            >
              {collapsed ? (
                <PanelLeftOpen className="h-4 w-4" />
              ) : (
                <PanelLeftClose className="h-4 w-4" />
              )}
            </button>

            <div className="hidden sm:flex items-center gap-2 text-sm text-[#475569] truncate">
              <span className="font-semibold text-[#0F172A]">
                {title || currentNav?.label || "Hệ thống"}
              </span>
              <span className="text-slate-300">•</span>
              <span className="inline-flex items-center gap-1 rounded-full bg-[#F1F5F9] px-2.5 py-0.5 text-xs font-medium text-[#334155]">
                <MapPin className="h-3 w-3 text-[#1D4ED8]" />
                {scopeLabel}
              </span>
            </div>
          </div>

          {/* Right Navbar Controls */}
          <div className="flex items-center gap-2.5">
            {/* Quick Jump Search */}
            <div className="relative hidden md:block w-56 lg:w-64">
              <Search className="pointer-events-none absolute left-3 top-1/2 h-3.5 w-3.5 -translate-y-1/2 text-[#64748B]" />
              <input
                type="text"
                value={quickJump}
                onChange={(e) => setQuickJump(e.target.value)}
                placeholder="Đi nhanh tới chức năng..."
                className="w-full rounded-lg border border-[#E2E8F0] bg-[#F8FAFC] py-1.5 pl-8 pr-3 text-xs text-[#0F172A] placeholder:text-[#94A3B8] focus:border-[#1D4ED8] focus:bg-white focus:outline-none"
              />
              {jumpMatches.length > 0 && (
                <div className="absolute left-0 right-0 top-full mt-1.5 rounded-xl border border-[#E2E8F0] bg-white p-1.5 shadow-[var(--shadow-md)] z-40">
                  {jumpMatches.map((m) => (
                    <button
                      key={m.href}
                      type="button"
                      onClick={() => {
                        setQuickJump("");
                        router.push(m.href);
                      }}
                      className="flex w-full items-center gap-2 rounded-lg px-2.5 py-2 text-left text-xs font-medium text-[#0F172A] hover:bg-[#F1F5F9] cursor-pointer"
                    >
                      <m.icon className="h-3.5 w-3.5 text-[#1D4ED8]" />
                      <span>{m.label}</span>
                    </button>
                  ))}
                </div>
              )}
            </div>

            {/* Notification Popover */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setNotifOpen((o) => !o);
                  setUserMenuOpen(false);
                }}
                aria-label="Thông báo hệ thống"
                className="relative rounded-lg border border-[#E2E8F0] bg-white p-2 text-[#475569] hover:bg-[#F1F5F9] hover:text-[#0F172A] transition-colors cursor-pointer"
              >
                <Bell className="h-4 w-4" />
              </button>
              {notifOpen && (
                <div className="absolute right-0 mt-2 w-72 rounded-xl border border-[#E2E8F0] bg-white p-4 shadow-[var(--shadow-md)] z-40">
                  <div className="text-xs font-semibold uppercase tracking-wide text-[#64748B]">
                    Thông báo phiên làm việc
                  </div>
                  <p className="mt-2 text-xs text-[#475569] leading-relaxed">
                    Phiên bảo mật đang hoạt động với quyền{" "}
                    <strong className="text-[#0F172A]">{user.tenVaiTro}</strong>{" "}
                    ({scopeLabel}).
                  </p>
                </div>
              )}
            </div>

            {/* Account Dropdown */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setUserMenuOpen((o) => !o);
                  setNotifOpen(false);
                }}
                className="flex items-center gap-2 rounded-lg border border-[#E2E8F0] bg-white px-2.5 py-1.5 text-left hover:bg-[#F1F5F9] transition-colors cursor-pointer"
              >
                <div className="flex h-7 w-7 items-center justify-center rounded-full bg-[#0F2942] text-xs font-bold text-white">
                  {initials}
                </div>
                <div className="hidden sm:block text-xs">
                  <div className="font-semibold text-[#0F172A] leading-tight">
                    {user.hoTen}
                  </div>
                  <div className="text-[11px] text-[#64748B] leading-tight">
                    {user.maVaiTro}
                  </div>
                </div>
                <ChevronDown className="h-3.5 w-3.5 text-[#64748B]" />
              </button>
              {userMenuOpen && (
                <div className="absolute right-0 mt-2 w-60 rounded-xl border border-[#E2E8F0] bg-white p-2 shadow-[var(--shadow-md)] z-40">
                  <div className="border-b border-[#E2E8F0] px-3 py-2">
                    <div className="text-xs font-semibold text-[#0F172A]">
                      {user.hoTen}
                    </div>
                    <div className="text-[11px] text-[#64748B]">
                      @{user.tenDangNhap} • {user.tenVaiTro}
                    </div>
                    <div className="mt-1 text-[11px] font-medium text-[#1D4ED8]">
                      {scopeLabel}
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={logout}
                    className="mt-1 flex w-full items-center gap-2 rounded-lg px-3 py-2 text-xs font-semibold text-[#E11D48] hover:bg-rose-50 transition-colors cursor-pointer"
                  >
                    <LogOut className="h-3.5 w-3.5" />
                    Đăng xuất khỏi hệ thống
                  </button>
                </div>
              )}
            </div>
          </div>
        </header>

        {/* Page Content */}
        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-[1600px] w-full mx-auto">
          {children}
        </main>
      </div>
    </div>
  );
}

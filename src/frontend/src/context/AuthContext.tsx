"use client";

import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useState,
  useSyncExternalStore,
} from "react";
import { useRouter, usePathname } from "next/navigation";
import { authApi } from "@/services/api";
import { setUnauthorizedHandler } from "@/services/apiClient";
import type { AuthUserResponse, LoginRequest } from "@/types/api";

interface AuthContextValue {
  user: AuthUserResponse | null;
  loading: boolean;
  login: (req: LoginRequest) => Promise<void>;
  logout: () => Promise<void>;
  hasRole: (...roles: string[]) => boolean;
  isAdmin: boolean;
}

const AuthContext = createContext<AuthContextValue | undefined>(undefined);
const USER_STORAGE_KEY = "qlbh_auth_user";

const emptySubscribe = () => () => {};

function readStoredUser(): AuthUserResponse | null {
  if (typeof window === "undefined") return null;
  try {
    const saved = localStorage.getItem(USER_STORAGE_KEY);
    return saved ? (JSON.parse(saved) as AuthUserResponse) : null;
  } catch {
    localStorage.removeItem(USER_STORAGE_KEY);
    return null;
  }
}

export function AuthProvider({ children }: { children: React.ReactNode }) {
  const isClient = useSyncExternalStore(
    emptySubscribe,
    () => true,
    () => false
  );
  const [user, setUser] = useState<AuthUserResponse | null>(() =>
    readStoredUser()
  );
  const router = useRouter();
  const pathname = usePathname();

  useEffect(() => {
    setUnauthorizedHandler(() => {
      setUser(null);
      localStorage.removeItem(USER_STORAGE_KEY);
      if (pathname !== "/login") {
        router.push("/login");
      }
    });
  }, [pathname, router]);

  const login = useCallback(
    async (req: LoginRequest) => {
      const loggedIn = await authApi.login(req);
      setUser(loggedIn);
      localStorage.setItem(USER_STORAGE_KEY, JSON.stringify(loggedIn));
      router.push("/");
    },
    [router]
  );

  const logout = useCallback(async () => {
    try {
      await authApi.logout();
    } catch {
      // Proceed with local cleanup even if session already expired
    } finally {
      setUser(null);
      localStorage.removeItem(USER_STORAGE_KEY);
      router.push("/login");
    }
  }, [router]);

  const hasRole = useCallback(
    (...roles: string[]) => {
      if (!user) return false;
      const userRole = (user.maVaiTro || "").toUpperCase();
      const roleName = (user.tenVaiTro || "").toLowerCase();
      const isGlobalAdmin =
        userRole === "VT01" ||
        userRole === "ADMIN" ||
        roleName.includes("quản trị") ||
        roleName.includes("admin") ||
        roleName.includes("giám đốc");
      if (isGlobalAdmin && (roles.includes("ADMIN") || roles.includes("VT01"))) {
        return true;
      }
      return roles.includes(userRole);
    },
    [user]
  );

  const isAdmin = hasRole("ADMIN", "VT01");
  const effectiveUser = isClient ? user : null;
  const loading = !isClient;

  return (
    <AuthContext.Provider
      value={{ user: effectiveUser, loading, login, logout, hasRole, isAdmin }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error("useAuth must be used within AuthProvider");
  return ctx;
}

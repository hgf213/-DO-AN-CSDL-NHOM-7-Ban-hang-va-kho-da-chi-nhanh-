import { ApiResponse } from "@/types/api";

const API_BASE_URL = process.env.NEXT_PUBLIC_API_URL || "";

let onUnauthorizedHandler: (() => void) | null = null;
let cachedMaskedCsrfToken: string | null = null;

export function setUnauthorizedHandler(handler: () => void) {
  onUnauthorizedHandler = handler;
}

export function clearCsrfTokenCache() {
  cachedMaskedCsrfToken = null;
}

async function fetchMaskedCsrfToken(forceRefresh = false): Promise<string | null> {
  if (cachedMaskedCsrfToken && !forceRefresh) {
    return cachedMaskedCsrfToken;
  }
  try {
    const res = await fetch(`${API_BASE_URL}/api/auth/csrf`, {
      method: "GET",
      credentials: "include",
    });
    if (res.ok) {
      const json = (await res.json()) as ApiResponse<string>;
      if (json.data) {
        cachedMaskedCsrfToken = json.data;
        return cachedMaskedCsrfToken;
      }
    }
  } catch {
    // Ignore network error here; main request will surface it
  }
  return null;
}

export class ApiError extends Error {
  status: number;
  constructor(message: string, status: number) {
    super(message);
    this.status = status;
  }
}

export async function apiRequest<T>(
  endpoint: string,
  options: RequestInit = {}
): Promise<T> {
  const method = (options.method || "GET").toUpperCase();
  const isMutation = ["POST", "PUT", "PATCH", "DELETE"].includes(method);

  const execute = async (forceRefreshCsrf: boolean) => {
    const headers = new Headers(options.headers);
    if (
      options.body &&
      !(options.body instanceof FormData) &&
      !headers.has("Content-Type")
    ) {
      headers.set("Content-Type", "application/json");
    }
    if (isMutation) {
      const csrfToken = await fetchMaskedCsrfToken(forceRefreshCsrf);
      if (csrfToken) {
        headers.set("X-XSRF-TOKEN", csrfToken);
      }
    }
    return fetch(`${API_BASE_URL}${endpoint}`, {
      ...options,
      method,
      headers,
      credentials: "include",
    });
  };

  let response = await execute(false);

  // If Spring Security rotated the CSRF token (e.g., after session change), refresh once and retry
  if (response.status === 403 && isMutation) {
    cachedMaskedCsrfToken = null;
    response = await execute(true);
  }

  if (response.status === 401) {
    cachedMaskedCsrfToken = null;
    if (onUnauthorizedHandler && !endpoint.includes("/api/auth/login")) {
      onUnauthorizedHandler();
    }
    throw new ApiError("Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.", 401);
  }

  if (response.status === 403) {
    throw new ApiError("Bạn không có quyền thực hiện thao tác này.", 403);
  }

  // Spring Security rotates CSRF token on login/logout
  if (endpoint.includes("/api/auth/login") || endpoint.includes("/api/auth/logout")) {
    cachedMaskedCsrfToken = null;
  }

  const contentType = response.headers.get("content-type") || "";
  if (!contentType.includes("application/json")) {
    if (!response.ok) {
      throw new ApiError(`Lỗi máy chủ (${response.status})`, response.status);
    }
    return undefined as T;
  }

  const json = (await response.json()) as ApiResponse<T>;
  if (!response.ok || json.success === false) {
    throw new ApiError(
      json.message || `Yêu cầu thất bại (${response.status})`,
      response.status
    );
  }

  return json.data;
}

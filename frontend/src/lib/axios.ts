import axios, { AxiosError, InternalAxiosRequestConfig } from 'axios';

const API_BASE_URL =
  process.env.NEXT_PUBLIC_API_BASE_URL || 'http://localhost:4000/api/v1';

const ACCESS_TOKEN_KEY = 'argon_access_token';
const REFRESH_TOKEN_KEY = 'argon_refresh_token';

export function getStoredAccessToken(): string | null {
  if (typeof window === 'undefined') return null;
  try {
    return window.localStorage.getItem(ACCESS_TOKEN_KEY);
  } catch {
    return null;
  }
}

export function getStoredRefreshToken(): string | null {
  if (typeof window === 'undefined') return null;
  try {
    return window.localStorage.getItem(REFRESH_TOKEN_KEY);
  } catch {
    return null;
  }
}

export function setStoredAuthTokens(accessToken?: string | null, refreshToken?: string | null): void {
  if (typeof window === 'undefined') return;
  try {
    if (accessToken) window.localStorage.setItem(ACCESS_TOKEN_KEY, accessToken);
    if (refreshToken) window.localStorage.setItem(REFRESH_TOKEN_KEY, refreshToken);
  } catch {
    // ignore storage errors
  }
}

export function clearStoredAuthTokens(): void {
  if (typeof window === 'undefined') return;
  try {
    window.localStorage.removeItem(ACCESS_TOKEN_KEY);
    window.localStorage.removeItem(REFRESH_TOKEN_KEY);
  } catch {
    // ignore storage errors
  }
}

export interface NormalizedApiError {
  statusCode: number;
  code: string;
  message: string;
  errors: Record<string, string> | null;
}

export const apiClient = axios.create({
  baseURL: API_BASE_URL,
  withCredentials: true,
  timeout: 60000,
  headers: {
    'Content-Type': 'application/json',
  },
});

apiClient.interceptors.request.use((config) => {
  const token = getStoredAccessToken();
  if (token && !config.headers?.Authorization) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

let isRefreshing = false;
let pendingQueue: Array<{
  resolve: (token: string | null) => void;
  reject: (err: unknown) => void;
}> = [];

function flushQueue(error: unknown, token: string | null = null) {
  pendingQueue.forEach((prom) => {
    if (error) {
      prom.reject(error);
    } else {
      prom.resolve(token);
    }
  });
  pendingQueue = [];
}

function redirectToPortalLoginIfNeeded() {
  if (typeof window === 'undefined') return;
  const path = window.location.pathname || '';
  if (path.endsWith('/login')) return;
  const match = path.match(/^\/(admin|student|teacher|support)(?:\/|$)/);
  if (match) {
    window.location.href = `/${match[1]}/login`;
  }
}

apiClient.interceptors.response.use(
  (response) => response,
  async (error: AxiosError<{ message?: string; code?: string; errors?: Record<string, string> }>) => {
    const originalRequest = error.config as InternalAxiosRequestConfig & { _retry?: boolean };

    if (
      error.response?.status === 401 &&
      originalRequest &&
      !originalRequest._retry &&
      !originalRequest.url?.includes('/auth/login') &&
      !originalRequest.url?.includes('/auth/refresh')
    ) {
      if (isRefreshing) {
        return new Promise((resolve, reject) => {
          pendingQueue.push({ resolve, reject });
        }).then(() => apiClient(originalRequest));
      }

      originalRequest._retry = true;
      isRefreshing = true;

      try {
        const storedRefresh = getStoredRefreshToken();
        const refreshRes = await apiClient.post<{
          data?: { accessToken?: string; refreshToken?: string };
        }>('/auth/refresh', storedRefresh ? { refreshToken: storedRefresh } : {});
        const newAccess = refreshRes.data?.data?.accessToken;
        const newRefresh = refreshRes.data?.data?.refreshToken;
        if (newAccess || newRefresh) {
          setStoredAuthTokens(newAccess, newRefresh);
        }
        if (originalRequest.headers && newAccess) {
          originalRequest.headers.Authorization = `Bearer ${newAccess}`;
        }
        flushQueue(null, newAccess || 'refreshed');
        return apiClient(originalRequest);
      } catch (refreshError) {
        clearStoredAuthTokens();
        flushQueue(refreshError, null);
        redirectToPortalLoginIfNeeded();
        return Promise.reject(normalizeApiError(refreshError));
      } finally {
        isRefreshing = false;
      }
    }

    return Promise.reject(normalizeApiError(error));
  }
);

export function normalizeApiError(error: unknown): NormalizedApiError {
  if (axios.isAxiosError(error)) {
    return {
      statusCode: error.response?.status || 500,
      code: error.response?.data?.code || 'NETWORK_OR_SERVER_ERROR',
      message:
        error.response?.data?.message ||
        error.message ||
        'Unable to complete the request. Please try again.',
      errors: error.response?.data?.errors || null,
    };
  }
  if (error && typeof error === 'object') {
    const errRecord = error as Record<string, unknown>;
    if (typeof errRecord.message === 'string') {
      return {
        statusCode:
          typeof errRecord.statusCode === 'number' ? errRecord.statusCode : 500,
        code:
          typeof errRecord.code === 'string' ? errRecord.code : 'CLIENT_ERROR',
        message: errRecord.message,
        errors: null,
      };
    }
  }
  return {
    statusCode: 500,
    code: 'UNKNOWN_CLIENT_ERROR',
    message: error instanceof Error ? error.message : 'Unexpected error occurred',
    errors: null,
  };
}

export function extractErrorMessage(error: unknown): string {
  return normalizeApiError(error).message;
}

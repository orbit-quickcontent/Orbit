export type OrbitTheme = "dark" | "light";

export function getAdminApiBase(): string {
  return (process.env.NEXT_PUBLIC_API_URL || "http://localhost:5000").replace(
    /\/$/,
    ""
  );
}

export function getStoredTheme(): OrbitTheme {
  if (typeof window === "undefined") return "dark";
  const saved = localStorage.getItem("orbit_theme");
  return saved === "light" ? "light" : "dark";
}

export function applyOrbitTheme(theme: OrbitTheme): void {
  if (typeof document === "undefined") return;
  const root = document.documentElement;
  root.classList.remove("light", "dark");
  root.classList.add(theme);
  localStorage.setItem("orbit_theme", theme);
}

export interface AdminSession {
  accessToken: string;
  refreshToken: string;
  email: string;
  name: string;
  role: string;
}

export function loadAdminSession(): AdminSession | null {
  if (typeof window === "undefined") return null;
  const accessToken = localStorage.getItem("admin_token");
  if (!accessToken) return null;
  return {
    accessToken,
    refreshToken: localStorage.getItem("admin_refresh_token") || "",
    email: localStorage.getItem("admin_email") || "admin@orbit-platform.com",
    name: localStorage.getItem("admin_name") || "Orbit Admin",
    role: localStorage.getItem("admin_role") || "ADMIN",
  };
}

export function saveAdminSession(session: AdminSession): void {
  if (typeof window === "undefined") return;
  localStorage.setItem("admin_token", session.accessToken);
  if (session.refreshToken) {
    localStorage.setItem("admin_refresh_token", session.refreshToken);
  }
  localStorage.setItem("admin_email", session.email);
  localStorage.setItem("admin_name", session.name);
  localStorage.setItem("admin_role", session.role);
}

export function clearAdminSession(): void {
  if (typeof window === "undefined") return;
  localStorage.removeItem("admin_token");
  localStorage.removeItem("admin_refresh_token");
  localStorage.removeItem("admin_email");
  localStorage.removeItem("admin_name");
  localStorage.removeItem("admin_role");
}

async function tryRefreshAdminToken(): Promise<string | null> {
  if (typeof window === "undefined") return null;
  const refreshToken = localStorage.getItem("admin_refresh_token");
  if (!refreshToken) return null;

  try {
    const res = await fetch(`${getAdminApiBase()}/api/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refreshToken }),
    });
    if (!res.ok) return null;
    const data = await res.json();
    if (!data?.accessToken) return null;
    localStorage.setItem("admin_token", data.accessToken);
    if (data.refreshToken) {
      localStorage.setItem("admin_refresh_token", data.refreshToken);
    }
    return data.accessToken;
  } catch {
    return null;
  }
}

export async function adminFetch(
  path: string,
  init: RequestInit = {}
): Promise<Response> {
  const base = getAdminApiBase();
  const token =
    typeof window !== "undefined" ? localStorage.getItem("admin_token") : null;

  const makeHeaders = (t: string | null) => ({
    ...(init.headers || {}),
    ...(t ? { Authorization: `Bearer ${t}` } : {}),
  });

  const first = await fetch(`${base}${path}`, {
    ...init,
    headers: makeHeaders(token),
  });

  if (first.status !== 401) {
    return first;
  }

  const nextToken = await tryRefreshAdminToken();
  if (!nextToken) {
    return first;
  }

  return fetch(`${base}${path}`, {
    ...init,
    headers: makeHeaders(nextToken),
  });
}

export interface AdminOverview {
  totalBookings: number;
  activeBookings: number;
  totalPartners: number;
  onlinePartners: number;
  totalRevenueINR: number;
  pendingWithdrawals: number;
  totalClients: number;
  totalEditors: number;
  totalUsers: number;
}

export interface AdminPartner {
  id: string;
  displayName: string;
  status: string;
  verificationStatus: string;
  isOnline: boolean;
  completedProjects: number;
  deviceInfo: string | null;
  rating: number;
  user?: { name?: string | null; email?: string | null; phone?: string | null };
  wallet?: { available: number; reserved: number; totalEarned: number } | null;
}

export interface AdminBooking {
  id: string;
  status: string;
  paymentStatus: string;
  bookingDate: string;
  timeSlot: string;
  address: string;
  totalAmount?: number | null;
  createdAt: string;
  package?: { name?: string; tier?: string; priceDisplay?: number } | null;
  user?: { name?: string | null; email?: string | null } | null;
  partner?: { displayName?: string | null; user?: { name?: string | null } | null } | null;
}

export interface AdminWithdrawal {
  id: string;
  amount: number;
  status: string;
  requestedAt: string;
  completedAt?: string | null;
  failureReason?: string | null;
  partner?: { displayName?: string | null; user?: { name?: string | null; email?: string | null } | null };
  bankAccount?: { accountHolderName?: string; bankName?: string; ifscCode?: string } | null;
}

export interface AdminUserRow {
  id: string;
  email: string;
  name: string | null;
  phone: string | null;
  role: string;
  isActive: boolean;
  createdAt: string;
}

export interface AdminAuditLog {
  id: string;
  action: string;
  entity: string;
  entityId: string | null;
  details: unknown;
  createdAt: string;
  user?: { name?: string | null; email?: string | null } | null;
}

export interface AdminPartnerCode {
  id: string;
  code: string;
  partnerEmail: string;
  status: string;
  trainerName: string;
  trainingDate: string;
  createdAt: string;
}

export interface AdminNotification {
  id: string;
  title: string;
  body: string;
  isRead: boolean;
  createdAt: string;
}

export function getPartnerName(p: AdminPartner): string {
  return p.user?.name || p.displayName || "Unnamed Partner";
}

export function getPartnerEmail(p: AdminPartner): string {
  return p.user?.email || "—";
}

export function getBookingPriceINR(b: AdminBooking): number {
  if (typeof b.package?.priceDisplay === "number") return b.package.priceDisplay;
  if (typeof b.totalAmount === "number") return Math.round(b.totalAmount / 100);
  return 0;
}

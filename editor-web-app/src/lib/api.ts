export type OrbitTheme = "dark" | "light";

export function getEditorApiBase(): string {
  return (
    process.env.NEXT_PUBLIC_API_URL || "http://localhost:5000"
  ).replace(/\/$/, "");
}

export function getStoredEditorTheme(): OrbitTheme {
  if (typeof window === "undefined") return "dark";
  const saved = localStorage.getItem("orbit_theme");
  return saved === "light" ? "light" : "dark";
}

export function applyEditorTheme(theme: OrbitTheme): void {
  if (typeof document === "undefined") return;
  const root = document.documentElement;
  root.classList.remove("light", "dark");
  root.classList.add(theme);
  localStorage.setItem("orbit_theme", theme);
}

export function getEditorToken(): string | null {
  if (typeof window === "undefined") return null;
  return localStorage.getItem("orbit_editor_token");
}

export function getEditorAuthHeaders(
  extraHeaders: Record<string, string> = {}
): Record<string, string> {
  const token = getEditorToken();
  return {
    ...extraHeaders,
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
  };
}

export function saveEditorSession(params: {
  accessToken: string;
  refreshToken?: string;
  editorId: string;
  displayName: string;
  email: string;
}): void {
  if (typeof window === "undefined") return;
  localStorage.setItem("orbit_editor_token", params.accessToken);
  if (params.refreshToken) {
    localStorage.setItem("orbit_editor_refresh_token", params.refreshToken);
  }
  localStorage.setItem("orbit_editor_id", params.editorId);
  localStorage.setItem("orbit_editor_name", params.displayName);
  localStorage.setItem("orbit_editor_email", params.email);
}

export function clearEditorSession(): void {
  if (typeof window === "undefined") return;
  localStorage.removeItem("orbit_editor_token");
  localStorage.removeItem("orbit_editor_refresh_token");
  localStorage.removeItem("orbit_editor_id");
  localStorage.removeItem("orbit_editor_name");
  localStorage.removeItem("orbit_editor_email");
}

async function tryRefreshEditorToken(): Promise<string | null> {
  if (typeof window === "undefined") return null;
  const refreshToken = localStorage.getItem("orbit_editor_refresh_token");
  if (!refreshToken) return null;

  try {
    const res = await fetch(`${getEditorApiBase()}/api/auth/refresh`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ refreshToken }),
    });
    if (!res.ok) return null;
    const data = await res.json();
    if (!data?.accessToken) return null;
    localStorage.setItem("orbit_editor_token", data.accessToken);
    if (data.refreshToken) {
      localStorage.setItem("orbit_editor_refresh_token", data.refreshToken);
    }
    return data.accessToken;
  } catch {
    return null;
  }
}

export async function editorFetch(
  path: string,
  init: RequestInit = {}
): Promise<Response> {
  const base = getEditorApiBase();
  const token = getEditorToken();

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

  const nextToken = await tryRefreshEditorToken();
  if (!nextToken) {
    return first;
  }

  return fetch(`${base}${path}`, {
    ...init,
    headers: makeHeaders(nextToken),
  });
}

export type EditorStageTone = "warning" | "accent" | "success" | "neutral";

export function getBookingStageInfo(status?: string): {
  label: string;
  ctaLabel: string;
  tone: EditorStageTone;
  sortOrder: number;
  isCompleted: boolean;
  isNeedsClaimOrStart: boolean;
} {
  const s = (status || "").toUpperCase();
  if (s === "EDITOR_AVAILABLE" || s === "SYNCED" || s === "READY_TO_EDIT") {
    return {
      label: "Ready to Edit",
      ctaLabel: "Accept & Start",
      tone: "warning",
      sortOrder: 0,
      isCompleted: false,
      isNeedsClaimOrStart: true,
    };
  }
  if (s === "EDITOR_ASSIGNED") {
    return {
      label: "Assigned",
      ctaLabel: "Start Editing",
      tone: "warning",
      sortOrder: 0,
      isCompleted: false,
      isNeedsClaimOrStart: true,
    };
  }
  if (s === "EDITING" || s === "QUALITY_CHECK") {
    return {
      label: s === "QUALITY_CHECK" ? "Quality Check" : "Editing",
      ctaLabel: "Open Studio",
      tone: "accent",
      sortOrder: 1,
      isCompleted: false,
      isNeedsClaimOrStart: false,
    };
  }
  if (s === "DELIVERED" || s === "PAYOUT_COMPLETED") {
    return {
      label: "Delivered",
      ctaLabel: "View Delivery",
      tone: "success",
      sortOrder: 2,
      isCompleted: true,
      isNeedsClaimOrStart: false,
    };
  }
  return {
    label: s ? s.replace(/_/g, " ") : "Unknown",
    ctaLabel: "Open Studio",
    tone: "neutral",
    sortOrder: 3,
    isCompleted: false,
    isNeedsClaimOrStart: false,
  };
}

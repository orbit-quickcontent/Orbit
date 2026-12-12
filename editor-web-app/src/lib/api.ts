export function getEditorApiBase(): string {
  return (
    process.env.NEXT_PUBLIC_API_URL || "http://localhost:5000"
  ).replace(/\/$/, "");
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

export function clearEditorSession(): void {
  if (typeof window === "undefined") return;
  localStorage.removeItem("orbit_editor_token");
  localStorage.removeItem("orbit_editor_id");
  localStorage.removeItem("orbit_editor_name");
  localStorage.removeItem("orbit_editor_email");
}

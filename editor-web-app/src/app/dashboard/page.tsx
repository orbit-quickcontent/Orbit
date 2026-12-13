"use client";

import React, { useCallback, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import {
  CheckCircle2,
  Clock,
  Film,
  LogOut,
  Moon,
  Plus,
  RefreshCw,
  Search,
  Sun,
  Video,
  X,
} from "lucide-react";
import {
  applyEditorTheme,
  clearEditorSession,
  editorFetch,
  getBookingStageInfo,
  getStoredEditorTheme,
  OrbitTheme,
} from "../../lib/api";

function StagePill({ status }: { status: string }) {
  const info = getBookingStageInfo(status);
  const styleMap = {
    success: { bg: "var(--color-success-soft)", fg: "var(--color-success)" },
    warning: { bg: "var(--color-warning-soft)", fg: "var(--color-warning)" },
    accent: { bg: "var(--color-accent-soft)", fg: "var(--color-accent)" },
    neutral: { bg: "var(--color-paper-3)", fg: "var(--color-ink-2)" },
  }[info.tone];

  return (
    <span
      className="inline-flex items-center px-2.5 py-1 rounded-full text-xs font-semibold whitespace-nowrap border"
      style={{
        backgroundColor: styleMap.bg,
        color: styleMap.fg,
        borderColor: "var(--color-rule)",
      }}
    >
      {info.label}
    </span>
  );
}

export default function EditorDashboard() {
  const router = useRouter();
  const [theme, setTheme] = useState<OrbitTheme>("dark");
  const [editorName, setEditorName] = useState("Orbit Editor");
  const [editorEmail, setEditorEmail] = useState("");
  const [editorId, setEditorId] = useState("");
  const [bookings, setBookings] = useState<any[]>([]);
  const [available, setAvailable] = useState<any[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [fetchError, setFetchError] = useState<string | null>(null);
  const [actionMessage, setActionMessage] = useState<{ type: "error" | "success"; text: string } | null>(null);
  const [isAccepting, setIsAccepting] = useState<string | null>(null);
  const [statusFilter, setStatusFilter] = useState<"ALL" | "READY" | "EDITING" | "DELIVERED">("ALL");
  const [searchQuery, setSearchQuery] = useState("");

  const fetchBookings = useCallback(
    async (eid: string) => {
      setIsLoading(true);
      setFetchError(null);
      try {
        const res = await editorFetch(`/api/editor/bookings?editorId=${encodeURIComponent(eid)}`);
        if (res.status === 401 || res.status === 403) {
          clearEditorSession();
          router.push("/");
          return;
        }
        const data = await res.json().catch(() => ({}));
        if (!res.ok) {
          setFetchError(data?.error || "Failed to load editor queue.");
          return;
        }

        if (Array.isArray(data.bookings)) {
          const sorted = [...data.bookings].sort((a: any, b: any) => {
            const oA = getBookingStageInfo(a.status).sortOrder;
            const oB = getBookingStageInfo(b.status).sortOrder;
            if (oA !== oB) return oA - oB;
            return new Date(b.bookingDate).getTime() - new Date(a.bookingDate).getTime();
          });
          setBookings(sorted);
        } else {
          setBookings([]);
        }
        setAvailable(Array.isArray(data.available) ? data.available : []);
      } catch {
        setFetchError("Unable to reach the ORBIT backend API.");
      } finally {
        setIsLoading(false);
      }
    },
    [router]
  );

  useEffect(() => {
    setTheme(getStoredEditorTheme());
    const savedId = localStorage.getItem("orbit_editor_id");
    const savedName = localStorage.getItem("orbit_editor_name");
    const savedEmail = localStorage.getItem("orbit_editor_email");

    if (!savedId) {
      router.push("/");
      return;
    }

    setEditorId(savedId);
    setEditorName(savedName || "Orbit Editor");
    setEditorEmail(savedEmail || "");
    fetchBookings(savedId);
  }, [router, fetchBookings]);

  const handleToggleTheme = () => {
    const next: OrbitTheme = theme === "dark" ? "light" : "dark";
    setTheme(next);
    applyEditorTheme(next);
  };

  const handleLogout = () => {
    clearEditorSession();
    router.push("/");
  };

  const handleAcceptProject = async (bookingId: string) => {
    if (!editorId) return;
    setIsAccepting(bookingId);
    setActionMessage(null);
    try {
      const res = await editorFetch(`/api/editor/bookings/${bookingId}`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ editorId }),
      });
      if (res.status === 401 || res.status === 403) {
        clearEditorSession();
        router.push("/");
        return;
      }
      const data = await res.json().catch(() => ({}));
      if (res.ok && data.success) {
        setActionMessage({ type: "success", text: "Project claimed and added to your active queue." });
        await fetchBookings(editorId);
      } else {
        setActionMessage({ type: "error", text: data?.error || "Unable to claim this project." });
      }
    } catch {
      setActionMessage({ type: "error", text: "Network error claiming project." });
    } finally {
      setIsAccepting(null);
    }
  };

  const activeAssignments = bookings.filter((b) => !getBookingStageInfo(b.status).isCompleted).length;
  const completedAssignments = bookings.filter((b) => getBookingStageInfo(b.status).isCompleted).length;

  const q = searchQuery.trim().toLowerCase();
  const matchesSearch = (b: any) => {
    if (!q) return true;
    return (
      (b.id || "").toLowerCase().includes(q) ||
      (b.packageName || "").toLowerCase().includes(q) ||
      (b.client?.name || "").toLowerCase().includes(q) ||
      (b.client?.email || "").toLowerCase().includes(q)
    );
  };

  const filteredPool = available.filter(matchesSearch);
  const filteredAssigned = bookings.filter((b) => {
    const info = getBookingStageInfo(b.status);
    if (statusFilter === "READY" && !info.isNeedsClaimOrStart) return false;
    if (statusFilter === "EDITING" && (info.isNeedsClaimOrStart || info.isCompleted)) return false;
    if (statusFilter === "DELIVERED" && !info.isCompleted) return false;
    return matchesSearch(b);
  });

  return (
    <div
      className="min-h-dvh flex flex-col"
      style={{ backgroundColor: "var(--color-paper)", color: "var(--color-ink)" }}
    >
      {/* N5 Compact Studio Header */}
      <header
        className="w-full border-b sticky top-0 z-30"
        style={{
          backgroundColor: "var(--color-paper-2)",
          borderColor: "var(--color-rule)",
        }}
      >
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3 min-w-0">
            <img
              src="/orbit-logo.png"
              alt="ORBIT logo"
              className="w-9 h-9 rounded-lg object-contain shrink-0"
            />
            <div className="min-w-0">
              <span className="font-bold text-sm sm:text-base tracking-tight block leading-none">
                ORBIT Studio
              </span>
              <span className="text-xs block mt-0.5 truncate" style={{ color: "var(--color-muted)" }}>
                {editorName}{editorEmail ? ` · ${editorEmail}` : ""}
              </span>
            </div>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            <button
              type="button"
              onClick={() => editorId && fetchBookings(editorId)}
              disabled={isLoading}
              className="orbit-btn-secondary px-3 text-xs flex items-center gap-1.5"
              style={{ minHeight: "38px" }}
            >
              <RefreshCw className={`w-3.5 h-3.5 ${isLoading ? "animate-spin" : ""}`} />
              <span className="hidden sm:inline">Refresh</span>
            </button>

            <button
              type="button"
              onClick={handleToggleTheme}
              aria-label={`Switch to ${theme === "dark" ? "off-white light" : "black dark"} theme`}
              className="w-10 h-10 rounded-lg border flex items-center justify-center"
              style={{
                backgroundColor: "var(--color-paper)",
                borderColor: "var(--color-rule)",
                color: "var(--color-ink)",
              }}
            >
              {theme === "dark" ? <Sun className="w-4 h-4" /> : <Moon className="w-4 h-4" />}
            </button>

            <button
              type="button"
              onClick={handleLogout}
              className="orbit-btn-secondary px-3 text-xs flex items-center gap-1.5"
              style={{ minHeight: "38px", color: "var(--color-error)" }}
            >
              <LogOut className="w-3.5 h-3.5" />
              <span className="hidden sm:inline">Sign Out</span>
            </button>
          </div>
        </div>
      </header>

      <main className="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-6 sm:py-8 space-y-8">
        {actionMessage ? (
          <div
            role="status"
            className="orbit-surface p-3.5 flex items-center justify-between gap-3 text-xs sm:text-sm"
            style={{
              borderColor:
                actionMessage.type === "error" ? "var(--color-error)" : "var(--color-success)",
              color: actionMessage.type === "error" ? "var(--color-error)" : "var(--color-success)",
            }}
          >
            <span>{actionMessage.text}</span>
            <button
              type="button"
              onClick={() => setActionMessage(null)}
              aria-label="Dismiss notification"
              className="w-7 h-7 flex items-center justify-center rounded"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        ) : null}

        {fetchError ? (
          <div
            className="orbit-surface p-4 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
            style={{ borderColor: "var(--color-error)" }}
          >
            <p className="text-xs sm:text-sm font-medium" style={{ color: "var(--color-error)" }}>
              {fetchError}
            </p>
            <button
              type="button"
              onClick={() => editorId && fetchBookings(editorId)}
              className="orbit-btn-secondary px-3.5 text-xs self-start"
              style={{ minHeight: "36px" }}
            >
              Retry
            </button>
          </div>
        ) : null}

        {/* KPI Metrics Strip */}
        <section className="grid grid-cols-1 sm:grid-cols-3 gap-4">
          <div className="orbit-surface p-5 flex items-center justify-between gap-3">
            <div>
              <p className="text-xs font-semibold" style={{ color: "var(--color-muted)" }}>
                Active Assignments
              </p>
              <p className="text-2xl font-bold tabular-nums mt-1">{activeAssignments}</p>
            </div>
            <Video className="w-5 h-5 shrink-0" style={{ color: "var(--color-accent)" }} />
          </div>

          <div className="orbit-surface p-5 flex items-center justify-between gap-3">
            <div>
              <p className="text-xs font-semibold" style={{ color: "var(--color-muted)" }}>
                Available Pool
              </p>
              <p className="text-2xl font-bold tabular-nums mt-1">{available.length}</p>
            </div>
            <Clock className="w-5 h-5 shrink-0" style={{ color: "var(--color-warning)" }} />
          </div>

          <div className="orbit-surface p-5 flex items-center justify-between gap-3">
            <div>
              <p className="text-xs font-semibold" style={{ color: "var(--color-muted)" }}>
                Completed Deliveries
              </p>
              <p className="text-2xl font-bold tabular-nums mt-1">{completedAssignments}</p>
            </div>
            <CheckCircle2 className="w-5 h-5 shrink-0" style={{ color: "var(--color-success)" }} />
          </div>
        </section>

        {/* Search & Filters */}
        <section className="flex flex-col md:flex-row md:items-center md:justify-between gap-3">
          <div className="flex flex-wrap gap-2">
            {(
              [
                { id: "ALL", label: `All Assigned (${bookings.length})` },
                { id: "READY", label: "Ready to Start" },
                { id: "EDITING", label: "Editing" },
                { id: "DELIVERED", label: "Delivered" },
              ] as const
            ).map((f) => {
              const active = statusFilter === f.id;
              return (
                <button
                  key={f.id}
                  type="button"
                  onClick={() => setStatusFilter(f.id)}
                  className="px-3.5 rounded-full text-xs font-semibold whitespace-nowrap border transition-colors"
                  style={{
                    minHeight: "38px",
                    backgroundColor: active ? "var(--color-accent)" : "var(--color-paper-2)",
                    color: active ? "var(--color-accent-ink)" : "var(--color-ink-2)",
                    borderColor: active ? "transparent" : "var(--color-rule)",
                  }}
                >
                  {f.label}
                </button>
              );
            })}
          </div>

          <div className="relative w-full md:w-72">
            <Search
              className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none"
              style={{ color: "var(--color-muted)" }}
            />
            <input
              type="search"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder="Search booking ID, package, client…"
              aria-label="Search editor bookings"
              className="orbit-input w-full pl-9 pr-4 text-xs sm:text-sm"
              style={{ minHeight: "38px" }}
            />
          </div>
        </section>

        {/* Available Pool Section */}
        <section className="space-y-4">
          <div className="flex items-center justify-between">
            <h1 className="text-xl font-bold tracking-tight flex items-center gap-2">
              <Film className="w-5 h-5" style={{ color: "var(--color-accent)" }} />
              <span>Available Projects Pool</span>
            </h1>
          </div>

          {isLoading ? (
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
              {[0, 1, 2].map((idx) => (
                <div key={idx} className="orbit-surface p-5 h-44 animate-pulse opacity-60" />
              ))}
            </div>
          ) : filteredPool.length === 0 ? (
            <div
              className="orbit-surface p-8 text-center border-dashed space-y-1.5"
              style={{ borderColor: "var(--color-rule-2)" }}
            >
              <p className="text-sm font-semibold">No shoots awaiting claim right now</p>
              <p className="text-xs max-w-md mx-auto" style={{ color: "var(--color-muted)" }}>
                When a videographer finishes uploading raw footage, projects appear here ready to claim.
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
              {filteredPool.map((booking) => (
                <div key={booking.id} className="orbit-surface p-5 flex flex-col justify-between gap-4">
                  <div className="space-y-3">
                    <div className="flex items-center justify-between gap-2">
                      <span className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                        #{String(booking.id).slice(0, 8)}
                      </span>
                      <StagePill status={booking.status} />
                    </div>

                    <div>
                      <h2 className="text-base font-bold">{booking.packageName || "Orbit Shoot"}</h2>
                      <p className="text-xs mt-1" style={{ color: "var(--color-muted)" }}>
                        {new Date(booking.bookingDate).toLocaleDateString()} · {booking.timeSlot}
                      </p>
                    </div>

                    {booking.client?.editorRequirements ? (
                      <div className="orbit-surface-inset p-3 text-xs">
                        <p className="font-semibold mb-0.5" style={{ color: "var(--color-ink-2)" }}>
                          Client brief
                        </p>
                        <p className="line-clamp-2" style={{ color: "var(--color-muted)" }}>
                          {booking.client.editorRequirements}
                        </p>
                      </div>
                    ) : null}
                  </div>

                  <div
                    className="pt-3 border-t flex items-center justify-between gap-3"
                    style={{ borderColor: "var(--color-rule)" }}
                  >
                    <span className="text-xs truncate" style={{ color: "var(--color-ink-2)" }}>
                      {booking.client?.name || "Client"}
                    </span>
                    <button
                      type="button"
                      onClick={() => handleAcceptProject(booking.id)}
                      disabled={isAccepting === booking.id}
                      className="orbit-btn-primary px-3.5 text-xs flex items-center gap-1.5"
                      style={{ minHeight: "38px" }}
                    >
                      {isAccepting === booking.id ? (
                        <span
                          className="w-3.5 h-3.5 border-2 rounded-full animate-spin"
                          style={{
                            borderColor: "var(--color-accent-ink)",
                            borderTopColor: "transparent",
                          }}
                        />
                      ) : (
                        <Plus className="w-3.5 h-3.5" />
                      )}
                      <span>{isAccepting === booking.id ? "Claiming…" : "Claim Project"}</span>
                    </button>
                  </div>
                </div>
              ))}
            </div>
          )}
        </section>

        {/* Assigned Projects Section */}
        <section className="space-y-4">
          <h2 className="text-xl font-bold tracking-tight flex items-center gap-2">
            <Video className="w-5 h-5" style={{ color: "var(--color-accent)" }} />
            <span>Your Assigned Projects</span>
          </h2>

          {isLoading ? (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
              {[0, 1].map((idx) => (
                <div key={idx} className="orbit-surface p-6 h-48 animate-pulse opacity-60" />
              ))}
            </div>
          ) : filteredAssigned.length === 0 ? (
            <div
              className="orbit-surface p-10 text-center border-dashed space-y-1.5"
              style={{ borderColor: "var(--color-rule-2)" }}
            >
              <p className="text-sm font-semibold">No assigned projects match your filter</p>
              <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                Claim a project from the Available Pool above or adjust your status filter.
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-5">
              {filteredAssigned.map((booking) => {
                const info = getBookingStageInfo(booking.status);
                return (
                  <div key={booking.id} className="orbit-surface p-5 sm:p-6 flex flex-col justify-between gap-4">
                    <div className="space-y-3">
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                          #{String(booking.id).slice(0, 8)}
                        </span>
                        <StagePill status={booking.status} />
                      </div>

                      <div>
                        <h3 className="text-lg font-bold">{booking.packageName || "Orbit Shoot"}</h3>
                        <p className="text-xs sm:text-sm mt-1" style={{ color: "var(--color-muted)" }}>
                          Scheduled {new Date(booking.bookingDate).toLocaleDateString()} at {booking.timeSlot}
                        </p>
                      </div>

                      {booking.client?.editorRequirements ? (
                        <div className="orbit-surface-inset p-3 text-xs">
                          <p className="font-semibold mb-1" style={{ color: "var(--color-ink-2)" }}>
                            Editing Brief
                          </p>
                          <p className="line-clamp-2" style={{ color: "var(--color-muted)" }}>
                            {booking.client.editorRequirements}
                          </p>
                        </div>
                      ) : null}
                    </div>

                    <div
                      className="pt-4 border-t flex items-center justify-between gap-3"
                      style={{ borderColor: "var(--color-rule)" }}
                    >
                      <span className="text-xs truncate" style={{ color: "var(--color-ink-2)" }}>
                        Client: <strong className="font-semibold">{booking.client?.name || "—"}</strong>
                      </span>
                      <button
                        type="button"
                        onClick={() => router.push(`/bookings/${booking.id}`)}
                        className="orbit-btn-primary px-4 text-xs"
                        style={{ minHeight: "38px" }}
                      >
                        {info.ctaLabel}
                      </button>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </section>
      </main>
    </div>
  );
}

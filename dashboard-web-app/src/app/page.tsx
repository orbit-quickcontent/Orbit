"use client";

import React, { useCallback, useEffect, useState } from "react";
import { toast } from "sonner";
import {
  Bell,
  CheckSquare,
  CreditCard,
  FileText,
  Film,
  KeyRound,
  LayoutDashboard,
  LogOut,
  Menu,
  Moon,
  RefreshCw,
  Search,
  Settings,
  Sun,
  TrendingUp,
  Users,
  X,
} from "lucide-react";
import {
  AdminAuditLog,
  AdminBooking,
  AdminNotification,
  AdminOverview,
  AdminPartner,
  AdminPartnerCode,
  AdminSession,
  AdminUserRow,
  AdminWithdrawal,
  adminFetch,
  applyOrbitTheme,
  clearAdminSession,
  getPartnerName,
  getStoredTheme,
  loadAdminSession,
  OrbitTheme,
  saveAdminSession,
} from "@/lib/admin-api";
import { AdminLoginView } from "@/components/admin/AdminLoginView";
import {
  AnalyticsPanel,
  AuditLogsPanel,
  BookingsPanel,
  CreatorsPanel,
  DispatchTasksPanel,
  OverviewPanel,
  PartnerCodesPanel,
  PaymentsPanel,
  SettingsPanel,
  UsersDirectoryPanel,
} from "@/components/admin/AdminModules";

type ModuleId =
  | "overview"
  | "dispatch"
  | "partners"
  | "projects"
  | "users"
  | "payments"
  | "analytics"
  | "partner-codes"
  | "logs"
  | "settings";

const NAV_ITEMS: Array<{ id: ModuleId; label: string; icon: React.ComponentType<{ className?: string }> }> = [
  { id: "overview", label: "Overview", icon: LayoutDashboard },
  { id: "dispatch", label: "Dispatch Queue", icon: CheckSquare },
  { id: "projects", label: "Shoots", icon: Film },
  { id: "partners", label: "Creators", icon: Users },
  { id: "users", label: "All Accounts", icon: Users },
  { id: "payments", label: "Payouts", icon: CreditCard },
  { id: "analytics", label: "Analytics", icon: TrendingUp },
  { id: "partner-codes", label: "Partner Codes", icon: KeyRound },
  { id: "logs", label: "Audit Logs", icon: FileText },
  { id: "settings", label: "Settings", icon: Settings },
];

const EMPTY_OVERVIEW: AdminOverview = {
  totalBookings: 0,
  activeBookings: 0,
  totalPartners: 0,
  onlinePartners: 0,
  totalRevenueINR: 0,
  pendingWithdrawals: 0,
  totalClients: 0,
  totalEditors: 0,
  totalUsers: 0,
};

export default function AdminDashboard() {
  const [theme, setTheme] = useState<OrbitTheme>("dark");
  const [session, setSession] = useState<AdminSession | null>(null);
  const [authChecked, setAuthChecked] = useState(false);

  const [activeModule, setActiveModule] = useState<ModuleId>("overview");
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const [profileMenuOpen, setProfileMenuOpen] = useState(false);
  const [notificationsOpen, setNotificationsOpen] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [autoSyncSeconds, setAutoSyncSeconds] = useState<number>(0);

  const [loading, setLoading] = useState(false);
  const [fetchError, setFetchError] = useState<string | null>(null);
  const [togglingVerify, setTogglingVerify] = useState<string | null>(null);
  const [processingWithdrawal, setProcessingWithdrawal] = useState<string | null>(null);

  const [overview, setOverview] = useState<AdminOverview>(EMPTY_OVERVIEW);
  const [partners, setPartners] = useState<AdminPartner[]>([]);
  const [bookings, setBookings] = useState<AdminBooking[]>([]);
  const [users, setUsers] = useState<AdminUserRow[]>([]);
  const [withdrawals, setWithdrawals] = useState<AdminWithdrawal[]>([]);
  const [logs, setLogs] = useState<AdminAuditLog[]>([]);
  const [partnerCodes, setPartnerCodes] = useState<AdminPartnerCode[]>([]);
  const [notifications, setNotifications] = useState<AdminNotification[]>([]);

  const [isGenerateModalOpen, setIsGenerateModalOpen] = useState(false);
  const [isGenerating, setIsGenerating] = useState(false);
  const [generateForm, setGenerateForm] = useState({
    partnerEmail: "",
    trainerName: "",
    trainingDate: new Date().toISOString().slice(0, 16),
  });

  const handleToggleTheme = () => {
    const next: OrbitTheme = theme === "dark" ? "light" : "dark";
    setTheme(next);
    applyOrbitTheme(next);
  };

  const handleSelectTheme = (next: OrbitTheme) => {
    setTheme(next);
    applyOrbitTheme(next);
  };

  const handleAdminLogout = useCallback(() => {
    clearAdminSession();
    setSession(null);
    setProfileMenuOpen(false);
    setNotificationsOpen(false);
    setMobileNavOpen(false);
  }, []);

  const syncAllData = useCallback(async () => {
    const current = loadAdminSession();
    if (!current?.accessToken) return;

    setLoading(true);
    setFetchError(null);
    try {
      const [
        overviewRes,
        partnersRes,
        bookingsRes,
        logsRes,
        codesRes,
        withdrawalsRes,
        usersRes,
        notifRes,
      ] = await Promise.all([
        adminFetch("/api/admin/overview"),
        adminFetch("/api/admin/partners"),
        adminFetch("/api/admin/bookings"),
        adminFetch("/api/admin/audit-logs"),
        adminFetch("/api/admin/partner-codes"),
        adminFetch("/api/admin/withdrawals"),
        adminFetch("/api/admin/users"),
        adminFetch("/api/notifications"),
      ]);

      if (overviewRes.status === 401 || overviewRes.status === 403) {
        toast.error("Admin session expired. Sign in again.");
        handleAdminLogout();
        return;
      }

      if (overviewRes.ok) {
        const data = await overviewRes.json();
        setOverview({ ...EMPTY_OVERVIEW, ...data });
      }
      if (partnersRes.ok) {
        const data = await partnersRes.json();
        setPartners(data.partners || []);
      }
      if (bookingsRes.ok) {
        const data = await bookingsRes.json();
        setBookings(data.bookings || []);
      }
      if (logsRes.ok) {
        const data = await logsRes.json();
        setLogs(Array.isArray(data) ? data : []);
      }
      if (codesRes.ok) {
        const data = await codesRes.json();
        setPartnerCodes(data.codes || []);
      }
      if (withdrawalsRes.ok) {
        const data = await withdrawalsRes.json();
        setWithdrawals(data.withdrawals || []);
      }
      if (usersRes.ok) {
        const data = await usersRes.json();
        setUsers(data.users || []);
      }
      if (notifRes.ok) {
        const data = await notifRes.json();
        setNotifications(Array.isArray(data) ? data : []);
      }
    } catch {
      setFetchError("Unable to reach the ORBIT backend API.");
    } finally {
      setLoading(false);
    }
  }, [handleAdminLogout]);

  useEffect(() => {
    setTheme(getStoredTheme());
    const saved = loadAdminSession();
    setSession(saved);
    setAuthChecked(true);
    if (saved) {
      syncAllData();
    }
  }, [syncAllData]);

  useEffect(() => {
    if (!session || autoSyncSeconds <= 0) return;
    const id = setInterval(() => {
      syncAllData();
    }, autoSyncSeconds * 1000);
    return () => clearInterval(id);
  }, [session, autoSyncSeconds, syncAllData]);

  const handleGenerateCode = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsGenerating(true);
    try {
      const res = await adminFetch("/api/admin/partner-codes", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          partnerEmail: generateForm.partnerEmail.trim(),
          trainerName: generateForm.trainerName.trim(),
          trainingDate: new Date(generateForm.trainingDate).toISOString(),
        }),
      });

      const data = await res.json().catch(() => ({}));
      if (res.ok) {
        toast.success(`Enrollment code created for ${generateForm.partnerEmail.trim()}`);
        setIsGenerateModalOpen(false);
        setGenerateForm({
          partnerEmail: "",
          trainerName: "",
          trainingDate: new Date().toISOString().slice(0, 16),
        });
        syncAllData();
      } else {
        toast.error(data?.error || "Failed to generate code");
      }
    } catch {
      toast.error("Network error while creating enrollment code");
    } finally {
      setIsGenerating(false);
    }
  };

  const handleRevokeCode = async (id: string) => {
    try {
      const res = await adminFetch(`/api/admin/partner-codes/${id}`, {
        method: "DELETE",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ reason: "Admin revocation via Dashboard" }),
      });
      if (res.ok) {
        syncAllData();
      } else {
        toast.error("Failed to revoke enrollment code");
      }
    } catch {
      toast.error("Network error revoking code");
    }
  };

  const handleTogglePartnerStatus = async (partner: AdminPartner) => {
    const nextStatus = partner.status === "ACTIVE" ? "SUSPENDED" : "ACTIVE";
    setTogglingVerify(partner.id);
    try {
      const res = await adminFetch(`/api/admin/partners/${partner.id}/status`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ status: nextStatus }),
      });
      if (res.ok) {
        syncAllData();
      } else {
        toast.error(`Failed to update ${getPartnerName(partner)}`);
      }
    } catch {
      toast.error("Network error updating creator status");
    } finally {
      setTogglingVerify(null);
    }
  };

  const handleSettleWithdrawal = async (
    withdrawalId: string,
    status: "COMPLETED" | "REJECTED"
  ) => {
    setProcessingWithdrawal(withdrawalId);
    try {
      const res = await adminFetch(`/api/admin/withdrawals/${withdrawalId}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ status }),
      });
      if (res.ok) {
        syncAllData();
      } else {
        const data = await res.json().catch(() => ({}));
        toast.error(data?.error || "Failed to process withdrawal");
      }
    } catch {
      toast.error("Network error settling withdrawal");
    } finally {
      setProcessingWithdrawal(null);
    }
  };

  const handleMarkNotificationRead = async (id: string) => {
    try {
      await adminFetch(`/api/notifications/${id}/read`, { method: "PATCH" });
      setNotifications((prev) =>
        prev.map((n) => (n.id === id ? { ...n, isRead: true } : n))
      );
    } catch {
      // Ignore silent read update failure
    }
  };

  if (!authChecked) {
    return (
      <div
        className="min-h-dvh flex items-center justify-center"
        style={{ backgroundColor: "var(--color-paper)", color: "var(--color-muted)" }}
      >
        <div className="flex items-center gap-3 text-sm font-medium">
          <span
            className="w-4 h-4 border-2 rounded-full animate-spin"
            style={{
              borderColor: "var(--color-accent)",
              borderTopColor: "transparent",
            }}
          />
          <span>Loading ORBIT Console…</span>
        </div>
      </div>
    );
  }

  if (!session) {
    return (
      <AdminLoginView
        theme={theme}
        onToggleTheme={handleToggleTheme}
        onSuccess={(payload) => {
          saveAdminSession(payload);
          setSession(payload);
          syncAllData();
        }}
      />
    );
  }

  const unreadCount = notifications.filter((n) => !n.isRead).length;

  const renderSidebarNav = (onSelect?: () => void) => (
    <nav className="flex-1 px-3 py-4 space-y-1 overflow-y-auto" aria-label="Primary Navigation">
      {NAV_ITEMS.map((item) => {
        const Icon = item.icon;
        const active = activeModule === item.id;
        return (
          <button
            key={item.id}
            type="button"
            onClick={() => {
              setActiveModule(item.id);
              onSelect?.();
            }}
            className="w-full flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-sm font-semibold whitespace-nowrap transition-colors"
            style={{
              minHeight: "42px",
              backgroundColor: active ? "var(--color-accent-soft)" : "transparent",
              color: active ? "var(--color-accent)" : "var(--color-ink-2)",
            }}
          >
            <Icon className="w-4 h-4 shrink-0" />
            <span>{item.label}</span>
          </button>
        );
      })}
    </nav>
  );

  return (
    <div
      className="min-h-dvh flex"
      style={{ backgroundColor: "var(--color-paper)", color: "var(--color-ink)" }}
    >
      {/* Desktop Rail */}
      <aside
        className="w-64 border-r hidden md:flex flex-col shrink-0"
        style={{
          backgroundColor: "var(--color-paper-2)",
          borderColor: "var(--color-rule)",
        }}
      >
        <div
          className="h-16 px-5 border-b flex items-center gap-3"
          style={{ borderColor: "var(--color-rule)" }}
        >
          <img
            src="/orbit-logo.png"
            alt="ORBIT logo"
            className="w-8 h-8 rounded-lg object-contain shrink-0"
          />
          <div className="min-w-0">
            <span className="font-bold text-sm tracking-tight block leading-none">
              ORBIT
            </span>
            <span className="text-[11px] block mt-0.5" style={{ color: "var(--color-muted)" }}>
              Admin Console
            </span>
          </div>
        </div>

        {renderSidebarNav()}

        <div className="p-3 border-t" style={{ borderColor: "var(--color-rule)" }}>
          <button
            type="button"
            onClick={handleAdminLogout}
            className="w-full flex items-center gap-2.5 px-3.5 py-2.5 rounded-xl text-sm font-semibold whitespace-nowrap"
            style={{ minHeight: "42px", color: "var(--color-error)" }}
          >
            <LogOut className="w-4 h-4 shrink-0" />
            <span>Sign Out</span>
          </button>
        </div>
      </aside>

      {/* Mobile Navigation Drawer */}
      {mobileNavOpen ? (
        <div className="fixed inset-0 z-50 md:hidden flex">
          <div
            className="fixed inset-0 bg-black/50"
            onClick={() => setMobileNavOpen(false)}
          />
          <aside
            className="relative w-72 max-w-[85vw] h-full border-r flex flex-col z-10"
            style={{
              backgroundColor: "var(--color-paper-2)",
              borderColor: "var(--color-rule)",
            }}
          >
            <div
              className="h-16 px-4 border-b flex items-center justify-between"
              style={{ borderColor: "var(--color-rule)" }}
            >
              <div className="flex items-center gap-2.5">
                <img
                  src="/orbit-logo.png"
                  alt="ORBIT logo"
                  className="w-8 h-8 rounded-lg object-contain"
                />
                <span className="font-bold text-sm">ORBIT Admin</span>
              </div>
              <button
                type="button"
                onClick={() => setMobileNavOpen(false)}
                aria-label="Close navigation menu"
                className="w-10 h-10 rounded-lg flex items-center justify-center"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            {renderSidebarNav(() => setMobileNavOpen(false))}

            <div className="p-3 border-t" style={{ borderColor: "var(--color-rule)" }}>
              <button
                type="button"
                onClick={handleAdminLogout}
                className="w-full flex items-center gap-2.5 px-3.5 py-2.5 rounded-xl text-sm font-semibold"
                style={{ minHeight: "42px", color: "var(--color-error)" }}
              >
                <LogOut className="w-4 h-4" />
                <span>Sign Out</span>
              </button>
            </div>
          </aside>
        </div>
      ) : null}

      {/* Main Content Column */}
      <div className="flex-1 flex flex-col min-w-0">
        {/* Top Bar */}
        <header
          className="h-16 border-b px-4 sm:px-6 flex items-center justify-between gap-3 sticky top-0 z-30"
          style={{
            backgroundColor: "var(--color-paper-2)",
            borderColor: "var(--color-rule)",
          }}
        >
          <div className="flex items-center gap-2.5 min-w-0 flex-1">
            <button
              type="button"
              onClick={() => setMobileNavOpen(true)}
              aria-label="Open navigation menu"
              className="md:hidden w-11 h-11 rounded-lg flex items-center justify-center shrink-0"
            >
              <Menu className="w-5 h-5" />
            </button>

            <div className="relative flex-1 max-w-sm">
              <Search
                className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 pointer-events-none"
                style={{ color: "var(--color-muted)" }}
              />
              <input
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Search creators, shoots, logs…"
                aria-label="Global search"
                className="orbit-input w-full pl-9 pr-8 text-xs sm:text-sm"
                style={{ minHeight: "38px" }}
              />
              {searchQuery ? (
                <button
                  type="button"
                  onClick={() => setSearchQuery("")}
                  aria-label="Clear search"
                  className="absolute right-2 top-1/2 -translate-y-1/2 w-6 h-6 flex items-center justify-center rounded"
                  style={{ color: "var(--color-muted)" }}
                >
                  <X className="w-3.5 h-3.5" />
                </button>
              ) : null}
            </div>
          </div>

          <div className="flex items-center gap-2 shrink-0">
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

            {/* Notifications */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setNotificationsOpen((prev) => !prev);
                  setProfileMenuOpen(false);
                }}
                aria-label="Notifications"
                className="w-10 h-10 rounded-lg border flex items-center justify-center relative"
                style={{
                  backgroundColor: "var(--color-paper)",
                  borderColor: "var(--color-rule)",
                }}
              >
                <Bell className="w-4 h-4" />
                {unreadCount > 0 ? (
                  <span
                    className="w-2 h-2 rounded-full absolute top-2 right-2"
                    style={{ backgroundColor: "var(--color-accent)" }}
                  />
                ) : null}
              </button>

              {notificationsOpen ? (
                <>
                  <div
                    className="fixed inset-0 z-30"
                    onClick={() => setNotificationsOpen(false)}
                  />
                  <div
                    className="absolute right-0 mt-2 w-72 sm:w-80 orbit-surface shadow-xl z-40 overflow-hidden"
                  >
                    <div
                      className="px-4 py-3 border-b flex items-center justify-between"
                      style={{ borderColor: "var(--color-rule)" }}
                    >
                      <span className="text-xs font-bold">Notifications</span>
                      <span className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                        {unreadCount} unread
                      </span>
                    </div>
                    <div className="max-h-64 overflow-y-auto divide-y" style={{ borderColor: "var(--color-rule)" }}>
                      {notifications.length === 0 ? (
                        <p className="p-4 text-xs text-center" style={{ color: "var(--color-muted)" }}>
                          No alerts right now.
                        </p>
                      ) : (
                        notifications.slice(0, 8).map((n) => (
                          <button
                            key={n.id}
                            type="button"
                            onClick={() => handleMarkNotificationRead(n.id)}
                            className="w-full text-left p-3.5 block transition-colors"
                            style={{
                              backgroundColor: n.isRead ? "transparent" : "var(--color-accent-soft)",
                            }}
                          >
                            <p className="text-xs font-semibold">{n.title}</p>
                            <p className="text-xs mt-0.5 line-clamp-2" style={{ color: "var(--color-ink-2)" }}>
                              {n.body}
                            </p>
                          </button>
                        ))
                      )}
                    </div>
                  </div>
                </>
              ) : null}
            </div>

            {/* Profile Dropdown */}
            <div className="relative">
              <button
                type="button"
                onClick={() => {
                  setProfileMenuOpen((prev) => !prev);
                  setNotificationsOpen(false);
                }}
                aria-label="Account menu"
                className="h-10 px-2.5 rounded-lg border flex items-center gap-2 font-bold text-xs whitespace-nowrap"
                style={{
                  backgroundColor: "var(--color-accent)",
                  color: "var(--color-accent-ink)",
                  borderColor: "transparent",
                }}
              >
                <span>{(session.name || "OA").slice(0, 2).toUpperCase()}</span>
              </button>

              {profileMenuOpen ? (
                <>
                  <div
                    className="fixed inset-0 z-30"
                    onClick={() => setProfileMenuOpen(false)}
                  />
                  <div className="absolute right-0 mt-2 w-56 orbit-surface shadow-xl z-40 p-2 space-y-1">
                    <div className="px-3 py-2 border-b" style={{ borderColor: "var(--color-rule)" }}>
                      <p className="text-xs font-bold truncate">{session.name}</p>
                      <p className="text-[11px] truncate" style={{ color: "var(--color-muted)" }}>
                        {session.email}
                      </p>
                    </div>
                    <button
                      type="button"
                      onClick={() => {
                        setActiveModule("settings");
                        setProfileMenuOpen(false);
                      }}
                      className="w-full text-left px-3 py-2 rounded-lg text-xs font-medium flex items-center gap-2"
                    >
                      <Settings className="w-3.5 h-3.5" />
                      <span>Console Settings</span>
                    </button>
                    <button
                      type="button"
                      onClick={handleAdminLogout}
                      className="w-full text-left px-3 py-2 rounded-lg text-xs font-medium flex items-center gap-2"
                      style={{ color: "var(--color-error)" }}
                    >
                      <LogOut className="w-3.5 h-3.5" />
                      <span>Sign Out</span>
                    </button>
                  </div>
                </>
              ) : null}
            </div>
          </div>
        </header>

        {/* Body */}
        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-7xl w-full mx-auto space-y-6">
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
                onClick={syncAllData}
                className="orbit-btn-secondary px-3.5 text-xs inline-flex items-center gap-1.5 self-start"
                style={{ minHeight: "36px" }}
              >
                <RefreshCw className="w-3.5 h-3.5" />
                <span>Retry</span>
              </button>
            </div>
          ) : null}

          {activeModule === "overview" && (
            <OverviewPanel
              overview={overview}
              partners={partners}
              logs={logs}
              searchQuery={searchQuery}
              loading={loading}
              togglingVerify={togglingVerify}
              onTogglePartnerStatus={handleTogglePartnerStatus}
              onOpenEnroll={() => setIsGenerateModalOpen(true)}
              onSync={syncAllData}
            />
          )}

          {activeModule === "dispatch" && (
            <DispatchTasksPanel bookings={bookings} searchQuery={searchQuery} />
          )}

          {activeModule === "projects" && (
            <BookingsPanel bookings={bookings} searchQuery={searchQuery} />
          )}

          {activeModule === "partners" && (
            <CreatorsPanel
              partners={partners}
              searchQuery={searchQuery}
              togglingVerify={togglingVerify}
              onTogglePartnerStatus={handleTogglePartnerStatus}
              onOpenEnroll={() => setIsGenerateModalOpen(true)}
            />
          )}

          {activeModule === "users" && (
            <UsersDirectoryPanel
              users={users}
              partners={partners}
              searchQuery={searchQuery}
              togglingVerify={togglingVerify}
              onTogglePartnerStatus={handleTogglePartnerStatus}
            />
          )}

          {activeModule === "payments" && (
            <PaymentsPanel
              bookings={bookings}
              withdrawals={withdrawals}
              processingWithdrawal={processingWithdrawal}
              onSettleWithdrawal={handleSettleWithdrawal}
            />
          )}

          {activeModule === "analytics" && (
            <AnalyticsPanel overview={overview} bookings={bookings} partners={partners} />
          )}

          {activeModule === "partner-codes" && (
            <PartnerCodesPanel
              partnerCodes={partnerCodes}
              searchQuery={searchQuery}
              onOpenEnroll={() => setIsGenerateModalOpen(true)}
              onRevokeCode={handleRevokeCode}
            />
          )}

          {activeModule === "logs" && (
            <AuditLogsPanel logs={logs} searchQuery={searchQuery} />
          )}

          {activeModule === "settings" && (
            <SettingsPanel
              theme={theme}
              onSelectTheme={handleSelectTheme}
              autoSyncSeconds={autoSyncSeconds}
              onChangeAutoSync={setAutoSyncSeconds}
              adminEmail={session.email}
              onSignOut={handleAdminLogout}
            />
          )}
        </main>
      </div>

      {/* Enroll Partner Modal */}
      {isGenerateModalOpen ? (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60">
          <div className="orbit-surface w-full max-w-md shadow-2xl overflow-hidden">
            <div
              className="px-6 py-4 border-b flex items-center justify-between"
              style={{ borderColor: "var(--color-rule)" }}
            >
              <h2 className="text-base font-bold">Generate Partner Enrollment Code</h2>
              <button
                type="button"
                onClick={() => setIsGenerateModalOpen(false)}
                aria-label="Close modal"
                className="w-9 h-9 rounded-lg flex items-center justify-center"
                style={{ color: "var(--color-muted)" }}
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            <form onSubmit={handleGenerateCode} className="p-6 space-y-4">
              <div>
                <label
                  htmlFor="enroll-email"
                  className="block text-xs font-semibold mb-1.5"
                  style={{ color: "var(--color-ink-2)" }}
                >
                  Creator Email
                </label>
                <input
                  id="enroll-email"
                  type="email"
                  required
                  placeholder="creator@example.com"
                  value={generateForm.partnerEmail}
                  onChange={(e) =>
                    setGenerateForm({ ...generateForm, partnerEmail: e.target.value })
                  }
                  className="orbit-input w-full px-3.5 text-sm"
                />
              </div>

              <div>
                <label
                  htmlFor="enroll-trainer"
                  className="block text-xs font-semibold mb-1.5"
                  style={{ color: "var(--color-ink-2)" }}
                >
                  Assigned Trainer
                </label>
                <input
                  id="enroll-trainer"
                  type="text"
                  required
                  minLength={2}
                  placeholder="Trainer full name"
                  value={generateForm.trainerName}
                  onChange={(e) =>
                    setGenerateForm({ ...generateForm, trainerName: e.target.value })
                  }
                  className="orbit-input w-full px-3.5 text-sm"
                />
              </div>

              <div>
                <label
                  htmlFor="enroll-date"
                  className="block text-xs font-semibold mb-1.5"
                  style={{ color: "var(--color-ink-2)" }}
                >
                  Training Date & Time
                </label>
                <input
                  id="enroll-date"
                  type="datetime-local"
                  required
                  value={generateForm.trainingDate}
                  onChange={(e) =>
                    setGenerateForm({ ...generateForm, trainingDate: e.target.value })
                  }
                  className="orbit-input w-full px-3.5 text-sm"
                />
              </div>

              <div className="pt-2 flex justify-end gap-2.5">
                <button
                  type="button"
                  onClick={() => setIsGenerateModalOpen(false)}
                  className="orbit-btn-secondary px-4 text-xs"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={isGenerating}
                  className="orbit-btn-primary px-4 text-xs"
                >
                  {isGenerating ? "Generating…" : "Generate Code"}
                </button>
              </div>
            </form>
          </div>
        </div>
      ) : null}
    </div>
  );
}

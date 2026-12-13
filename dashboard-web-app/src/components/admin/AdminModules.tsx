"use client";

import React, { useState } from "react";
import {
  Activity,
  Check,
  CheckCircle2,
  Copy,
  CreditCard,
  Film,
  KeyRound,
  Moon,
  Plus,
  RefreshCw,
  Server,
  ShieldAlert,
  Sun,
  Video,
  Wallet,
} from "lucide-react";
import {
  AdminAuditLog,
  AdminBooking,
  AdminOverview,
  AdminPartner,
  AdminPartnerCode,
  AdminUserRow,
  AdminWithdrawal,
  getAdminApiBase,
  getBookingPriceINR,
  getPartnerEmail,
  getPartnerName,
  OrbitTheme,
} from "@/lib/admin-api";
import { StatusPill } from "./StatusPill";

function EmptyPanel({
  title,
  detail,
  action,
}: {
  title: string;
  detail: string;
  action?: React.ReactNode;
}) {
  return (
    <div
      className="orbit-surface p-8 sm:p-10 text-center space-y-2 border-dashed"
      style={{ borderColor: "var(--color-rule-2)" }}
    >
      <p className="text-base font-semibold" style={{ color: "var(--color-ink)" }}>
        {title}
      </p>
      <p className="text-sm max-w-md mx-auto" style={{ color: "var(--color-muted)" }}>
        {detail}
      </p>
      {action ? <div className="pt-3 flex justify-center">{action}</div> : null}
    </div>
  );
}

export function OverviewPanel({
  overview,
  partners,
  logs,
  searchQuery,
  loading,
  togglingVerify,
  onTogglePartnerStatus,
  onOpenEnroll,
  onSync,
}: {
  overview: AdminOverview;
  partners: AdminPartner[];
  logs: AdminAuditLog[];
  searchQuery: string;
  loading: boolean;
  togglingVerify: string | null;
  onTogglePartnerStatus: (partner: AdminPartner) => void;
  onOpenEnroll: () => void;
  onSync: () => void;
}) {
  const q = searchQuery.trim().toLowerCase();
  const filteredPartners = partners.filter((p) => {
    if (!q) return true;
    return (
      getPartnerName(p).toLowerCase().includes(q) ||
      getPartnerEmail(p).toLowerCase().includes(q)
    );
  });

  const kpis = [
    {
      label: "Total Bookings",
      value: overview.totalBookings.toString(),
      detail: `${overview.activeBookings} active in pipeline`,
      icon: Film,
    },
    {
      label: "Active Creators",
      value: `${overview.onlinePartners} / ${overview.totalPartners}`,
      detail: "Online / verified fleet",
      icon: Video,
    },
    {
      label: "Settled Revenue",
      value: `INR ${overview.totalRevenueINR.toLocaleString("en-IN")}`,
      detail: "Successful Razorpay & UPI",
      icon: CreditCard,
    },
    {
      label: "Pending Payouts",
      value: overview.pendingWithdrawals.toString(),
      detail: `${overview.totalClients} clients · ${overview.totalEditors} editors`,
      icon: Wallet,
    },
  ];

  return (
    <div className="space-y-6">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div className="min-w-0">
          <h1 className="text-2xl sm:text-3xl font-bold tracking-tight">
            Operations Command Center
          </h1>
          <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
            Live metrics, creator verification queue, and audit events from Supabase PostgreSQL.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2.5 shrink-0">
          <button
            type="button"
            onClick={onSync}
            disabled={loading}
            className="orbit-btn-secondary px-4 text-xs flex items-center gap-2"
          >
            <RefreshCw className={`w-3.5 h-3.5 ${loading ? "animate-spin" : ""}`} />
            <span>Sync</span>
          </button>
          <button
            type="button"
            onClick={onOpenEnroll}
            className="orbit-btn-primary px-4 text-xs flex items-center gap-1.5"
          >
            <Plus className="w-4 h-4" />
            <span>Enroll Partner</span>
          </button>
        </div>
      </div>

      {/* KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {kpis.map((item) => {
          const Icon = item.icon;
          return (
            <div key={item.label} className="orbit-surface p-5 space-y-3">
              <div className="flex items-center justify-between gap-2">
                <span className="text-xs font-semibold" style={{ color: "var(--color-muted)" }}>
                  {item.label}
                </span>
                <Icon className="w-4 h-4 shrink-0" style={{ color: "var(--color-accent)" }} />
              </div>
              <p className="text-2xl font-bold tabular-nums tracking-tight">
                {item.value}
              </p>
              <p className="text-xs" style={{ color: "var(--color-ink-2)" }}>
                {item.detail}
              </p>
            </div>
          );
        })}
      </div>

      {/* Directory + Recent Audit */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <div className="lg:col-span-2 orbit-surface overflow-hidden">
          <div
            className="px-5 py-4 border-b flex items-center justify-between gap-3"
            style={{ borderColor: "var(--color-rule)" }}
          >
            <div>
              <h2 className="text-base font-bold">Creator Fleet Queue</h2>
              <p className="text-xs mt-0.5" style={{ color: "var(--color-muted)" }}>
                Activate or suspend videographers directly
              </p>
            </div>
          </div>

          {filteredPartners.length === 0 ? (
            <div className="p-6">
              <EmptyPanel
                title="No creators matched"
                detail="Enroll a partner with a 2-tier verification code or clear your search filter."
                action={
                  <button
                    type="button"
                    onClick={onOpenEnroll}
                    className="orbit-btn-primary px-4 text-xs inline-flex items-center gap-1.5"
                  >
                    <Plus className="w-4 h-4" />
                    <span>Generate Partner Code</span>
                  </button>
                }
              />
            </div>
          ) : (
            <>
              <div className="hidden md:block overflow-x-auto">
                <table className="w-full text-left text-sm">
                  <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                    <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                      <th className="px-5 py-3">Creator</th>
                      <th className="px-5 py-3">Status</th>
                      <th className="px-5 py-3">Jobs</th>
                      <th className="px-5 py-3 text-right">Action</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                    {filteredPartners.slice(0, 6).map((partner) => {
                      const isActive = partner.status === "ACTIVE";
                      return (
                        <tr key={partner.id}>
                          <td className="px-5 py-3.5">
                            <p className="font-semibold">{getPartnerName(partner)}</p>
                            <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                              {getPartnerEmail(partner)}
                            </p>
                          </td>
                          <td className="px-5 py-3.5">
                            <StatusPill status={partner.status} />
                          </td>
                          <td className="px-5 py-3.5 tabular-nums text-xs font-semibold">
                            {partner.completedProjects}
                          </td>
                          <td className="px-5 py-3.5 text-right">
                            <button
                              type="button"
                              onClick={() => onTogglePartnerStatus(partner)}
                              disabled={togglingVerify === partner.id}
                              className="orbit-btn-secondary px-3 text-xs"
                              style={{ minHeight: "36px" }}
                            >
                              {togglingVerify === partner.id
                                ? "Updating…"
                                : isActive
                                ? "Suspend"
                                : "Activate"}
                            </button>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>

              <div className="md:hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {filteredPartners.slice(0, 6).map((partner) => {
                  const isActive = partner.status === "ACTIVE";
                  return (
                    <div key={partner.id} className="p-4 flex items-center justify-between gap-3">
                      <div className="min-w-0">
                        <p className="font-semibold text-sm truncate">{getPartnerName(partner)}</p>
                        <p className="text-xs truncate mb-1.5" style={{ color: "var(--color-muted)" }}>
                          {getPartnerEmail(partner)}
                        </p>
                        <StatusPill status={partner.status} />
                      </div>
                      <button
                        type="button"
                        onClick={() => onTogglePartnerStatus(partner)}
                        disabled={togglingVerify === partner.id}
                        className="orbit-btn-secondary px-3 text-xs shrink-0"
                        style={{ minHeight: "40px" }}
                      >
                        {isActive ? "Suspend" : "Activate"}
                      </button>
                    </div>
                  );
                })}
              </div>
            </>
          )}
        </div>

        {/* Audit Trail */}
        <div className="orbit-surface flex flex-col overflow-hidden">
          <div
            className="px-5 py-4 border-b flex items-center justify-between"
            style={{ borderColor: "var(--color-rule)" }}
          >
            <div>
              <h2 className="text-base font-bold flex items-center gap-2">
                <Activity className="w-4 h-4" style={{ color: "var(--color-accent)" }} />
                <span>Audit Activity</span>
              </h2>
              <p className="text-xs mt-0.5" style={{ color: "var(--color-muted)" }}>
                Latest write operations
              </p>
            </div>
          </div>

          <div className="p-4 space-y-3 flex-1 overflow-y-auto max-h-[360px]">
            {logs.length === 0 ? (
              <p className="text-xs py-6 text-center" style={{ color: "var(--color-muted)" }}>
                No audit events logged yet.
              </p>
            ) : (
              logs.slice(0, 6).map((log) => (
                <div
                  key={log.id}
                  className="pb-3 border-b last:border-b-0 last:pb-0 flex items-start gap-2.5"
                  style={{ borderColor: "var(--color-rule)" }}
                >
                  <span
                    className="w-2 h-2 rounded-full mt-1.5 shrink-0"
                    style={{ backgroundColor: "var(--color-accent)" }}
                  />
                  <div className="min-w-0 flex-1">
                    <p className="text-xs font-semibold truncate">{log.action}</p>
                    <p className="text-xs truncate" style={{ color: "var(--color-muted)" }}>
                      {log.user?.email || "system"} · {log.entity}
                    </p>
                    <p className="text-[11px] tabular-nums mt-0.5" style={{ color: "var(--color-muted)" }}>
                      {new Date(log.createdAt).toLocaleString()}
                    </p>
                  </div>
                </div>
              ))
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

export function CreatorsPanel({
  partners,
  searchQuery,
  togglingVerify,
  onTogglePartnerStatus,
  onOpenEnroll,
}: {
  partners: AdminPartner[];
  searchQuery: string;
  togglingVerify: string | null;
  onTogglePartnerStatus: (partner: AdminPartner) => void;
  onOpenEnroll: () => void;
}) {
  const [statusFilter, setStatusFilter] = useState<"ALL" | "ACTIVE" | "SUSPENDED">("ALL");
  const q = searchQuery.trim().toLowerCase();

  const filtered = partners.filter((p) => {
    if (statusFilter !== "ALL" && p.status !== statusFilter) return false;
    if (!q) return true;
    return (
      getPartnerName(p).toLowerCase().includes(q) ||
      getPartnerEmail(p).toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">Creators Directory</h1>
          <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
            Full list of onboarded videographers, device readiness, wallet totals, and moderation actions.
          </p>
        </div>
        <button
          type="button"
          onClick={onOpenEnroll}
          className="orbit-btn-primary px-4 text-xs flex items-center gap-1.5 self-start"
        >
          <Plus className="w-4 h-4" />
          <span>Enroll Creator</span>
        </button>
      </div>

      <div className="flex flex-wrap gap-2">
        {(["ALL", "ACTIVE", "SUSPENDED"] as const).map((st) => {
          const active = statusFilter === st;
          return (
            <button
              key={st}
              type="button"
              onClick={() => setStatusFilter(st)}
              className="px-3.5 rounded-full text-xs font-semibold whitespace-nowrap border"
              style={{
                minHeight: "38px",
                backgroundColor: active ? "var(--color-accent)" : "var(--color-paper-2)",
                color: active ? "var(--color-accent-ink)" : "var(--color-ink-2)",
                borderColor: active ? "transparent" : "var(--color-rule)",
              }}
            >
              {st === "ALL" ? `All Creators (${partners.length})` : st}
            </button>
          );
        })}
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No creators found"
          detail="Generate a partner verification code so new creators can join the fleet."
        />
      ) : (
        <div className="orbit-surface overflow-hidden">
          <div className="hidden md:block overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                  <th className="px-5 py-3">Creator</th>
                  <th className="px-5 py-3">Availability</th>
                  <th className="px-5 py-3">Status</th>
                  <th className="px-5 py-3">Completed</th>
                  <th className="px-5 py-3">Earned</th>
                  <th className="px-5 py-3 text-right">Action</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {filtered.map((partner) => {
                  const isActive = partner.status === "ACTIVE";
                  const earnedINR = Math.round((partner.wallet?.totalEarned || 0) / 100);
                  return (
                    <tr key={partner.id}>
                      <td className="px-5 py-3.5">
                        <p className="font-semibold">{getPartnerName(partner)}</p>
                        <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                          {getPartnerEmail(partner)}
                        </p>
                      </td>
                      <td className="px-5 py-3.5 text-xs">
                        {partner.isOnline ? "Online now" : "Offline"}
                      </td>
                      <td className="px-5 py-3.5">
                        <StatusPill status={partner.status} />
                      </td>
                      <td className="px-5 py-3.5 tabular-nums text-xs font-semibold">
                        {partner.completedProjects}
                      </td>
                      <td className="px-5 py-3.5 tabular-nums text-xs font-semibold">
                        INR {earnedINR.toLocaleString("en-IN")}
                      </td>
                      <td className="px-5 py-3.5 text-right">
                        <button
                          type="button"
                          onClick={() => onTogglePartnerStatus(partner)}
                          disabled={togglingVerify === partner.id}
                          className="orbit-btn-secondary px-3 text-xs"
                          style={{ minHeight: "36px" }}
                        >
                          {togglingVerify === partner.id ? "Updating…" : isActive ? "Suspend" : "Activate"}
                        </button>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          <div className="md:hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
            {filtered.map((partner) => {
              const isActive = partner.status === "ACTIVE";
              return (
                <div key={partner.id} className="p-4 flex items-center justify-between gap-3">
                  <div className="min-w-0">
                    <p className="font-semibold text-sm truncate">{getPartnerName(partner)}</p>
                    <p className="text-xs truncate mb-1.5" style={{ color: "var(--color-muted)" }}>
                      {getPartnerEmail(partner)} · {partner.isOnline ? "Online" : "Offline"}
                    </p>
                    <StatusPill status={partner.status} />
                  </div>
                  <button
                    type="button"
                    onClick={() => onTogglePartnerStatus(partner)}
                    disabled={togglingVerify === partner.id}
                    className="orbit-btn-secondary px-3 text-xs shrink-0"
                    style={{ minHeight: "40px" }}
                  >
                    {isActive ? "Suspend" : "Activate"}
                  </button>
                </div>
              );
            })}
          </div>
        </div>
      )}
    </div>
  );
}

export function DispatchTasksPanel({
  bookings,
  searchQuery,
}: {
  bookings: AdminBooking[];
  searchQuery: string;
}) {
  const [stage, setStage] = useState<string>("ACTIVE");

  const stages = [
    { id: "ACTIVE", label: "Active Pipeline" },
    { id: "DISPATCHING", label: "Awaiting Creator" },
    { id: "SHOOTING", label: "Shooting & Upload" },
    { id: "EDITING", label: "Post-Production" },
    { id: "DONE", label: "Completed" },
  ];

  const q = searchQuery.trim().toLowerCase();
  const filtered = bookings.filter((b) => {
    const s = (b.status || "").toUpperCase();
    const matchesStage =
      stage === "ACTIVE"
        ? !["DELIVERED", "PAYOUT_COMPLETED", "CANCELLED", "FAILED"].includes(s)
        : stage === "DISPATCHING"
        ? ["CREATED", "PAYMENT_PENDING", "PAID", "DISPATCHING", "PARTNER_OFFERED"].includes(s)
        : stage === "SHOOTING"
        ? ["PARTNER_ACCEPTED", "EN_ROUTE", "ARRIVED", "SHOOTING", "UPLOADING", "SYNCED"].includes(s)
        : stage === "EDITING"
        ? ["EDITOR_AVAILABLE", "EDITOR_ASSIGNED", "EDITING", "QUALITY_CHECK"].includes(s)
        : ["DELIVERED", "PAYOUT_COMPLETED", "CANCELLED"].includes(s);

    if (!matchesStage) return false;
    if (!q) return true;
    return (
      b.id.toLowerCase().includes(q) ||
      (b.package?.name || "").toLowerCase().includes(q) ||
      (b.user?.name || "").toLowerCase().includes(q) ||
      (b.user?.email || "").toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Operational Dispatch Queue</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          Track live bookings from partner assignment through footage sync and final edit delivery.
        </p>
      </div>

      <div className="flex flex-wrap gap-2">
        {stages.map((st) => {
          const active = stage === st.id;
          return (
            <button
              key={st.id}
              type="button"
              onClick={() => setStage(st.id)}
              className="px-3.5 rounded-full text-xs font-semibold whitespace-nowrap border transition-colors"
              style={{
                minHeight: "38px",
                backgroundColor: active ? "var(--color-accent)" : "var(--color-paper-2)",
                color: active ? "var(--color-accent-ink)" : "var(--color-ink-2)",
                borderColor: active ? "transparent" : "var(--color-rule)",
              }}
            >
              {st.label}
            </button>
          );
        })}
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No jobs in this queue stage"
          detail="Switch stage filters above or create a booking from the Client app to see live dispatch items."
        />
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          {filtered.map((b) => (
            <div key={b.id} className="orbit-surface p-5 space-y-3">
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0">
                  <span className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                    #{b.id.slice(0, 10)}
                  </span>
                  <h3 className="text-base font-bold mt-0.5 truncate">
                    {b.package?.name || "Orbit Shoot"}
                  </h3>
                </div>
                <StatusPill status={b.status} />
              </div>
              <div className="grid grid-cols-2 gap-3 text-xs pt-2 border-t" style={{ borderColor: "var(--color-rule)" }}>
                <div>
                  <span className="block" style={{ color: "var(--color-muted)" }}>
                    Client
                  </span>
                  <span className="font-semibold block truncate">
                    {b.user?.name || b.user?.email || "Client"}
                  </span>
                </div>
                <div>
                  <span className="block" style={{ color: "var(--color-muted)" }}>
                    Creator
                  </span>
                  <span className="font-semibold block truncate">
                    {b.partner?.user?.name || b.partner?.displayName || "Unassigned"}
                  </span>
                </div>
                <div className="col-span-2">
                  <span className="block" style={{ color: "var(--color-muted)" }}>
                    Location & Schedule
                  </span>
                  <span className="font-medium block truncate">
                    {b.address} · {new Date(b.bookingDate).toLocaleDateString()} ({b.timeSlot})
                  </span>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

export function BookingsPanel({
  bookings,
  searchQuery,
}: {
  bookings: AdminBooking[];
  searchQuery: string;
}) {
  const q = searchQuery.trim().toLowerCase();
  const filtered = bookings.filter((b) => {
    if (!q) return true;
    return (
      b.id.toLowerCase().includes(q) ||
      (b.package?.name || "").toLowerCase().includes(q) ||
      (b.user?.name || "").toLowerCase().includes(q) ||
      (b.user?.email || "").toLowerCase().includes(q) ||
      (b.status || "").toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Shoots & Deliverables</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          All client bookings, package tiers, creator assignments, and delivery statuses.
        </p>
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No bookings found"
          detail="Bookings submitted from the Client app will appear here in real time."
        />
      ) : (
        <div className="orbit-surface overflow-hidden">
          <div className="hidden md:block overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                  <th className="px-5 py-3">Booking</th>
                  <th className="px-5 py-3">Client</th>
                  <th className="px-5 py-3">Creator</th>
                  <th className="px-5 py-3">Price</th>
                  <th className="px-5 py-3">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {filtered.map((b) => (
                  <tr key={b.id}>
                    <td className="px-5 py-3.5">
                      <p className="font-semibold">{b.package?.name || "Orbit Shoot"}</p>
                      <p className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                        #{b.id.slice(0, 10)} · {new Date(b.bookingDate).toLocaleDateString()}
                      </p>
                    </td>
                    <td className="px-5 py-3.5 text-xs font-medium">
                      {b.user?.name || b.user?.email || "—"}
                    </td>
                    <td className="px-5 py-3.5 text-xs">
                      {b.partner?.user?.name || b.partner?.displayName || "Unassigned"}
                    </td>
                    <td className="px-5 py-3.5 tabular-nums text-xs font-semibold">
                      INR {getBookingPriceINR(b).toLocaleString("en-IN")}
                    </td>
                    <td className="px-5 py-3.5">
                      <StatusPill status={b.status} />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <div className="md:hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
            {filtered.map((b) => (
              <div key={b.id} className="p-4 space-y-2">
                <div className="flex items-start justify-between gap-2">
                  <div>
                    <p className="font-semibold text-sm">{b.package?.name || "Orbit Shoot"}</p>
                    <p className="text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                      #{b.id.slice(0, 10)} · INR {getBookingPriceINR(b).toLocaleString("en-IN")}
                    </p>
                  </div>
                  <StatusPill status={b.status} />
                </div>
                <p className="text-xs" style={{ color: "var(--color-ink-2)" }}>
                  Client: {b.user?.name || b.user?.email || "—"}
                </p>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

export function UsersDirectoryPanel({
  users,
  partners,
  searchQuery,
  togglingVerify,
  onTogglePartnerStatus,
}: {
  users: AdminUserRow[];
  partners: AdminPartner[];
  searchQuery: string;
  togglingVerify: string | null;
  onTogglePartnerStatus: (partner: AdminPartner) => void;
}) {
  const [roleFilter, setRoleFilter] = useState<string>("ALL");
  const q = searchQuery.trim().toLowerCase();

  const partnerMap = new Map(partners.map((p) => [p.user?.email || "", p]));

  const filtered = users.filter((u) => {
    if (roleFilter !== "ALL" && u.role !== roleFilter) return false;
    if (!q) return true;
    return (
      (u.name || "").toLowerCase().includes(q) ||
      u.email.toLowerCase().includes(q) ||
      u.role.toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Users & Roles</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          All registered Clients, Creators (Partners), Editors, and Administrators.
        </p>
      </div>

      <div className="flex flex-wrap gap-2">
        {["ALL", "CLIENT", "PARTNER", "EDITOR", "ADMIN"].map((r) => {
          const active = roleFilter === r;
          return (
            <button
              key={r}
              type="button"
              onClick={() => setRoleFilter(r)}
              className="px-3.5 rounded-full text-xs font-semibold whitespace-nowrap border transition-colors"
              style={{
                minHeight: "38px",
                backgroundColor: active ? "var(--color-accent)" : "var(--color-paper-2)",
                color: active ? "var(--color-accent-ink)" : "var(--color-ink-2)",
                borderColor: active ? "transparent" : "var(--color-rule)",
              }}
            >
              {r === "ALL" ? "All Roles" : r}
            </button>
          );
        })}
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No accounts match your filter"
          detail="Try another role filter or search query."
        />
      ) : (
        <div className="orbit-surface overflow-hidden">
          <div className="hidden md:block overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                  <th className="px-5 py-3">Account</th>
                  <th className="px-5 py-3">Role</th>
                  <th className="px-5 py-3">Joined</th>
                  <th className="px-5 py-3">Status</th>
                  <th className="px-5 py-3 text-right">Moderation</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {filtered.map((u) => {
                  const partner = partnerMap.get(u.email);
                  return (
                    <tr key={u.id}>
                      <td className="px-5 py-3.5">
                        <p className="font-semibold">{u.name || "Orbit User"}</p>
                        <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                          {u.email}
                        </p>
                      </td>
                      <td className="px-5 py-3.5">
                        <StatusPill status={u.role} />
                      </td>
                      <td className="px-5 py-3.5 text-xs tabular-nums" style={{ color: "var(--color-muted)" }}>
                        {new Date(u.createdAt).toLocaleDateString()}
                      </td>
                      <td className="px-5 py-3.5">
                        <StatusPill status={u.isActive ? "ACTIVE" : "SUSPENDED"} />
                      </td>
                      <td className="px-5 py-3.5 text-right">
                        {partner ? (
                          <button
                            type="button"
                            onClick={() => onTogglePartnerStatus(partner)}
                            disabled={togglingVerify === partner.id}
                            className="orbit-btn-secondary px-3 text-xs"
                            style={{ minHeight: "36px" }}
                          >
                            {partner.status === "ACTIVE" ? "Suspend Partner" : "Activate Partner"}
                          </button>
                        ) : (
                          <span className="text-xs" style={{ color: "var(--color-muted)" }}>
                            —
                          </span>
                        )}
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          </div>

          <div className="md:hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
            {filtered.map((u) => (
              <div key={u.id} className="p-4 flex items-center justify-between gap-3">
                <div className="min-w-0">
                  <p className="font-semibold text-sm truncate">{u.name || "Orbit User"}</p>
                  <p className="text-xs truncate mb-1.5" style={{ color: "var(--color-muted)" }}>
                    {u.email}
                  </p>
                  <StatusPill status={u.role} />
                </div>
                <StatusPill status={u.isActive ? "ACTIVE" : "SUSPENDED"} />
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

export function PaymentsPanel({
  bookings,
  withdrawals,
  processingWithdrawal,
  onSettleWithdrawal,
}: {
  bookings: AdminBooking[];
  withdrawals: AdminWithdrawal[];
  processingWithdrawal: string | null;
  onSettleWithdrawal: (id: string, status: "COMPLETED" | "REJECTED") => void;
}) {
  const [view, setView] = useState<"withdrawals" | "transactions">("withdrawals");

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Payments & Creator Payouts</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          Review partner withdrawal requests and settle booking payments.
        </p>
      </div>

      <div className="flex flex-wrap gap-2">
        <button
          type="button"
          onClick={() => setView("withdrawals")}
          className="px-4 rounded-full text-xs font-semibold whitespace-nowrap border"
          style={{
            minHeight: "38px",
            backgroundColor: view === "withdrawals" ? "var(--color-accent)" : "var(--color-paper-2)",
            color: view === "withdrawals" ? "var(--color-accent-ink)" : "var(--color-ink-2)",
            borderColor: view === "withdrawals" ? "transparent" : "var(--color-rule)",
          }}
        >
          Withdrawal Requests ({withdrawals.length})
        </button>
        <button
          type="button"
          onClick={() => setView("transactions")}
          className="px-4 rounded-full text-xs font-semibold whitespace-nowrap border"
          style={{
            minHeight: "38px",
            backgroundColor: view === "transactions" ? "var(--color-accent)" : "var(--color-paper-2)",
            color: view === "transactions" ? "var(--color-accent-ink)" : "var(--color-ink-2)",
            borderColor: view === "transactions" ? "transparent" : "var(--color-rule)",
          }}
        >
          Booking Transactions ({bookings.length})
        </button>
      </div>

      {view === "withdrawals" ? (
        withdrawals.length === 0 ? (
          <EmptyPanel
            title="No payout requests yet"
            detail="When verified creators request withdrawals from their wallet, you can approve or reject them here."
          />
        ) : (
          <div className="orbit-surface overflow-hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
            {withdrawals.map((w) => {
              const isPending = w.status === "REQUESTED";
              return (
                <div key={w.id} className="p-4 sm:p-5 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
                  <div className="space-y-1 min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-base font-bold tabular-nums">
                        INR {w.amount.toLocaleString("en-IN")}
                      </span>
                      <StatusPill status={w.status} />
                    </div>
                    <p className="text-xs font-medium">
                      {w.partner?.user?.name || w.partner?.displayName || "Partner"} ({w.partner?.user?.email || "—"})
                    </p>
                    <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                      {w.bankAccount
                        ? `${w.bankAccount.bankName || "Bank"} · ${w.bankAccount.ifscCode || ""}`
                        : "Bank account details attached"} · Requested {new Date(w.requestedAt).toLocaleString()}
                    </p>
                  </div>

                  {isPending ? (
                    <div className="flex items-center gap-2 shrink-0">
                      <button
                        type="button"
                        onClick={() => onSettleWithdrawal(w.id, "COMPLETED")}
                        disabled={processingWithdrawal === w.id}
                        className="orbit-btn-primary px-3.5 text-xs"
                        style={{ minHeight: "38px" }}
                      >
                        {processingWithdrawal === w.id ? "Settling…" : "Approve"}
                      </button>
                      <button
                        type="button"
                        onClick={() => onSettleWithdrawal(w.id, "REJECTED")}
                        disabled={processingWithdrawal === w.id}
                        className="orbit-btn-secondary px-3.5 text-xs"
                        style={{ minHeight: "38px" }}
                      >
                        Reject
                      </button>
                    </div>
                  ) : null}
                </div>
              );
            })}
          </div>
        )
      ) : bookings.length === 0 ? (
        <EmptyPanel
          title="No booking transactions yet"
          detail="Client shoot payments will appear here once a booking is created."
        />
      ) : (
        <div className="orbit-surface overflow-hidden">
          <div className="overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                  <th className="px-5 py-3">Transaction Ref</th>
                  <th className="px-5 py-3">Client</th>
                  <th className="px-5 py-3">Amount</th>
                  <th className="px-5 py-3">Payment Status</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {bookings.map((b) => (
                  <tr key={b.id}>
                    <td className="px-5 py-3.5 text-xs tabular-nums">
                      TXN-{b.id.slice(0, 10)}
                    </td>
                    <td className="px-5 py-3.5 text-xs font-medium">
                      {b.user?.name || b.user?.email || "—"}
                    </td>
                    <td className="px-5 py-3.5 tabular-nums font-semibold text-xs">
                      INR {getBookingPriceINR(b).toLocaleString("en-IN")}
                    </td>
                    <td className="px-5 py-3.5">
                      <StatusPill status={b.paymentStatus || "PENDING"} />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}

export function AnalyticsPanel({
  overview,
  bookings,
  partners,
}: {
  overview: AdminOverview;
  bookings: AdminBooking[];
  partners: AdminPartner[];
}) {
  const tierCounts = new Map<string, { count: number; revenue: number }>();
  const statusCounts = new Map<string, number>();

  for (const b of bookings) {
    const tierName = b.package?.name || "Orbit Reel";
    const cur = tierCounts.get(tierName) || { count: 0, revenue: 0 };
    cur.count += 1;
    cur.revenue += getBookingPriceINR(b);
    tierCounts.set(tierName, cur);

    const st = b.status || "UNKNOWN";
    statusCounts.set(st, (statusCounts.get(st) || 0) + 1);
  }

  const maxStatusCount = Math.max(1, ...Array.from(statusCounts.values()));
  const activePartners = partners.filter((p) => p.status === "ACTIVE").length;
  const suspendedPartners = partners.filter((p) => p.status !== "ACTIVE").length;

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Live Operations Analytics</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          Aggregated directly from current bookings, creators, and accounts.
        </p>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        <div className="orbit-surface p-6 space-y-4">
          <h2 className="text-base font-bold">Booking Pipeline Breakdown</h2>
          {bookings.length === 0 ? (
            <p className="text-sm py-8 text-center" style={{ color: "var(--color-muted)" }}>
              No bookings recorded yet — live pipeline distribution will appear automatically after the first shoot booking.
            </p>
          ) : (
            <div className="space-y-3">
              {Array.from(statusCounts.entries()).map(([st, count]) => (
                <div key={st} className="space-y-1.5">
                  <div className="flex justify-between text-xs font-medium">
                    <span>{st.replace(/_/g, " ")}</span>
                    <span className="tabular-nums font-semibold">{count}</span>
                  </div>
                  <div
                    className="w-full h-2 rounded-full overflow-hidden"
                    style={{ backgroundColor: "var(--color-paper-3)" }}
                  >
                    <div
                      className="h-full rounded-full"
                      style={{
                        width: `${Math.round((count / maxStatusCount) * 100)}%`,
                        backgroundColor: "var(--color-accent)",
                      }}
                    />
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="orbit-surface p-6 space-y-4">
          <h2 className="text-base font-bold">Package Tier Revenue & Fleet Capacity</h2>
          <div className="grid grid-cols-3 gap-3">
            <div className="orbit-surface-inset p-3.5">
              <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                Online Now
              </span>
              <span className="text-xl font-bold tabular-nums">{overview.onlinePartners}</span>
            </div>
            <div className="orbit-surface-inset p-3.5">
              <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                Active Fleet
              </span>
              <span className="text-xl font-bold tabular-nums">{activePartners}</span>
            </div>
            <div className="orbit-surface-inset p-3.5">
              <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                Suspended
              </span>
              <span className="text-xl font-bold tabular-nums">{suspendedPartners}</span>
            </div>
          </div>

          {tierCounts.size === 0 ? (
            <p className="text-xs pt-2" style={{ color: "var(--color-muted)" }}>
              Package tier mix will appear here once bookings arrive.
            </p>
          ) : (
            <div className="space-y-2.5 pt-2">
              {Array.from(tierCounts.entries()).map(([name, info]) => (
                <div
                  key={name}
                  className="flex items-center justify-between py-2 border-b last:border-b-0 text-sm"
                  style={{ borderColor: "var(--color-rule)" }}
                >
                  <span className="font-medium">{name}</span>
                  <span className="text-xs tabular-nums" style={{ color: "var(--color-ink-2)" }}>
                    {info.count} shoots · INR {info.revenue.toLocaleString("en-IN")}
                  </span>
                </div>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}

export function PartnerCodesPanel({
  partnerCodes,
  searchQuery,
  onOpenEnroll,
  onRevokeCode,
}: {
  partnerCodes: AdminPartnerCode[];
  searchQuery: string;
  onOpenEnroll: () => void;
  onRevokeCode: (id: string) => void;
}) {
  const [copiedId, setCopiedId] = useState<string | null>(null);
  const q = searchQuery.trim().toLowerCase();

  const filtered = partnerCodes.filter((c) => {
    if (!q) return true;
    return (
      c.code.toLowerCase().includes(q) ||
      c.partnerEmail.toLowerCase().includes(q) ||
      c.trainerName.toLowerCase().includes(q)
    );
  });

  const handleCopy = async (code: AdminPartnerCode) => {
    try {
      await navigator.clipboard.writeText(code.code);
      setCopiedId(code.id);
      setTimeout(() => setCopiedId((prev) => (prev === code.id ? null : prev)), 1500);
    } catch {
      // Clipboard blocked in non-HTTPS or denied permission
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">Partner Enrollment Codes</h1>
          <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
            Issue 2-tier training verification codes so approved creators can activate onboarding.
          </p>
        </div>
        <button
          type="button"
          onClick={onOpenEnroll}
          className="orbit-btn-primary px-4 text-xs flex items-center gap-1.5 self-start"
        >
          <Plus className="w-4 h-4" />
          <span>Generate Code</span>
        </button>
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No partner codes generated"
          detail="Generate a training verification code for a videographer's email so they can complete onboarding in the Partner app."
          action={
            <button
              type="button"
              onClick={onOpenEnroll}
              className="orbit-btn-primary px-4 text-xs inline-flex items-center gap-1.5"
            >
              <KeyRound className="w-4 h-4" />
              <span>Generate First Code</span>
            </button>
          }
        />
      ) : (
        <div className="orbit-surface overflow-hidden">
          <div className="hidden md:block overflow-x-auto">
            <table className="w-full text-left text-sm">
              <thead style={{ backgroundColor: "var(--color-paper-3)", color: "var(--color-muted)" }}>
                <tr className="text-xs font-semibold border-b" style={{ borderColor: "var(--color-rule)" }}>
                  <th className="px-5 py-3">Verification Code</th>
                  <th className="px-5 py-3">Partner Email</th>
                  <th className="px-5 py-3">Trainer & Date</th>
                  <th className="px-5 py-3">Status</th>
                  <th className="px-5 py-3 text-right">Actions</th>
                </tr>
              </thead>
              <tbody className="divide-y" style={{ borderColor: "var(--color-rule)" }}>
                {filtered.map((code) => (
                  <tr key={code.id}>
                    <td className="px-5 py-3.5">
                      <span className="font-bold tabular-nums tracking-widest text-sm">
                        {code.code}
                      </span>
                    </td>
                    <td className="px-5 py-3.5 text-xs font-medium">{code.partnerEmail}</td>
                    <td className="px-5 py-3.5 text-xs" style={{ color: "var(--color-ink-2)" }}>
                      {code.trainerName} · {new Date(code.trainingDate).toLocaleDateString()}
                    </td>
                    <td className="px-5 py-3.5">
                      <StatusPill status={code.status} />
                    </td>
                    <td className="px-5 py-3.5 text-right">
                      <div className="inline-flex items-center gap-2">
                        <button
                          type="button"
                          onClick={() => handleCopy(code)}
                          className="orbit-btn-secondary px-3 text-xs inline-flex items-center gap-1"
                          style={{ minHeight: "36px" }}
                        >
                          {copiedId === code.id ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
                          <span>{copiedId === code.id ? "Copied" : "Copy"}</span>
                        </button>
                        {code.status === "UNUSED" ? (
                          <button
                            type="button"
                            onClick={() => onRevokeCode(code.id)}
                            className="orbit-btn-secondary px-3 text-xs"
                            style={{ minHeight: "36px", color: "var(--color-error)" }}
                          >
                            Revoke
                          </button>
                        ) : null}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          <div className="md:hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
            {filtered.map((code) => (
              <div key={code.id} className="p-4 space-y-2.5">
                <div className="flex items-center justify-between gap-2">
                  <span className="font-bold tabular-nums tracking-wider">{code.code}</span>
                  <StatusPill status={code.status} />
                </div>
                <p className="text-xs font-medium">{code.partnerEmail}</p>
                <div className="flex items-center gap-2 pt-1">
                  <button
                    type="button"
                    onClick={() => handleCopy(code)}
                    className="orbit-btn-secondary px-3 text-xs inline-flex items-center gap-1"
                    style={{ minHeight: "38px" }}
                  >
                    {copiedId === code.id ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
                    <span>{copiedId === code.id ? "Copied" : "Copy"}</span>
                  </button>
                  {code.status === "UNUSED" ? (
                    <button
                      type="button"
                      onClick={() => onRevokeCode(code.id)}
                      className="orbit-btn-secondary px-3 text-xs"
                      style={{ minHeight: "38px", color: "var(--color-error)" }}
                    >
                      Revoke
                    </button>
                  ) : null}
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}

export function AuditLogsPanel({
  logs,
  searchQuery,
}: {
  logs: AdminAuditLog[];
  searchQuery: string;
}) {
  const q = searchQuery.trim().toLowerCase();
  const filtered = logs.filter((l) => {
    if (!q) return true;
    return (
      l.action.toLowerCase().includes(q) ||
      l.entity.toLowerCase().includes(q) ||
      (l.user?.email || "").toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-5">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Audit Logs</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          Immutable trail of administrative actions, verifications, and payout settlements.
        </p>
      </div>

      {filtered.length === 0 ? (
        <EmptyPanel
          title="No matching audit events"
          detail="Audit records appear whenever partners, codes, or withdrawals are updated."
        />
      ) : (
        <div className="orbit-surface overflow-hidden divide-y" style={{ borderColor: "var(--color-rule)" }}>
          {filtered.map((log) => (
            <div key={log.id} className="p-4 sm:px-5 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
              <div className="min-w-0">
                <div className="flex flex-wrap items-center gap-2">
                  <StatusPill status={log.action} label={log.action} />
                  <span className="text-xs font-semibold">
                    {log.user?.email || "system"}
                  </span>
                </div>
                <p className="text-xs mt-1 truncate" style={{ color: "var(--color-muted)" }}>
                  {log.entity} ({log.entityId || "N/A"})
                </p>
              </div>
              <span className="text-xs tabular-nums shrink-0" style={{ color: "var(--color-muted)" }}>
                {new Date(log.createdAt).toLocaleString()}
              </span>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}

export function SettingsPanel({
  theme,
  onSelectTheme,
  autoSyncSeconds,
  onChangeAutoSync,
  adminEmail,
  onSignOut,
}: {
  theme: OrbitTheme;
  onSelectTheme: (t: OrbitTheme) => void;
  autoSyncSeconds: number;
  onChangeAutoSync: (seconds: number) => void;
  adminEmail: string;
  onSignOut: () => void;
}) {
  const [pingResult, setPingResult] = useState<{
    status: string;
    database?: string;
    latencyMs?: number;
  } | null>(null);
  const [pinging, setPinging] = useState(false);

  const checkBackend = async () => {
    setPinging(true);
    const t0 = performance.now();
    try {
      const res = await fetch(`${getAdminApiBase()}/api/health`);
      const data = await res.json().catch(() => ({}));
      const latencyMs = Math.round(performance.now() - t0);
      setPingResult({
        status: res.ok ? `HTTP ${res.status} OK` : `HTTP ${res.status}`,
        database: data?.database || "unknown",
        latencyMs,
      });
    } catch {
      setPingResult({ status: "Unreachable", database: "error" });
    } finally {
      setPinging(false);
    }
  };

  return (
    <div className="space-y-6 max-w-3xl">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">Console Settings</h1>
        <p className="text-sm mt-1" style={{ color: "var(--color-muted)" }}>
          Choose dark or warm off-white appearance, configure background refresh, and test API connectivity.
        </p>
      </div>

      {/* Theme Appearance */}
      <div className="orbit-surface p-6 space-y-4">
        <h2 className="text-base font-bold">Theme Polarity</h2>
        <p className="text-xs" style={{ color: "var(--color-muted)" }}>
          Switches the entire console cleanly between Obsidian Black (#04061B surfaces) and Warm Off-White (#FCF5E3).
        </p>
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          <button
            type="button"
            onClick={() => onSelectTheme("dark")}
            className="p-4 rounded-xl border text-left flex items-center justify-between transition-colors"
            style={{
              backgroundColor: theme === "dark" ? "var(--color-accent-soft)" : "var(--color-paper)",
              borderColor: theme === "dark" ? "var(--color-accent)" : "var(--color-rule)",
            }}
          >
            <div className="flex items-center gap-3">
              <Moon className="w-4 h-4" />
              <div>
                <p className="text-sm font-semibold">Obsidian Dark</p>
                <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                  Black + Midnight Ink
                </p>
              </div>
            </div>
            {theme === "dark" ? <CheckCircle2 className="w-4 h-4" style={{ color: "var(--color-accent)" }} /> : null}
          </button>

          <button
            type="button"
            onClick={() => onSelectTheme("light")}
            className="p-4 rounded-xl border text-left flex items-center justify-between transition-colors"
            style={{
              backgroundColor: theme === "light" ? "var(--color-accent-soft)" : "var(--color-paper)",
              borderColor: theme === "light" ? "var(--color-accent)" : "var(--color-rule)",
            }}
          >
            <div className="flex items-center gap-3">
              <Sun className="w-4 h-4" />
              <div>
                <p className="text-sm font-semibold">Off-White Light</p>
                <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                  Warm Cream #FCF5E3
                </p>
              </div>
            </div>
            {theme === "light" ? <CheckCircle2 className="w-4 h-4" style={{ color: "var(--color-accent)" }} /> : null}
          </button>
        </div>
      </div>

      {/* Auto-sync & Backend */}
      <div className="orbit-surface p-6 space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
          <div>
            <h2 className="text-base font-bold flex items-center gap-2">
              <Server className="w-4 h-4" style={{ color: "var(--color-accent)" }} />
              <span>Backend API & Health</span>
            </h2>
            <p className="text-xs tabular-nums mt-0.5" style={{ color: "var(--color-muted)" }}>
              {getAdminApiBase()}
            </p>
          </div>
          <button
            type="button"
            onClick={checkBackend}
            disabled={pinging}
            className="orbit-btn-secondary px-4 text-xs"
          >
            {pinging ? "Checking…" : "Test Connection"}
          </button>
        </div>

        {pingResult ? (
          <div className="orbit-surface-inset p-3.5 text-xs flex flex-wrap items-center gap-4 tabular-nums">
            <span>Status: {pingResult.status}</span>
            <span>Database: {pingResult.database}</span>
            {typeof pingResult.latencyMs === "number" ? (
              <span>Latency: {pingResult.latencyMs} ms</span>
            ) : null}
          </div>
        ) : null}

        <div className="pt-4 border-t flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3" style={{ borderColor: "var(--color-rule)" }}>
          <div>
            <p className="text-sm font-semibold">Background Auto-Sync</p>
            <p className="text-xs" style={{ color: "var(--color-muted)" }}>
              Automatically refresh metrics and dispatch items
            </p>
          </div>
          <div className="flex gap-2">
            {[
              { label: "Manual", value: 0 },
              { label: "30s", value: 30 },
              { label: "60s", value: 60 },
            ].map((opt) => (
              <button
                key={opt.value}
                type="button"
                onClick={() => onChangeAutoSync(opt.value)}
                className="px-3.5 rounded-lg text-xs font-semibold border whitespace-nowrap"
                style={{
                  minHeight: "36px",
                  backgroundColor:
                    autoSyncSeconds === opt.value ? "var(--color-accent)" : "var(--color-paper)",
                  color:
                    autoSyncSeconds === opt.value ? "var(--color-accent-ink)" : "var(--color-ink-2)",
                  borderColor:
                    autoSyncSeconds === opt.value ? "transparent" : "var(--color-rule)",
                }}
              >
                {opt.label}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Session & Security */}
      <div className="orbit-surface p-6 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
        <div className="flex items-start gap-3">
          <ShieldAlert className="w-5 h-5 mt-0.5 shrink-0" style={{ color: "var(--color-accent)" }} />
          <div>
            <p className="text-sm font-semibold">Signed in as {adminEmail}</p>
            <p className="text-xs mt-0.5" style={{ color: "var(--color-muted)" }}>
              Access tokens automatically refresh via /api/auth/refresh while this session stays active.
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={onSignOut}
          className="orbit-btn-secondary px-4 text-xs shrink-0"
          style={{ color: "var(--color-error)" }}
        >
          Sign Out
        </button>
      </div>
    </div>
  );
}

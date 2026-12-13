"use client";

import { AlertCircle, CheckCircle2, Clock, Radio, XCircle } from "lucide-react";

type PillTone = "success" | "warning" | "error" | "accent" | "neutral";

function resolveTone(status: string): PillTone {
  const s = (status || "").toUpperCase();
  if (
    ["ACTIVE", "VERIFIED", "DELIVERED", "PAYOUT_COMPLETED", "COMPLETED", "SUCCESS", "USED"].includes(
      s
    )
  ) {
    return "success";
  }
  if (["SUSPENDED", "REJECTED", "CANCELLED", "FAILED", "REVOKED"].includes(s)) {
    return "error";
  }
  if (
    ["EDITING", "EDITOR_ASSIGNED", "EDITOR_AVAILABLE", "SYNCED", "UNUSED", "IN_PROGRESS", "DISPATCHING", "PARTNER_OFFERED", "UPLOADING"].includes(
      s
    )
  ) {
    return "accent";
  }
  if (["PENDING", "REQUESTED", "CREATED", "PAYMENT_PENDING"].includes(s)) {
    return "warning";
  }
  return "neutral";
}

export function StatusPill({
  status,
  label,
}: {
  status: string;
  label?: string;
}) {
  const tone = resolveTone(status);
  const text = label || (status || "UNKNOWN").replace(/_/g, " ");

  const styleMap: Record<PillTone, { bg: string; fg: string; border: string }> = {
    success: {
      bg: "var(--color-success-soft)",
      fg: "var(--color-success)",
      border: "var(--color-rule)",
    },
    warning: {
      bg: "var(--color-warning-soft)",
      fg: "var(--color-warning)",
      border: "var(--color-rule)",
    },
    error: {
      bg: "var(--color-error-soft)",
      fg: "var(--color-error)",
      border: "var(--color-rule)",
    },
    accent: {
      bg: "var(--color-accent-soft)",
      fg: "var(--color-accent)",
      border: "var(--color-rule)",
    },
    neutral: {
      bg: "var(--color-paper-3)",
      fg: "var(--color-ink-2)",
      border: "var(--color-rule)",
    },
  };

  const s = styleMap[tone];

  return (
    <span
      className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-xs font-semibold whitespace-nowrap border"
      style={{ backgroundColor: s.bg, color: s.fg, borderColor: s.border }}
    >
      {tone === "success" && <CheckCircle2 className="w-3.5 h-3.5 shrink-0" />}
      {tone === "error" && <XCircle className="w-3.5 h-3.5 shrink-0" />}
      {tone === "warning" && <Clock className="w-3.5 h-3.5 shrink-0" />}
      {tone === "accent" && <Radio className="w-3.5 h-3.5 shrink-0" />}
      {tone === "neutral" && <AlertCircle className="w-3.5 h-3.5 shrink-0" />}
      <span>{text}</span>
    </span>
  );
}

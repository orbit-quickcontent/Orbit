"use client";

import React, { use, useCallback, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import {
  ArrowLeft,
  CheckCircle2,
  Download,
  ExternalLink,
  FileVideo,
  Info,
  Link as LinkIcon,
  Moon,
  Play,
  Sun,
  UploadCloud,
  X,
} from "lucide-react";
import {
  applyEditorTheme,
  clearEditorSession,
  editorFetch,
  getBookingStageInfo,
  getEditorApiBase,
  getEditorToken,
  getStoredEditorTheme,
  OrbitTheme,
} from "../../../lib/api";

function parseUrlList(val: unknown): string[] {
  if (Array.isArray(val)) return val.filter(Boolean);
  if (typeof val === "string" && val.trim()) {
    try {
      const parsed = JSON.parse(val);
      if (Array.isArray(parsed)) return parsed.filter(Boolean);
    } catch {
      return [val];
    }
    return [val];
  }
  return [];
}

function resolveMediaHref(url: string): string {
  return url.startsWith("http") ? url : `${getEditorApiBase()}${url}`;
}

interface ReelUploadBoxProps {
  dragActive: boolean;
  isUploading: boolean;
  uploadProgress: number;
  reelUrl: string;
  externalUrl: string;
  onExternalUrlChange: (v: string) => void;
  onDrag: (e: React.DragEvent) => void;
  onDrop: (e: React.DragEvent) => void;
  onFileChange: (e: React.ChangeEvent<HTMLInputElement>) => void;
  onUseExternalUrl: () => void;
  onClearReel: () => void;
}

function ReelUploadBox({
  dragActive,
  isUploading,
  uploadProgress,
  reelUrl,
  externalUrl,
  onExternalUrlChange,
  onDrag,
  onDrop,
  onFileChange,
  onUseExternalUrl,
  onClearReel,
}: ReelUploadBoxProps) {
  if (reelUrl) {
    return (
      <div className="orbit-surface-inset p-4 space-y-4">
        <div className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <CheckCircle2 className="w-4 h-4 shrink-0" style={{ color: "var(--color-success)" }} />
            <span className="text-sm font-semibold">Final Cut Attached</span>
          </div>
          <button
            type="button"
            onClick={onClearReel}
            className="text-xs font-semibold"
            style={{ color: "var(--color-error)" }}
          >
            Replace
          </button>
        </div>

        <video
          src={resolveMediaHref(reelUrl)}
          controls
          playsInline
          preload="metadata"
          className="w-full rounded-lg border max-h-64 bg-black"
          style={{ borderColor: "var(--color-rule)" }}
        />

        <div className="flex items-center justify-between gap-2 text-xs">
          <span className="truncate tabular-nums" style={{ color: "var(--color-muted)" }}>
            {reelUrl}
          </span>
          <a
            href={resolveMediaHref(reelUrl)}
            target="_blank"
            rel="noopener noreferrer"
            className="inline-flex items-center gap-1 font-semibold whitespace-nowrap shrink-0"
            style={{ color: "var(--color-accent)" }}
          >
            <span>Open</span>
            <ExternalLink className="w-3 h-3" />
          </a>
        </div>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      <div
        onDragEnter={onDrag}
        onDragOver={onDrag}
        onDragLeave={onDrag}
        onDrop={onDrop}
        className="border-2 border-dashed rounded-xl p-6 text-center transition-colors"
        style={{
          borderColor: dragActive ? "var(--color-accent)" : "var(--color-rule-2)",
          backgroundColor: dragActive ? "var(--color-accent-soft)" : "var(--color-paper)",
        }}
      >
        <input
          type="file"
          id="reel-file-upload"
          className="sr-only"
          accept="video/*"
          onChange={onFileChange}
          disabled={isUploading}
        />

        {isUploading ? (
          <div className="space-y-3">
            <div
              className="w-7 h-7 border-2 rounded-full animate-spin mx-auto"
              style={{
                borderColor: "var(--color-accent)",
                borderTopColor: "transparent",
              }}
            />
            <p className="text-sm font-semibold tabular-nums">Uploading to Cloudflare R2… {uploadProgress}%</p>
            <div
              className="w-full h-1.5 rounded-full overflow-hidden"
              style={{ backgroundColor: "var(--color-paper-3)" }}
            >
              <div
                className="h-full transition-[width] duration-150"
                style={{
                  width: `${uploadProgress}%`,
                  backgroundColor: "var(--color-accent)",
                }}
              />
            </div>
          </div>
        ) : (
          <label htmlFor="reel-file-upload" className="cursor-pointer block space-y-2.5">
            <UploadCloud className="w-8 h-8 mx-auto" style={{ color: "var(--color-accent)" }} />
            <div>
              <p className="text-sm font-semibold">Drop edited MP4 / MOV reel here</p>
              <p className="text-xs mt-0.5" style={{ color: "var(--color-muted)" }}>
                or click to choose a rendered video file
              </p>
            </div>
          </label>
        )}
      </div>

      <div className="space-y-1.5">
        <label
          htmlFor="external-reel-url"
          className="block text-xs font-semibold"
          style={{ color: "var(--color-muted)" }}
        >
          Or paste cloud export URL
        </label>
        <div className="flex gap-2">
          <input
            id="external-reel-url"
            type="url"
            value={externalUrl}
            onChange={(e) => onExternalUrlChange(e.target.value)}
            placeholder="https://cdn.example.com/final-reel.mp4"
            className="orbit-input flex-1 px-3 text-xs"
            style={{ minHeight: "38px" }}
          />
          <button
            type="button"
            onClick={onUseExternalUrl}
            disabled={!externalUrl.trim()}
            className="orbit-btn-secondary px-3 text-xs"
            style={{ minHeight: "38px" }}
          >
            Attach
          </button>
        </div>
      </div>
    </div>
  );
}

export default function BookingStudio({ params }: { params: Promise<{ id: string }> }) {
  const router = useRouter();
  const { id: bookingId } = use(params);

  const [theme, setTheme] = useState<OrbitTheme>("dark");
  const [booking, setBooking] = useState<any>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [isTransitioning, setIsTransitioning] = useState(false);
  const [uploadProgress, setUploadProgress] = useState(0);
  const [isUploading, setIsUploading] = useState(false);
  const [isDelivering, setIsDelivering] = useState(false);
  const [reelUrl, setReelUrl] = useState("");
  const [reelKey, setReelKey] = useState<string | undefined>(undefined);
  const [externalUrl, setExternalUrl] = useState("");
  const [dragActive, setDragActive] = useState(false);
  const [activePreviewUrl, setActivePreviewUrl] = useState<string | null>(null);
  const [notice, setNotice] = useState<{ type: "error" | "success"; text: string } | null>(null);

  const loadBooking = useCallback(async () => {
    setIsLoading(true);
    try {
      const res = await editorFetch(`/api/editor/bookings/${bookingId}`);
      if (res.status === 401 || res.status === 403) {
        clearEditorSession();
        router.push("/");
        return;
      }
      const data = await res.json().catch(() => ({}));
      if (data.booking) {
        const b = {
          ...data.booking,
          footageUrls: parseUrlList(data.booking.footageUrls),
          proxyFootageUrls: parseUrlList(
            data.booking.proxyFootageUrl || data.booking.proxyFootageUrls
          ),
        };
        setBooking(b);
        if (b.reelUrl) setReelUrl(b.reelUrl);
      } else {
        setBooking(null);
      }
    } catch {
      setNotice({ type: "error", text: "Unable to load project details." });
    } finally {
      setIsLoading(false);
    }
  }, [bookingId, router]);

  useEffect(() => {
    setTheme(getStoredEditorTheme());
    const savedId = localStorage.getItem("orbit_editor_id");
    if (!savedId) {
      router.push("/");
      return;
    }
    loadBooking();
  }, [router, loadBooking]);

  const handleToggleTheme = () => {
    const next: OrbitTheme = theme === "dark" ? "light" : "dark";
    setTheme(next);
    applyEditorTheme(next);
  };

  const handleDrag = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setDragActive(e.type === "dragenter" || e.type === "dragover");
  };

  const uploadFile = (file: File) => {
    setIsUploading(true);
    setUploadProgress(0);
    setNotice(null);

    const safeName = file.name.replace(/[^a-zA-Z0-9._-]/g, "_");
    const storageKey = `reels/${bookingId}_${Date.now()}_${safeName}`;
    const uploadUrl = `${getEditorApiBase()}/api/upload/direct?key=${encodeURIComponent(storageKey)}`;

    const xhr = new XMLHttpRequest();
    xhr.open("PUT", uploadUrl);
    xhr.setRequestHeader("Content-Type", file.type || "video/mp4");
    const token = getEditorToken();
    if (token) {
      xhr.setRequestHeader("Authorization", `Bearer ${token}`);
    }

    xhr.upload.onprogress = (event) => {
      if (event.lengthComputable) {
        setUploadProgress(Math.round((event.loaded / event.total) * 100));
      }
    };

    xhr.onload = () => {
      if (xhr.status >= 200 && xhr.status < 300) {
        let parsed: any = {};
        try {
          parsed = JSON.parse(xhr.responseText || "{}");
        } catch {
          // Non-JSON upload response
        }
        const uploadedUrl = parsed.url || `/upload/${storageKey}`;
        setUploadProgress(100);
        setReelUrl(uploadedUrl);
        setReelKey(parsed.key || storageKey);
        setIsUploading(false);
        setNotice({
          type: "success",
          text:
            parsed.provider === "r2"
              ? "Video uploaded to Cloudflare R2 and ready to deliver."
              : "Video uploaded and ready to deliver.",
        });
      } else {
        setNotice({ type: "error", text: `Upload failed (HTTP ${xhr.status}). Try again.` });
        setIsUploading(false);
        setUploadProgress(0);
      }
    };

    xhr.onerror = () => {
      setNotice({ type: "error", text: "Network error during upload. Try again." });
      setIsUploading(false);
      setUploadProgress(0);
    };

    xhr.send(file);
  };

  const handleDrop = (e: React.DragEvent) => {
    e.preventDefault();
    e.stopPropagation();
    setDragActive(false);
    if (e.dataTransfer.files?.[0]) {
      uploadFile(e.dataTransfer.files[0]);
    }
  };

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files?.[0]) {
      uploadFile(e.target.files[0]);
    }
  };

  const handleStartEditing = async () => {
    setIsTransitioning(true);
    setNotice(null);
    try {
      const currentStatus = (booking?.status || "").toUpperCase();
      if (currentStatus === "EDITOR_AVAILABLE" || currentStatus === "SYNCED") {
        const claimRes = await editorFetch(`/api/editor/bookings/${bookingId}`, {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            editorId: localStorage.getItem("orbit_editor_id") || "editor_1",
          }),
        });
        if (!claimRes.ok) {
          const err = await claimRes.json().catch(() => ({}));
          setNotice({ type: "error", text: err?.error || "Unable to claim project." });
          return;
        }
      }

      const patchRes = await editorFetch(`/api/bookings/${bookingId}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ status: "EDITING" }),
      });
      if (!patchRes.ok) {
        const err = await patchRes.json().catch(() => ({}));
        setNotice({ type: "error", text: err?.error || "Failed to move project to EDITING." });
        return;
      }

      await loadBooking();
      setNotice({ type: "success", text: "Project moved to active Editing stage." });
    } catch {
      setNotice({ type: "error", text: "Network error starting assignment." });
    } finally {
      setIsTransitioning(false);
    }
  };

  const handleDeliver = async () => {
    if (!reelUrl || isDelivering) return;
    setIsDelivering(true);
    setNotice(null);

    try {
      const res = await editorFetch("/api/editor/deliver", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          bookingId: booking.id,
          reelUrl,
          ...(reelKey ? { reelKey } : {}),
        }),
      });
      const data = await res.json().catch(() => ({}));
      if (res.ok && data.success) {
        setNotice({ type: "success", text: "Final reel delivered to client. Returning to queue…" });
        setTimeout(() => router.push("/dashboard"), 900);
      } else {
        setNotice({ type: "error", text: data?.error || "Delivery failed." });
        setIsDelivering(false);
      }
    } catch {
      setNotice({ type: "error", text: "Network error delivering final reel." });
      setIsDelivering(false);
    }
  };

  if (isLoading) {
    return (
      <div
        className="min-h-dvh flex items-center justify-center"
        style={{ backgroundColor: "var(--color-paper)", color: "var(--color-muted)" }}
      >
        <div className="flex items-center gap-3 text-sm font-medium">
          <span
            className="w-5 h-5 border-2 rounded-full animate-spin"
            style={{
              borderColor: "var(--color-accent)",
              borderTopColor: "transparent",
            }}
          />
          <span>Opening Assembly Studio…</span>
        </div>
      </div>
    );
  }

  if (!booking) {
    return (
      <div
        className="min-h-dvh flex flex-col items-center justify-center p-6 text-center space-y-4"
        style={{ backgroundColor: "var(--color-paper)", color: "var(--color-ink)" }}
      >
        <p className="text-base font-semibold" style={{ color: "var(--color-error)" }}>
          Project not found or access denied.
        </p>
        <button
          type="button"
          onClick={() => router.push("/dashboard")}
          className="orbit-btn-secondary px-4 text-xs"
        >
          Back to Workspace
        </button>
      </div>
    );
  }

  const stageInfo = getBookingStageInfo(booking.status);
  const proxyClips: string[] = Array.isArray(booking.proxyFootageUrls) ? booking.proxyFootageUrls : [];
  const rawClips: string[] = Array.isArray(booking.footageUrls) ? booking.footageUrls : [];
  const noFootage = proxyClips.length === 0 && rawClips.length === 0;

  const steps = [
    { key: "SYNCED", label: "Synced" },
    { key: "ASSIGNED", label: "Assigned" },
    { key: "EDITING", label: "Editing" },
    { key: "DELIVERED", label: "Delivered" },
  ];
  const activeStepIndex = stageInfo.isCompleted
    ? 3
    : (booking.status || "").toUpperCase() === "EDITING" || (booking.status || "").toUpperCase() === "QUALITY_CHECK"
      ? 2
      : (booking.status || "").toUpperCase() === "EDITOR_ASSIGNED"
        ? 1
        : 0;

  return (
    <div
      className="min-h-dvh flex flex-col"
      style={{ backgroundColor: "var(--color-paper)", color: "var(--color-ink)" }}
    >
      <header
        className="border-b sticky top-0 z-30"
        style={{
          backgroundColor: "var(--color-paper-2)",
          borderColor: "var(--color-rule)",
        }}
      >
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3 min-w-0">
            <button
              type="button"
              onClick={() => router.push("/dashboard")}
              aria-label="Back to Editor Dashboard"
              className="w-10 h-10 rounded-lg border flex items-center justify-center shrink-0"
              style={{
                backgroundColor: "var(--color-paper)",
                borderColor: "var(--color-rule)",
              }}
            >
              <ArrowLeft className="w-4 h-4" />
            </button>
            <div className="min-w-0">
              <div className="flex items-center gap-2.5 flex-wrap">
                <h1 className="text-base sm:text-lg font-bold truncate">
                  {booking.packageName || "Assembly Studio"}
                </h1>
                <span
                  className="text-xs px-2.5 py-0.5 rounded-full font-semibold whitespace-nowrap border"
                  style={{
                    backgroundColor: "var(--color-accent-soft)",
                    color: "var(--color-accent)",
                    borderColor: "var(--color-rule)",
                  }}
                >
                  {stageInfo.label}
                </span>
              </div>
              <p className="text-xs tabular-nums truncate" style={{ color: "var(--color-muted)" }}>
                Booking #{booking.id}
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={handleToggleTheme}
            aria-label={`Switch to ${theme === "dark" ? "off-white light" : "black dark"} theme`}
            className="w-10 h-10 rounded-lg border flex items-center justify-center shrink-0"
            style={{
              backgroundColor: "var(--color-paper)",
              borderColor: "var(--color-rule)",
            }}
          >
            {theme === "dark" ? <Sun className="w-4 h-4" /> : <Moon className="w-4 h-4" />}
          </button>
        </div>
      </header>

      <main className="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-6 sm:py-8 space-y-6">
        {notice ? (
          <div
            role="status"
            className="orbit-surface p-3.5 flex items-center justify-between gap-3 text-xs sm:text-sm"
            style={{
              borderColor: notice.type === "error" ? "var(--color-error)" : "var(--color-success)",
              color: notice.type === "error" ? "var(--color-error)" : "var(--color-success)",
            }}
          >
            <span>{notice.text}</span>
            <button
              type="button"
              onClick={() => setNotice(null)}
              aria-label="Dismiss notification"
              className="w-7 h-7 flex items-center justify-center rounded"
            >
              <X className="w-4 h-4" />
            </button>
          </div>
        ) : null}

        {/* Pipeline Stepper */}
        <section className="orbit-surface p-4 grid grid-cols-2 sm:grid-cols-4 gap-3">
          {steps.map((st, idx) => {
            const reached = idx <= activeStepIndex;
            const current = idx === activeStepIndex;
            return (
              <div
                key={st.key}
                className="p-2.5 rounded-lg border flex items-center gap-2.5"
                style={{
                  backgroundColor: current ? "var(--color-accent-soft)" : "var(--color-paper)",
                  borderColor: current ? "var(--color-accent)" : "var(--color-rule)",
                }}
              >
                <span
                  className="w-6 h-6 rounded-full text-xs font-bold flex items-center justify-center shrink-0 tabular-nums"
                  style={{
                    backgroundColor: reached ? "var(--color-accent)" : "var(--color-paper-3)",
                    color: reached ? "var(--color-accent-ink)" : "var(--color-muted)",
                  }}
                >
                  {idx + 1}
                </span>
                <span className="text-xs font-semibold truncate">{st.label}</span>
              </div>
            );
          })}
        </section>

        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">
          {/* Left: Brief + Footage */}
          <div className="lg:col-span-7 space-y-6 min-w-0">
            <section className="orbit-surface p-5 sm:p-6 space-y-5">
              <h2 className="text-base font-bold flex items-center gap-2">
                <Info className="w-4 h-4" style={{ color: "var(--color-accent)" }} />
                <span>Briefing & Brand Guidelines</span>
              </h2>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div className="orbit-surface-inset p-3.5">
                  <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                    Package Tier
                  </span>
                  <span className="text-sm font-semibold mt-0.5 block">
                    {booking.packageName || "Orbit Shoot"}
                  </span>
                </div>

                <div className="orbit-surface-inset p-3.5">
                  <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                    Target Turnaround
                  </span>
                  <span className="text-sm font-semibold mt-0.5 block" style={{ color: "var(--color-accent)" }}>
                    {booking.package?.deliveryTime || "60–120 mins"}
                  </span>
                </div>

                <div className="orbit-surface-inset p-3.5">
                  <span className="text-xs block" style={{ color: "var(--color-muted)" }}>
                    Client
                  </span>
                  <span className="text-sm font-semibold mt-0.5 block truncate">
                    {booking.client?.name || "Client"}
                  </span>
                </div>
              </div>

              <div className="orbit-surface-inset p-4 space-y-3">
                <p className="text-xs font-semibold" style={{ color: "var(--color-ink-2)" }}>
                  Brand DNA
                </p>
                <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 text-xs">
                  <div>
                    <span className="block mb-1" style={{ color: "var(--color-muted)" }}>
                      Brand Accent
                    </span>
                    <div className="flex items-center gap-2">
                      <span
                        className="w-4 h-4 rounded border shrink-0"
                        style={{
                          backgroundColor: booking.client?.brandColor || "var(--color-accent)",
                          borderColor: "var(--color-rule-2)",
                        }}
                      />
                      <span className="tabular-nums font-medium">
                        {booking.client?.brandColor || "Orbit Orange"}
                      </span>
                    </div>
                  </div>

                  <div>
                    <span className="block mb-1" style={{ color: "var(--color-muted)" }}>
                      Typography
                    </span>
                    <span className="font-semibold">
                      {booking.client?.brandFont || "Plus Jakarta Sans"}
                    </span>
                  </div>

                  <div>
                    <span className="block mb-1" style={{ color: "var(--color-muted)" }}>
                      Logo Asset
                    </span>
                    {booking.client?.brandLogo ? (
                      <a
                        href={booking.client.brandLogo}
                        target="_blank"
                        rel="noopener noreferrer"
                        className="inline-flex items-center gap-1 font-semibold"
                        style={{ color: "var(--color-accent)" }}
                      >
                        <LinkIcon className="w-3.5 h-3.5" />
                        <span>Download Logo</span>
                      </a>
                    ) : (
                      <span style={{ color: "var(--color-muted)" }}>Not supplied</span>
                    )}
                  </div>
                </div>
              </div>

              <div>
                <p className="text-xs font-semibold mb-1.5" style={{ color: "var(--color-ink-2)" }}>
                  Editing Instructions
                </p>
                <div className="orbit-surface-inset p-4 text-sm leading-relaxed" style={{ color: "var(--color-ink)" }}>
                  {booking.client?.editorRequirements ||
                    booking.notes ||
                    "No special editing notes supplied. Deliver clean vertical 9:16 cuts with balanced colour and audio sync."}
                </div>
              </div>
            </section>

            {/* Footage Clips */}
            <section className="orbit-surface p-5 sm:p-6 space-y-4">
              <div>
                <h2 className="text-base font-bold flex items-center gap-2">
                  <FileVideo className="w-4 h-4" style={{ color: "var(--color-accent)" }} />
                  <span>Synced Source Footage</span>
                </h2>
                <p className="text-xs mt-1" style={{ color: "var(--color-muted)" }}>
                  Preview lightweight proxies directly in browser or download uncompressed 4K source files.
                </p>
              </div>

              {activePreviewUrl ? (
                <div className="orbit-surface-inset p-3 space-y-2">
                  <div className="flex items-center justify-between text-xs">
                    <span className="font-semibold truncate">Source Preview Player</span>
                    <button
                      type="button"
                      onClick={() => setActivePreviewUrl(null)}
                      className="font-semibold"
                      style={{ color: "var(--color-muted)" }}
                    >
                      Close
                    </button>
                  </div>
                  <video
                    src={resolveMediaHref(activePreviewUrl)}
                    controls
                    playsInline
                    preload="metadata"
                    className="w-full rounded-lg border max-h-80 bg-black"
                    style={{ borderColor: "var(--color-rule)" }}
                  />
                </div>
              ) : null}

              {noFootage ? (
                <div
                  className="orbit-surface-inset p-8 text-center text-xs"
                  style={{ color: "var(--color-muted)" }}
                >
                  No footage uploaded yet. Clips will appear automatically after the videographer finalizes sync.
                </div>
              ) : (
                <div className="space-y-4">
                  {proxyClips.length > 0 ? (
                    <div className="space-y-2">
                      <h3 className="text-xs font-bold" style={{ color: "var(--color-accent)" }}>
                        Proxy Clips ({proxyClips.length})
                      </h3>
                      {proxyClips.map((url, idx) => {
                        const filename = url.split("/").pop()?.split("?")[0] || `proxy_clip_${idx + 1}.mp4`;
                        return (
                          <div
                            key={`proxy-${idx}`}
                            className="orbit-surface-inset p-3 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2.5"
                          >
                            <div className="flex items-center gap-2.5 min-w-0">
                              <FileVideo className="w-4 h-4 shrink-0" style={{ color: "var(--color-accent)" }} />
                              <span className="text-xs sm:text-sm font-medium truncate">{filename}</span>
                            </div>
                            <div className="flex items-center gap-2 shrink-0">
                              <button
                                type="button"
                                onClick={() => setActivePreviewUrl(url)}
                                className="orbit-btn-secondary px-2.5 text-xs flex items-center gap-1"
                                style={{ minHeight: "34px" }}
                              >
                                <Play className="w-3 h-3" />
                                <span>Preview</span>
                              </button>
                              <a
                                href={resolveMediaHref(url)}
                                download
                                target="_blank"
                                rel="noopener noreferrer"
                                className="orbit-btn-secondary px-2.5 text-xs flex items-center gap-1"
                                style={{ minHeight: "34px" }}
                              >
                                <Download className="w-3 h-3" />
                                <span>Download</span>
                              </a>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  ) : null}

                  {rawClips.length > 0 ? (
                    <div className="space-y-2">
                      <h3 className="text-xs font-bold" style={{ color: "var(--color-ink-2)" }}>
                        4K Master Clips ({rawClips.length})
                      </h3>
                      {rawClips.map((url, idx) => {
                        const filename = url.split("/").pop()?.split("?")[0] || `master_clip_${idx + 1}.mov`;
                        return (
                          <div
                            key={`raw-${idx}`}
                            className="orbit-surface-inset p-3 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2.5"
                          >
                            <div className="flex items-center gap-2.5 min-w-0">
                              <FileVideo className="w-4 h-4 shrink-0" />
                              <span className="text-xs sm:text-sm font-medium truncate">{filename}</span>
                            </div>
                            <div className="flex items-center gap-2 shrink-0">
                              <button
                                type="button"
                                onClick={() => setActivePreviewUrl(url)}
                                className="orbit-btn-secondary px-2.5 text-xs flex items-center gap-1"
                                style={{ minHeight: "34px" }}
                              >
                                <Play className="w-3 h-3" />
                                <span>Preview</span>
                              </button>
                              <a
                                href={resolveMediaHref(url)}
                                download
                                target="_blank"
                                rel="noopener noreferrer"
                                className="orbit-btn-secondary px-2.5 text-xs flex items-center gap-1"
                                style={{ minHeight: "34px" }}
                              >
                                <Download className="w-3 h-3" />
                                <span>Download 4K</span>
                              </a>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  ) : null}
                </div>
              )}
            </section>
          </div>

          {/* Right: Delivery Workbench */}
          <aside className="lg:col-span-5 space-y-6 min-w-0">
            <div className="orbit-surface p-5 sm:p-6 space-y-5">
              <h2 className="text-base font-bold flex items-center gap-2">
                <UploadCloud className="w-4 h-4" style={{ color: "var(--color-accent)" }} />
                <span>Deliver Final Edit</span>
              </h2>

              {stageInfo.isNeedsClaimOrStart ? (
                <div className="orbit-surface-inset p-5 space-y-4 text-center">
                  <p className="text-sm" style={{ color: "var(--color-ink-2)" }}>
                    Move this shoot into active Editing to unlock final reel upload and delivery.
                  </p>
                  <button
                    type="button"
                    onClick={handleStartEditing}
                    disabled={isTransitioning}
                    className="orbit-btn-primary w-full px-4 text-sm"
                  >
                    {isTransitioning ? "Starting…" : stageInfo.ctaLabel}
                  </button>
                </div>
              ) : (
                <>
                  <ReelUploadBox
                    dragActive={dragActive}
                    isUploading={isUploading}
                    uploadProgress={uploadProgress}
                    reelUrl={reelUrl}
                    externalUrl={externalUrl}
                    onExternalUrlChange={setExternalUrl}
                    onDrag={handleDrag}
                    onDrop={handleDrop}
                    onFileChange={handleFileChange}
                    onUseExternalUrl={() => {
                      if (!externalUrl.trim()) return;
                      setReelUrl(externalUrl.trim());
                      setReelKey(undefined);
                      setExternalUrl("");
                    }}
                    onClearReel={() => {
                      setReelUrl("");
                      setReelKey(undefined);
                    }}
                  />

                  <button
                    type="button"
                    onClick={handleDeliver}
                    disabled={!reelUrl || isUploading || isDelivering}
                    className="orbit-btn-primary w-full px-4 text-sm flex items-center justify-center gap-2"
                  >
                    {isDelivering ? (
                      <>
                        <span
                          className="w-4 h-4 border-2 rounded-full animate-spin"
                          style={{
                            borderColor: "var(--color-accent-ink)",
                            borderTopColor: "transparent",
                          }}
                        />
                        <span>Delivering to Client…</span>
                      </>
                    ) : stageInfo.isCompleted ? (
                      <span>Update Delivered Reel</span>
                    ) : (
                      <span>Send Final Cut to Client</span>
                    )}
                  </button>
                </>
              )}
            </div>
          </aside>
        </div>
      </main>
    </div>
  );
}

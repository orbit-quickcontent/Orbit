"use client";

import React, { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { ArrowRight, Clapperboard, Eye, EyeOff, Moon, Sun } from "lucide-react";
import {
  applyEditorTheme,
  getEditorApiBase,
  getStoredEditorTheme,
  OrbitTheme,
  saveEditorSession,
} from "../lib/api";

export default function EditorLogin() {
  const router = useRouter();
  const [theme, setTheme] = useState<OrbitTheme>("dark");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState("");
  const [health, setHealth] = useState<{ status: "checking" | "online" | "offline"; db: string }>({
    status: "checking",
    db: "Checking...",
  });

  useEffect(() => {
    setTheme(getStoredEditorTheme());
    let active = true;
    fetch(`${getEditorApiBase()}/api/health`)
      .then(async (res) => {
        const data = await res.json().catch(() => ({}));
        if (!active) return;
        setHealth({
          status: res.ok ? "online" : "offline",
          db: data?.database || (res.ok ? "connected" : "unreachable"),
        });
      })
      .catch(() => {
        if (!active) return;
        setHealth({ status: "offline", db: "unreachable" });
      });
    return () => {
      active = false;
    };
  }, []);

  const handleToggleTheme = () => {
    const next: OrbitTheme = theme === "dark" ? "light" : "dark";
    setTheme(next);
    applyEditorTheme(next);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const trimmedEmail = email.trim();
    if (!trimmedEmail || !password) {
      setError("Enter both your editor email and password.");
      return;
    }

    setError("");
    setIsLoading(true);
    try {
      const res = await fetch(`${getEditorApiBase()}/api/auth/login`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          email: trimmedEmail,
          password,
          role: "EDITOR",
        }),
      });

      const data = await res.json().catch(() => ({}));
      if (!res.ok) {
        setError(
          data?.error ||
            "Invalid credentials. Verify your editor email and password."
        );
        return;
      }

      const token = data?.accessToken;
      if (!token) {
        setError("Authentication succeeded but no access token was returned.");
        return;
      }

      const editorId = data?.editor?.id || data?.user?.id || "editor_1";
      const displayName =
        data?.user?.name ||
        data?.editor?.displayName ||
        trimmedEmail.split("@")[0] ||
        "Orbit Editor";

      saveEditorSession({
        accessToken: token,
        refreshToken: data?.refreshToken,
        editorId,
        displayName,
        email: data?.user?.email || trimmedEmail,
      });

      router.push("/dashboard");
    } catch {
      setError(
        "Unable to reach the ORBIT backend API. Wait a moment for the server to wake and retry."
      );
    } finally {
      setIsLoading(false);
    }
  };

  return (
    <div
      className="min-h-dvh flex flex-col"
      style={{ backgroundColor: "var(--color-paper)", color: "var(--color-ink)" }}
    >
      <header
        className="w-full border-b px-5 sm:px-8 h-16 flex items-center justify-between"
        style={{
          borderColor: "var(--color-rule)",
          backgroundColor: "var(--color-paper-2)",
        }}
      >
        <div className="flex items-center gap-3 min-w-0">
          <img
            src="/orbit-logo.png"
            alt="ORBIT logo"
            className="w-9 h-9 rounded-lg object-contain shrink-0"
          />
          <div className="min-w-0">
            <span className="font-bold tracking-tight text-base block leading-none">
              ORBIT
            </span>
            <span
              className="text-xs block mt-0.5 truncate"
              style={{ color: "var(--color-muted)" }}
            >
              Editor Studio
            </span>
          </div>
        </div>

        <button
          type="button"
          onClick={handleToggleTheme}
          aria-label={`Switch to ${theme === "dark" ? "off-white light" : "black dark"} theme`}
          className="orbit-btn-secondary px-3.5 text-xs flex items-center gap-2"
        >
          {theme === "dark" ? <Sun className="w-4 h-4" /> : <Moon className="w-4 h-4" />}
          <span>{theme === "dark" ? "Off-White" : "Obsidian"}</span>
        </button>
      </header>

      <main className="flex-1 max-w-6xl w-full mx-auto px-5 sm:px-8 py-10 lg:py-16 grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-14 items-center">
        <section className="lg:col-span-6 space-y-6 min-w-0">
          <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full text-xs font-medium orbit-surface-inset">
            <span
              className="w-2 h-2 rounded-full shrink-0"
              style={{
                backgroundColor:
                  health.status === "online"
                    ? "var(--color-success)"
                    : health.status === "checking"
                    ? "var(--color-warning)"
                    : "var(--color-error)",
              }}
            />
            <span className="tabular-nums">
              API {health.status === "online" ? "connected" : health.status} · DB {health.db}
            </span>
          </div>

          <h1
            className="font-bold tracking-tight leading-[1.08]"
            style={{ fontSize: "var(--text-display)", color: "var(--color-ink)" }}
          >
            Claim raw shoot reels, review brand guidelines, and ship final cuts.
          </h1>

          <p
            className="text-base leading-relaxed max-w-[54ch]"
            style={{ color: "var(--color-ink-2)" }}
          >
            Your workspace syncs proxy footage previews, uncompressed 4K source downloads,
            and direct Cloudflare R2 delivery back to the client.
          </p>

          <dl className="grid grid-cols-1 sm:grid-cols-2 gap-4 pt-2">
            <div className="orbit-surface p-4 space-y-1">
              <dt className="text-xs font-medium" style={{ color: "var(--color-muted)" }}>
                Footage Ingest
              </dt>
              <dd className="text-sm font-semibold" style={{ color: "var(--color-ink)" }}>
                Instant proxy previews & 4K master downloads
              </dd>
            </div>
            <div className="orbit-surface p-4 space-y-1">
              <dt className="text-xs font-medium" style={{ color: "var(--color-muted)" }}>
                Final Delivery
              </dt>
              <dd className="text-sm font-semibold" style={{ color: "var(--color-ink)" }}>
                Upload edits to Cloudflare R2 and notify client
              </dd>
            </div>
          </dl>
        </section>

        <section className="lg:col-span-6 w-full max-w-md lg:ml-auto min-w-0">
          <div className="orbit-surface p-6 sm:p-8 shadow-sm">
            <div className="flex items-center gap-2.5 mb-2">
              <Clapperboard className="w-5 h-5 shrink-0" style={{ color: "var(--color-accent)" }} />
              <h2 className="text-xl font-bold tracking-tight">Sign In to Workspace</h2>
            </div>
            <p className="text-sm mb-6" style={{ color: "var(--color-muted)" }}>
              Authorized Orbit editors only. Enter your studio credentials below.
            </p>

            <form onSubmit={handleSubmit} className="space-y-4" noValidate>
              <div>
                <label
                  htmlFor="editor-email"
                  className="block text-xs font-semibold mb-1.5"
                  style={{ color: "var(--color-ink-2)" }}
                >
                  Email Address
                </label>
                <input
                  id="editor-email"
                  type="email"
                  autoComplete="email"
                  required
                  aria-required="true"
                  aria-invalid={Boolean(error)}
                  value={email}
                  onChange={(e) => {
                    setEmail(e.target.value);
                    if (error) setError("");
                  }}
                  placeholder="editor@orbit-platform.com"
                  className="orbit-input w-full px-3.5 text-sm"
                />
              </div>

              <div>
                <label
                  htmlFor="editor-password"
                  className="block text-xs font-semibold mb-1.5"
                  style={{ color: "var(--color-ink-2)" }}
                >
                  Password
                </label>
                <div className="relative">
                  <input
                    id="editor-password"
                    type={showPassword ? "text" : "password"}
                    autoComplete="current-password"
                    required
                    aria-required="true"
                    aria-invalid={Boolean(error)}
                    value={password}
                    onChange={(e) => {
                      setPassword(e.target.value);
                      if (error) setError("");
                    }}
                    placeholder="Enter editor password"
                    className="orbit-input w-full pl-3.5 pr-11 text-sm"
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((prev) => !prev)}
                    aria-label={showPassword ? "Hide password" : "Show password"}
                    className="absolute right-1.5 top-1/2 -translate-y-1/2 w-9 h-9 rounded-lg flex items-center justify-center"
                    style={{ color: "var(--color-muted)" }}
                  >
                    {showPassword ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
                  </button>
                </div>
              </div>

              <div className="min-h-[1.25rem]" role="status" aria-live="polite">
                {error ? (
                  <p className="text-xs font-medium" style={{ color: "var(--color-error)" }}>
                    {error}
                  </p>
                ) : (
                  <p className="text-xs" style={{ color: "var(--color-muted)" }}>
                    Session refreshes automatically during editing sessions.
                  </p>
                )}
              </div>

              <button
                type="submit"
                disabled={isLoading}
                className="orbit-btn-primary w-full px-5 text-sm flex items-center justify-center gap-2"
              >
                {isLoading ? (
                  <>
                    <span
                      className="w-4 h-4 border-2 rounded-full animate-spin"
                      style={{
                        borderColor: "var(--color-accent-ink)",
                        borderTopColor: "transparent",
                      }}
                    />
                    <span>Signing In…</span>
                  </>
                ) : (
                  <>
                    <span>Access Workspace</span>
                    <ArrowRight className="w-4 h-4" />
                  </>
                )}
              </button>
            </form>
          </div>
        </section>
      </main>
    </div>
  );
}

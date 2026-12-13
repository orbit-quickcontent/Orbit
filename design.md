# Design — ORBIT Web Platform (`dashboard-web-app` & `editor-web-app`)

A locked design system for the ORBIT Admin Command Center and ORBIT Editor Studio. Both portals share exact typography, dual-theme OKLCH colour tokens, spacing rhythm, and interaction states.

## Genre
`modern-minimal` (tactile precision ops workbench, dark obsidian + warm off-white polarity with restrained Orbit Signal Orange accent)

## Macrostructure family
- Auth entry views (`dashboard-web-app` login & `editor-web-app` `/`): **Split Studio** — asymmetric left operations brief + live backend health status paired with a focused single-column authentication card on the right.
- Admin Dashboard (`dashboard-web-app` authenticated): **Workbench** — `N3` structured left rail (collapsing cleanly into a mobile slide-over navigation sheet at `< 768 px`) + KPI instrumentation strip + live filterable data tables/cards.
- Editor Studio (`editor-web-app` `/dashboard` & `/bookings/[id]`): **Workbench** — `N5` compact utility header + filterable active/pool assignment grid + 2-column Assembly Studio with HTML5 video player, Cloudflare R2 upload, and status timeline.

## Theme (Dual Polarity — OKLCH)

### Light Mode (Off-White `#FCF5E3` base)
- `--color-paper`: `oklch(96.8% 0.024 90)` *(warm cream off-white)*
- `--color-paper-2`: `oklch(98.5% 0.015 90)` *(elevated card surface)*
- `--color-paper-3`: `oklch(92.8% 0.025 88)` *(recessed header/inset surface)*
- `--color-ink`: `oklch(15.5% 0.032 260)` *(midnight ink primary text)*
- `--color-ink-2`: `oklch(38% 0.025 258)` *(secondary label text)*
- `--color-muted`: `oklch(47% 0.020 80)` *(caption & metadata)*
- `--color-rule`: `oklch(86.5% 0.020 86)` *(1px hairline divider)*
- `--color-accent`: `oklch(69.5% 0.195 45)` *(Orbit Orange `#FF7100` — <= 5% footprint)*
- `--color-accent-ink`: `oklch(15.5% 0.032 260)` *(dark midnight ink on orange fills for WCAG >= 4.5:1 contrast)*
- `--color-focus`: `oklch(62% 0.21 45)`

### Dark Mode (Obsidian Black + Midnight Ink `#04061B` elevation)
- `--color-paper`: `oklch(11.5% 0.008 45)` *(warm obsidian base, never flat un-tinted #000)*
- `--color-paper-2`: `oklch(14.5% 0.024 258)` *(elevated midnight ink card)*
- `--color-paper-3`: `oklch(19.5% 0.030 245)` *(recessed header/inset surface)*
- `--color-ink`: `oklch(96.5% 0.024 90)` *(warm off-white text)*
- `--color-ink-2`: `oklch(79% 0.018 85)` *(secondary text)*
- `--color-muted`: `oklch(67% 0.016 80)` *(caption & metadata)*
- `--color-rule`: `oklch(25.5% 0.024 240)` *(1px hairline divider)*
- `--color-accent`: `oklch(72.5% 0.188 46)` *(Orbit Orange `#FF7100` adjusted for dark surfaces)*
- `--color-accent-ink`: `oklch(13% 0.025 260)` *(dark ink on orange fills)*
- `--color-focus`: `oklch(74% 0.20 46)`

## Typography
- Display: `Plus Jakarta Sans`, weight `600` / `700`, `font-style: normal` (roman headings only — italic headers prohibited).
- Body: `Geist`, weight `400` / `500` / `600` (`400` body in dark mode avoids halation).
- Mono / Outlier (`<= 2` roles: booking IDs & tabular figures): `Geist Mono` with `font-variant-numeric: tabular-nums`.
- Hero scale: `clamp(1.75rem, 2.5vw + 1rem, 2.75rem)`.

## Spacing & Geometry
- 4-point token scale: `--space-2xs` (`8px`), `--space-xs` (`12px`), `--space-sm` (`16px`), `--space-md` (`24px`), `--space-lg` (`32px`), `--space-xl` (`48px`).
- Radii: `--radius-card: 16px`, `--radius-input: 10px`, `--radius-pill: 9999px`.
- Touch targets: `44px` minimum height on all form controls and buttons.

## Motion & Microinteractions
- Easings: `--ease-out: cubic-bezier(0.16, 1, 0.3, 1)`, `--ease-in: cubic-bezier(0.7, 0, 0.84, 0)`.
- `transform` / `opacity` transitions only (`180ms` hover/press; `0ms` focus ring).
- Zero `animate-pulse` decorative noise, zero neon glow box-shadows, zero multi-stop gradients, zero emojis as UI icons.
- `@media (prefers-reduced-motion: reduce)` collapses transitions to `0.01ms`.

## CTA Voice
- Primary CTA: Solid `--color-accent` fill with `--color-accent-ink` bold text, single-line `whitespace-nowrap`.
- Secondary CTA: Hairline `1px solid var(--color-rule-2)` outline on `var(--color-paper-2)` fill.

## What Pages MUST Share
- Exact Orbit brand mark (`/orbit-logo.png`) + wordmark voice (`ORBIT`).
- `var(--color-accent)` placement capped strictly to primary CTAs, active indicators, and `:focus-visible`.
- Identical Light/Dark theme persistence (`localStorage` key `orbit_theme`) switching the full token palette without mixed-theme surfaces.
- Unified empty, loading skeleton, error retry, and inline toast states.

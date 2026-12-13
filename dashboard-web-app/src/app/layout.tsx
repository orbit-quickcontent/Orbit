/**
 * ⚪ APP ENTRY | Root Layout
 * 
 * Root HTML layout with Geist fonts, dark mode, and Sonner toast provider.
 * Sets up global styles, metadata, and favicon.
 * 
 * Used by: Next.js App Router (automatic)
 * Category: App Entry
 */

import type { Metadata, Viewport } from "next";
import { Geist, Geist_Mono, Plus_Jakarta_Sans } from "next/font/google";
import "./globals.css";
import { Toaster } from "@/components/ui/sonner";

const plusJakarta = Plus_Jakarta_Sans({
  variable: "--font-plus-jakarta",
  subsets: ["latin"],
  weight: ["500", "600", "700"],
  display: "swap",
});

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
  display: "swap",
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
  display: "swap",
});

const themeInitScript = `(function(){try{var t=localStorage.getItem('orbit_theme');var c=(t==='light'||t==='dark')?t:'dark';document.documentElement.classList.remove('light','dark');document.documentElement.classList.add(c);}catch(e){}})();`;

export const metadata: Metadata = {
  title: "Orbit — Professional Cinema. Delivered in 60 Minutes.",
  description:
    "Desktop-grade professional edits within 60-120 minutes. The Orbit Edge: Fluidity & Precision — using professional human editors at the speed of AI.",
  keywords: [
    "Orbit",
    "Cinema",
    "Video Editing",
    "Professional Reels",
    "UGC",
    "On-Demand",
  ],
  authors: [{ name: "Orbit Team" }],
  manifest: "/manifest.json",
  icons: {
    icon: "/orbit-logo.png",
    apple: "/orbit-logo.png",
  },
  appleWebApp: {
    capable: true,
    statusBarStyle: "black-translucent",
    title: "Orbit",
  },
  formatDetection: {
    telephone: false,
  },
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  viewportFit: "cover",
  themeColor: [
    { media: "(prefers-color-scheme: dark)", color: "#0b0b0d" },
    { media: "(prefers-color-scheme: light)", color: "#fcf5e3" },
  ],
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html
      lang="en"
      className={`${plusJakarta.variable} ${geistSans.variable} ${geistMono.variable} dark`}
      suppressHydrationWarning
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeInitScript }} />
        <link rel="apple-touch-icon" href="/orbit-logo.png" />
        <link rel="apple-touch-icon" sizes="180x180" href="/orbit-logo.png" />
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
        <meta name="mobile-web-app-capable" content="yes" />
        <meta name="application-name" content="Orbit" />
        <meta name="apple-mobile-web-app-title" content="Orbit" />
      </head>
      <body className="antialiased min-h-dvh">
        {children}
        <Toaster
          position="top-right"
          toastOptions={{
            style: {
              background: "var(--color-paper-2)",
              border: "1px solid var(--color-rule)",
              color: "var(--color-ink)",
            },
          }}
        />
      </body>
    </html>
  );
}

import type { Metadata } from "next";
import { Navbar } from "@/components/Navbar";
import "./globals.css";

export const metadata: Metadata = {
  title: "MyRules · MyStay · MyHouse — PG Ops, Rentals & Verified Stays",
  description:
    "Single-operator, AI-ready platform for PG/co-living management, transparent house rules, verified listings, and unified support.",
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en">
      <body className="min-h-screen flex flex-col">
        <Navbar />
        <main className="flex-1">{children}</main>
        <footer className="border-t border-slate-200 bg-white py-6 text-center text-xs text-slate-500">
          startup-myrules-mystay-myhouse · Phase 1 Foundation (Next.js + Supabase + RBAC)
        </footer>
      </body>
    </html>
  );
}

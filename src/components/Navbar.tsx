import Link from "next/link";
import { Building2, ShieldCheck, Ticket, UserCheck } from "lucide-react";

export function Navbar() {
  return (
    <header className="sticky top-0 z-30 border-b border-slate-200 bg-white/95 backdrop-blur">
      <div className="mx-auto flex max-w-6xl items-center justify-between px-4 py-3 sm:px-6">
        <Link href="/" className="flex items-center gap-2.5">
          <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-indigo-600 text-white">
            <Building2 className="h-5 w-5" />
          </span>
          <div className="leading-tight">
            <span className="block text-sm font-bold tracking-tight text-slate-900">
              MyRules · MyStay · MyHouse
            </span>
            <span className="block text-[11px] font-medium text-slate-500">
              PG Ops · Rentals · Verified Stays
            </span>
          </div>
        </Link>

        <nav className="flex items-center gap-1 sm:gap-2 text-sm font-medium">
          <Link
            href="/"
            className="rounded-md px-3 py-1.5 text-slate-600 hover:bg-slate-100 hover:text-slate-900"
          >
            Explore
          </Link>
          <Link
            href="/dashboard"
            className="inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-slate-600 hover:bg-slate-100 hover:text-slate-900"
          >
            <Ticket className="h-4 w-4" />
            <span>Dashboards</span>
          </Link>
          <Link
            href="/admin/roles"
            className="inline-flex items-center gap-1.5 rounded-md px-3 py-1.5 text-slate-600 hover:bg-slate-100 hover:text-slate-900"
          >
            <ShieldCheck className="h-4 w-4" />
            <span>RBAC Admin</span>
          </Link>
          <Link
            href="/login"
            className="ml-1 inline-flex items-center gap-1.5 rounded-lg bg-indigo-600 px-3.5 py-1.5 text-white hover:bg-indigo-700"
          >
            <UserCheck className="h-4 w-4" />
            <span>OTP Login</span>
          </Link>
        </nav>
      </div>
    </header>
  );
}

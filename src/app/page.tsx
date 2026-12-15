import Link from "next/link";
import {
  BadgeCheck,
  BedDouble,
  FileCheck2,
  MapPin,
  Search,
  ShieldAlert,
  Sparkles,
} from "lucide-react";
import { formatInrFromPaise } from "@/modules/pg-ops/rent-math";

const SAMPLE_LISTINGS = [
  {
    id: "prop-1",
    name: "GreenNest Women's Co-Living",
    locality: "Marathahalli, Bengaluru",
    type: "PG / Co-Living",
    gender: "Female",
    sharing: "2 Sharing · AC · Attached Bath",
    rentPaise: 880000,
    depositPaise: 1500000,
    vacantBeds: 3,
    verified: true,
    rules: ["No gate curfew", "Visitors 9 AM–8 PM", "Home-style food included"],
  },
  {
    id: "prop-2",
    name: "UrbanHive Men's Residency",
    locality: "HSR Layout Sector 2, Bengaluru",
    type: "PG / Co-Living",
    gender: "Male",
    sharing: "Single & 2 Sharing · Wi-Fi",
    rentPaise: 1150000,
    depositPaise: 2000000,
    vacantBeds: 2,
    verified: true,
    rules: ["24/7 biometric access", "30-day notice", "No smoking indoors"],
  },
  {
    id: "prop-3",
    name: "Maple Studio & 1BHK Stays",
    locality: "Bellandur, Bengaluru",
    type: "Rental / Short Stay",
    gender: "Co-ed / Family",
    sharing: "Furnished 1BHK",
    rentPaise: 2100000,
    depositPaise: 5000000,
    vacantBeds: 1,
    verified: false,
    rules: ["Pets allowed", "Zero owner interference", "Digital agreement"],
  },
];

export default function HomePage() {
  return (
    <div className="mx-auto max-w-6xl px-4 py-10 sm:px-6">
      <section className="rounded-2xl bg-gradient-to-br from-indigo-950 via-indigo-900 to-slate-900 p-8 text-white shadow-lg sm:p-10">
        <div className="inline-flex items-center gap-2 rounded-full bg-white/10 px-3 py-1 text-xs font-medium text-indigo-200">
          <Sparkles className="h-3.5 w-3.5" />
          <span>Phase 1 Foundation · PG & Co-Living First</span>
        </div>
        <h1 className="mt-4 max-w-2xl text-3xl font-bold tracking-tight sm:text-4xl">
          Clear house rules before you move in. One hub to manage beds, rent & support.
        </h1>
        <p className="mt-3 max-w-2xl text-sm text-indigo-100/90 sm:text-base">
          Transparent <strong>MyRules</strong> upfront, verified properties, digital KYC &amp;
          agreements, automated rent billing, and SLA-backed ticketing.
        </p>

        <form className="mt-6 grid gap-3 rounded-xl bg-white p-3 text-slate-900 shadow-sm sm:grid-cols-4">
          <div className="flex items-center gap-2 rounded-lg border border-slate-200 px-3 py-2 sm:col-span-2">
            <Search className="h-4 w-4 text-slate-400" />
            <input
              type="text"
              defaultValue="2 sharing PG near Marathahalli under ₹9,000 for women"
              aria-label="Search stays or rules"
              className="w-full text-sm outline-none"
            />
          </div>
          <select
            aria-label="Category"
            className="rounded-lg border border-slate-200 bg-white px-3 py-2 text-sm outline-none"
            defaultValue="pg"
          >
            <option value="pg">PG / Co-Living</option>
            <option value="rent">Long-term Rental</option>
            <option value="stay">Short Stay / Hotel</option>
            <option value="sale">Sale / Land</option>
          </select>
          <button
            type="button"
            className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-semibold text-white hover:bg-indigo-700"
          >
            Search Verified Stays
          </button>
        </form>
      </section>

      <section className="mt-10">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div>
            <h2 className="text-xl font-bold text-slate-900">Sample PG &amp; Stay Listings</h2>
            <p className="text-sm text-slate-500">
              Preview inventory backed by{" "}
              <code className="rounded bg-slate-100 px-1.5 py-0.5 text-xs">
                properties → floors → rooms → beds
              </code>{" "}
              and <code className="rounded bg-slate-100 px-1.5 py-0.5 text-xs">property_rules</code>.
            </p>
          </div>
          <Link
            href="/dashboard"
            className="text-sm font-semibold text-indigo-600 hover:text-indigo-700"
          >
            Open Operator &amp; Tenant Dashboards →
          </Link>
        </div>

        <div className="mt-5 grid gap-5 md:grid-cols-3">
          {SAMPLE_LISTINGS.map((item) => (
            <article
              key={item.id}
              className="flex flex-col justify-between rounded-xl border border-slate-200 bg-white p-5 shadow-sm"
            >
              <div>
                <div className="flex items-start justify-between gap-2">
                  <span className="rounded-md bg-indigo-50 px-2 py-0.5 text-xs font-semibold text-indigo-700">
                    {item.type} · {item.gender}
                  </span>
                  {item.verified ? (
                    <span className="inline-flex items-center gap-1 rounded-full bg-emerald-50 px-2 py-0.5 text-xs font-medium text-emerald-700">
                      <BadgeCheck className="h-3.5 w-3.5" />
                      Verified
                    </span>
                  ) : (
                    <span className="rounded-full bg-amber-50 px-2 py-0.5 text-xs font-medium text-amber-700">
                      Pending Review
                    </span>
                  )}
                </div>

                <h3 className="mt-3 text-lg font-semibold text-slate-900">{item.name}</h3>
                <p className="mt-1 flex items-center gap-1 text-xs text-slate-500">
                  <MapPin className="h-3.5 w-3.5" />
                  {item.locality}
                </p>
                <p className="mt-2 flex items-center gap-1.5 text-sm text-slate-700">
                  <BedDouble className="h-4 w-4 text-slate-400" />
                  {item.sharing}
                </p>

                <div className="mt-4">
                  <p className="text-[11px] font-semibold uppercase tracking-wide text-slate-400">
                    MyRules Snapshot
                  </p>
                  <ul className="mt-1.5 flex flex-wrap gap-1.5">
                    {item.rules.map((rule) => (
                      <li
                        key={rule}
                        className="rounded-md bg-slate-100 px-2 py-1 text-xs text-slate-700"
                      >
                        {rule}
                      </li>
                    ))}
                  </ul>
                </div>
              </div>

              <div className="mt-5 flex items-end justify-between border-t border-slate-100 pt-4">
                <div>
                  <span className="text-lg font-bold text-slate-900">
                    {formatInrFromPaise(item.rentPaise)}
                  </span>
                  <span className="text-xs text-slate-500">/mo</span>
                  <p className="text-[11px] text-slate-500">
                    Deposit {formatInrFromPaise(item.depositPaise)}
                  </p>
                </div>
                <span className="rounded-lg bg-emerald-50 px-2.5 py-1 text-xs font-semibold text-emerald-700">
                  {item.vacantBeds} bed{item.vacantBeds === 1 ? "" : "s"} vacant
                </span>
              </div>
            </article>
          ))}
        </div>
      </section>

      <section className="mt-12 grid gap-4 sm:grid-cols-3">
        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <FileCheck2 className="h-5 w-5 text-indigo-600" />
          <h3 className="mt-2.5 font-semibold text-slate-900">RBAC + Postgres RLS</h3>
          <p className="mt-1 text-sm text-slate-600">
            12 roles, 37 scoped permissions, and strict tenant isolation for KYC and billing.
          </p>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <BedDouble className="h-5 w-5 text-indigo-600" />
          <h3 className="mt-2.5 font-semibold text-slate-900">Bed-Level PG Engine</h3>
          <p className="mt-1 text-sm text-slate-600">
            Integer-paise rent math, single active tenancy per bed, and frozen rule agreements.
          </p>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <ShieldAlert className="h-5 w-5 text-indigo-600" />
          <h3 className="mt-2.5 font-semibold text-slate-900">Unified SLA Ticketing</h3>
          <p className="mt-1 text-sm text-slate-600">
            Maintenance, platform support, and trust complaints with automatic escalation timers.
          </p>
        </div>
      </section>
    </div>
  );
}

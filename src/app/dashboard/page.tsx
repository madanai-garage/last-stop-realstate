import { AlertTriangle, BedDouble, CheckCircle2, Clock, IndianRupee, Ticket } from "lucide-react";
import { formatInrFromPaise } from "@/modules/pg-ops/rent-math";
import { computeSlaDeadlines, evaluateTicketEscalation } from "@/modules/ticketing/sla";

export default function DashboardPage() {
  const now = new Date("2026-12-15T16:30:00Z");
  const sampleCreated = new Date("2026-12-15T12:00:00Z");
  const sla = computeSlaDeadlines(sampleCreated, "tenant_to_owner", "urgent");
  const escalationCheck = evaluateTicketEscalation(
    {
      status: "open",
      ticketType: "tenant_to_owner",
      priority: "urgent",
      firstResponseDueAt: sla.firstResponseDueAt,
      resolutionDueAt: sla.resolutionDueAt,
      firstRespondedAt: null,
      resolvedAt: null,
      escalationLevel: 0,
    },
    now
  );

  return (
    <div className="mx-auto max-w-6xl px-4 py-10 sm:px-6 space-y-8">
      <div>
        <h1 className="text-2xl font-bold text-slate-900">Role-Aware Operations Hub</h1>
        <p className="mt-1 text-sm text-slate-600">
          Phase 1–2 dashboard blueprint for PG Operators, Tenants, and Platform Support staff.
        </p>
      </div>

      <section className="grid gap-4 sm:grid-cols-4">
        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-slate-500">
            <span className="text-xs font-semibold uppercase">Vacant Beds</span>
            <BedDouble className="h-4 w-4 text-indigo-600" />
          </div>
          <p className="mt-2 text-2xl font-bold text-slate-900">3 / 42</p>
          <p className="mt-1 text-xs text-slate-500">Rooms 102-B, 204-A, 301-C</p>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-slate-500">
            <span className="text-xs font-semibold uppercase">Pending Rent</span>
            <IndianRupee className="h-4 w-4 text-amber-600" />
          </div>
          <p className="mt-2 text-2xl font-bold text-slate-900">
            {formatInrFromPaise(2700000)}
          </p>
          <p className="mt-1 text-xs text-slate-500">3 invoices overdue · WhatsApp queued</p>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-slate-500">
            <span className="text-xs font-semibold uppercase">Open Tickets</span>
            <Ticket className="h-4 w-4 text-indigo-600" />
          </div>
          <p className="mt-2 text-2xl font-bold text-slate-900">4</p>
          <p className="mt-1 text-xs text-slate-500">Plumbing, Wi-Fi, 2 support queries</p>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-5">
          <div className="flex items-center justify-between text-slate-500">
            <span className="text-xs font-semibold uppercase">SLA Auto-Escalation</span>
            <Clock className="h-4 w-4 text-rose-600" />
          </div>
          <p className="mt-2 text-2xl font-bold text-slate-900">
            {escalationCheck.shouldEscalate ? "1 Breach" : "Healthy"}
          </p>
          <p className="mt-1 text-xs text-slate-500">
            {escalationCheck.shouldEscalate
              ? `Routes to ${escalationCheck.escalateToRole}`
              : "All tickets within SLA"}
          </p>
        </div>
      </section>

      <section className="grid gap-6 lg:grid-cols-2">
        <div className="rounded-xl border border-slate-200 bg-white p-6">
          <h2 className="text-lg font-semibold text-slate-900">
            Unified Ticket &amp; Escalation Inbox
          </h2>
          <p className="mt-1 text-xs text-slate-500">
            In-app, WhatsApp, email, and phone tickets share one SLA engine.
          </p>

          <div className="mt-4 space-y-3">
            <div className="rounded-lg border border-rose-200 bg-rose-50/70 p-4">
              <div className="flex items-center justify-between">
                <span className="text-xs font-bold text-rose-800">
                  TKT-1001 · Tenant → Owner (Urgent)
                </span>
                <span className="inline-flex items-center gap-1 rounded bg-rose-100 px-2 py-0.5 text-[11px] font-semibold text-rose-800">
                  <AlertTriangle className="h-3 w-3" />
                  SLA Escalated
                </span>
              </div>
              <p className="mt-1 text-sm font-medium text-slate-900">
                No water supply in 2nd floor bathroom since 12:00
              </p>
              <p className="mt-1 text-xs text-slate-600">
                Channel: WhatsApp · Escalated to <code>{escalationCheck.escalateToRole}</code>
              </p>
            </div>

            <div className="rounded-lg border border-slate-200 p-4">
              <div className="flex items-center justify-between">
                <span className="text-xs font-bold text-slate-700">
                  TKT-1002 · Platform Support (Normal)
                </span>
                <span className="inline-flex items-center gap-1 rounded bg-emerald-50 px-2 py-0.5 text-[11px] font-semibold text-emerald-700">
                  <CheckCircle2 className="h-3 w-3" />
                  Within SLA
                </span>
              </div>
              <p className="mt-1 text-sm font-medium text-slate-900">
                UPI rent receipt download clarification
              </p>
              <p className="mt-1 text-xs text-slate-600">
                Channel: In-App · Assigned to Support Agent
              </p>
            </div>
          </div>
        </div>

        <div className="rounded-xl border border-slate-200 bg-white p-6">
          <h2 className="text-lg font-semibold text-slate-900">
            Tenant Stay &amp; MyRules Overview
          </h2>
          <p className="mt-1 text-xs text-slate-500">
            Strict RLS ensures each tenant only sees their own KYC, agreement, and invoices.
          </p>

          <dl className="mt-4 divide-y divide-slate-100 text-sm">
            <div className="flex justify-between py-2.5">
              <dt className="text-slate-500">Assigned Bed</dt>
              <dd className="font-medium text-slate-900">Room 201 · Bed 201-A</dd>
            </div>
            <div className="flex justify-between py-2.5">
              <dt className="text-slate-500">KYC Verification</dt>
              <dd className="font-medium text-emerald-700">Verified (DigiLocker Masked)</dd>
            </div>
            <div className="flex justify-between py-2.5">
              <dt className="text-slate-500">Agreement &amp; MyRules Snapshot</dt>
              <dd className="font-medium text-slate-900">Signed · 30-day notice · 0 lock-in</dd>
            </div>
            <div className="flex justify-between py-2.5">
              <dt className="text-slate-500">Next Rent Invoice</dt>
              <dd className="font-medium text-slate-900">{formatInrFromPaise(880000)} due 5th</dd>
            </div>
          </dl>
        </div>
      </section>
    </div>
  );
}

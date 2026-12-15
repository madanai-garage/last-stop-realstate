import { ALL_PERMISSION_KEYS, ROLE_CATALOG } from "@/modules/auth-rbac/catalog";
import type { RoleSlug } from "@/modules/auth-rbac/types";

const ROLE_ORDER: RoleSlug[] = [
  "super_admin",
  "staff_support_agent",
  "staff_listing_verifier",
  "staff_sales_onboarding",
  "staff_finance",
  "staff_complaints_manager",
  "pg_operator",
  "property_owner",
  "hotel_host",
  "tenant",
  "guest",
  "buyer",
];

const SCOPE_BADGE: Record<string, string> = {
  global: "bg-indigo-100 text-indigo-800",
  property: "bg-amber-100 text-amber-800",
  own: "bg-emerald-100 text-emerald-800",
};

export default function AdminRolesPage() {
  return (
    <div className="mx-auto max-w-6xl px-4 py-10 sm:px-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900">
            RBAC Roles &amp; Permissions Matrix
          </h1>
          <p className="mt-1 text-sm text-slate-600">
            Mirrors{" "}
            <code className="rounded bg-slate-100 px-1.5 py-0.5 text-xs">
              supabase/migrations/0004_seed_roles_permissions.sql
            </code>{" "}
            and enforces scope (<span className="font-medium">global</span>,{" "}
            <span className="font-medium">property</span>,{" "}
            <span className="font-medium">own</span>).
          </p>
        </div>
        <div className="flex items-center gap-2 text-xs">
          <span className="rounded-full bg-indigo-100 px-2.5 py-1 font-semibold text-indigo-800">
            G = Global
          </span>
          <span className="rounded-full bg-amber-100 px-2.5 py-1 font-semibold text-amber-800">
            P = Property
          </span>
          <span className="rounded-full bg-emerald-100 px-2.5 py-1 font-semibold text-emerald-800">
            O = Own
          </span>
        </div>
      </div>

      <div className="mt-6 overflow-x-auto rounded-xl border border-slate-200 bg-white shadow-sm">
        <table className="min-w-full border-collapse text-left text-xs">
          <thead>
            <tr className="border-b border-slate-200 bg-slate-50">
              <th className="sticky left-0 z-10 bg-slate-50 px-4 py-3 font-semibold text-slate-700">
                Permission Key
              </th>
              {ROLE_ORDER.map((slug) => (
                <th key={slug} className="whitespace-nowrap px-3 py-3 font-semibold text-slate-700">
                  <div>{ROLE_CATALOG[slug].name}</div>
                  <div className="font-normal text-[10px] text-slate-400">{slug}</div>
                </th>
              ))}
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-100">
            {ALL_PERMISSION_KEYS.map((permKey) => (
              <tr key={permKey} className="hover:bg-slate-50/70">
                <td className="sticky left-0 bg-white px-4 py-2.5 font-mono text-[11px] font-medium text-slate-800">
                  {permKey}
                </td>
                {ROLE_ORDER.map((slug) => {
                  const grant = ROLE_CATALOG[slug].grants.find((g) => g.key === permKey);
                  return (
                    <td key={`${slug}-${permKey}`} className="px-3 py-2.5 text-center">
                      {grant ? (
                        <span
                          className={`inline-block rounded px-2 py-0.5 text-[10px] font-bold uppercase ${SCOPE_BADGE[grant.scope]}`}
                        >
                          {grant.scope[0]}
                        </span>
                      ) : (
                        <span className="text-slate-300">—</span>
                      )}
                    </td>
                  );
                })}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

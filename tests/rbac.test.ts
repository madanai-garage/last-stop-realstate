import { describe, expect, it } from "vitest";
import { authorizeAction } from "@/modules/auth-rbac/evaluator";
import type { UserAuthContext } from "@/modules/auth-rbac/types";

const tenantA: UserAuthContext = {
  userId: "tenant-a",
  status: "active",
  roles: ["tenant"],
  propertyIds: [],
};

const pgOperator: UserAuthContext = {
  userId: "operator-1",
  status: "active",
  roles: ["pg_operator"],
  propertyIds: ["prop-1"],
};

const complaintsManager: UserAuthContext = {
  userId: "staff-complaints",
  status: "active",
  roles: ["staff_complaints_manager"],
  propertyIds: [],
};

describe("RBAC & Resource Scope Isolation", () => {
  it("prevents Tenant A from viewing Tenant B's KYC or invoices", () => {
    const selfRead = authorizeAction(tenantA, "users:kyc:read_any", "own", {
      ownerUserId: "tenant-a",
    });
    expect(selfRead.allowed).toBe(true);

    const crossTenantRead = authorizeAction(tenantA, "users:kyc:read_any", "own", {
      ownerUserId: "tenant-b",
    });
    expect(crossTenantRead.allowed).toBe(false);
    expect(crossTenantRead.reason).toContain("Cross-user access denied");
  });

  it("isolates PG operators to their assigned properties only", () => {
    const ownProperty = authorizeAction(pgOperator, "pg:inventory:manage_own", "property", {
      propertyId: "prop-1",
    });
    expect(ownProperty.allowed).toBe(true);

    const otherProperty = authorizeAction(pgOperator, "pg:inventory:manage_own", "property", {
      propertyId: "prop-2",
    });
    expect(otherProperty.allowed).toBe(false);
  });

  it("allows Complaints Manager global moderation without granting payout release", () => {
    expect(
      authorizeAction(complaintsManager, "complaints:moderate_any", "global").allowed
    ).toBe(true);
    expect(
      authorizeAction(complaintsManager, "billing:payout:manage", "global").allowed
    ).toBe(false);
  });

  it("blocks suspended accounts even if they hold super_admin role", () => {
    const suspendedAdmin: UserAuthContext = {
      userId: "admin-1",
      status: "suspended",
      roles: ["super_admin"],
      propertyIds: [],
    };
    const res = authorizeAction(suspendedAdmin, "admin:roles:manage", "global");
    expect(res.allowed).toBe(false);
  });

  it("supports multi-role union (tenant + buyer)", () => {
    const multi: UserAuthContext = {
      userId: "user-1",
      status: "active",
      roles: ["tenant", "buyer"],
      propertyIds: [],
    };
    expect(
      authorizeAction(multi, "tickets:tenant_owner:create", "own", { ownerUserId: "user-1" })
        .allowed
    ).toBe(true);
    expect(
      authorizeAction(multi, "sales:enquiry:create", "own", { ownerUserId: "user-1" }).allowed
    ).toBe(true);
  });
});

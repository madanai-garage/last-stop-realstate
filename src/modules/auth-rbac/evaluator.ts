import { ROLE_CATALOG } from "./catalog";
import type {
  AuthorizationResult,
  PermissionKey,
  PermissionScope,
  ResourceContext,
  UserAuthContext,
} from "./types";

const SCOPE_RANK: Record<PermissionScope, number> = {
  own: 1,
  property: 2,
  global: 3,
};

export function getEffectiveGrants(
  ctx: UserAuthContext
): Map<PermissionKey, PermissionScope> {
  const effective = new Map<PermissionKey, PermissionScope>();
  if (ctx.status === "suspended" || ctx.status === "deleted") {
    return effective;
  }

  const allGrants = [
    ...ctx.roles.flatMap((slug) => ROLE_CATALOG[slug]?.grants ?? []),
    ...(ctx.customGrants ?? []),
  ];

  for (const grant of allGrants) {
    const existing = effective.get(grant.key);
    if (!existing || SCOPE_RANK[grant.scope] > SCOPE_RANK[existing]) {
      effective.set(grant.key, grant.scope);
    }
  }

  return effective;
}

/**
 * Evaluates both role permission AND resource scope (global -> property -> own).
 * Prevents cross-tenant or cross-property data access even when a user holds a role permission.
 */
export function authorizeAction(
  ctx: UserAuthContext | null | undefined,
  permission: PermissionKey,
  requiredScope: PermissionScope = "own",
  resource: ResourceContext = {}
): AuthorizationResult {
  if (!ctx) {
    return { allowed: false, reason: "Unauthenticated request" };
  }

  if (ctx.status === "suspended" || ctx.status === "deleted") {
    return { allowed: false, reason: `Account is ${ctx.status}` };
  }

  const grants = getEffectiveGrants(ctx);
  const grantedScope = grants.get(permission);

  if (!grantedScope) {
    return { allowed: false, reason: `Missing permission: ${permission}` };
  }

  if (grantedScope === "global") {
    return { allowed: true, grantedScope: "global" };
  }

  if (requiredScope === "global") {
    return {
      allowed: false,
      grantedScope,
      reason: `Permission ${permission} requires global scope`,
    };
  }

  if (grantedScope === "property") {
    if (requiredScope === "property") {
      if (!resource.propertyId) {
        return { allowed: false, reason: "Missing target propertyId for property-scoped check" };
      }
      if (!ctx.propertyIds.includes(resource.propertyId)) {
        return {
          allowed: false,
          grantedScope,
          reason: `User is not an active member of property ${resource.propertyId}`,
        };
      }
      return { allowed: true, grantedScope: "property" };
    }

    // Property scope also satisfies 'own' if either ownerUserId matches OR propertyId matches membership
    if (resource.ownerUserId && resource.ownerUserId === ctx.userId) {
      return { allowed: true, grantedScope: "property" };
    }
    if (resource.propertyId && ctx.propertyIds.includes(resource.propertyId)) {
      return { allowed: true, grantedScope: "property" };
    }
    return { allowed: false, reason: "Resource outside owned/managed scope" };
  }

  // grantedScope === 'own'
  if (requiredScope === "property") {
    return {
      allowed: false,
      grantedScope,
      reason: `Permission ${permission} is limited to own scope`,
    };
  }

  if (!resource.ownerUserId || resource.ownerUserId !== ctx.userId) {
    return {
      allowed: false,
      grantedScope,
      reason: "Cross-user access denied (own scope mismatch)",
    };
  }

  return { allowed: true, grantedScope: "own" };
}

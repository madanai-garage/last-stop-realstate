import { NextResponse } from "next/server";
import { authorizeAction } from "./evaluator";
import type {
  PermissionKey,
  PermissionScope,
  ResourceContext,
  UserAuthContext,
} from "./types";

export function requirePermissionResponse(
  ctx: UserAuthContext | null | undefined,
  permission: PermissionKey,
  requiredScope: PermissionScope = "own",
  resource: ResourceContext = {}
): NextResponse | null {
  const result = authorizeAction(ctx, permission, requiredScope, resource);
  if (result.allowed) {
    return null;
  }

  const status = !ctx ? 401 : 403;
  return NextResponse.json(
    {
      error: status === 401 ? "Unauthorized" : "Forbidden",
      detail: result.reason,
      requiredPermission: permission,
      requiredScope,
    },
    { status }
  );
}

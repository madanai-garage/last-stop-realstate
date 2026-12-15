import { NextRequest, NextResponse } from "next/server";
import { authorizeAction } from "@/modules/auth-rbac/evaluator";
import type {
  PermissionKey,
  PermissionScope,
  ResourceContext,
  UserAuthContext,
} from "@/modules/auth-rbac/types";

interface RbacCheckPayload {
  authContext: UserAuthContext;
  permission: PermissionKey;
  requiredScope?: PermissionScope;
  resource?: ResourceContext;
}

export async function POST(request: NextRequest) {
  if (process.env.NODE_ENV === "production") {
    return NextResponse.json(
      { error: "RBAC simulator endpoint is disabled in production" },
      { status: 404 }
    );
  }

  try {
    const body = (await request.json()) as RbacCheckPayload;
    const result = authorizeAction(
      body.authContext,
      body.permission,
      body.requiredScope ?? "own",
      body.resource ?? {}
    );
    return NextResponse.json(result, { status: result.allowed ? 200 : 403 });
  } catch {
    return NextResponse.json({ error: "Invalid request payload" }, { status: 400 });
  }
}

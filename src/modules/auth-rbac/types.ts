export type AccountStatus = "active" | "warned" | "suspended" | "deleted";

export type PermissionScope = "global" | "property" | "own";

export type RoleSlug =
  | "super_admin"
  | "staff_support_agent"
  | "staff_listing_verifier"
  | "staff_sales_onboarding"
  | "staff_finance"
  | "staff_complaints_manager"
  | "property_owner"
  | "pg_operator"
  | "hotel_host"
  | "tenant"
  | "guest"
  | "buyer";

export type PermissionKey =
  | "admin:roles:manage"
  | "admin:staff:manage"
  | "admin:settings:manage"
  | "admin:audit:read"
  | "users:account:read_any"
  | "users:account:suspend"
  | "users:kyc:read_any"
  | "users:kyc:verify"
  | "listings:public:search"
  | "listings:own:create"
  | "listings:own:update"
  | "listings:any:verify"
  | "listings:any:hide"
  | "sales:enquiry:create"
  | "sales:lead:manage_own"
  | "pg:property:manage_own"
  | "pg:inventory:manage_own"
  | "pg:rules:manage_own"
  | "pg:tenant:onboard_own"
  | "pg:agreement:manage_own"
  | "billing:invoice:create_own"
  | "billing:invoice:read"
  | "billing:payment:pay"
  | "billing:payment:record_offline"
  | "billing:refund:approve"
  | "billing:payout:manage"
  | "billing:reports:read"
  | "tickets:tenant_owner:create"
  | "tickets:tenant_owner:respond"
  | "tickets:support:create"
  | "tickets:support:manage_any"
  | "complaints:create"
  | "complaints:moderate_any"
  | "stays:calendar:manage_own"
  | "stays:booking:create"
  | "stays:booking:manage_own"
  | "hotels:housekeeping:manage_own";

export interface RolePermissionGrant {
  key: PermissionKey;
  scope: PermissionScope;
}

export interface RoleDefinition {
  slug: RoleSlug;
  name: string;
  category: "platform" | "staff" | "supply" | "demand";
  description: string;
  grants: RolePermissionGrant[];
}

export interface UserAuthContext {
  userId: string;
  status: AccountStatus;
  roles: RoleSlug[];
  /** Custom or DB-loaded grants; if omitted, resolved from built-in ROLE_CATALOG */
  customGrants?: RolePermissionGrant[];
  /** Property IDs the user owns or has an active property_membership for */
  propertyIds: string[];
}

export interface ResourceContext {
  propertyId?: string;
  ownerUserId?: string;
}

export interface AuthorizationResult {
  allowed: boolean;
  grantedScope?: PermissionScope;
  reason?: string;
}

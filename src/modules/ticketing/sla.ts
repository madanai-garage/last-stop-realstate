import type { RoleSlug } from "../auth-rbac/types";
import type { SlaPolicy, TicketPriority, TicketSlaSnapshot, TicketType } from "./types";

export const DEFAULT_SLA_POLICIES: SlaPolicy[] = [
  { ticketType: "tenant_to_owner", priority: "urgent", firstResponseMinutes: 120, resolutionMinutes: 720, escalateToRole: "staff_support_agent" },
  { ticketType: "tenant_to_owner", priority: "high", firstResponseMinutes: 360, resolutionMinutes: 1440, escalateToRole: "staff_support_agent" },
  { ticketType: "tenant_to_owner", priority: "normal", firstResponseMinutes: 720, resolutionMinutes: 2880, escalateToRole: "staff_support_agent" },
  { ticketType: "tenant_to_owner", priority: "low", firstResponseMinutes: 1440, resolutionMinutes: 4320, escalateToRole: "staff_support_agent" },
  { ticketType: "platform_support", priority: "urgent", firstResponseMinutes: 60, resolutionMinutes: 480, escalateToRole: "super_admin" },
  { ticketType: "platform_support", priority: "high", firstResponseMinutes: 240, resolutionMinutes: 1440, escalateToRole: "super_admin" },
  { ticketType: "platform_support", priority: "normal", firstResponseMinutes: 480, resolutionMinutes: 2880, escalateToRole: "super_admin" },
  { ticketType: "platform_support", priority: "low", firstResponseMinutes: 1440, resolutionMinutes: 4320, escalateToRole: "super_admin" },
  { ticketType: "complaint", priority: "urgent", firstResponseMinutes: 30, resolutionMinutes: 360, escalateToRole: "super_admin" },
  { ticketType: "complaint", priority: "high", firstResponseMinutes: 120, resolutionMinutes: 1440, escalateToRole: "super_admin" },
  { ticketType: "complaint", priority: "normal", firstResponseMinutes: 240, resolutionMinutes: 2880, escalateToRole: "super_admin" },
  { ticketType: "complaint", priority: "low", firstResponseMinutes: 720, resolutionMinutes: 4320, escalateToRole: "super_admin" },
];

export function getSlaPolicy(ticketType: TicketType, priority: TicketPriority): SlaPolicy {
  const found = DEFAULT_SLA_POLICIES.find(
    (p) => p.ticketType === ticketType && p.priority === priority
  );
  if (!found) {
    throw new Error(`No SLA policy configured for ${ticketType}:${priority}`);
  }
  return found;
}

export function computeSlaDeadlines(
  createdAt: Date,
  ticketType: TicketType,
  priority: TicketPriority
): { firstResponseDueAt: Date; resolutionDueAt: Date; escalateToRole: RoleSlug } {
  const policy = getSlaPolicy(ticketType, priority);
  const firstResponseDueAt = new Date(
    createdAt.getTime() + policy.firstResponseMinutes * 60_000
  );
  const resolutionDueAt = new Date(
    createdAt.getTime() + policy.resolutionMinutes * 60_000
  );
  return {
    firstResponseDueAt,
    resolutionDueAt,
    escalateToRole: policy.escalateToRole,
  };
}

export function evaluateTicketEscalation(
  ticket: TicketSlaSnapshot,
  now: Date
): {
  shouldEscalate: boolean;
  reason?: "first_response_sla_breach" | "resolution_sla_breach";
  escalateToRole?: RoleSlug;
} {
  if (
    ticket.status === "resolved" ||
    ticket.status === "closed" ||
    ticket.status === "waiting_on_requester" ||
    ticket.status === "escalated"
  ) {
    return { shouldEscalate: false };
  }

  const policy = getSlaPolicy(ticket.ticketType, ticket.priority);

  if (!ticket.firstRespondedAt && now.getTime() > ticket.firstResponseDueAt.getTime()) {
    return {
      shouldEscalate: true,
      reason: "first_response_sla_breach",
      escalateToRole: policy.escalateToRole,
    };
  }

  if (!ticket.resolvedAt && now.getTime() > ticket.resolutionDueAt.getTime()) {
    return {
      shouldEscalate: true,
      reason: "resolution_sla_breach",
      escalateToRole: policy.escalateToRole,
    };
  }

  return { shouldEscalate: false };
}

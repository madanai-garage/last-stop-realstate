import type { RoleSlug } from "../auth-rbac/types";

export type TicketType = "tenant_to_owner" | "platform_support" | "complaint";
export type TicketPriority = "low" | "normal" | "high" | "urgent";
export type TicketStatus =
  | "open"
  | "in_progress"
  | "waiting_on_requester"
  | "escalated"
  | "resolved"
  | "closed";

export type TicketChannel = "in_app" | "whatsapp" | "email" | "phone" | "ai_chatbot";

export interface SlaPolicy {
  ticketType: TicketType;
  priority: TicketPriority;
  firstResponseMinutes: number;
  resolutionMinutes: number;
  escalateToRole: RoleSlug;
}

export interface TicketSlaSnapshot {
  status: TicketStatus;
  ticketType: TicketType;
  priority: TicketPriority;
  firstResponseDueAt: Date;
  resolutionDueAt: Date;
  firstRespondedAt: Date | null;
  resolvedAt: Date | null;
  escalationLevel: number;
}

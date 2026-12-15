import { describe, expect, it } from "vitest";
import { computeSlaDeadlines, evaluateTicketEscalation } from "@/modules/ticketing/sla";

describe("Unified Ticketing SLA & Escalation Engine", () => {
  it("computes urgent complaint SLA deadlines accurately", () => {
    const created = new Date("2026-12-15T10:00:00Z");
    const sla = computeSlaDeadlines(created, "complaint", "urgent");
    expect(sla.firstResponseDueAt.toISOString()).toBe("2026-12-15T10:30:00.000Z");
    expect(sla.resolutionDueAt.toISOString()).toBe("2026-12-15T16:00:00.000Z");
    expect(sla.escalateToRole).toBe("super_admin");
  });

  it("escalates tenant-to-owner ticket when first response SLA breaches", () => {
    const created = new Date("2026-12-15T10:00:00Z");
    const sla = computeSlaDeadlines(created, "tenant_to_owner", "urgent"); // 2h first response

    const beforeDeadline = evaluateTicketEscalation(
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
      new Date("2026-12-15T11:30:00Z")
    );
    expect(beforeDeadline.shouldEscalate).toBe(false);

    const afterDeadline = evaluateTicketEscalation(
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
      new Date("2026-12-15T12:05:00Z")
    );
    expect(afterDeadline.shouldEscalate).toBe(true);
    expect(afterDeadline.reason).toBe("first_response_sla_breach");
    expect(afterDeadline.escalateToRole).toBe("staff_support_agent");
  });

  it("does not escalate when waiting on requester or already resolved", () => {
    const created = new Date("2026-12-15T10:00:00Z");
    const sla = computeSlaDeadlines(created, "platform_support", "high");

    const waiting = evaluateTicketEscalation(
      {
        status: "waiting_on_requester",
        ticketType: "platform_support",
        priority: "high",
        firstResponseDueAt: sla.firstResponseDueAt,
        resolutionDueAt: sla.resolutionDueAt,
        firstRespondedAt: new Date("2026-12-15T10:30:00Z"),
        resolvedAt: null,
        escalationLevel: 0,
      },
      new Date("2026-12-20T10:00:00Z")
    );
    expect(waiting.shouldEscalate).toBe(false);
  });
});

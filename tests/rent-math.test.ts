import { describe, expect, it } from "vitest";
import {
  calculateDepositSettlement,
  calculateProratedRentPaise,
  formatInrFromPaise,
} from "@/modules/pg-ops/rent-math";

describe("PG Rent Proration & Deposit Settlement (integer paise)", () => {
  it("formats INR cleanly from paise", () => {
    expect(formatInrFromPaise(900000)).toBe("₹9,000");
  });

  it("charges full month when moving in on billing day", () => {
    const res = calculateProratedRentPaise(900000, new Date("2026-12-01T00:00:00Z"), 1);
    expect(res.proratedPaise).toBe(900000);
    expect(res.billableDays).toBe(31);
  });

  it("prorates accurately for mid-month move-in", () => {
    // June has 30 days; moving in June 16 with billing day 1 -> 15 billable days -> half rent
    const res = calculateProratedRentPaise(1000000, new Date("2026-06-16T00:00:00Z"), 1);
    expect(res.daysInMonth).toBe(30);
    expect(res.billableDays).toBe(15);
    expect(res.proratedPaise).toBe(500000);
  });

  it("computes deposit refund and extra dues accurately", () => {
    const refundCase = calculateDepositSettlement({
      depositHeldPaise: 2000000,
      unpaidRentPaise: 300000,
      utilityDuesPaise: 120000,
      damageDeductionPaise: 80000,
      noticeShortfallPaise: 0,
    });
    expect(refundCase.totalDeductionsPaise).toBe(500000);
    expect(refundCase.refundToTenantPaise).toBe(1500000);
    expect(refundCase.additionalBalanceDueFromTenantPaise).toBe(0);

    const extraDueCase = calculateDepositSettlement({
      depositHeldPaise: 1000000,
      unpaidRentPaise: 900000,
      utilityDuesPaise: 200000,
      damageDeductionPaise: 150000,
      noticeShortfallPaise: 0,
    });
    expect(extraDueCase.refundToTenantPaise).toBe(0);
    expect(extraDueCase.additionalBalanceDueFromTenantPaise).toBe(250000);
  });
});

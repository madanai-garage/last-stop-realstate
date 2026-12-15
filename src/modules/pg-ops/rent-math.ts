import type { DepositSettlementInput, DepositSettlementResult } from "./types";

/**
 * Formats integer paise to INR display string (e.g., 900000 -> "₹9,000").
 */
export function formatInrFromPaise(paise: number): string {
  const rupees = Math.round(paise) / 100;
  return new Intl.NumberFormat("en-IN", {
    style: "currency",
    currency: "INR",
    maximumFractionDigits: rupees % 1 === 0 ? 0 : 2,
  }).format(rupees);
}

/**
 * Computes prorated rent in integer paise using exact calendar days in the move-in month.
 * Avoids floating-point drift by rounding only at the final paise division.
 */
export function calculateProratedRentPaise(
  monthlyRentPaise: number,
  moveInDate: Date,
  billingDayOfMonth = 1
): {
  proratedPaise: number;
  billableDays: number;
  daysInMonth: number;
} {
  if (monthlyRentPaise < 0) {
    throw new Error("monthlyRentPaise must be non-negative");
  }
  if (billingDayOfMonth < 1 || billingDayOfMonth > 28) {
    throw new Error("billingDayOfMonth must be between 1 and 28");
  }

  const year = moveInDate.getUTCFullYear();
  const month = moveInDate.getUTCMonth();
  const day = moveInDate.getUTCDate();
  const daysInMonth = new Date(Date.UTC(year, month + 1, 0)).getUTCDate();

  if (day === billingDayOfMonth) {
    return {
      proratedPaise: monthlyRentPaise,
      billableDays: daysInMonth,
      daysInMonth,
    };
  }

  // Prorate from move-in day through end of current cycle
  let billableDays: number;
  if (day < billingDayOfMonth) {
    billableDays = billingDayOfMonth - day;
  } else {
    billableDays = daysInMonth - day + billingDayOfMonth;
  }

  const proratedPaise = Math.round((monthlyRentPaise * billableDays) / daysInMonth);
  return { proratedPaise, billableDays, daysInMonth };
}

/**
 * Calculates final move-out deposit refund or balance due from tenant.
 */
export function calculateDepositSettlement(
  input: DepositSettlementInput
): DepositSettlementResult {
  const values = Object.values(input);
  if (values.some((v) => v < 0 || !Number.isInteger(v))) {
    throw new Error("All settlement amounts must be non-negative integer paise");
  }

  const totalDeductionsPaise =
    input.unpaidRentPaise +
    input.utilityDuesPaise +
    input.damageDeductionPaise +
    input.noticeShortfallPaise;

  const net = input.depositHeldPaise - totalDeductionsPaise;
  return {
    depositHeldPaise: input.depositHeldPaise,
    totalDeductionsPaise,
    refundToTenantPaise: net > 0 ? net : 0,
    additionalBalanceDueFromTenantPaise: net < 0 ? Math.abs(net) : 0,
  };
}

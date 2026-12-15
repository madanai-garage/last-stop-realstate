export type PropertyType =
  | "pg"
  | "coliving"
  | "rental_apartment"
  | "independent_house"
  | "hotel"
  | "resort"
  | "homestay";

export type GenderPolicy = "male" | "female" | "coed" | "family_only";

export type OccupancyStatus = "vacant" | "reserved" | "occupied" | "maintenance" | "inactive";

export interface DepositSettlementInput {
  depositHeldPaise: number;
  unpaidRentPaise: number;
  utilityDuesPaise: number;
  damageDeductionPaise: number;
  noticeShortfallPaise: number;
}

export interface DepositSettlementResult {
  depositHeldPaise: number;
  totalDeductionsPaise: number;
  refundToTenantPaise: number;
  additionalBalanceDueFromTenantPaise: number;
}

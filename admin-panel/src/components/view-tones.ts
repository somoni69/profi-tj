import type { KycStatus, MasterStatus, OrderStatus, PurchaseStatus, ReportStatus, UserStatus } from "@/lib/types";

export function toneForUser(status: UserStatus) {
  return status === "active" ? "success" : "danger";
}
export function toneForOrder(status: OrderStatus) {
  if (status === "published") return "primary";
  if (status === "in_progress") return "warning";
  if (status === "completed") return "success";
  return "danger";
}
export function toneForKyc(status: KycStatus) {
  if (status === "approved") return "success";
  if (status === "rejected") return "danger";
  return "neutral";
}
export function toneForReport(status: ReportStatus) {
  if (status === "pending") return "warning";
  if (status === "resolved") return "success";
  return "neutral";
}
export function toneForMaster(status: MasterStatus) {
  if (status === "approved") return "success";
  if (status === "pending") return "warning";
  return "danger";
}
export function toneForPurchase(status: PurchaseStatus) {
  if (status === "paid") return "success";
  if (status === "pending") return "warning";
  return "danger";
}

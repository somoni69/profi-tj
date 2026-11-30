import { describe, expect, it } from "vitest";
import {
  createDemoData,
  decideKyc,
  deskStats,
  matchDemoAdmin,
  matchesQuery,
  setOrderStatus,
  setUserStatus,
} from "./demo";

describe("demo admin", () => {
  it("finds a row by a piece of the name and ignores blank search", () => {
    expect(matchesQuery(["Усто Джамшед", "+992918880334"], "джам")).toBe(true);
    expect(matchesQuery(["Усто Джамшед"], "фарид")).toBe(false);
    expect(matchesQuery(["Усто Джамшед"], "  ")).toBe(true);
  });

  it("accepts only the demo admin code", () => {
    expect(matchDemoAdmin("+992900000001", "1111")).toBe(true);
    expect(matchDemoAdmin("992900000001", "1111")).toBe(true);
    expect(matchDemoAdmin("+992900000001", "0000")).toBe(false);
  });

  it("counts the same desk numbers as the Filament dashboard", () => {
    const stats = deskStats(createDemoData());
    expect(stats).toEqual({
      pendingKyc: 1,
      ordersToday: 2,
      topupsToday: "50.00",
      openReports: 1,
    });
  });

  it("does not block the admin account", () => {
    const data = createDemoData();
    const admin = data.users.find((user) => user.isAdmin)!;
    const next = setUserStatus(data, admin.id, "blocked");
    expect(next.users.find((user) => user.id === admin.id)?.status).toBe("active");
  });

  it("approves a passport and marks the master verified", () => {
    const data = createDemoData();
    const pending = data.verifications.find((row) => row.status === "pending")!;
    const next = decideKyc(data, pending.id, "approved", null);
    expect(next.verifications.find((row) => row.id === pending.id)?.status).toBe("approved");
    expect(next.users.find((user) => user.phone === pending.phone)?.verified).toBe(true);
  });

  it("does not cancel a completed order and does not touch the ledger", () => {
    const data = createDemoData();
    const completed = {
      ...data,
      orders: data.orders.map((row, index) =>
        index === 0 ? { ...row, status: "completed" as const } : row,
      ),
    };
    const next = setOrderStatus(completed, completed.orders[0].id, "cancelled");
    expect(next.orders[0].status).toBe("completed");
    expect(next.ledger).toBe(data.ledger);
  });
});

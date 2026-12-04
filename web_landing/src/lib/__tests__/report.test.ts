import { describe, expect, it } from "vitest";
import {
  MAX_REPORT_COMMENT_LENGTH,
  isReportReason,
  isReportableType,
  reportFromPayload,
} from "@/lib/report";

const VALID = {
  reportable_type: "user",
  reportable_id: "018f5a10-7c2a-7a11-8b01-000000000001",
  reason: "spam",
  comment: "реклама",
};

describe("report: валидация payload", () => {
  it("принимает корректную жалобу и нормализует её", () => {
    expect(reportFromPayload({ ...VALID, comment: "  реклама  " })).toEqual({
      reportable_type: "user",
      reportable_id: VALID.reportable_id,
      reason: "spam",
      comment: "реклама",
    });
  });

  it("пустой комментарий не отправляется в бэкенд", () => {
    expect(reportFromPayload({ ...VALID, comment: "   " })).toEqual({
      reportable_type: "user",
      reportable_id: VALID.reportable_id,
      reason: "spam",
    });
  });

  it("отбрасывает лишние поля", () => {
    const result = reportFromPayload({ ...VALID, reporter_id: "spoofed", is_admin: true });
    expect(result).not.toBeNull();
    expect(result).not.toHaveProperty("reporter_id");
    expect(result).not.toHaveProperty("is_admin");
  });

  it("неизвестный тип объекта → null", () => {
    expect(reportFromPayload({ ...VALID, reportable_type: "payment" })).toBeNull();
  });

  it("неизвестная причина → null", () => {
    expect(reportFromPayload({ ...VALID, reason: "hate" })).toBeNull();
  });

  it("id не UUID → null", () => {
    expect(reportFromPayload({ ...VALID, reportable_id: "123" })).toBeNull();
    expect(reportFromPayload({ ...VALID, reportable_id: "../../admin/users" })).toBeNull();
  });

  it("комментарий длиннее лимита → null", () => {
    expect(
      reportFromPayload({ ...VALID, comment: "я".repeat(MAX_REPORT_COMMENT_LENGTH + 1) }),
    ).toBeNull();
  });

  it("не-объект → null", () => {
    expect(reportFromPayload(null)).toBeNull();
    expect(reportFromPayload("строка")).toBeNull();
    expect(reportFromPayload(42)).toBeNull();
  });

  it("поля-guard'ы совпадают с контрактом бэкенда", () => {
    expect(isReportableType("user")).toBe(true);
    expect(isReportableType("order")).toBe(true);
    expect(isReportableType("review")).toBe(true);
    expect(isReportableType("payment")).toBe(false);
    expect(isReportReason("fraud")).toBe(true);
    expect(isReportReason("spam")).toBe(true);
    expect(isReportReason("abuse")).toBe(true);
    expect(isReportReason("other")).toBe(true);
    expect(isReportReason("hate")).toBe(false);
  });
});

import { NextResponse } from "next/server";
import { submitLead } from "@/lib/api";
import { getTelegramUrl } from "@/lib/config";
import { isValidMasterLeadPayload } from "@/lib/validation";

/**
 * POST /api/leads — приём анкеты мастера с лендинга.
 *
 * Если NEXT_PUBLIC_API_URL задан — проксируем на бэкенд (POST {API}/api/v1/leads).
 * Если не задан — честно отвечаем {status: "not_launched"}: ничего не сохраняем
 * и не имитируем успех. UI предлагает написать в Telegram.
 */
export async function POST(request: Request) {
  let payload: unknown;
  try {
    payload = await request.json();
  } catch {
    return NextResponse.json(
      { status: "error", message: "Некорректный JSON" },
      { status: 400 },
    );
  }

  if (!isValidMasterLeadPayload(payload)) {
    return NextResponse.json(
      { status: "error", message: "Проверьте поля анкеты: имя, телефон +992, город, категория, опыт" },
      { status: 422 },
    );
  }

  const result = await submitLead(payload);

  if (result.status === "not_launched") {
    return NextResponse.json({
      status: "not_launched",
      telegram_url: getTelegramUrl(),
    });
  }
  if (result.status === "error") {
    return NextResponse.json(
      { status: "error", message: result.message ?? "Бэкенд недоступен" },
      { status: 502 },
    );
  }
  return NextResponse.json({ status: "submitted" }, { status: 201 });
}
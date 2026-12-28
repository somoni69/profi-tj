import { submitLead } from "@/lib/api";
import { resetMemoryRateLimit } from "@/lib/rate-limit";
import { handleSubmission } from "@/lib/submission";
import { masterLeadFromPayload } from "@/lib/validation";

/** Сброс для тестов: очищает память лимитера в scope «leads». */
export function resetLeadRateLimit(): void {
  resetMemoryRateLimit("leads");
}

/** POST /api/leads — приём анкеты мастера с лендинга (→ POST {API}/api/v1/leads). */
export async function POST(request: Request) {
  return handleSubmission(request, {
    scope: "leads",
    maxBytes: 4096,
    parse: masterLeadFromPayload,
    fromForm: ({ experience_years, ...fields }) => ({
      ...fields,
      ...(experience_years ? { experience_years: Number(experience_years) } : {}),
    }),
    submit: submitLead,
    invalidMessage: "Проверьте поля анкеты: имя, телефон +992, город, категория, опыт",
  });
}

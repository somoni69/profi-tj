import { submitClientRequest } from "@/lib/api";
import { addNote } from "@/lib/form-input";
import { handleSubmission } from "@/lib/submission";
import { clientRequestFromPayload } from "@/lib/validation";

/** POST /api/requests — заявка заказчика (→ POST {API}/api/v1/requests). */
export async function POST(request: Request) {
  return handleSubmission(request, {
    scope: "requests",
    maxBytes: 8192,
    parse: clientRequestFromPayload,
    fromForm: ({ note, ...fields }) => ({
      ...fields,
      description: addNote(fields.description ?? "", note),
    }),
    submit: submitClientRequest,
    invalidMessage: "Проверьте описание и телефон +992",
  });
}

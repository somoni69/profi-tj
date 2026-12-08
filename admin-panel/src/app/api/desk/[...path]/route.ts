import { ADMIN_COOKIE, backend, isAllowedDeskAction, passthrough } from "@/lib/admin-backend";
import { cookies } from "next/headers";

const MAX_BODY_BYTES = 32_768;

async function forward(request: Request, path: string[], method: "POST" | "PATCH"): Promise<Response> {
  if (!isAllowedDeskAction(method, path)) {
    return Response.json({ message: "Не найдено." }, { status: 404 });
  }

  const jar = await cookies();
  if (!jar.get(ADMIN_COOKIE)?.value) {
    return Response.json({ message: "Нужна авторизация." }, { status: 401 });
  }

  const body = await request.text();
  if (body.length > MAX_BODY_BYTES) {
    return Response.json({ message: "Слишком большое тело." }, { status: 413 });
  }

  const response = await backend(`/api/v1/admin/${path.join("/")}`, {
    method,
    body: body || undefined,
  });
  return passthrough(response, true);
}

export async function POST(
  request: Request,
  context: { params: Promise<{ path: string[] }> },
): Promise<Response> {
  const { path } = await context.params;
  return forward(request, path, "POST");
}

export async function PATCH(
  request: Request,
  context: { params: Promise<{ path: string[] }> },
): Promise<Response> {
  const { path } = await context.params;
  return forward(request, path, "PATCH");
}

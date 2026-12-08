import { backend, passthrough } from "@/lib/admin-backend";

async function forward(request: Request, path: string[], method: "POST" | "PATCH"): Promise<Response> {
  const body = await request.text();
  const response = await backend(`/api/v1/admin/${path.join("/")}`, {
    method,
    body: body || undefined,
  });
  return passthrough(response);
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

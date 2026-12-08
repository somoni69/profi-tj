import { backend, passthrough } from "@/lib/admin-backend";

export async function POST(request: Request): Promise<Response> {
  const body = await request.text();
  const response = await backend("/api/v1/admin/otp", { method: "POST", body });
  return passthrough(response);
}

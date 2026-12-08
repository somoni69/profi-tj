import { backend, passthrough } from "@/lib/admin-backend";

export async function GET(): Promise<Response> {
  const response = await backend("/api/v1/admin/desk");
  return passthrough(response);
}

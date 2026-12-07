import { z } from "zod";
import { apiError, apiSuccess } from "@/lib/api-response";
import { searchVerifiedLocations } from "@/lib/services/locations";

const querySchema = z.object({
  q: z.string().trim().max(100).optional(),
  campus: z.string().trim().min(1).max(100).optional(),
  category: z.string().trim().min(1).max(100).optional(),
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(25),
});

export async function GET(request: Request) {
  const parsed = querySchema.safeParse(Object.fromEntries(new URL(request.url).searchParams));
  if (!parsed.success) return apiError(400, "VALIDATION_ERROR", "Search filters are invalid");

  const token = request.headers.get("authorization")?.match(/^Bearer\s+(.+)$/i)?.[1];
  const result = await searchVerifiedLocations(parsed.data, token);
  if (result.kind === "not_configured") return apiError(503, "DATABASE_NOT_CONFIGURED", "Campus data is not configured yet");
  if (result.kind === "unauthorized") return apiError(401, "UNAUTHENTICATED", "The access token is invalid or expired");
  if (result.kind === "query_failed") return apiError(500, "QUERY_FAILED", "Campus locations could not be loaded");
  return apiSuccess({ items: result.items, pagination: result.pagination });
}

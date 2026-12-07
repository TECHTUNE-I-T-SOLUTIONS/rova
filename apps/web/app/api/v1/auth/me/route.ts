import { apiError, apiSuccess } from "@/lib/api-response";
import { getBearerToken } from "@/lib/api-auth";
import { getAuthenticatedProfile } from "@/lib/services/auth";

export async function GET(request: Request) {
  const token = getBearerToken(request);
  if (!token) return apiError(401, "UNAUTHENTICATED", "A bearer access token is required");
  const result = await getAuthenticatedProfile(token);
  if (result.kind === "not_configured") return apiError(503, "DATABASE_NOT_CONFIGURED", "User profiles are not configured yet");
  if (result.kind === "unauthorized") return apiError(401, "UNAUTHENTICATED", "The access token is invalid or expired");
  if (result.kind === "suspended") return apiError(403, "ACCOUNT_SUSPENDED", "This account is suspended");
  if (result.kind === "profile_missing") return apiError(404, "PROFILE_NOT_FOUND", "The user profile was not created");
  if (result.kind === "query_failed") return apiError(500, "PROFILE_QUERY_FAILED", "The user profile could not be loaded");
  return apiSuccess(result.profile);
}

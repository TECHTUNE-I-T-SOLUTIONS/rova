import { z } from "zod";
import { apiError, apiSuccess } from "@/lib/api-response";
import { getBearerToken } from "@/lib/api-auth";
import { listUserNotifications, markUserNotificationRead } from "@/lib/services/notifications";

const listQuery = z.object({
  page: z.coerce.number().int().min(1).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(25),
});
const markReadBody = z.object({ id: z.string().uuid() });

function serviceError(kind: "not_configured" | "unauthorized" | "forbidden" | "not_found" | "query_failed") {
  if (kind === "not_configured") return apiError(503, "DATABASE_NOT_CONFIGURED", "Notifications are not configured yet");
  if (kind === "unauthorized") return apiError(401, "UNAUTHENTICATED", "The access token is invalid or expired");
  if (kind === "forbidden") return apiError(403, "ACCOUNT_SUSPENDED", "This account cannot access notifications");
  if (kind === "not_found") return apiError(404, "NOTIFICATION_NOT_FOUND", "The notification was not found");
  return apiError(500, "NOTIFICATION_QUERY_FAILED", "Notifications could not be loaded");
}

export async function GET(request: Request) {
  const token = getBearerToken(request);
  if (!token) return apiError(401, "UNAUTHENTICATED", "A bearer access token is required");
  const parsed = listQuery.safeParse(Object.fromEntries(new URL(request.url).searchParams));
  if (!parsed.success) return apiError(400, "VALIDATION_ERROR", "Pagination values are invalid");
  const result = await listUserNotifications(token, parsed.data.page, parsed.data.limit);
  if (result.kind !== "ok") return serviceError(result.kind);
  return apiSuccess({ items: result.items, pagination: result.pagination });
}

export async function PATCH(request: Request) {
  const token = getBearerToken(request);
  if (!token) return apiError(401, "UNAUTHENTICATED", "A bearer access token is required");
  let body: unknown;
  try { body = await request.json(); } catch { return apiError(400, "VALIDATION_ERROR", "A valid JSON body is required"); }
  const parsed = markReadBody.safeParse(body);
  if (!parsed.success) return apiError(400, "VALIDATION_ERROR", "The notification ID is invalid");
  const result = await markUserNotificationRead(token, parsed.data.id);
  if (result.kind !== "ok") return serviceError(result.kind);
  return apiSuccess(result.notification, "Notification marked as read");
}

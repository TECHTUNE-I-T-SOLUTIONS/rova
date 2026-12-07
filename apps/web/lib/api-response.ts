export function apiError(status: number, code: string, message: string) {
  return Response.json({ success: false, error: { code, message } }, { status, headers: { "Cache-Control": "no-store" } });
}

export function apiSuccess<T>(data: T, message = "Request completed successfully", status = 200) {
  return Response.json({ success: true, data, message }, { status, headers: { "Cache-Control": "no-store" } });
}

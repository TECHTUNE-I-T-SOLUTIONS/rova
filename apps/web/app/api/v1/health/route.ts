export function GET() {
  const configured = Boolean(process.env.NEXT_PUBLIC_SUPABASE_URL && (process.env.SUPABASE_PUBLISHABLE_KEY || process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY));
  return Response.json({
    success: true,
    data: { service: "rova-api", status: "available", database: configured ? "configured" : "not_configured" },
    message: "ROVA API health check completed",
  }, { headers: { "Cache-Control": "no-store" } });
}

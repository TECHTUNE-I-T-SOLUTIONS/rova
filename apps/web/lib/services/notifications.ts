import { createApiSupabaseClient } from "@/lib/supabase/api";

export async function listUserNotifications(accessToken: string, page: number, limit: number) {
  const supabase = createApiSupabaseClient(accessToken);
  if (!supabase) return { kind: "not_configured" as const };

  const { data: authData, error: authError } = await supabase.auth.getUser(accessToken);
  if (authError || !authData.user) return { kind: "unauthorized" as const };

  const { data: profile, error: profileError } = await supabase.from("profiles")
    .select("status").eq("id", authData.user.id).maybeSingle();
  if (profileError) return { kind: "query_failed" as const };
  if (!profile || profile.status !== "active") return { kind: "forbidden" as const };

  const from = (page - 1) * limit;
  const { data, count, error } = await supabase.from("notifications")
    .select("id,campus_id,notification_type,title,body,entity_type,entity_id,metadata,created_at,read_at", { count: "exact" })
    .eq("recipient_id", authData.user.id)
    .order("created_at", { ascending: false })
    .range(from, from + limit - 1);
  if (error) return { kind: "query_failed" as const };
  const total = count ?? 0;
  return { kind: "ok" as const, items: data ?? [], pagination: { page, limit, total, pages: Math.ceil(total / limit) } };
}

export async function markUserNotificationRead(accessToken: string, notificationId: string) {
  const supabase = createApiSupabaseClient(accessToken);
  if (!supabase) return { kind: "not_configured" as const };

  const { data: authData, error: authError } = await supabase.auth.getUser(accessToken);
  if (authError || !authData.user) return { kind: "unauthorized" as const };
  const { data: profile, error: profileError } = await supabase.from("profiles")
    .select("status").eq("id", authData.user.id).maybeSingle();
  if (profileError) return { kind: "query_failed" as const };
  if (!profile || profile.status !== "active") return { kind: "forbidden" as const };

  const { data, error } = await supabase.from("notifications")
    .update({ read_at: new Date().toISOString() })
    .eq("id", notificationId)
    .eq("recipient_id", authData.user.id)
    .select("id,read_at")
    .maybeSingle();
  if (error) return { kind: "query_failed" as const };
  if (!data) return { kind: "not_found" as const };
  return { kind: "ok" as const, notification: data };
}

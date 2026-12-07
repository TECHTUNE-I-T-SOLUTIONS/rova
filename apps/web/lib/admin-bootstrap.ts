import "server-only";

import { createSupabaseAdminClient } from "@/lib/supabase/admin";

export type InitialAdminSignupState = "ready" | "closed" | "not_configured" | "unavailable";

export async function getInitialAdminSignupState(): Promise<InitialAdminSignupState> {
  if (!process.env.SUPABASE_SECRET_KEY || (process.env.ROVA_ADMIN_SIGNUP_CODE?.length ?? 0) < 32) return "not_configured";
  try {
    const admin = createSupabaseAdminClient();
    const { count, error } = await admin.from("profile_roles")
      .select("profile_id,profiles!profile_roles_profile_id_fkey!inner(status)", { count: "exact", head: true })
      .eq("role", "super_admin")
      .is("revoked_at", null)
      .eq("profiles.status", "active");
    if (error) return "unavailable";
    return count ? "closed" : "ready";
  } catch {
    return "unavailable";
  }
}

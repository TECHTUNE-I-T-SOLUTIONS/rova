import { createApiSupabaseClient } from "@/lib/supabase/api";

export async function getAuthenticatedProfile(accessToken: string) {
  const supabase = createApiSupabaseClient(accessToken);
  if (!supabase) return { kind: "not_configured" as const };

  const { data: authData, error: authError } = await supabase.auth.getUser(accessToken);
  if (authError || !authData.user) return { kind: "unauthorized" as const };

  const { data: profile, error } = await supabase.from("profiles")
    .select("id,full_name,avatar_url,status,created_at,updated_at,profile_roles(role,campus_id,granted_at)")
    .eq("id", authData.user.id)
    .is("profile_roles.revoked_at", null)
    .maybeSingle();

  if (error) return { kind: "query_failed" as const };
  if (!profile) return { kind: "profile_missing" as const };
  if (profile.status !== "active") return { kind: "suspended" as const };

  return { kind: "ok" as const, profile: { ...profile, email: authData.user.email ?? null } };
}

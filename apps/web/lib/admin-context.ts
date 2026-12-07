import "server-only";

import { redirect } from "next/navigation";
import { connection } from "next/server";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export type AdminContext = {
  supabase: Awaited<ReturnType<typeof createSupabaseServerClient>>;
  user: { id: string; email?: string };
  profile: { id: string; full_name: string | null; status: string };
  roles: { id: string; role: "admin" | "super_admin" | "user"; campus_id: string | null; campuses?: { name: string }[] | { name: string } | null }[];
  isSuperAdmin: boolean;
};

export async function getAdminContext(): Promise<AdminContext | null> {
  // The admin route wraps this request-time check in a Suspense boundary.
  await connection();
  const supabase = await createSupabaseServerClient();
  const { data: { user }, error: authError } = await supabase.auth.getUser();
  if (authError && authError.name !== "AuthSessionMissingError") throw new Error("Could not verify the current Supabase session");
  if (!user) return null;
  const [profileResult, rolesResult] = await Promise.all([
    supabase.from("profiles").select("id,full_name,status").eq("id", user.id).maybeSingle(),
    supabase.from("profile_roles").select("id,role,campus_id,campuses(name)").eq("profile_id", user.id).is("revoked_at", null),
  ]);
  if (profileResult.error || rolesResult.error) throw new Error("Could not load the current ROVA access profile");
  const profile = profileResult.data;
  const roles = rolesResult.data;
  if (!profile || profile.status !== "active") return null;
  const activeRoles = (roles ?? []) as AdminContext["roles"];
  if (!activeRoles.some((role) => role.role === "admin" || role.role === "super_admin")) return null;
  return { supabase, user, profile, roles: activeRoles, isSuperAdmin: activeRoles.some((role) => role.role === "super_admin") };
}

export async function requireAdminContext() {
  const context = await getAdminContext();
  if (!context) redirect("/admin/sign-in");
  return context;
}

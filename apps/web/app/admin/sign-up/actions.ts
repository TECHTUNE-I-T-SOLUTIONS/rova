"use server";

import { timingSafeEqual } from "node:crypto";
import { headers } from "next/headers";
import { redirect } from "next/navigation";
import { z } from "zod";
import { getInitialAdminSignupState } from "@/lib/admin-bootstrap";
import { createSupabaseServerClient } from "@/lib/supabase/server";
import { createSupabaseAdminClient } from "@/lib/supabase/admin";

export type AdminSignupActionState = { kind: "idle" | "error" | "email_sent"; message: string };

function matchesSetupCode(supplied: string, expected: string) {
  const left = Buffer.from(supplied, "utf8");
  const right = Buffer.from(expected, "utf8");
  return left.length === right.length && timingSafeEqual(left, right);
}

function getAppOrigin(originHeader: string | null) {
  const configuredOrigin = process.env.NEXT_PUBLIC_SITE_URL;
  const candidate = configuredOrigin || originHeader;
  if (!candidate) return null;
  try {
    const url = new URL(candidate);
    if (url.protocol !== "https:" && url.hostname !== "localhost" && url.hostname !== "127.0.0.1") return null;
    return url.origin;
  } catch {
    return null;
  }
}

export async function createInitialAdminAction(_previous: AdminSignupActionState, formData: FormData): Promise<AdminSignupActionState> {
  const expectedCode = process.env.ROVA_ADMIN_SIGNUP_CODE;
  if (!expectedCode || expectedCode.length < 32) {
    return { kind: "error", message: "Initial admin setup is not configured on the server." };
  }

  const parsed = z.object({
    full_name: z.string().trim().min(2).max(100),
    email: z.string().trim().email().max(254),
    password: z.string().min(12).max(128),
    setup_code: z.string().min(32).max(256),
  }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) return { kind: "error", message: "Enter a valid name, email, 12-character password and setup code." };
  if (!matchesSetupCode(parsed.data.setup_code, expectedCode)) return { kind: "error", message: "The setup code is invalid." };

  const setupState = await getInitialAdminSignupState();
  if (setupState === "closed") return { kind: "error", message: "Initial admin setup has already been completed. Ask a Super Admin to grant additional access." };
  if (setupState !== "ready") return { kind: "error", message: "Admin setup is temporarily unavailable. Check the server configuration and try again." };

  const requestHeaders = await headers();
  const origin = getAppOrigin(requestHeaders.get("origin"));
  if (!origin) return { kind: "error", message: "The application URL is not configured for secure email confirmation." };
  const redirectTo = new URL("/auth/callback?next=%2Fadmin%2Fcomplete-signup", origin).toString();
  const supabase = await createSupabaseServerClient();
  const { data, error } = await supabase.auth.signUp({
    email: parsed.data.email,
    password: parsed.data.password,
    options: { data: { full_name: parsed.data.full_name }, emailRedirectTo: redirectTo },
  });
  if (error || !data.user || data.user.identities?.length === 0) {
    return { kind: "error", message: "We could not create that Auth account. Confirm the email address is available and try again." };
  }

  const service = createSupabaseAdminClient();
  const expiresAt = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString();
  const { error: claimError } = await service.from("initial_admin_signup_claims")
    .upsert({ profile_id: data.user.id, expires_at: expiresAt }, { onConflict: "profile_id" });
  if (claimError) {
    await service.auth.admin.deleteUser(data.user.id);
    return { kind: "error", message: "Admin setup could not be secured. The incomplete Auth account was removed; try again." };
  }

  if (!data.session) {
    return { kind: "email_sent", message: "Check your email and confirm the address within 24 hours. Your account becomes the first Super Admin only after confirmation." };
  }

  const { error: promotionError } = await supabase.rpc("complete_initial_admin_signup");
  if (promotionError) {
    await supabase.auth.signOut();
    redirect("/admin/sign-in?error=setup_complete");
  }
  redirect("/admin");
}

import { NextResponse, type NextRequest } from "next/server";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export async function GET(request: NextRequest) {
  const code = request.nextUrl.searchParams.get("code");
  const requested = request.nextUrl.searchParams.get("next") ?? "/admin";
  const next = requested.startsWith("/") && !requested.startsWith("//") ? requested : "/admin";
  if (code) {
    const supabase = await createSupabaseServerClient();
    const { error } = await supabase.auth.exchangeCodeForSession(code);
    if (!error && next === "/admin/complete-signup") {
      const { error: claimError } = await supabase.rpc("complete_initial_admin_signup");
      if (claimError) {
        await supabase.auth.signOut();
        return NextResponse.redirect(new URL("/admin/sign-up?error=claim", request.url));
      }
      return NextResponse.redirect(new URL("/admin", request.url));
    }
    if (!error) return NextResponse.redirect(new URL(next, request.url));
  }
  return NextResponse.redirect(new URL("/admin/sign-in?error=auth_callback", request.url));
}

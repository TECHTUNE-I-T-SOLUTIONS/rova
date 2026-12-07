import Link from "next/link";
import { Suspense } from "react";
import { ArrowLeft, ShieldCheck } from "lucide-react";
import { AdminSignupForm } from "@/components/admin-signup-form";
import { getInitialAdminSignupState } from "@/lib/admin-bootstrap";

type Props = { searchParams: Promise<{ error?: string }> };
function SignupStatusFallback() {
  return <main className="auth-page"><section className="auth-card" aria-busy="true"><Link className="brand auth-brand" href="/"><span>ROVA</span></Link><span className="eyebrow auth-eyebrow"><ShieldCheck size={14} /> ONE-TIME ADMIN SETUP</span><h1>Checking setup…</h1><p className="auth-copy">Verifying whether initial administrator setup is available.</p></section></main>;
}

async function AdminSignUpContent({ searchParams }: Props) {
  const { error } = await searchParams;
  const state = await getInitialAdminSignupState();
  if (state === "ready") return <AdminSignupForm />;
  const closed = state === "closed";
  const unavailable = state === "unavailable";
  const message = error === "claim"
    ? "The first-admin claim could not be completed. Sign in or contact the project owner; the database accepts only one initial Super Admin."
    : error === "setup_complete"
      ? "Initial admin setup was already completed. Sign in with the account that received Super Admin access."
      : closed
        ? "Initial admin setup has already been completed. A Super Admin can grant additional administrator access."
        : unavailable
          ? "ROVA could not check the setup status. Try again after the Supabase connection is available."
          : "The server-only setup code is not configured. The project owner must set ROVA_ADMIN_SIGNUP_CODE to a random value of at least 32 characters.";
  return <main className="auth-page"><Link className="auth-back-home" href="/admin/sign-in"><ArrowLeft size={15} /> Admin sign in</Link><section className="auth-card"><Link className="brand auth-brand" href="/"><span>ROVA</span></Link><span className="eyebrow auth-eyebrow"><ShieldCheck size={14} /> ONE-TIME ADMIN SETUP</span><h1>{closed ? "Setup is complete." : "Setup is unavailable."}</h1><p className="auth-copy">{message}</p><Link className="button button-primary auth-submit" href="/admin/sign-in">Go to admin sign in <ArrowLeft size={15} /></Link></section><p className="auth-legal">Initial admin creation is limited to one account. Regular registrations never receive admin roles.</p></main>;
}

export default function AdminSignUpPage({ searchParams }: Props) {
  return <Suspense fallback={<SignupStatusFallback />}><AdminSignUpContent searchParams={searchParams} /></Suspense>;
}

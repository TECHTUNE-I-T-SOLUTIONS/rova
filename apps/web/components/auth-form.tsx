"use client";

import Image from "next/image";
import Link from "next/link";
import { FormEvent, useState } from "react";
import { useRouter } from "next/navigation";
import { ArrowLeft, ArrowRight, Eye, EyeOff, KeyRound, LoaderCircle, Mail, ShieldCheck } from "lucide-react";
import { createSupabaseBrowserClient } from "@/lib/supabase/client";

export function AdminSignInForm() {
  const router = useRouter();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setBusy(true); setError("");
    try {
      const supabase = createSupabaseBrowserClient();
      const { data, error: signInError } = await supabase.auth.signInWithPassword({ email, password });
      if (signInError || !data.user) throw new Error("We couldn’t sign you in with those details.");
      const [{ data: profile }, { data: roles }] = await Promise.all([
        supabase.from("profiles").select("status").eq("id", data.user.id).maybeSingle(),
        supabase.from("profile_roles").select("role").eq("profile_id", data.user.id).is("revoked_at", null),
      ]);
      if (profile?.status !== "active") { await supabase.auth.signOut(); throw new Error("This account is not active. Contact your ROVA administrator."); }
      if (!roles?.some((role) => role.role === "admin" || role.role === "super_admin")) { await supabase.auth.signOut(); throw new Error("This account does not have admin workspace access."); }
      router.replace("/admin"); router.refresh();
    } catch (cause) { setError(cause instanceof Error ? cause.message : "Sign in failed. Please try again."); }
    finally { setBusy(false); }
  }
  return <AuthFrame eyebrow="ADMIN WORKSPACE" title="Welcome back." copy="Sign in with your ROVA administrator account to manage campus information.">
    <form className="auth-form" onSubmit={submit}>
      <label>Email address<span className="input-wrap"><Mail size={17} /><input type="email" autoComplete="email" required value={email} onChange={(event) => setEmail(event.target.value)} placeholder="you@university.edu.ng" /></span></label>
      <label>Password<span className="input-wrap"><KeyRound size={17} /><input type={showPassword ? "text" : "password"} autoComplete="current-password" required value={password} onChange={(event) => setPassword(event.target.value)} placeholder="Enter your password" /><button type="button" className="input-action" onClick={() => setShowPassword(!showPassword)} aria-label={showPassword ? "Hide password" : "Show password"}>{showPassword ? <EyeOff size={17} /> : <Eye size={17} />}</button></span></label>
      <div className="auth-utilities"><span><ShieldCheck size={14} /> Secure campus access</span><Link href="/admin/forgot-password">Forgot password?</Link></div>
      {error && <p className="form-alert" role="alert">{error}</p>}
      <button className="button button-primary auth-submit" disabled={busy}>{busy ? <><LoaderCircle size={16} className="spin" /> Signing in…</> : <>Sign in to workspace <ArrowRight size={16} /></>}</button>
    </form>
    <p className="auth-foot">Admin access is managed by an authorised ROVA Super Admin. <Link href="/admin/sign-up">First admin setup</Link> · <Link href="/contact">Need help?</Link></p>
  </AuthFrame>;
}

export function ForgotPasswordForm() {
  const [email, setEmail] = useState(""); const [busy, setBusy] = useState(false); const [sent, setSent] = useState(false); const [error, setError] = useState("");
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setBusy(true); setError("");
    try {
      const supabase = createSupabaseBrowserClient();
      const { error: resetError } = await supabase.auth.resetPasswordForEmail(email, { redirectTo: `${window.location.origin}/auth/callback?next=/admin/update-password` });
      if (resetError) throw resetError;
      setSent(true);
    } catch { setError("We couldn’t send a reset link right now. Check the address and try again."); }
    finally { setBusy(false); }
  }
  return <AuthFrame eyebrow="ACCOUNT RECOVERY" title={sent ? "Check your inbox." : "Reset your password."} copy={sent ? "If the address matches an ROVA account, a secure reset link is on its way." : "Enter the email address linked to your ROVA admin account."}>
    {!sent ? <form className="auth-form" onSubmit={submit}><label>Email address<span className="input-wrap"><Mail size={17} /><input type="email" autoComplete="email" required value={email} onChange={(event) => setEmail(event.target.value)} placeholder="you@university.edu.ng" /></span></label>{error && <p className="form-alert" role="alert">{error}</p>}<button className="button button-primary auth-submit" disabled={busy}>{busy ? "Sending…" : <>Send reset link <ArrowRight size={16} /></>}</button></form> : <div className="success-panel"><span className="success-check">✓</span><p>For security, we don’t confirm whether an email is registered.</p></div>}
    <Link className="auth-back" href="/admin/sign-in"><ArrowLeft size={15} /> Back to sign in</Link>
  </AuthFrame>;
}

export function UpdatePasswordForm() {
  const router = useRouter(); const [password, setPassword] = useState(""); const [busy, setBusy] = useState(false); const [error, setError] = useState(""); const [saved, setSaved] = useState(false);
  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setBusy(true); setError("");
    try { const supabase = createSupabaseBrowserClient(); const { error: updateError } = await supabase.auth.updateUser({ password }); if (updateError) throw updateError; setSaved(true); setTimeout(() => { router.replace("/admin"); router.refresh(); }, 900); }
    catch { setError("Your reset link may have expired. Request a new one and try again."); }
    finally { setBusy(false); }
  }
  return <AuthFrame eyebrow="ACCOUNT RECOVERY" title={saved ? "Password updated." : "Choose a new password."} copy={saved ? "Your new password is ready. Redirecting you to the workspace." : "Use at least 10 characters. Avoid reusing a password from another account."}>
    {!saved && <form className="auth-form" onSubmit={submit}><label>New password<span className="input-wrap"><KeyRound size={17} /><input type="password" autoComplete="new-password" required minLength={10} value={password} onChange={(event) => setPassword(event.target.value)} placeholder="At least 10 characters" /></span></label>{error && <p className="form-alert" role="alert">{error}</p>}<button className="button button-primary auth-submit" disabled={busy}>{busy ? "Updating…" : <>Update password <ArrowRight size={16} /></>}</button></form>}
  </AuthFrame>;
}

function AuthFrame({ eyebrow, title, copy, children }: { eyebrow: string; title: string; copy: string; children: React.ReactNode }) {
  return <main className="auth-page"><Link className="auth-back-home" href="/"><ArrowLeft size={15} /> Back to ROVA</Link><section className="auth-card"><Link className="brand auth-brand" href="/"><Image src="/logo.png" alt="" width={42} height={42} priority /><span>ROVA</span></Link><span className="eyebrow auth-eyebrow">{eyebrow}</span><h1>{title}</h1><p className="auth-copy">{copy}</p>{children}</section><p className="auth-legal">By continuing, you agree to ROVA’s <Link href="/terms">Terms</Link> and <Link href="/privacy">Privacy Notice</Link>.</p></main>;
}

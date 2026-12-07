"use client";

import Image from "next/image";
import Link from "next/link";
import { useActionState } from "react";
import { ArrowLeft, ArrowRight, KeyRound, LoaderCircle, Mail, ShieldCheck, UserRound } from "lucide-react";
import { createInitialAdminAction, type AdminSignupActionState } from "@/app/admin/sign-up/actions";

const initialState: AdminSignupActionState = { kind: "idle", message: "" };

export function AdminSignupForm() {
  const [state, action, pending] = useActionState(createInitialAdminAction, initialState);
  return <main className="auth-page"><Link className="auth-back-home" href="/admin/sign-in"><ArrowLeft size={15} /> Admin sign in</Link><section className="auth-card"><Link className="brand auth-brand" href="/"><Image src="/logo.png" alt="" width={42} height={42} priority /><span>ROVA</span></Link><span className="eyebrow auth-eyebrow"><ShieldCheck size={14} /> ONE-TIME ADMIN SETUP</span><h1>Create the first admin.</h1><p className="auth-copy">This private setup creates your Supabase Auth account and grants Super Admin access once. Later administrator access is managed inside ROVA.</p>
    {state.kind === "email_sent" ? <div className="success-panel signup-success"><span className="success-check">✓</span><p>{state.message}</p></div> : <form className="auth-form" action={action}>
      <label>Full name<span className="input-wrap"><UserRound size={17} /><input name="full_name" autoComplete="name" required minLength={2} maxLength={100} placeholder="Your name" /></span></label>
      <label>Administrator email<span className="input-wrap"><Mail size={17} /><input name="email" type="email" autoComplete="email" required maxLength={254} placeholder="you@university.edu.ng" /></span></label>
      <label>Password<span className="input-wrap"><KeyRound size={17} /><input name="password" type="password" autoComplete="new-password" required minLength={12} maxLength={128} placeholder="At least 12 characters" /></span></label>
      <label>One-time setup code<span className="input-wrap"><ShieldCheck size={17} /><input name="setup_code" type="password" autoComplete="off" required minLength={32} maxLength={256} placeholder="From ROVA_ADMIN_SIGNUP_CODE" /></span><span className="field-hint">The code is checked on the server and is never stored with your account.</span></label>
      {state.kind === "error" && <p className="form-alert" role="alert">{state.message}</p>}
      <button className="button button-primary auth-submit" disabled={pending}>{pending ? <><LoaderCircle size={16} className="spin" /> Creating account…</> : <>Create first admin account <ArrowRight size={16} /></>}</button>
    </form>}
    <p className="auth-foot">This route closes after the first active Super Admin is created. <Link href="/admin/sign-in">Already have access?</Link></p>
  </section><p className="auth-legal">Admin setup access is protected by a server-only setup code and Supabase Auth.</p></main>;
}

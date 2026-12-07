"use client";

import Image from "next/image";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Bell, ChevronDown, Compass, LogOut, Menu, PanelLeftClose, PanelLeftOpen, X, AlertTriangle } from "lucide-react";
import { createSupabaseBrowserClient } from "@/lib/supabase/client";
import { AdminNavLinks } from "@/components/admin-nav-links";

export function AdminShell({ children, name, email, isSuperAdmin, campusName }: { children: React.ReactNode; name: string; email: string; isSuperAdmin: boolean; campusName: string }) {
  const router = useRouter();
  const [open, setOpen] = useState(false);
  const [collapsed, setCollapsed] = useState(false);
  const [confirmLogout, setConfirmLogout] = useState(false);
  async function signOut() {
    const supabase = createSupabaseBrowserClient();
    await supabase.auth.signOut();
    router.replace("/admin/sign-in");
    router.refresh();
  }
  return <div className={`admin-layout ${collapsed ? "sidebar-is-collapsed" : ""}`}>
    <aside className={`admin-sidebar ${open ? "sidebar-open" : ""} ${collapsed ? "sidebar-collapsed" : ""}`}>
      <div className="admin-brand-row"><Link className="brand admin-brand" href="/admin"><Image src="/logo.png" alt="" width={38} height={38} priority /><span>ROVA</span></Link><button className="icon-button sidebar-close" onClick={() => setOpen(false)} aria-label="Close navigation"><X size={18} /></button><button className="icon-button sidebar-collapse" aria-controls="admin-navigation" aria-expanded={!collapsed} onClick={() => setCollapsed((value) => !value)} aria-label={collapsed ? "Expand sidebar" : "Collapse sidebar"} title={collapsed ? "Expand sidebar" : "Collapse sidebar"}>{collapsed ? <PanelLeftOpen size={17} /> : <PanelLeftClose size={17} />}</button></div>
      <div className="workspace-label" title="Admin navigation group">ADMINISTRATION <ChevronDown size={13} /></div><div className="workspace-chip" title={`${campusName} · access scope`}><span className="workspace-mark"><Compass size={17} /></span><span><strong>Campus access</strong><small>{campusName}</small></span></div>
      <div id="admin-navigation"><AdminNavLinks isSuperAdmin={isSuperAdmin} close={() => setOpen(false)} collapsed={collapsed} /></div>
      <div className="sidebar-bottom"><div className="admin-user"><span className="avatar">{(name || email).slice(0, 1).toUpperCase()}</span><span className="user-summary"><strong>{name || "ROVA admin"}</strong><small>{email}</small></span><button className="icon-button logout-button" onClick={() => setConfirmLogout(true)} aria-label="Sign out" title="Sign out"><LogOut size={16} /></button></div><div className="sidebar-footnote"><span className="status-dot" /> <span>Role-scoped access</span></div></div>
    </aside>
    {open && <button className="sidebar-backdrop" onClick={() => setOpen(false)} aria-label="Close menu" />}
    <div className="admin-main"><header className="admin-topbar"><button className="icon-button mobile-menu" onClick={() => setOpen(true)} aria-label="Open navigation"><Menu size={19} /></button><div className="topbar-context"><span className="topbar-dot" /> {campusName.toUpperCase()}</div><div className="topbar-right"><span className="role-badge">{isSuperAdmin ? "SUPER ADMIN" : "CAMPUS ADMIN"}</span><button className="icon-button topbar-notice" onClick={() => router.push("/admin/notifications")} aria-label="View notifications"><Bell size={18} /></button><button className="avatar topbar-avatar" onClick={() => setConfirmLogout(true)} aria-label="Sign out" title="Sign out">{(name || email).slice(0, 1).toUpperCase()}</button></div></header><main className="admin-content">{children}</main><footer className="admin-footer"><span>ROVA Operations</span><span>Campus information is subject to verification.</span><Link href="/contact">Get support</Link></footer></div>
    {confirmLogout && <div className="confirm-overlay" role="presentation" onMouseDown={(event) => { if (event.target === event.currentTarget) setConfirmLogout(false); }}><section className="confirm-dialog" role="alertdialog" aria-modal="true" aria-labelledby="logout-title" aria-describedby="logout-description"><span className="confirm-icon"><AlertTriangle size={20} /></span><h2 id="logout-title">Sign out of ROVA?</h2><p id="logout-description">You’ll need to sign in again to access campus administration.</p><div className="confirm-actions"><button type="button" className="button button-quiet" onClick={() => setConfirmLogout(false)}>Stay signed in</button><button type="button" className="button button-danger" onClick={() => void signOut()}>Sign out</button></div></section></div>}
  </div>;
}

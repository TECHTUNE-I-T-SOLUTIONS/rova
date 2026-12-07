"use client";

import Link from "next/link";
import { Suspense } from "react";
import { usePathname } from "next/navigation";
import { Activity, Bell, Building2, FileWarning, FileUp, LayoutDashboard, Layers3, Map, MapPin, Route, ShieldCheck, Users } from "lucide-react";

const items = [
  { href: "/admin", label: "Overview", icon: LayoutDashboard },
  { href: "/admin/locations", label: "Locations", icon: MapPin },
  { href: "/admin/categories", label: "Place categories", icon: Layers3 },
  { href: "/admin/verification", label: "Verification queue", icon: ShieldCheck },
  { href: "/admin/reports", label: "Campus reports", icon: FileWarning },
  { href: "/admin/campuses", label: "Campuses", icon: Building2 },
  { href: "/admin/map", label: "GIS workspace", icon: Map },
  { href: "/admin/imports", label: "GeoJSON imports", icon: FileUp },
  { href: "/admin/routing", label: "Path review", icon: Route },
  { href: "/admin/notifications", label: "Notifications", icon: Bell },
];

function NavLinks({ isSuperAdmin, close, collapsed }: { isSuperAdmin: boolean; close: () => void; collapsed: boolean }) {
  const pathname = usePathname();
  return <>
    {items.map(({ href, label, icon: Icon }) => <Link key={href} href={href} title={collapsed ? label : undefined} aria-label={collapsed ? label : undefined} onClick={close} className={`admin-nav-link ${pathname === href || (href !== "/admin" && pathname.startsWith(`${href}/`)) ? "active" : ""}`}><Icon size={17} strokeWidth={1.8} /><span>{label}</span>{label === "Verification queue" && <span className="nav-status" />}</Link>)}
    {isSuperAdmin && <Link href="/admin/users" title={collapsed ? "User access" : undefined} aria-label={collapsed ? "User access" : undefined} onClick={close} className={`admin-nav-link ${pathname.startsWith("/admin/users") ? "active" : ""}`}><Users size={17} strokeWidth={1.8} /><span>User access</span></Link>}
    <span className="nav-divider" /><Link title={collapsed ? "Activity log" : undefined} aria-label={collapsed ? "Activity log" : undefined} className={`admin-nav-link ${pathname.startsWith("/admin/activity") ? "active" : ""}`} href="/admin/activity" onClick={close}><Activity size={17} /><span>Activity log</span></Link>
  </>;
}

export function AdminNavLinks({ isSuperAdmin, close, collapsed }: { isSuperAdmin: boolean; close: () => void; collapsed: boolean }) {
  return <Suspense fallback={<div className="admin-nav-placeholder" aria-hidden="true" />}><nav className="admin-nav" aria-label="Admin workspace"><NavLinks isSuperAdmin={isSuperAdmin} close={close} collapsed={collapsed} /></nav></Suspense>;
}

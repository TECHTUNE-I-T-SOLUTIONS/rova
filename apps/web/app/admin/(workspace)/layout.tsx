import { Suspense } from "react";
import { AdminShell } from "@/components/admin-shell";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;

async function AuthenticatedWorkspace({ children }: { children: React.ReactNode }) {
  const context = await requireAdminContext();
  const campusName = context.isSuperAdmin ? "All campuses" : relationOne(context.roles.find((role) => role.role === "admin")?.campuses)?.name ?? "Assigned campus";
  return <AdminShell name={context.profile.full_name ?? ""} email={context.user.email ?? "Admin"} isSuperAdmin={context.isSuperAdmin} campusName={campusName}>{children}</AdminShell>;
}

function WorkspaceLoading() {
  return <div className="workspace-loading" role="status" aria-live="polite"><div className="workspace-loading-sidebar"><span /><span /><span /><span /><span /></div><div className="workspace-loading-main"><div className="workspace-loading-topbar" /><div className="workspace-loading-content"><span /><span /><span /><div /></div></div><span className="sr-only">Loading the campus administration workspace…</span></div>;
}

export default function WorkspaceLayout({ children }: { children: React.ReactNode }) {
  return <Suspense fallback={<WorkspaceLoading />}><AuthenticatedWorkspace>{children}</AuthenticatedWorkspace></Suspense>;
}

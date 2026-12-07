import { notFound } from "next/navigation";
import { KeyRound } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { changeProfileStatusAction, grantRoleAction, revokeRoleAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";
import { AdminAccessForm } from "@/components/admin-access-form";
import { ConfirmActionForm } from "@/components/confirm-action-form";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function UsersPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const context = await requireAdminContext();
  if (!context.isSuperAdmin) notFound();
  const [profilesQuery, rolesQuery, campusesQuery] = await Promise.all([
    context.supabase.from("profiles").select("id,full_name,status,created_at").order("created_at", { ascending: false }).limit(150),
    context.supabase.from("profile_roles").select("id,profile_id,role,campus_id,revoked_at,campuses(name)").order("granted_at", { ascending: false }).limit(500),
    context.supabase.from("campuses").select("id,name").eq("status", "active").order("name"),
  ]);
  const profiles = profilesQuery.data ?? []; const roles = rolesQuery.data ?? []; const campuses = campusesQuery.data ?? [];
  const rolesByProfile = new Map<string, typeof roles>();
  roles.forEach((role) => rolesByProfile.set(role.profile_id, [...(rolesByProfile.get(role.profile_id) ?? []), role]));
  const dbError = profilesQuery.error || rolesQuery.error || campusesQuery.error;
  return <>
    <PageHeading eyebrow="ACCESS CONTROL" title="User access" description="Review accounts and manage scoped campus roles. New accounts start as regular users." />
    {success && <div className="inline-success">Access change saved to Supabase and recorded in the admin activity trail.</div>}{error && <div className="form-error">{error}</div>}{dbError && <DataUnavailable message="User access could not be loaded. Confirm this account has an active Super Admin role." />}
    <div className="content-columns"><section>
      {!profiles.length && !dbError ? <div className="surface"><EmptyState title="No user profiles yet" detail="Profiles are created automatically when people register through Supabase Auth." /></div> : <div className="admin-card-grid user-card-grid">{profiles.map((profile) => {
        const assignments = rolesByProfile.get(profile.id) ?? []; const active = assignments.filter((role) => !role.revoked_at); const isSelf = profile.id === context.user.id;
        return <article className="record-card user-card" key={profile.id}><div className="record-card-heading"><div className="record-card-title"><span className="avatar user-card-avatar">{(profile.full_name || "U").slice(0, 1).toUpperCase()}</span><div><h2>{profile.full_name || "Name not provided"}</h2><p>Profile {profile.id.slice(0, 8)} · joined {new Date(profile.created_at).toLocaleDateString("en", { month: "short", year: "numeric" })}</p></div></div><span className={`status-pill ${profile.status}`}>{profile.status}</span></div><div className="user-card-roles"><strong>Active access</strong>{active.length ? active.map((role) => <div className="role-assignment" key={role.id}><span className={`status-pill ${role.role === "user" ? "" : "active"}`}>{role.role.replaceAll("_", " ")}</span><small>{relationOne(role.campuses)?.name ?? (role.role === "super_admin" ? "Global" : "All campuses")}</small>{role.role !== "user" && <ConfirmActionForm action={revokeRoleAction} title="Revoke administrator role?" description="This account will lose the access granted by this role. You can grant access again later." triggerLabel="Revoke" confirmLabel="Revoke role" buttonClassName="table-action danger" disabled={isSelf && role.role === "super_admin"}><input type="hidden" name="assignment_id" value={role.id} /></ConfirmActionForm>}</div>) : <span className="table-secondary">No active assignment</span>}</div><div className="user-card-controls">{profile.status === "active" ? <ConfirmActionForm action={changeProfileStatusAction} title="Suspend this account?" description="The user will lose access to ROVA until a Super Admin restores the account." triggerLabel="Suspend account" confirmLabel="Suspend account" buttonClassName="table-action danger" disabled={isSelf}><input type="hidden" name="profile_id" value={profile.id} /><input type="hidden" name="status" value="suspended" /></ConfirmActionForm> : <form action={changeProfileStatusAction}><input type="hidden" name="profile_id" value={profile.id} /><input type="hidden" name="status" value="active" /><button className="table-action primary">Restore account</button></form>}{isSelf && <small>You cannot suspend or revoke your own access.</small>}</div></article>;
      })}</div>}<p className="field-hint" style={{ marginTop: 10 }}>Email addresses are held by Supabase Auth and are intentionally not copied into the public profiles table. User identities are represented by their profile name and short ID here.</p></section>
      <aside className="side-note role-form-note"><h3><KeyRound size={15} style={{ verticalAlign: "middle", marginRight: 6 }} />Grant admin access</h3><p>Roles apply to existing active profiles. Campus admins can work only within their assigned campuses.</p><AdminAccessForm action={grantRoleAction} profiles={profiles} campuses={campuses} /></aside>
    </div>
  </>;
}

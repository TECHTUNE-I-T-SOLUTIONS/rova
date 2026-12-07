"use client";

import { useState } from "react";
import { UserRoundCog } from "lucide-react";
import type { grantRoleAction } from "@/app/admin/(workspace)/actions";

type FormAction = typeof grantRoleAction;
type ProfileOption = { id: string; full_name: string | null; status: string };
type CampusOption = { id: string; name: string };

export function AdminAccessForm({ action, profiles, campuses }: { action: FormAction; profiles: ProfileOption[]; campuses: CampusOption[] }) {
  const [role, setRole] = useState("admin");
  const eligibleProfiles = profiles.filter((profile) => profile.status === "active");
  return <form action={action} className="role-form">
    <div className="form-field"><label htmlFor="profile_id">User profile</label><select id="profile_id" name="profile_id" required defaultValue=""><option value="" disabled>Select a user</option>{eligibleProfiles.map((profile) => <option key={profile.id} value={profile.id}>{profile.full_name || "Name not provided"} · {profile.id.slice(0, 8)}</option>)}</select>{!eligibleProfiles.length && <span className="field-hint">There are no active user profiles to assign yet.</span>}</div>
    <div className="form-field"><label htmlFor="role">Role</label><select id="role" name="role" value={role} onChange={(event) => setRole(event.target.value)}><option value="admin">Campus admin</option><option value="super_admin">Super Admin</option></select></div>
    <div className="form-field"><label htmlFor="campus_id">Campus scope</label><select id="campus_id" name="campus_id" required={role === "admin"} disabled={role === "super_admin"} defaultValue=""><option value="">{role === "super_admin" ? "Global access" : "Select a campus"}</option>{campuses.map((campus) => <option key={campus.id} value={campus.id}>{campus.name}</option>)}</select><span className="field-hint">{role === "admin" ? "Campus admins can only manage their assigned campus." : "Super Admin access applies across all campuses."}</span></div>
    <button className="button button-primary" type="submit" disabled={!eligibleProfiles.length || (role === "admin" && !campuses.length)}><UserRoundCog size={14} /> Grant role</button>
  </form>;
}

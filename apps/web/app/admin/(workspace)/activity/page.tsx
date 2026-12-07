import { Activity } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;
export default async function ActivityPage() {
  const { supabase } = await requireAdminContext();
  const { data, error } = await supabase.from("admin_activity").select("id,action,entity_type,entity_id,metadata,created_at,profiles(full_name),campuses(name)").order("created_at", { ascending: false }).limit(100);
  const rows = data ?? [];
  return <><PageHeading eyebrow="AUDIT TRAIL" title="Activity log" description="Administrative changes visible within your campus access scope." />{error && <DataUnavailable message="The activity log could not be loaded for this account." />}<div className="table-wrap"><table className="data-table"><thead><tr><th>Action</th><th>Entity</th><th>Campus</th><th>Actor</th><th>Time</th></tr></thead><tbody>{!rows.length && !error ? <tr><td colSpan={5}><EmptyState title="No administrative activity yet" detail="Role and location changes are recorded here as the workspace is used." /></td></tr> : rows.map((row) => <tr key={row.id}><td className="table-primary"><Activity size={13} style={{ display: "inline", marginRight: 6 }} />{row.action.replaceAll(".", " · ").replaceAll("_", " ")}</td><td>{row.entity_type}{row.entity_id && <span className="table-secondary">{row.entity_id.slice(0, 8)}…</span>}</td><td>{relationOne(row.campuses)?.name ?? "Global"}</td><td>{relationOne(row.profiles)?.full_name ?? "System"}</td><td>{new Date(row.created_at).toLocaleString("en", { dateStyle: "medium", timeStyle: "short" })}</td></tr>)}</tbody></table></div><p className="field-hint" style={{ marginTop: 10 }}>Audit events are recorded by protected database functions and triggers. The list is limited to the latest 100 events.</p></>;
}

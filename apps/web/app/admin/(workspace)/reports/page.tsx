import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { updateReportAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";
import { FileWarning } from "lucide-react";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function ReportsPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase } = await requireAdminContext();
  const { data, error: dbError } = await supabase.from("location_reports").select("id,campus_id,location_id,submitted_by,report_type,details,status,created_at,locations(name),campuses(name)").order("created_at", { ascending: false }).limit(100);
  const rows = data ?? [];
  return <>
    <PageHeading eyebrow="COMMUNITY FEEDBACK" title="Campus reports" description="Review location corrections and other issues submitted by campus users." />
    {success && <div className="inline-success">Report status updated. The database records the responsible admin and notifies the report author.</div>}{error && <div className="form-error">{error}</div>}
    {dbError && <DataUnavailable message="Reports could not be loaded. Check your campus role and database connection." />}
    {!rows.length && !dbError ? <section className="surface"><EmptyState title="No reports to review" detail="Reports submitted by students and visitors will appear here." /></section> : <div className="admin-card-grid">{rows.map((row) => <article className="record-card report-card" key={row.id}><div className="record-card-heading"><div className="record-card-title"><span className="record-card-icon report-icon"><FileWarning size={16} /></span><div><h2>{row.report_type.replaceAll("_", " ")}</h2><p>{new Date(row.created_at).toLocaleDateString("en", { day: "numeric", month: "short", year: "numeric" })}</p></div></div><span className={`status-pill ${row.status}`}>{row.status}</span></div><p className="report-details">{row.details}</p><dl className="record-card-facts"><div><dt>Location</dt><dd>{relationOne(row.locations)?.name ?? "Not linked to a location"}</dd></div><div><dt>Campus</dt><dd>{relationOne(row.campuses)?.name ?? "—"}</dd></div></dl>{row.status === "resolved" || row.status === "rejected" ? <span className="card-closed-label">Report closed</span> : <form action={updateReportAction} className="report-update-form"><input type="hidden" name="id" value={row.id} /><label htmlFor={`report-status-${row.id}`}>Update status</label><div><select id={`report-status-${row.id}`} className="filter-select" name="status" defaultValue={row.status}><option value="pending">Pending</option><option value="reviewing">Reviewing</option><option value="resolved">Resolved</option><option value="rejected">Rejected</option></select><button className="button button-primary button-small">Save update</button></div></form>}</article>)}</div>}
    <p className="field-hint" style={{ marginTop: 12 }}>Report updates are campus scoped by database policy and generate a notification for the person who submitted the report.</p>
  </>;
}

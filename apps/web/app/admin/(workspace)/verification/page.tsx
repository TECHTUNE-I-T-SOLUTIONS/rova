import { Check, X } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { setLocationVerificationAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";
import { MapPin } from "lucide-react";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string; location?: string }> };
export default async function VerificationPage({ searchParams }: Props) {
  const { success, error, location } = await searchParams;
  const { supabase } = await requireAdminContext();
  let query = supabase.from("locations").select("id,name,slug,description,building_code,point,verification_status,updated_at,campuses(name),location_categories(name)").in("verification_status", ["draft", "pending_verification", "rejected"]).order("updated_at", { ascending: true }).limit(100);
  if (location) query = query.eq("id", location);
  const { data, error: dbError } = await query;
  const rows = data ?? [];
  return <>
    <PageHeading eyebrow="QUALITY CONTROL" title="Verification queue" description="Review location details before ROVA makes them available to campus users." />
    {success && <div className="inline-success">Verification status saved. The audit record and user notification are written by database triggers.</div>}{error && <div className="form-error">{error}</div>}
    {dbError && <DataUnavailable message="The verification queue could not be loaded. Check your campus role and database connection." />}
    <div className="surface" style={{ padding: "17px 18px", marginBottom: 12 }}><div className="section-title"><div><h2>Review before publishing</h2><p>Check the place name, campus, category and geographic record in your field workflow.</p></div><span className="status-pill pending">{rows.length} awaiting review</span></div></div>
    {!rows.length && !dbError ? <section className="surface"><EmptyState title="Verification queue is clear" detail="New drafts and submitted locations will appear here for review." /></section> : <div className="admin-card-grid">{rows.map((row) => <article className="record-card" key={row.id}><div className="record-card-heading"><div className="record-card-title"><span className="record-card-icon"><MapPin size={16} /></span><div><h2>{row.name}</h2><p>{row.building_code || row.slug}</p></div></div><span className={`status-pill ${row.verification_status}`}>{row.verification_status.replaceAll("_", " ")}</span></div>{row.description && <p className="report-details">{row.description}</p>}<dl className="record-card-facts"><div><dt>Campus</dt><dd>{relationOne(row.campuses)?.name ?? "—"}</dd></div><div><dt>Category</dt><dd>{relationOne(row.location_categories)?.name ?? "Uncategorised"}</dd></div><div><dt>Updated</dt><dd>{new Date(row.updated_at).toLocaleDateString("en", { day: "numeric", month: "short" })}</dd></div></dl>{!row.point && <div className="card-inline-warning">Coordinates needed before verification</div>}<div className="card-action-row"><form action={setLocationVerificationAction}><input type="hidden" name="id" value={row.id} /><input type="hidden" name="verification_status" value="verified" /><button className="table-action primary" disabled={!row.point}><Check size={12} /> Verify</button></form><form action={setLocationVerificationAction}><input type="hidden" name="id" value={row.id} /><input type="hidden" name="verification_status" value="rejected" /><button className="table-action danger"><X size={12} /> Needs changes</button></form></div></article>)}</div>}
    <p className="field-hint" style={{ marginTop: 12 }}>Database policy enforces campus scope and verified geometry is required before publication. Each decision is attributed to your account.</p>
  </>;
}

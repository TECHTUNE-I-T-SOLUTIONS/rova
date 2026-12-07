import { Check, Map, Route, X } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { verifyPathSegmentAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };

export default async function RoutingReviewPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase } = await requireAdminContext();
  const { data, error: dbError } = await supabase.from("path_segments")
    .select("id,name,segment_type,accessibility_status,verification_status,status,updated_at,campuses(name)")
    .in("verification_status", ["draft", "pending_verification", "rejected"])
    .eq("status", "active").order("updated_at", { ascending: true }).limit(100);
  const rows = data ?? [];
  return <>
    <PageHeading eyebrow="ROUTING NETWORK" title="Path review" description="Review imported pedestrian paths before they enter the verified campus routing network." />
    {success && <div className="inline-success">Path status saved and recorded in the admin activity log.</div>}{error && <div className="form-error">{error}</div>}
    {dbError && <DataUnavailable message="Path records could not be loaded for your campus role." />}
    <div className="inline-alert"><Route size={15} /> Only verified path segments and their connected nodes can be used by routing clients.</div>
    {!rows.length && !dbError ? <section className="surface"><EmptyState title="Path review queue is clear" detail="Unverified paths created through GeoJSON imports will appear here." /></section> : <div className="admin-card-grid route-card-grid">{rows.map((path) => <article className="record-card" key={path.id}><div className="record-card-heading"><div className="record-card-title"><span className="record-card-icon"><Map size={16} /></span><div><h2>{path.name || "Unnamed path"}</h2><p>{path.id.slice(0, 8)}</p></div></div><span className={`status-pill ${path.verification_status}`}>{path.verification_status.replaceAll("_", " ")}</span></div><dl className="record-card-facts"><div><dt>Campus</dt><dd>{relationOne(path.campuses)?.name ?? "—"}</dd></div><div><dt>Path type</dt><dd>{path.segment_type.replaceAll("_", " ")}</dd></div><div><dt>Accessibility</dt><dd>{path.accessibility_status}</dd></div><div><dt>Updated</dt><dd>{new Date(path.updated_at).toLocaleDateString("en", { day: "numeric", month: "short" })}</dd></div></dl><div className="card-action-row"><form action={verifyPathSegmentAction}><input type="hidden" name="id" value={path.id} /><input type="hidden" name="verification_status" value="verified" /><button className="table-action primary"><Check size={12} /> Verify</button></form><form action={verifyPathSegmentAction}><input type="hidden" name="id" value={path.id} /><input type="hidden" name="verification_status" value="rejected" /><button className="table-action danger"><X size={12} /> Needs changes</button></form></div></article>)}</div>}
  </>;
}

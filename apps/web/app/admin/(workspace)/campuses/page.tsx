import { Building2, Plus, Save } from "lucide-react";
import Link from "next/link";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { createCampusAction, updateCampusAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function CampusesPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase, isSuperAdmin } = await requireAdminContext();
  const { data, error: dbError } = await supabase.from("campuses").select("id,name,slug,description,status,created_at").eq("status", "active").order("name");
  const campuses = data ?? [];
  const locationCounts = await Promise.all(campuses.map((campus) => supabase.from("locations").select("id", { count: "exact", head: true }).eq("campus_id", campus.id)));
  return <>
    <PageHeading eyebrow="CAMPUS CONFIGURATION" title="Campuses" description="Campuses are the boundary for location records, map data and admin permissions." />
    {success && <div className="inline-success">Campus changes saved.</div>}{error && <div className="form-error">{error}</div>}{dbError && <DataUnavailable message="Campuses could not be loaded. Check your ROVA database access." />}
    {!campuses.length && !dbError ? <section className="surface"><EmptyState title="No campus records yet" detail="A Super Admin can add the first campus. Campus geometry can be loaded through a validated GIS import." /></section> : <div className="campus-card-grid">{campuses.map((campus, index) => <article className="campus-card" key={campus.id}><div className="campus-card-heading"><span className="campus-card-icon"><Building2 size={18} /></span><div><h2>{campus.name}</h2><span className="campus-slug">{campus.slug}</span></div><span className="status-pill active">Active</span></div><p className="campus-description">{campus.description || "No description provided."}</p><div className="campus-facts"><div><span>Locations</span><strong>{locationCounts[index].error ? "Unavailable" : locationCounts[index].count ?? 0}</strong></div><div><span>Created</span><strong>{new Date(campus.created_at).toLocaleDateString("en", { month: "short", day: "numeric", year: "numeric" })}</strong></div></div><details className="campus-edit"><summary>Edit campus</summary><form action={updateCampusAction} className="campus-edit-form"><input type="hidden" name="id" value={campus.id} /><label>Campus name<input name="name" required minLength={2} maxLength={120} defaultValue={campus.name} /></label><label>Campus slug<input name="slug" required pattern="[a-z0-9]+(?:-[a-z0-9]+)*" defaultValue={campus.slug} /></label><label className="campus-description-field">Description<textarea name="description" maxLength={1000} defaultValue={campus.description ?? ""} /></label><div className="campus-edit-actions"><Link className="button button-quiet" href="/admin/campuses">Cancel</Link><button className="button button-primary" type="submit"><Save size={14} /> Save changes</button></div></form></details></article>)}</div>}
    {isSuperAdmin && <section className="surface form-card" style={{ marginTop: 16 }}><h2><Building2 size={16} style={{ verticalAlign: "middle", marginRight: 7 }} />Add a campus</h2><form action={createCampusAction}><div className="form-grid"><div className="form-field"><label htmlFor="campus_name">Campus name</label><input id="campus_name" name="name" required minLength={2} maxLength={120} placeholder="University of Ilorin - Main Campus" /></div><div className="form-field"><label htmlFor="campus_slug">Slug</label><input id="campus_slug" name="slug" required pattern="[a-z0-9]+(?:-[a-z0-9]+)*" placeholder="unilorin-main" /></div><div className="form-field full"><label htmlFor="campus_description">Description</label><textarea id="campus_description" name="description" maxLength={1000} placeholder="Optional campus description" /></div></div><div className="form-actions"><button className="button button-primary" type="submit"><Plus size={14} /> Create campus</button></div></form></section>}
    {!isSuperAdmin && <p className="field-hint" style={{ marginTop: 14 }}>Campus creation is limited to Super Admins. Contact your ROVA Super Admin if another campus needs to be added.</p>}
    <p className="field-hint" style={{ marginTop: 14 }}>Campus boundaries are managed through the GIS import workflow; campuses without recorded boundaries do not get automatic spatial containment checks.</p>
  </>;
}

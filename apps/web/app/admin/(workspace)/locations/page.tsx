import Link from "next/link";
import { ArrowUpRight, MapPin, Plus, Search } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;

type Props = { searchParams: Promise<{ q?: string; success?: string; error?: string }> };
export default async function LocationsPage({ searchParams }: Props) {
  const { q = "", success, error } = await searchParams;
  const { supabase } = await requireAdminContext();
  let query = supabase.from("locations").select("id,name,slug,building_code,verification_status,status,updated_at,campuses(name),location_categories(name)").order("updated_at", { ascending: false }).limit(100);
  if (q.trim()) query = query.ilike("name", `%${q.trim().replace(/[%_,]/g, " ")}%`);
  const { data, error: dbError } = await query;
  const rows = data ?? [];
  return <>
    <PageHeading eyebrow="CAMPUS DATA" title="Locations" description="Manage place records in your assigned campus scope." action={<Link className="button button-primary" href="/admin/locations/new"><Plus size={15} /> Add location</Link>} />
    {success && <div className="inline-success">Location record created. It starts as a draft and must pass verification before appearing in the public directory.</div>}
    {error && <div className="form-error">{error}</div>}
    {dbError && <DataUnavailable message="Location records could not be loaded. Check your campus assignment and database connection." />}
    <form className="toolbar" action="/admin/locations"><label className="search-box"><Search size={15} /><input type="search" name="q" defaultValue={q} placeholder="Search location names" /></label><span className="table-secondary">{dbError ? "Unavailable" : `${rows.length} records shown`}</span></form>
    {!rows.length && !dbError ? <section className="surface"><EmptyState title="No campus locations yet" detail="Add a location record to begin building verified campus data." action={<Link className="button button-primary button-small" href="/admin/locations/new"><Plus size={14} /> Add location</Link>} /></section> : <div className="admin-card-grid">{rows.map((row) => <article className="record-card location-card" key={row.id}><div className="record-card-heading"><div className="record-card-title"><span className="record-card-icon"><MapPin size={16} /></span><div><h2>{row.name}</h2><p>{row.building_code || row.slug}</p></div></div><span className={`status-pill ${row.verification_status}`}>{row.verification_status.replaceAll("_", " ")}</span></div><dl className="record-card-facts"><div><dt>Campus</dt><dd>{relationOne(row.campuses)?.name ?? "—"}</dd></div><div><dt>Category</dt><dd>{relationOne(row.location_categories)?.name ?? "Uncategorised"}</dd></div><div><dt>Updated</dt><dd>{new Date(row.updated_at).toLocaleDateString("en", { day: "numeric", month: "short", year: "numeric" })}</dd></div></dl><Link className="button button-quiet card-edit-action" href={`/admin/locations/${row.id}`}>Edit location <ArrowUpRight size={14} /></Link></article>)}</div>}
  </>;
}

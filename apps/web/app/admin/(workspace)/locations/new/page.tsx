import Link from "next/link";
import { ArrowLeft, MapPin } from "lucide-react";
import { PageHeading } from "@/components/admin-page";
import { createLocationAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";

export const instant = false;

type Props = { searchParams: Promise<{ error?: string }> };
export default async function NewLocationPage({ searchParams }: Props) {
  const { error } = await searchParams;
  const { supabase, roles, isSuperAdmin } = await requireAdminContext();
  const [campusesQuery, categoriesQuery] = await Promise.all([
    supabase.from("campuses").select("id,name").eq("status", "active").order("name"),
    supabase.from("location_categories").select("id,name,campus_id").eq("status", "active").order("name"),
  ]);
  const campuses = campusesQuery.data ?? [];
  const allowedCampuses = isSuperAdmin ? campuses : campuses.filter((campus) => roles.some((role) => role.role === "admin" && role.campus_id === campus.id));
  return <>
    <PageHeading eyebrow="CAMPUS DATA · NEW RECORD" title="Add a location" description="Create a record for a campus place. New records remain drafts until a campus administrator verifies them." action={<Link className="button button-quiet" href="/admin/locations"><ArrowLeft size={14} /> Back to locations</Link>} />
    {error && <div className="form-error">{error}</div>}
    {!allowedCampuses.length ? <div className="surface form-card"><h2>No campus available in your access scope</h2><p className="field-hint">A Super Admin must create a campus and assign your account an admin role for it before you can add location records.</p><Link className="button button-quiet" href="/admin/campuses">View campuses</Link></div> : <form action={createLocationAction} className="surface form-card">
      <h2>Location details</h2><div className="form-grid">
        <div className="form-field"><label htmlFor="name">Location name *</label><input id="name" name="name" required minLength={2} maxLength={140} placeholder="e.g. Central Library" /></div>
        <div className="form-field"><label htmlFor="slug">URL slug *</label><input id="slug" name="slug" required pattern="[a-z0-9]+(?:-[a-z0-9]+)*" maxLength={140} placeholder="central-library" /><span className="field-hint">Lowercase letters, numbers and hyphens only. Unique within a campus.</span></div>
        <div className="form-field"><label htmlFor="campus_id">Campus *</label><select id="campus_id" name="campus_id" required defaultValue=""><option value="" disabled>Select a campus</option>{allowedCampuses.map((campus) => <option value={campus.id} key={campus.id}>{campus.name}</option>)}</select></div>
        <div className="form-field"><label htmlFor="category_id">Category</label><select id="category_id" name="category_id" defaultValue=""><option value="">No category selected</option>{categoriesQuery.data?.filter((category) => category.campus_id === null || allowedCampuses.some((campus) => campus.id === category.campus_id)).map((category) => <option key={category.id} value={category.id}>{category.name}</option>)}</select></div>
        <div className="form-field"><label htmlFor="building_code">Building code</label><input id="building_code" name="building_code" maxLength={40} placeholder="Optional" /></div>
        <div className="form-field"><label htmlFor="address_description">Address description</label><input id="address_description" name="address_description" maxLength={300} placeholder="Optional campus directions" /></div>
        <div className="form-field"><label htmlFor="longitude">Longitude</label><input id="longitude" name="longitude" type="number" step="any" min="-180" max="180" placeholder="Optional · WGS 84" /><span className="field-hint">Longitude is the east-west value.</span></div>
        <div className="form-field"><label htmlFor="latitude">Latitude</label><input id="latitude" name="latitude" type="number" step="any" min="-90" max="90" placeholder="Optional · WGS 84" /><span className="field-hint">Latitude is the north-south value.</span></div>
        <div className="form-field full"><label htmlFor="description">Description</label><textarea id="description" name="description" maxLength={3000} placeholder="What should visitors know about this place?" /></div>
      </div>
      <div className="inline-alert" style={{ marginTop: 16, marginBottom: 0 }}><MapPin size={15} /> Coordinates are optional for a draft. A location must have valid WGS 84 coordinates before an administrator can verify and publish it.</div>
      <div className="form-actions"><Link className="button button-quiet" href="/admin/locations">Cancel</Link><button className="button button-primary" type="submit">Save as draft</button></div>
    </form>}
  </>;
}

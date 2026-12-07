import { Layers3, Plus, Save } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { archiveCategoryAction, createCategoryAction, updateCategoryAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";
import { ConfirmActionForm } from "@/components/confirm-action-form";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function CategoriesPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase, roles, isSuperAdmin } = await requireAdminContext();
  const [campusResult, categoryResult] = await Promise.all([
    supabase.from("campuses").select("id,name").eq("status", "active").order("name"),
    supabase.from("location_categories").select("id,name,slug,marker_color,status,campus_id,campuses(name)").order("name").limit(200),
  ]);
  const allCampuses = campusResult.data ?? [];
  const campuses = isSuperAdmin ? allCampuses : allCampuses.filter((campus) => roles.some((role) => role.role === "admin" && role.campus_id === campus.id));
  const categories = categoryResult.data ?? [];
  return <>
    <PageHeading eyebrow="CAMPUS TAXONOMY" title="Place categories" description="Keep facility types consistent for campus search, map markers and location records." />
    {success && <div className="inline-success">Category changes saved.</div>}{error && <div className="form-error">{error}</div>}{(campusResult.error || categoryResult.error) && <DataUnavailable message="Categories could not be loaded for this account." />}
    <div className="content-columns"><section>{!categories.length && !categoryResult.error ? <div className="surface"><EmptyState title="No place categories yet" detail="Create categories such as libraries, faculties, hostels or health facilities for your campus." /></div> : <div className="admin-card-grid">{categories.map((category) => <article className="record-card category-card" key={category.id}><div className="record-card-heading"><div><h2>{category.name}</h2><p className="campus-slug">{category.slug}</p></div><span className={`status-pill ${category.status}`}>{category.status}</span></div><dl className="record-card-facts"><div><dt>Campus</dt><dd>{relationOne(category.campuses)?.name ?? "All campuses"}</dd></div><div><dt>Marker</dt><dd><span className="color-chip"><i style={{ backgroundColor: category.marker_color }} />{category.marker_color}</span></dd></div></dl><div className="category-actions"><details className="category-edit"><summary className="button button-quiet category-edit-trigger">Edit category</summary><form action={updateCategoryAction} className="category-edit-form form-grid"><input type="hidden" name="id" value={category.id} /><div className="form-field"><label htmlFor={`category-name-${category.id}`}>Category name</label><input id={`category-name-${category.id}`} name="name" required minLength={2} maxLength={80} defaultValue={category.name} /></div><div className="form-field"><label htmlFor={`category-slug-${category.id}`}>Category slug</label><input id={`category-slug-${category.id}`} name="slug" required pattern="[a-z0-9]+(?:-[a-z0-9]+)*" maxLength={80} defaultValue={category.slug} /></div><div className="form-field category-color-field"><label htmlFor={`category-color-${category.id}`}>Marker color</label><div className="category-color-control"><input id={`category-color-${category.id}`} name="marker_color" type="color" defaultValue={category.marker_color} /><span>{category.marker_color.toUpperCase()}</span></div></div><div className="category-edit-actions"><button className="button button-primary" type="submit"><Save size={14} /> Save changes</button></div></form></details>{category.status === "active" && <ConfirmActionForm action={archiveCategoryAction} title="Archive this category?" description="It will no longer be available for new locations. Existing locations keep their category history." triggerLabel="Archive category" confirmLabel="Archive category" buttonClassName="table-action danger"><input type="hidden" name="id" value={category.id} /></ConfirmActionForm>}</div></article>)}</div>}</section>
      <aside className="side-note"><h3><Layers3 size={15} style={{ verticalAlign: "middle", marginRight: 6 }} />Create category</h3><p>Category slugs must be unique within a campus. Archiving a category keeps existing location history intact.</p><form action={createCategoryAction} className="role-form"><div className="form-field"><label htmlFor="category_campus">Campus</label><select id="category_campus" name="campus_id" required defaultValue=""><option value="" disabled>Select a campus</option>{campuses.map((campus) => <option key={campus.id} value={campus.id}>{campus.name}</option>)}</select></div><div className="form-field"><label htmlFor="category_name">Name</label><input id="category_name" name="name" required minLength={2} maxLength={80} placeholder="Library" /></div><div className="form-field"><label htmlFor="category_slug">Slug</label><input id="category_slug" name="slug" required pattern="[a-z0-9]+(?:-[a-z0-9]+)*" maxLength={80} placeholder="library" /></div><div className="form-field"><label htmlFor="marker_color">Marker color</label><input id="marker_color" name="marker_color" type="color" defaultValue="#2563EB" /></div><button className="button button-primary" disabled={!campuses.length}><Plus size={14} /> Create category</button></form></aside>
    </div>
  </>;
}

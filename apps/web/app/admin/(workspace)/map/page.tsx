import { Map as MapIcon, MapPin, Route, Save } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { setLocationCoordinatesAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";
import { readWgs84Point } from "@/lib/coordinates";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function GisWorkspacePage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase } = await requireAdminContext();
  const [locations, verified, paths] = await Promise.all([
    supabase.from("locations").select("id,name,slug,verification_status,point,campuses(name)").eq("status", "active").order("name").limit(100),
    supabase.from("locations").select("id", { count: "exact", head: true }).eq("verification_status", "verified").not("point", "is", null),
    supabase.from("path_segments").select("id", { count: "exact", head: true }).eq("status", "active").eq("verification_status", "verified"),
  ]);
  const rows = locations.data ?? [];
  const dbError = locations.error || verified.error || paths.error;
  const coordinateById = new Map(rows.map((row) => [row.id, readWgs84Point(row.point)]));

  return <>
    <PageHeading eyebrow="GEOSPATIAL DATA" title="GIS workspace" description="Review spatial data readiness and save location points in WGS 84 coordinates." />
    {success && <div className="inline-success">Location coordinates saved and recorded in the admin activity log.</div>}
    {error && <div className="form-error">{error}</div>}
    {dbError && <DataUnavailable message="GIS records or their coordinate values could not be loaded for this account." />}
    <div className="metric-grid">
      <article className="metric-card"><span className="metric-icon"><MapPin size={18} /></span><span className="metric-label">Verified locations with coordinates</span><strong>{dbError ? "—" : verified.count ?? 0}</strong><span className="metric-note">Published points ready for mapping</span></article>
      <article className="metric-card"><span className="metric-icon teal"><Route size={18} /></span><span className="metric-label">Verified path segments</span><strong>{dbError ? "—" : paths.count ?? 0}</strong><span className="metric-note">Verified pedestrian network</span></article>
    </div>
    <div className="inline-alert" style={{ marginTop: 15 }}><MapIcon size={15} /> This workspace stores and checks real coordinates. Use the GeoJSON import workflow to validate and commit campus points, paths, and boundaries.</div>
    <section className="surface coordinate-surface">
      <div className="section-title"><div><h2>Location coordinate records</h2><p>Point updates are checked against campus boundaries when a boundary has been recorded.</p></div><span className="status-pill">{rows.length} loaded</span></div>
      {!rows.length && !dbError ? <EmptyState title="No location records yet" detail="Create a campus location to add its verified coordinates here." /> : rows.map((location) => {
        const coordinate = coordinateById.get(location.id);
        const pointLabel = coordinate ? "Coordinates saved" : location.point ? "Stored coordinates could not be read" : "Coordinates needed";
        return <article className="coordinate-row" key={location.id}>
          <span className="activity-icon"><MapPin size={15} /></span>
          <div className="coordinate-place"><strong>{location.name}</strong><small>{relationOne(location.campuses)?.name ?? "Campus unavailable"} · {location.verification_status} · {pointLabel}</small></div>
          <form action={setLocationCoordinatesAction} className="coordinate-form">
            <input type="hidden" name="id" value={location.id} />
            <input type="hidden" name="return_to" value="map" />
            <label><span>Longitude</span><input name="longitude" type="number" min="-180" max="180" step="any" required defaultValue={coordinate?.longitude ?? ""} aria-label={`Longitude for ${location.name}`} /></label>
            <label><span>Latitude</span><input name="latitude" type="number" min="-90" max="90" step="any" required defaultValue={coordinate?.latitude ?? ""} aria-label={`Latitude for ${location.name}`} /></label>
            <button className="table-action primary"><Save size={12} /> Save point</button>
          </form>
        </article>;
      })}
    </section>
  </>;
}

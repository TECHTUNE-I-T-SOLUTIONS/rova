import Link from "next/link";
import { AlertTriangle, ArrowDownToLine, CheckCircle2, CircleHelp, FileUp, Map, MapPin, Route, Upload } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { commitGeoJsonImportAction, previewGeoJsonAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;

type Props = { searchParams: Promise<{ batch?: string; success?: string; error?: string }> };
type PreviewIssue = { feature: number; message: string };

export default async function ImportsPage({ searchParams }: Props) {
  const { batch: selectedBatchId, success, error } = await searchParams;
  const { supabase, roles, isSuperAdmin } = await requireAdminContext();
  const [campusResult, batchResult] = await Promise.all([
    supabase.from("campuses").select("id,name").eq("status", "active").order("name"),
    supabase.from("data_import_batches").select("id,campus_id,source_name,status,feature_count,accepted_count,rejected_count,validation_report,created_at,committed_at,campuses(name)").order("created_at", { ascending: false }).limit(25),
  ]);
  const allCampuses = campusResult.data ?? [];
  const campuses = isSuperAdmin ? allCampuses : allCampuses.filter((campus) => roles.some((role) => role.role === "admin" && role.campus_id === campus.id));
  const batches = batchResult.data ?? [];
  const selectedBatch = selectedBatchId ? batches.find((batch) => batch.id === selectedBatchId) : undefined;
  const report = selectedBatch?.validation_report as { errors?: PreviewIssue[] } | null;
  const errors = Array.isArray(report?.errors) ? report.errors : [];

  return <>
    <PageHeading eyebrow="GIS DATA OPERATIONS" title="GeoJSON imports" description="Prepare, validate, review and import campus boundaries, places and paths." action={<Link className="button button-quiet" href="/admin/map"><Map size={14} /> Coordinate workspace</Link>} />
    {success === "committed" && <div className="inline-success">Import committed. New locations and paths remain unverified until they are reviewed.</div>}
    {error && <div className="form-error">{error}</div>}
    {(campusResult.error || batchResult.error) && <DataUnavailable message="Import records could not be loaded for this account." />}

    <div className="imports-layout">
      <section className="surface import-card import-upload-card">
        <div className="import-card-heading"><span className="import-card-icon"><FileUp size={18} /></span><div><span className="import-step">STEP 1</span><h2>Upload a GeoJSON file</h2><p>ROVA validates the file and keeps a private preview until you confirm the import.</p></div></div>
        <form action={previewGeoJsonAction} className="import-form">
          <div className="form-field"><label htmlFor="import_campus">Campus scope</label><select id="import_campus" name="campus_id" required defaultValue=""><option value="" disabled>Select the campus for these features</option>{campuses.map((campus) => <option key={campus.id} value={campus.id}>{campus.name}</option>)}</select></div>
          <div className="form-field"><label htmlFor="geojson_file">GeoJSON file</label><input id="geojson_file" name="geojson" type="file" accept=".geojson,.json,application/geo+json,application/json" required /><span className="field-hint">Maximum 4 MB and 2,000 features. Use a .geojson or .json FeatureCollection.</span></div>
          <div className="import-submit-row"><p>Points need a <code>name</code> and unique lowercase <code>slug</code>. Paths use WGS 84 coordinates.</p><button className="button button-primary" disabled={!campuses.length}><Upload size={14} /> Validate and preview</button></div>
        </form>
      </section>

      <section className="surface import-card import-export-card">
        <div className="import-card-heading"><span className="import-card-icon export"><ArrowDownToLine size={17} /></span><div><span className="import-step">BACKUP AND REVIEW</span><h2>Export campus data</h2><p>Download current locations, paths and the campus boundary for GIS review.</p></div></div>
        {campuses.length ? <div className="export-campus-list">{campuses.map((campus) => <a className="export-campus-card" href={`/api/v1/admin/campuses/${campus.id}/geojson`} key={campus.id}><span><strong>{campus.name}</strong><small>GeoJSON export</small></span><ArrowDownToLine size={15} /></a>)}</div> : <p className="import-muted">No campus is available in your admin scope.</p>}
        <div className="import-callout"><CircleHelp size={15} /><p>Exports contain database geometry in GeoJSON coordinates. You can review them in a GIS editor and re-import supported changes.</p></div>
      </section>
    </div>

    <section className="import-guide-grid">
      <article className="surface import-guide-card"><div className="import-guide-heading"><span className="import-card-icon"><MapPin size={17} /></span><div><h2>What ROVA accepts</h2><p>Coordinates must be WGS 84 in [longitude, latitude] order.</p></div></div><ul className="import-type-list"><li><span className="import-type-icon point"><MapPin size={14} /></span><span><strong>Places</strong><small>Point features with <code>name</code> and unique <code>slug</code>.</small></span></li><li><span className="import-type-icon path"><Route size={14} /></span><span><strong>Paths</strong><small>LineString features; optional properties include <code>name</code>, <code>segment_type</code>, <code>accessibility_status</code> and <code>oneway</code>.</small></span></li><li><span className="import-type-icon boundary"><Map size={14} /></span><span><strong>Campus boundary</strong><small>One valid Polygon or MultiPolygon, imported alone with <code>rova_type: campus_boundary</code>.</small></span></li></ul></article>
      <article className="surface import-guide-card"><div className="import-guide-heading"><span className="import-card-icon process"><CheckCircle2 size={17} /></span><div><h2>Review before it goes live</h2><p>The import workflow protects the campus data already in ROVA.</p></div></div><ol className="import-process-list"><li><span>1</span><p><strong>Validate</strong><small>ROVA checks geometry, properties, duplicate slugs and campus scope.</small></p></li><li><span>2</span><p><strong>Review</strong><small>Inspect accepted features and every reported issue in the preview.</small></p></li><li><span>3</span><p><strong>Commit</strong><small>Confirm a clean batch. Imported places and paths start as drafts.</small></p></li></ol><Link className="import-guide-link" href="/admin/map">Open coordinate workspace <span>→</span></Link></article>
    </section>

    {selectedBatch && <section className="surface import-preview-card">
      <div className="section-title"><div><span className="import-step">STEP 2 · REVIEW</span><h2>Preview: {selectedBatch.source_name}</h2><p>{relationOne(selectedBatch.campuses)?.name ?? "Campus"} · uploaded {new Date(selectedBatch.created_at).toLocaleString("en", { dateStyle: "medium", timeStyle: "short" })}</p></div><span className={`status-pill ${selectedBatch.status}`}>{selectedBatch.status}</span></div>
      <div className="preview-counts"><div><strong>{selectedBatch.feature_count}</strong><span>Total features</span></div><div><strong>{selectedBatch.accepted_count}</strong><span>Accepted</span></div><div className={selectedBatch.rejected_count ? "has-rejections" : ""}><strong>{selectedBatch.rejected_count}</strong><span>Rejected</span></div></div>
      {errors.length > 0 && <div className="preview-issues"><h3><AlertTriangle size={15} /> Fix these issues in the source file</h3><ul>{errors.slice(0, 30).map((issue, index) => <li key={`${issue.feature}-${index}`}>{issue.feature > 0 ? `Feature ${issue.feature}: ` : "Collection: "}{issue.message}</li>)}</ul>{errors.length > 30 && <small>Showing the first 30 of {errors.length} issues.</small>}<p>Correct the GeoJSON and upload it as a new preview. A rejected batch cannot be committed.</p></div>}
      {selectedBatch.status === "previewed" && selectedBatch.rejected_count === 0 && selectedBatch.feature_count > 0 && <form action={commitGeoJsonImportAction} className="import-commit-row"><p>Confirm only after checking the campus and feature counts. This applies the batch to the database.</p><input type="hidden" name="batch_id" value={selectedBatch.id} /><button className="button button-primary"><CheckCircle2 size={14} /> Confirm and commit</button></form>}
      {selectedBatch.status === "committed" && <p className="import-muted">Committed {selectedBatch.committed_at ? new Date(selectedBatch.committed_at).toLocaleString("en", { dateStyle: "medium", timeStyle: "short" }) : ""}. Imported places and paths remain unverified drafts.</p>}
    </section>}

    <section className="surface import-history-card"><div className="section-title"><div><span className="import-step">CAMPUS AUDIT TRAIL</span><h2>Recent batches</h2><p>Preview and commit history visible within your campus roles.</p></div><span className="status-pill">{batches.length} shown</span></div>
      {batches.length ? <div className="import-batch-grid">{batches.map((batch) => <article className="import-batch-card" key={batch.id}><div className="import-batch-heading"><div><h3>{batch.source_name}</h3><p>{relationOne(batch.campuses)?.name ?? "Campus unavailable"}</p></div><span className={`status-pill ${batch.status}`}>{batch.status}</span></div><div className="import-batch-stats"><span><strong>{batch.accepted_count}</strong> accepted</span><span><strong>{batch.rejected_count}</strong> rejected</span><span>{batch.feature_count} total</span></div><div className="import-batch-footer"><time dateTime={batch.created_at}>{new Date(batch.created_at).toLocaleDateString("en", { day: "numeric", month: "short", year: "numeric" })}</time><Link className="table-action" href={`/admin/imports?batch=${batch.id}`}>Review batch</Link></div></article>)}</div> : <EmptyState title="No import batches yet" detail="Validated uploads appear here. Files stay private and campus-scoped until an administrator commits them." />}
    </section>
  </>;
}

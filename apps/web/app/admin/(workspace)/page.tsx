import Link from "next/link";
import { Activity, ArrowRight, Bell, Building2, FileWarning, MapPin, ShieldCheck, Users } from "lucide-react";
import { DataUnavailable, EmptyState, MetricCard, PageHeading, SectionTitle } from "@/components/admin-page";
import { requireAdminContext } from "@/lib/admin-context";
import { relationOne } from "@/lib/utils";

export const instant = false;


export default async function AdminOverview() {
  const { supabase, profile, isSuperAdmin } = await requireAdminContext();
  const [locations, verification, reports, campuses, notifications, activity] = await Promise.all([
    supabase.from("locations").select("id", { count: "exact", head: true }),
    supabase.from("locations").select("id", { count: "exact", head: true }).in("verification_status", ["draft", "pending_verification"]),
    supabase.from("location_reports").select("id", { count: "exact", head: true }).in("status", ["pending", "reviewing"]),
    supabase.from("campuses").select("id", { count: "exact", head: true }).eq("status", "active"),
    supabase.from("notifications").select("id", { count: "exact", head: true }).is("read_at", null),
    supabase.from("admin_activity").select("id,action,entity_type,created_at,campuses(name)").order("created_at", { ascending: false }).limit(5),
  ]);
  const failed = [locations.error, verification.error, reports.error, campuses.error, notifications.error, activity.error].some(Boolean);
  const stat = (result: { count: number | null }) => result.count ?? 0;
  const recent = activity.data ?? [];
  const greeting = profile.full_name?.trim().split(/\s+/)[0];
  return <>
    <PageHeading eyebrow="OVERVIEW · UNILORIN MAIN CAMPUS" title={`Good day${greeting ? `, ${greeting}` : ""}.`} description="Here’s the current state of the campus information you manage." action={<Link className="button button-primary" href="/admin/locations/new"><MapPin size={15} /> Add a location</Link>} />
    {failed && <DataUnavailable message="Some live data could not be loaded. Counts below may be partial; check your campus role and connection before acting." />}
    <div className="metric-grid">
      <MetricCard label="Campus locations" value={failed ? "—" : stat(locations)} note="Records in your access scope" icon={<MapPin size={19} />} />
      <MetricCard label="Needs verification" value={failed ? "—" : stat(verification)} note="Draft or awaiting review" icon={<ShieldCheck size={19} />} tone="amber" />
      <MetricCard label="Open reports" value={failed ? "—" : stat(reports)} note="Waiting for a response" icon={<FileWarning size={19} />} tone="coral" />
      <MetricCard label="Active campuses" value={failed ? "—" : stat(campuses)} note="Campus records available" icon={<Building2 size={19} />} tone="teal" />
    </div>
    <div className="overview-grid">
      <section className="surface activity-surface"><SectionTitle title="Recent activity" detail="The latest changes in your workspace." href="/admin/activity" link="Activity log" />
        {recent.length ? <div className="activity-list">{recent.map((item) => <article className="activity-row" key={item.id}><span className="activity-icon"><Activity size={16} /></span><span className="activity-copy"><strong>{item.action.replaceAll("_", " ").replaceAll(".", " · ")}</strong><small>{item.entity_type}{relationOne(item.campuses)?.name && ` · ${relationOne(item.campuses)?.name}`}</small></span><time dateTime={item.created_at}>{new Date(item.created_at).toLocaleDateString("en", { month: "short", day: "numeric" })}</time></article>)}</div> : <EmptyState title="No activity recorded yet" detail="As campus information changes, the audit trail will appear here." />}
      </section>
      <section className="surface attention-surface"><SectionTitle title="Needs attention" detail="Items that may need a review." />
        <Link className="attention-link" href="/admin/verification"><span className="attention-icon amber"><ShieldCheck size={17} /></span><span><strong>Verification queue</strong><small>{failed ? "Count unavailable" : `${stat(verification)} locations to review`}</small></span><ArrowRight size={16} /></Link>
        <Link className="attention-link" href="/admin/reports"><span className="attention-icon coral"><FileWarning size={17} /></span><span><strong>Campus reports</strong><small>{failed ? "Count unavailable" : `${stat(reports)} open reports`}</small></span><ArrowRight size={16} /></Link>
        {isSuperAdmin && <Link className="attention-link" href="/admin/users"><span className="attention-icon blue"><Users size={17} /></span><span><strong>User access</strong><small>Manage roles and account status</small></span><ArrowRight size={16} /></Link>}
        <Link className="attention-link" href="/admin/notifications"><span className="attention-icon teal"><Bell size={17} /></span><span><strong>Notifications</strong><small>{failed ? "Count unavailable" : `${stat(notifications)} unread`}</small></span><ArrowRight size={16} /></Link>
        <div className="readiness-note"><strong>Map readiness</strong><p>ROVA only shows route and place metrics from verified campus records. No map features are counted until data is available.</p></div>
      </section>
    </div>
  </>;
}

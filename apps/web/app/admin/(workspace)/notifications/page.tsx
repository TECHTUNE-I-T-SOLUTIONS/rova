import { Bell, Check } from "lucide-react";
import { DataUnavailable, EmptyState, PageHeading } from "@/components/admin-page";
import { markNotificationReadAction } from "@/app/admin/(workspace)/actions";
import { requireAdminContext } from "@/lib/admin-context";

export const instant = false;

type Props = { searchParams: Promise<{ success?: string; error?: string }> };
export default async function NotificationsPage({ searchParams }: Props) {
  const { success, error } = await searchParams;
  const { supabase } = await requireAdminContext();
  const { data, error: dbError } = await supabase.from("notifications").select("id,title,body,notification_type,entity_type,entity_id,created_at,read_at").order("created_at", { ascending: false }).limit(75);
  const rows = data ?? [];
  return <>
    <PageHeading eyebrow="WORKSPACE INBOX" title="Notifications" description="Updates delivered to your account from campus activity and data changes." />
    {success && <div className="inline-success">Notification updated.</div>}{error && <div className="form-error">{error}</div>}{dbError && <DataUnavailable message="Notifications could not be loaded. Check your account session and database connection." />}
    <section className="surface">{!rows.length && !dbError ? <EmptyState title="You’re all caught up" detail="Important campus updates and user reports for your role will appear here." /> : rows.map((row) => <article key={row.id} className={`notification-row ${row.read_at ? "" : "unread"}`}><span className="notification-symbol"><Bell size={15} /></span><div className="notification-main"><strong>{row.title}</strong><p>{row.body}</p><time dateTime={row.created_at}>{new Date(row.created_at).toLocaleString("en", { dateStyle: "medium", timeStyle: "short" })} · {row.notification_type.replaceAll("_", " ")}</time></div>{!row.read_at && <form action={markNotificationReadAction}><input type="hidden" name="id" value={row.id} /><button className="table-action" aria-label="Mark notification as read"><Check size={13} /> Read</button></form>}</article>)}</section>
  </>;
}

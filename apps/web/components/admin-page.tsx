import type { ReactNode } from "react";
import { ArrowUpRight } from "lucide-react";

export function PageHeading({ eyebrow, title, description, action }: { eyebrow: string; title: string; description: string; action?: ReactNode }) {
  return <div className="page-heading"><div><div className="eyebrow admin-eyebrow">{eyebrow}</div><h1>{title}</h1><p>{description}</p></div>{action && <div className="heading-action">{action}</div>}</div>;
}

export function MetricCard({ label, value, note, icon, tone = "blue" }: { label: string; value: string | number; note: string; icon: ReactNode; tone?: string }) {
  return <article className="metric-card"><span className={`metric-icon ${tone}`}>{icon}</span><span className="metric-label">{label}</span><strong>{value}</strong><span className="metric-note">{note}</span></article>;
}

export function SectionTitle({ title, detail, href, link }: { title: string; detail?: string; href?: string; link?: string }) {
  return <div className="section-title"><div><h2>{title}</h2>{detail && <p>{detail}</p>}</div>{href && <a href={href}>{link ?? "View all"}<ArrowUpRight size={14} /></a>}</div>;
}

export function EmptyState({ title, detail, action }: { title: string; detail: string; action?: ReactNode }) {
  return <div className="empty-state"><span className="empty-mark">—</span><strong>{title}</strong><p>{detail}</p>{action}</div>;
}

export function DataUnavailable({ message }: { message: string }) {
  return <div className="inline-alert" role="status"><span className="alert-mark">!</span><span>{message}</span></div>;
}

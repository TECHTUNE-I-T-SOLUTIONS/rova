import Image from "next/image";
import Link from "next/link";
import type { ReactNode } from "react";

export function LegalPage({ title, eyebrow = "ROVA INFORMATION", updated = "21 November 2026", lead, children }: { title: string; eyebrow?: string; updated?: string; lead: string; children: ReactNode }) {
  return <main className="legal-page"><header className="legal-header"><div className="wrap legal-header-inner"><Link className="brand" href="/"><Image src="/logo.png" alt="" width={36} height={36} /><span>ROVA</span></Link><nav aria-label="Legal pages"><Link href="/privacy">Privacy</Link><Link href="/terms">Terms</Link><Link href="/accessibility">Accessibility</Link><Link href="/contact">Contact</Link></nav></div></header><article className="legal-content"><span className="eyebrow">{eyebrow}</span><h1>{title}</h1><p className="lead">{lead}</p><p><small>Last updated {updated}</small></p>{children}<div className="legal-callout">ROVA campus records are reviewed by authorised administrators. Location information and routes may change; use your judgement when moving around campus.</div><p><Link href="/">← Return to ROVA</Link></p></article></main>;
}

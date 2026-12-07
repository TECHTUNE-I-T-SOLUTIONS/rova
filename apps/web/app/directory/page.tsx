import Link from "next/link";
import { Suspense } from "react";
import { ArrowLeft, MapPin, Search } from "lucide-react";
import { searchVerifiedLocations } from "@/lib/services/locations";
import { LegalPage } from "@/components/legal-page";
import { relationOne } from "@/lib/utils";

type Props = { searchParams: Promise<{ q?: string; category?: string }> };
export default function DirectoryPage({ searchParams }: Props) {
  return <Suspense fallback={<LegalPage title="Campus directory" eyebrow="DISCOVER UNILORIN" lead="Loading verified campus places…"><div className="directory-empty">Loading…</div></LegalPage>}><DirectoryResults searchParams={searchParams} /></Suspense>;
}

async function DirectoryResults({ searchParams }: Props) {
  const { q = "", category = "" } = await searchParams;
  const result = await searchVerifiedLocations({ q: q.slice(0, 100), category: category.slice(0, 100) || undefined, page: 1, limit: 50 });
  const items = result.kind === "ok" ? result.items : [];
  return <LegalPage title="Campus directory" eyebrow="DISCOVER UNILORIN" lead="Browse verified campus place information maintained by authorised ROVA administrators.">
    <form action="/directory" className="directory-search"><label className="search-box"><Search size={16} /><input type="search" name="q" defaultValue={q} placeholder="Search verified places" aria-label="Search verified places" /></label><button className="button button-primary">Search</button></form>
    {result.kind === "not_configured" && <div className="inline-alert">Campus directory data is not configured yet.</div>}
    {result.kind === "query_failed" && <div className="inline-alert">The directory is temporarily unavailable. Please try again later.</div>}
    {result.kind === "ok" && !items.length && <div className="surface directory-empty"><MapPin size={22} /><strong>{q ? "No verified places match that search" : "Verified campus places will appear here"}</strong><p>{q ? "Try another name or check your spelling." : "ROVA does not publish unreviewed records or sample campus facilities."}</p></div>}
    {items.length > 0 && <div className="directory-list">{items.map((item) => <article className="surface directory-card" key={item.id}><span className="directory-pin"><MapPin size={17} /></span><div className="directory-info"><span className="directory-category">{relationOne(item.location_categories)?.name ?? "Campus place"}</span><h2>{item.name}</h2><p>{item.description || item.address_description || "Verified campus location"}</p>{item.building_code && <small>Building code: {item.building_code}</small>}</div><span className="status-pill verified">Verified</span></article>)}</div>}
    <Link className="directory-back" href="/"><ArrowLeft size={14} /> Back to ROVA home</Link>
  </LegalPage>;
}

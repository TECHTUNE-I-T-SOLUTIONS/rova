import Link from "next/link";
import { Compass } from "lucide-react";
export default function NotFound() { return <main className="public-error"><section><span className="error-code">404 · OFF THE MAP</span><Compass size={32} color="#2563eb" style={{ marginTop: 19 }} /><h1>We can’t find this page.</h1><p>The address may have changed, or the page may not be available yet.</p><Link className="button button-primary" href="/">Back to ROVA home</Link></section></main>; }

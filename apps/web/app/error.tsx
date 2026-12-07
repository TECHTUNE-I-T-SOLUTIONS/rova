"use client";
import Link from "next/link";
import { useEffect } from "react";
export default function ErrorPage({ error, reset }: { error: Error & { digest?: string }; reset: () => void }) {
  useEffect(() => { console.error("ROVA route error", error); }, [error]);
  return <main className="public-error"><section><span className="error-code">500 · TEMPORARY ERROR</span><h1>Something went wrong.</h1><p>This page could not load. You can retry, or return to the ROVA home page.</p><div className="hero-actions" style={{ justifyContent: "center" }}><button className="button button-primary" onClick={() => reset()}>Try again</button><Link className="button button-quiet" href="/">Home</Link></div></section></main>;
}

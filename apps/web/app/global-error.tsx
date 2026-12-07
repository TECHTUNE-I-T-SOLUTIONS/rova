"use client";
import "./globals.css";
export default function GlobalError({ reset }: { error: Error & { digest?: string }; reset: () => void }) {
  return <html lang="en"><body><main className="public-error"><section><span className="error-code">ROVA · ERROR</span><h1>We couldn’t load ROVA.</h1><p>Please retry the page or return later.</p><button className="button button-primary" onClick={() => reset()}>Try again</button></section></main></body></html>;
}

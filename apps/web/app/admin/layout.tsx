import { Suspense } from "react";

export default function AdminRouteLayout({ children }: LayoutProps<"/admin">) {
  return <Suspense fallback={<div className="route-loading">Loading the ROVA workspace…</div>}>{children}</Suspense>;
}

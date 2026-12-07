# ROVA Web

Next.js App Router application for the ROVA administration dashboard and `/api/v1` backend. This workspace was initialized by `create-next-app@latest`; it uses the generated root `app/` layout, current Next.js config, Tailwind 4, strict TypeScript, and generated route types.

Run commands from the repository root: `npm run dev`, `npm run typecheck`, `npm run lint`, `npm test`, or `npm run build`.

Configure Supabase through `apps/web/.env.local`. The service-role key, when later required for a server-only operation, must never be exposed to browser or mobile code. See the repository `docs/` for the current implementation boundary and setup guidance.

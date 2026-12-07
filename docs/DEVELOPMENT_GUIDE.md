# Development guide

## Web workspace

From the repository root:

```powershell
npm install
npm run dev
npm run typecheck
npm run lint
npm run build
```

Use Node.js 20.9 or newer for the web app. The GIS test command uses Node's TypeScript stripping and needs Node.js 22.6 or newer. The Next app was generated with the current `create-next-app@latest` CLI and keeps the generated Next.js App Router structure and config (Next.js 16 enables Cache Components in the generated config).

## Supabase local environment

The remote project is current through migration `202611210007`. For local development, install the Supabase CLI and run `npx supabase --workdir infrastructure start`. Seed data is intentionally empty. First-admin signup uses a private, one-time setup code and an expiring claim; successful email confirmation creates the first Super Admin through an atomic RPC. Additional roles are managed from the Super Admin workspace.

## Mobile

Initialize Flutter when Flutter 3.38.1/Dart 3.10.0 are installed. Use feature-first organization for auth, home, map, search, locations, favorites, and profile. Current Mapbox Flutter v3 requires its public token at build time. The exact installed SDK surface should be checked against Mapbox Flutter docs before map implementation.

## Environment

Populate `apps/web/.env.local` from `.env.example`. The file is gitignored.

- `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` configure the browser client. A publishable `sb_publishable_…` key is expected to be visible to site visitors; RLS and Auth provide authorization.
- `SUPABASE_PUBLISHABLE_KEY` is an optional server-side alias of the same publishable key for SSR, proxy refresh and API clients. The browser bundle reads only the `NEXT_PUBLIC_` name.
- `SUPABASE_URL` configures the server-only Supabase client. `SUPABASE_JWKS_URL` records the project's JWKS endpoint for JWT verification integrations; the current app validates sessions through Supabase Auth's `getUser`/`getClaims` methods.
- `SUPABASE_SECRET_KEY` is a privileged `sb_secret_…` key. It stays server-side and must never be exposed to a browser or Flutter. Prefer user-scoped clients and RLS for normal requests.
- `SUPABASE_DB_URL` is only for the CLI migration script; the Next.js app does not read it. Reserved characters in the database password must be percent-encoded inside the URI password component.
- `ROVA_ADMIN_SIGNUP_CODE` is a random one-time setup guard for the first Super Admin signup. Keep it private; the form closes once a Super Admin is active. Supabase Auth email confirmation must allow the app's `/auth/callback` URL.

## Flutter and Supabase

The Flutter app can use `supabase_flutter` directly with the project URL and publishable key. Supabase Auth sessions, Postgres RLS, and Storage policies scope ordinary user operations; the app does not need to proxy every read and write through Next.js. Use authenticated SQL RPCs for atomic shared operations such as routing queries or multi-table mutations. Keep `SUPABASE_SECRET_KEY` and `SUPABASE_DB_URL` exclusively on trusted servers and developer machines; never include them in Flutter assets, build-time defines, or releases.

Run `./scripts/push-supabase-migrations.ps1` to dry-run pending migrations, then `./scripts/push-supabase-migrations.ps1 -Apply` to apply them. The configured project is currently accessed through the session pooler at port 5432; the script reports the hostname but redacts credentials.

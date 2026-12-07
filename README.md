# ROVA — Find Your Way

ROVA is a campus navigation and location information platform. This monorepo starts with the University of Ilorin Main Campus and keeps its GIS data provider-independent so other campuses can be added later.

## Current implementation

- `apps/web`: Next.js 16 App Router public site, Supabase Auth pages, role-scoped admin workspace, directory, and API.
- `packages/gis`: shared GIS primitives and validation helpers.
- `infrastructure/supabase`: applied PostGIS schema, scoped profile roles, row-level policies, location/report notification triggers, and coordinate/category integrity guards.
- `apps/mobile`: Flutter Android and iOS client scaffold; see its README for local SDK/cache setup.
- `docs`: product, architecture, data collection, API, routing, and setup notes.

The Supabase CLI is a root development dependency. Use `npx supabase --workdir infrastructure ...` or the guarded PowerShell migration script documented in `docs/DEVELOPMENT_GUIDE.md`.

The web app includes first-admin signup (no seeded users), sign-in and password recovery, campus-scoped location and category management, coordinate entry, verification, report handling, notifications, Super Admin user access, audit history, a public verified-location directory, GeoJSON preview/commit/export, and path verification. GeoJSON imports create unverified records for review; no places, routes, or statistics are fabricated. A visual Mapbox editor and route-finding engine remain future work.

## Requirements

- Node.js 20.9 or newer and npm.
- Supabase project with PostGIS enabled for database-backed features.
- Flutter 3.38.1 / Dart 3.10.0 or newer for the current Mapbox Flutter Maps SDK v3.
- Mapbox public access token supplied at mobile build time.

## Local setup

1. Copy `.env.example` to `apps/web/.env.local` and fill in the Supabase URL, publishable key, server-only secret key, and JWKS URL. Add a database URI only when applying migrations.
2. Install dependencies from the repository root with `npm install`.
3. Run `./scripts/push-supabase-migrations.ps1` to review pending migrations, then add `-Apply` to apply them.
4. Start the dashboard with `npm run dev`.

No seed campus records or users are created. Configure `ROVA_ADMIN_SIGNUP_CODE` in `apps/web/.env.local` to enable initial Super Admin signup; the one-time setup closes after the first active Super Admin is created. The interface shows empty states until real campus data is entered and verified.

The Flutter app may use Supabase Auth and the publishable SDK directly for user-scoped operations under RLS. Never ship the server secret key or database connection string in the mobile app. Use database RPCs or trusted server code for privileged and atomic operations.

## API foundation

- `GET /api/v1/health`
- `GET /api/v1/auth/me` (Supabase bearer token required)
- `GET /api/v1/locations?q=&campus=&category=&page=&limit=`
- `GET /api/v1/notifications?page=&limit=` and `PATCH /api/v1/notifications`

See [API documentation](docs/API_DOCUMENTATION.md) and [development guide](docs/DEVELOPMENT_GUIDE.md).

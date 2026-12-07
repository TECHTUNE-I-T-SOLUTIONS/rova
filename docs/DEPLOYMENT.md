# Deployment

## Web

Deploy `apps/web` on a Node-compatible Next.js host. In a monorepo deployment, configure the repository root and workspace-aware build command. Provide `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` to the web runtime. Keep `SUPABASE_SECRET_KEY` server-only and never add it to Flutter.

## Supabase

Create a project, enable PostGIS, review the migration and RLS policies, then apply migrations. Configure Auth redirect URLs for the deployed domain. Do not load unverified data into public production tables.

## Mobile

Flutter setup/build instructions are pending initialization of `apps/mobile`. Mapbox public token must be passed at build time and scoped according to Mapbox's token guidance. Do not commit credentials.

## Current limitation

No Supabase or Mapbox credentials are present in this checkout, and no production deployment has been configured or exercised.

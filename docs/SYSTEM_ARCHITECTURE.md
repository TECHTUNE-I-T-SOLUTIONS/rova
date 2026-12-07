# System architecture

## Runtime shape

```text
Flutter (Supabase Auth token)
       -> Next.js /api/v1 Route Handlers
       -> server-side services and repositories
       -> Supabase PostgreSQL + PostGIS

Next.js admin pages -> same services/repositories -> same database
```

Next.js is the only backend and business-logic provider. Do not add a separate Express/Nest service or duplicate operations in Flutter. The mobile client never receives a Supabase service-role key. Mapbox renders maps; ROVA owns campus feature records and routing data.

## Monorepo

- `apps/web`: Next.js App Router (generator default layout, root `app/` convention), dashboard, API, server-only integration modules.
- `apps/mobile`: Flutter/Dart client, planned feature-first structure.
- `packages/gis`: provider-neutral GIS types and validation.
- `infrastructure/supabase`: migrations, config, and empty seed.
- `docs`: product and engineering reference.

## Security boundaries

Public reads are limited by RLS to active campuses/categories and verified active feature data. User-specific tables use `auth.uid()`. Admin writes require role checks in both the service operation and RLS. Privileged credentials stay server-side. Role changes must use a dedicated Super Admin-authorized operation, not client profile updates.

## GIS data flow

GeoJSON is validated into an import preview and a recorded batch first. Explicit confirmation commits valid features in a transaction; records retain their source and verification status. Geometry is stored in PostGIS SRID 4326 and indexed with GiST. Map requests should load bounded viewports, not the full campus.

## Mapping and routing

Mapbox Flutter Maps SDK is the planned map renderer. A campus pedestrian network consists of nodes, line segments, and directional or bidirectional edges. Server-side Dijkstra uses verified active edges, costs, and accessibility constraints. No external generic directions API substitutes for absent campus paths.

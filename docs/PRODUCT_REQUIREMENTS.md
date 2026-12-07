# Product requirements

## Purpose

Help students, staff, visitors, and other campus users find facilities and navigate using campus-verified location and pedestrian-network data. The data model is multi-campus from the start.

## User groups

- Campus visitors and community members discover verified locations and routes.
- Authenticated users save favorites and report data issues.
- Data managers create/import and review GIS records.
- Administrators manage campus configuration and users; only Super Admins can assign privileged roles.

## Core product areas

1. Mobile home, search, map, location details, favorites, profile, and pedestrian directions.
2. Web administration for locations, categories, GIS data, verification, imports/exports, users, and activity.
3. Next.js Route Handlers and shared server-side services backed by Supabase Auth, PostgreSQL, and PostGIS.

## Accuracy and trust requirements

- The database begins empty; no actual campus points, roads, facilities, or routes may be invented.
- New and imported geometry defaults to draft or pending verification.
- Only verified, active records may be visible as real campus features to public consumers.
- Dashboard statistics come from the connected database. Unavailable sources are shown as unavailable.
- A pedestrian route is available only when connected verified network data yields a path; straight-line distance is never a route.

## Current implementation boundary

Current foundation: generated Next.js app, dashboard shell, health and verified-location list API, initial PostGIS schema, GIS collection documentation. Auth flows, admin mutations, analytics, GIS editor/import commit, Flutter app, and routing API remain to be implemented.

# Database design

The migrations are in `infrastructure/supabase/migrations/`. The first enables PostGIS and defines campuses, categories, locations, entrances, path segments, routing nodes/edges, favorites, reports, imports, verification history, and admin activity. The second replaces the initial role field with scoped role assignments and adds in-app notifications.

## Spatial data

- Coordinates use PostGIS geometry with SRID 4326: Point for centers/entrances/nodes, MultiPolygon for footprints/boundaries, LineString for paths.
- Distances are computed in metres using geography; raw coordinates are never stored as text.
- GiST indexes support spatial bounds/radius operations. B-tree indexes support campus and verification filters.
- The database has no seed campus records. Real location and network data must come from an approved source and field verification.

## Profiles and roles

`profiles` is one identity row per `auth.users` row, created by an Auth trigger. It stores shared fields (name, avatar, account status, timestamps) once. `profile_roles` stores `user`, campus-scoped `admin`, and global `super_admin` assignments with grant/revoke actor and timestamps. This avoids duplicating the same personal profile across separate role-specific profile tables while supporting multiple campus roles. Profile edits cannot change role/status columns. Role assignment/revocation RPCs require an active Super Admin and log to `admin_activity`; the last active Super Admin cannot be revoked or suspended through the app.

RLS is enabled on all application tables. Public select policies expose only active verified map features; administrative writes use `has_campus_role` and are scoped to the assigned campus. The first Super Admin must be bootstrapped once by the database owner after a real Auth account exists; see `API_DOCUMENTATION.md`.

## Notifications

`notifications` stores in-app rows for the recipient. Database triggers notify campus administrators about location submissions and reports, notify submitters about verification/report outcomes, and notify existing Super Admins of new accounts. Users may read their own notifications and update only `read_at`. These rows do not imply email or push delivery.

## Follow-up before production

- Add policy and RPC integration tests using Supabase local development.
- Add import staging/commit RPCs and integration tests for profile role RLS, notification triggers, and cross-campus access.
- Review PostGIS schema permissions and Supabase Security Advisor findings in a configured project.
- Add retention/privacy policy for user reports and audit metadata.

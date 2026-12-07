# API documentation

All endpoints use `/api/v1` and return JSON.

Success:

```json
{"success":true,"data":{},"message":"Request completed successfully"}
```

Error:

```json
{"success":false,"error":{"code":"VALIDATION_ERROR","message":"Search filters are invalid"}}
```

## Implemented

### `GET /api/v1/health`

Returns the API availability and whether public Supabase configuration exists. This is a configuration check, not a database connectivity or campus-data health claim.

### `GET /api/v1/locations`

Query parameters: `q` (max 100 chars), `campus` (slug), `category` (slug), `page` (default 1), `limit` (default 25, max 100). Only active verified records are queried; RLS is the authoritative access control. Response includes `items` and pagination totals.

### `GET /api/v1/auth/me`

Requires `Authorization: Bearer <Supabase access token>`. Verifies the token with Supabase Auth, loads the caller's own `profiles` row and scoped `profile_roles`, and returns 403 for suspended profiles.

### `GET /api/v1/notifications`

Requires a bearer access token. Supports `page` and `limit` (max 100); only the authenticated user's notification rows are returned.

### `PATCH /api/v1/notifications`

Requires JSON `{ "id": "<notification UUID>" }` and a bearer token. Marks the caller's own notification as read. The database column grant and RLS prevent changing notification content or another user's row.

## Admin web workflows

The Next.js admin pages call the same Supabase data layer under the authenticated user's session and database RLS policies. Implemented pages include overview counts, locations and entrances, categories, coordinate entry, location/path verification, reports, campuses, notifications, Super Admin user/role management, GeoJSON import preview/commit/export, and the activity log. Mutations validate their inputs in server actions and rely on campus-scoped database authorization. Verification changes, report status, coordinates, profile status, role updates, and committed imports are recorded or notified by database triggers/functions.

### Initial Super Admin signup

`/admin/sign-up` is the guarded initial setup page. It is available only while there is no active Super Admin and `ROVA_ADMIN_SIGNUP_CODE` is configured. The Auth account is created with ordinary user metadata; a private 24-hour claim is completed after email confirmation using an atomic, concurrency-safe RPC. No user is seeded and no public RPC can grant arbitrary roles. Later administrators are granted access by a Super Admin.

## Planned

Interactive Mapbox editing, route-finding queries, mobile client operations, and analytics. Each protected service must authenticate the caller and rely on RLS or a role-checking RPC before privileged work. Do not expose raw database errors.

## Supabase keys and CLI

- `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` configure the browser client. The optional server alias `SUPABASE_PUBLISHABLE_KEY` holds the same publishable key for SSR and API routes. The publishable key is public; RLS and Auth determine actual user access.
- `SUPABASE_SECRET_KEY` is for server-only operations with explicit authorization checks. It bypasses RLS and must never be placed in `NEXT_PUBLIC_*` variables or shipped to Flutter.
- `SUPABASE_DB_URL` is a local CLI-only Postgres connection string, not an API key and not used by Next.js request code.
- Apply migrations from PowerShell using `./scripts/push-supabase-migrations.ps1` for a dry run, then `./scripts/push-supabase-migrations.ps1 -Apply` to apply the listed migrations. The script reads `SUPABASE_DB_URL` from the environment or ignored `apps/web/.env.local`, prints the target host, and redacts connection credentials from CLI output.
- Prefer the dashboard's direct connection URI for migration work. The pooler host at port 5432 is session-pooler mode; it is an IPv4 fallback when direct IPv6 is unavailable.
- Percent-encode reserved characters in the password component of the Postgres URI. For example, `@` becomes `%40`; encode only the password, not the full URI.

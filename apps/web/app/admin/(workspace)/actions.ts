"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { z } from "zod";
import { requireAdminContext } from "@/lib/admin-context";
import { inspectRovaGeoJson } from "@rova/gis";

function fail(path: string, message: string): never {
  redirect(`${path}?error=${encodeURIComponent(message)}`);
}

export async function createLocationAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ campus_id: z.string().uuid(), category_id: z.preprocess((value) => value === "" ? undefined : value, z.string().uuid().optional()), name: z.string().trim().min(2).max(140), slug: z.string().trim().min(2).max(140).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), description: z.string().trim().max(3000).optional(), building_code: z.string().trim().max(40).optional(), address_description: z.string().trim().max(300).optional(), longitude: z.preprocess((value) => value === "" ? undefined : value, z.coerce.number().min(-180).max(180).optional()), latitude: z.preprocess((value) => value === "" ? undefined : value, z.coerce.number().min(-90).max(90).optional()) }).superRefine((value, context) => { if ((value.latitude === undefined) !== (value.longitude === undefined)) context.addIssue({ code: "custom", message: "Enter both longitude and latitude, or leave both blank." }); }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/locations/new", "Check the fields and try again.");
  const { longitude, latitude, ...location } = parsed.data;
  const { data: created, error } = await context.supabase.from("locations").insert({ ...location, category_id: location.category_id || null, description: location.description || null, building_code: location.building_code || null, address_description: location.address_description || null, created_by: context.user.id, updated_by: context.user.id, verification_status: "draft" }).select("id").single();
  if (error) fail("/admin/locations/new", error.code === "23505" ? "That location slug is already used on this campus." : "Location could not be saved. Check your campus access and try again.");
  if (created && longitude !== undefined && latitude !== undefined) {
    const { error: pointError } = await context.supabase.rpc("set_location_coordinates", { target_location_id: created.id, target_longitude: longitude, target_latitude: latitude });
    if (pointError) fail("/admin/locations/new", "The draft was saved, but its coordinates were not. Add coordinates from the GIS workspace before verification.");
  }
  revalidatePath("/admin"); revalidatePath("/admin/locations"); revalidatePath("/admin/verification");
  redirect("/admin/locations?success=created");
}

export async function setLocationCoordinatesAction(formData: FormData) {
  const context = await requireAdminContext();
  const returnToLocation = formData.get("return_to") === "location";
  const rawId = formData.get("id");
  const detailPath = returnToLocation && typeof rawId === "string" && z.string().uuid().safeParse(rawId).success ? `/admin/locations/${rawId}` : "/admin/map";
  const parsed = z.object({ id: z.string().uuid(), longitude: z.coerce.number().min(-180).max(180), latitude: z.coerce.number().min(-90).max(90), return_to: z.enum(["map", "location"]).optional() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail(detailPath, "Enter a valid WGS 84 longitude and latitude.");
  const { error } = await context.supabase.rpc("set_location_coordinates", { target_location_id: parsed.data.id, target_longitude: parsed.data.longitude, target_latitude: parsed.data.latitude });
  if (error) fail(detailPath, error.message.includes("outside the campus boundary") ? "Those coordinates fall outside the campus boundary." : "Coordinates could not be saved. Check the location and your campus access.");
  revalidatePath("/admin"); revalidatePath("/admin/map"); revalidatePath("/admin/locations"); revalidatePath(`/admin/locations/${parsed.data.id}`); revalidatePath("/admin/verification");
  redirect(`${detailPath}?success=coordinates`);
}

export async function updateLocationAction(formData: FormData) {
  const context = await requireAdminContext();
  const jsonObjectField = z.string().trim().max(8000).transform((value, issueContext) => {
    if (!value) return null;
    try {
      const parsedJson: unknown = JSON.parse(value);
      if (!parsedJson || typeof parsedJson !== "object" || Array.isArray(parsedJson)) throw new Error("JSON must be an object");
      return parsedJson as Record<string, unknown>;
    } catch {
      issueContext.addIssue({ code: "custom", message: "Provide a valid JSON object." });
      return z.NEVER;
    }
  });
  const parsed = z.object({ id: z.string().uuid(), category_id: z.preprocess((value) => value === "" ? null : value, z.string().uuid().nullable()), name: z.string().trim().min(2).max(140), slug: z.string().trim().min(2).max(140).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), description: z.string().trim().max(3000), building_code: z.string().trim().max(40), address_description: z.string().trim().max(300), status: z.enum(["active", "archived"]), opening_hours: jsonObjectField, contact_info: jsonObjectField, accessibility_info: jsonObjectField }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/locations", "Check the location details and try again.");
  const { id, ...fields } = parsed.data;
  const { error } = await context.supabase.from("locations").update({ ...fields, description: fields.description || null, building_code: fields.building_code || null, address_description: fields.address_description || null, updated_by: context.user.id }).eq("id", id);
  if (error) fail(`/admin/locations/${id}`, error.code === "23505" ? "That slug is already used on this campus." : "Location could not be updated. Check your campus access and category.");
  revalidatePath("/admin"); revalidatePath("/admin/locations"); revalidatePath(`/admin/locations/${id}`); revalidatePath("/directory");
  redirect(`/admin/locations/${id}?success=updated`);
}

export async function archiveEntranceAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), location_id: z.string().uuid() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/locations", "The entrance could not be found.");
  const { error } = await context.supabase.from("location_entrances").update({ verification_status: "archived" }).eq("id", parsed.data.id).eq("location_id", parsed.data.location_id);
  if (error) fail(`/admin/locations/${parsed.data.location_id}`, "The entrance could not be archived.");
  revalidatePath(`/admin/locations/${parsed.data.location_id}`); redirect(`/admin/locations/${parsed.data.location_id}?success=entrance_archived`);
}

export async function createEntranceAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ location_id: z.string().uuid(), name: z.string().trim().max(100), longitude: z.coerce.number().min(-180).max(180), latitude: z.coerce.number().min(-90).max(90), accessibility_status: z.enum(["unknown", "accessible", "restricted", "inaccessible"]) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/locations", "Enter a valid entrance name and WGS 84 coordinates.");
  const { error } = await context.supabase.rpc("create_location_entrance", { target_location_id: parsed.data.location_id, entrance_name: parsed.data.name || null, target_longitude: parsed.data.longitude, target_latitude: parsed.data.latitude, target_accessibility_status: parsed.data.accessibility_status });
  if (error) fail(`/admin/locations/${parsed.data.location_id}`, "The entrance could not be saved. Confirm it falls inside the campus boundary and your campus scope.");
  revalidatePath(`/admin/locations/${parsed.data.location_id}`); revalidatePath("/admin/map");
  redirect(`/admin/locations/${parsed.data.location_id}?success=entrance_created`);
}

export async function setLocationVerificationAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), verification_status: z.enum(["verified", "rejected", "pending_verification"]) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/verification", "The verification request is invalid.");
  const { error } = await context.supabase.from("locations").update({ verification_status: parsed.data.verification_status, updated_by: context.user.id }).eq("id", parsed.data.id);
  if (error) fail("/admin/verification", "This location could not be updated. Confirm the location is in your campus scope.");
  revalidatePath("/admin"); revalidatePath("/admin/locations"); revalidatePath("/admin/verification");
  redirect("/admin/verification?success=updated");
}

export async function updateReportAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), status: z.enum(["pending", "reviewing", "resolved", "rejected"]) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/reports", "The report update is invalid.");
  const { error } = await context.supabase.from("location_reports").update({ status: parsed.data.status }).eq("id", parsed.data.id);
  if (error) fail("/admin/reports", "The report could not be updated. Confirm your campus access.");
  revalidatePath("/admin"); revalidatePath("/admin/reports");
  redirect("/admin/reports?success=updated");
}

export async function markNotificationReadAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/notifications", "The notification could not be found.");
  const { error } = await context.supabase.from("notifications").update({ read_at: new Date().toISOString() }).eq("id", parsed.data.id);
  if (error) fail("/admin/notifications", "The notification could not be marked as read.");
  revalidatePath("/admin/notifications"); revalidatePath("/admin");
  redirect("/admin/notifications?success=read");
}

export async function createCampusAction(formData: FormData) {
  const context = await requireAdminContext();
  if (!context.isSuperAdmin) fail("/admin/campuses", "Only a Super Admin can create a campus.");
  const parsed = z.object({ name: z.string().trim().min(2).max(120), slug: z.string().trim().min(2).max(120).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), description: z.string().trim().max(1000).optional() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/campuses", "Check the campus fields and try again.");
  const { error } = await context.supabase.from("campuses").insert({ ...parsed.data, description: parsed.data.description || null });
  if (error) fail("/admin/campuses", error.code === "23505" ? "That campus slug is already in use." : "Campus could not be created.");
  revalidatePath("/admin/campuses"); revalidatePath("/admin");
  redirect("/admin/campuses?success=created");
}

export async function createCategoryAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ campus_id: z.string().uuid(), name: z.string().trim().min(2).max(80), slug: z.string().trim().min(2).max(80).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), marker_color: z.string().regex(/^#[0-9a-fA-F]{6}$/) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/categories", "Check the category fields and try again.");
  const { error } = await context.supabase.from("location_categories").insert(parsed.data);
  if (error) fail("/admin/categories", error.code === "23505" ? "That category slug is already used on this campus." : "Category could not be created. Check your campus access.");
  revalidatePath("/admin/categories"); revalidatePath("/admin/locations/new"); redirect("/admin/categories?success=created");
}

export async function archiveCategoryAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/categories", "The category could not be found.");
  const { error } = await context.supabase.from("location_categories").update({ status: "archived" }).eq("id", parsed.data.id);
  if (error) fail("/admin/categories", "Category could not be archived. Check your campus access.");
  revalidatePath("/admin/categories"); revalidatePath("/admin/locations/new"); redirect("/admin/categories?success=archived");
}

export async function updateCategoryAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), name: z.string().trim().min(2).max(80), slug: z.string().trim().min(2).max(80).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), marker_color: z.string().regex(/^#[0-9a-fA-F]{6}$/) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/categories", "Check the category fields and try again.");
  const { id, ...values } = parsed.data;
  const { error } = await context.supabase.from("location_categories").update(values).eq("id", id);
  if (error) fail("/admin/categories", error.code === "23505" ? "That category slug is already used on this campus." : "Category could not be updated.");
  revalidatePath("/admin/categories"); revalidatePath("/admin/locations/new"); revalidatePath("/admin/locations"); redirect("/admin/categories?success=updated");
}

export async function updateCampusAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), name: z.string().trim().min(2).max(120), slug: z.string().trim().min(2).max(120).regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/), description: z.string().trim().max(1000) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/campuses", "Check the campus fields and try again.");
  const { id, ...values } = parsed.data;
  const { error } = await context.supabase.from("campuses").update({ ...values, description: values.description || null }).eq("id", id);
  if (error) fail("/admin/campuses", error.code === "23505" ? "That campus slug is already in use." : "Campus could not be updated.");
  revalidatePath("/admin/campuses"); revalidatePath("/admin"); revalidatePath("/admin/locations"); redirect("/admin/campuses?success=updated");
}

export async function grantRoleAction(formData: FormData) {
  const context = await requireAdminContext();
  if (!context.isSuperAdmin) fail("/admin/users", "Only a Super Admin can manage roles.");
  const parsed = z.object({ profile_id: z.string().uuid(), role: z.enum(["admin", "super_admin"]), campus_id: z.preprocess((value) => value === "" ? undefined : value, z.string().uuid().optional()) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success || (parsed.data.role === "admin" && !parsed.data.campus_id)) fail("/admin/users", "An admin role requires a campus.");
  const { error } = await context.supabase.rpc("grant_profile_role", { target_profile_id: parsed.data.profile_id, target_role: parsed.data.role, target_campus_id: parsed.data.role === "super_admin" ? null : parsed.data.campus_id! });
  if (error) fail("/admin/users", "The role could not be granted. Check the profile and campus.");
  revalidatePath("/admin/users"); redirect("/admin/users?success=role");
}

export async function revokeRoleAction(formData: FormData) {
  const context = await requireAdminContext();
  if (!context.isSuperAdmin) fail("/admin/users", "Only a Super Admin can manage roles.");
  const parsed = z.object({ assignment_id: z.string().uuid() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/users", "The role assignment is invalid.");
  const { error } = await context.supabase.rpc("revoke_profile_role", { assignment_id: parsed.data.assignment_id });
  if (error) fail("/admin/users", "The role could not be revoked. The last Super Admin cannot be removed.");
  revalidatePath("/admin/users"); redirect("/admin/users?success=revoked");
}

export async function changeProfileStatusAction(formData: FormData) {
  const context = await requireAdminContext();
  if (!context.isSuperAdmin) fail("/admin/users", "Only a Super Admin can manage accounts.");
  const parsed = z.object({ profile_id: z.string().uuid(), status: z.enum(["active", "suspended"]) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/users", "The profile update is invalid.");
  const { error } = await context.supabase.rpc("set_profile_status", { target_profile_id: parsed.data.profile_id, target_status: parsed.data.status });
  if (error) fail("/admin/users", "The account status could not be changed. A last Super Admin account cannot be suspended.");
  revalidatePath("/admin/users"); redirect("/admin/users?success=status");
}

export async function previewGeoJsonAction(formData: FormData) {
  const context = await requireAdminContext();
  const campusId = z.string().uuid().safeParse(formData.get("campus_id"));
  const file = formData.get("geojson");
  if (!campusId.success || !(file instanceof File) || file.size < 2 || file.size > 4_000_000) {
    fail("/admin/imports", "Select a campus and a GeoJSON file under 4 MB.");
  }
  if (!/\.(geojson|json)$/i.test(file.name)) fail("/admin/imports", "Upload a .geojson or .json file.");

  let source: unknown;
  try { source = JSON.parse(await file.text()); } catch { fail("/admin/imports", "The uploaded file is not valid JSON."); }
  const featureList = source && typeof source === "object" && "features" in source && Array.isArray(source.features) ? source.features : [];
  if (featureList.length < 1 || featureList.length > 2000) fail("/admin/imports", "GeoJSON files must contain between 1 and 2,000 features.");
  const existingSlugs = new Set<string>();
  for (let offset = 0; ; offset += 1000) {
    const { data, error } = await context.supabase.from("locations").select("slug").eq("campus_id", campusId.data).order("slug").range(offset, offset + 999);
    if (error) fail("/admin/imports", "Campus slugs could not be checked. Try the import again.");
    for (const row of data ?? []) existingSlugs.add(row.slug);
    if ((data?.length ?? 0) < 1000) break;
  }
  const preview = inspectRovaGeoJson(source, existingSlugs);
  const basename = file.name.split(/[\\/]/).pop()?.replace(/[^a-zA-Z0-9._-]/g, "_").slice(0, 180) || "campus.geojson";
  const { data: batchId, error } = await context.supabase.rpc("create_geojson_import_preview", {
    target_campus_id: campusId.data,
    source_name: basename,
    source_data: source,
    preview_report: { errors: preview.errors, accepted_count: preview.acceptedCount, feature_count: preview.featureCount },
  });
  if (error || !batchId) fail("/admin/imports", "The validated preview could not be stored. Check your campus access and file size.");
  revalidatePath("/admin/imports"); redirect(`/admin/imports?batch=${batchId}`);
}

export async function commitGeoJsonImportAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ batch_id: z.string().uuid() }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/imports", "The import batch was not found.");
  const { data, error } = await context.supabase.rpc("commit_geojson_import_batch", { target_batch_id: parsed.data.batch_id });
  if (error || !data) fail("/admin/imports", "The batch could not be committed. Review the preview errors and confirm the campus data is still current.");
  revalidatePath("/admin/imports"); revalidatePath("/admin"); revalidatePath("/admin/locations"); revalidatePath("/admin/verification"); revalidatePath("/admin/map"); revalidatePath("/admin/routing");
  redirect(`/admin/imports?batch=${parsed.data.batch_id}&success=committed`);
}

export async function verifyPathSegmentAction(formData: FormData) {
  const context = await requireAdminContext();
  const parsed = z.object({ id: z.string().uuid(), verification_status: z.enum(["verified", "rejected", "pending_verification"]) }).safeParse(Object.fromEntries(formData));
  if (!parsed.success) fail("/admin/routing", "The path verification request is invalid.");
  const { error } = await context.supabase.rpc("set_path_segment_verification", { target_path_id: parsed.data.id, target_status: parsed.data.verification_status });
  if (error) fail("/admin/routing", "The path status could not be updated. Check the campus role and geometry.");
  revalidatePath("/admin/routing"); revalidatePath("/admin/map"); redirect("/admin/routing?success=updated");
}

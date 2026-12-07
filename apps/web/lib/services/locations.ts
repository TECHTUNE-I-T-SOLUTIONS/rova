import { createApiSupabaseClient } from "@/lib/supabase/api";

export interface LocationSearchFilters {
  q?: string;
  campus?: string;
  category?: string;
  page: number;
  limit: number;
}

export async function searchVerifiedLocations(filters: LocationSearchFilters, accessToken?: string) {
  const supabase = createApiSupabaseClient(accessToken);
  if (!supabase) return { kind: "not_configured" as const };
  if (accessToken) {
    const { error } = await supabase.auth.getUser(accessToken);
    if (error) return { kind: "unauthorized" as const };
  }

  const categoryJoin = filters.category ? "location_categories!inner(name,slug,marker_color)" : "location_categories(name,slug,marker_color)";
  let query = supabase.from("locations").select(
    `id,campus_id,category_id,name,slug,description,building_code,address_description,point,footprint,opening_hours,accessibility_info,verification_status,campuses!inner(slug),${categoryJoin}`,
    { count: "exact" },
  ).eq("status", "active").eq("verification_status", "verified").order("name");

  if (filters.q) {
    const safeText = filters.q.replace(/[\\%_(),.]/g, " ").replace(/\s+/g, " ").trim();
    if (safeText) query = query.ilike("name", `%${safeText}%`);
  }
  if (filters.campus) query = query.eq("campuses.slug", filters.campus);
  if (filters.category) query = query.eq("location_categories.slug", filters.category);

  const from = (filters.page - 1) * filters.limit;
  const { data, count, error } = await query.range(from, from + filters.limit - 1);
  if (error) return { kind: "query_failed" as const };
  const total = count ?? 0;
  return { kind: "ok" as const, items: data ?? [], pagination: { page: filters.page, limit: filters.limit, total, pages: Math.ceil(total / filters.limit) } };
}

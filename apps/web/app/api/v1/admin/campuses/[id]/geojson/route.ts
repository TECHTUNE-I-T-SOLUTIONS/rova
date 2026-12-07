import { NextRequest, NextResponse } from "next/server";
import { createSupabaseServerClient } from "@/lib/supabase/server";

type Context = { params: Promise<{ id: string }> };

export async function GET(request: NextRequest, { params }: Context) {
  const { id: campusId } = await params;
  const supabase = await createSupabaseServerClient();
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) return NextResponse.json({ error: "Authentication required." }, { status: 401 });
  const { data, error } = await supabase.rpc("export_campus_geojson", { target_campus_id: campusId });
  if (error) {
    const forbidden = error.code === "42501";
    return NextResponse.json({ error: forbidden ? "Campus administrator access required." : "Campus export unavailable." }, { status: forbidden ? 403 : 400 });
  }
  const safeCampus = campusId.replace(/[^a-f0-9-]/gi, "").slice(0, 36) || "campus";
  return new NextResponse(JSON.stringify(data), {
    headers: {
      "Content-Type": "application/geo+json; charset=utf-8",
      "Content-Disposition": `attachment; filename="rova-campus-${safeCampus}.geojson"`,
      "Cache-Control": "private, no-store",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

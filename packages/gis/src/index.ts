export const GIS_SRID = 4326 as const;
export const LOCATION_VERIFICATION_STATUSES = ["draft", "pending_verification", "verified", "rejected", "archived"] as const;
export type LocationVerificationStatus = typeof LOCATION_VERIFICATION_STATUSES[number];
export type GeoJsonPosition = readonly [longitude: number, latitude: number, ...rest: number[]];

export function isValidWgs84Position(position: readonly number[]): position is GeoJsonPosition {
  return position.length >= 2 && Number.isFinite(position[0]) && Number.isFinite(position[1]) &&
    position[0] >= -180 && position[0] <= 180 && position[1] >= -90 && position[1] <= 90;
}

export type GeoJsonImportIssue = { feature: number; message: string };
export type GeoJsonImportPreview = { featureCount: number; acceptedCount: number; rejectedCount: number; errors: GeoJsonImportIssue[] };

const pathTypes = new Set(["pedestrian", "road", "covered_walkway", "stairs", "ramp", "other"]);
const accessibilityStates = new Set(["unknown", "accessible", "restricted", "inaccessible"]);

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function validateRing(value: unknown) {
  if (!Array.isArray(value) || value.length < 4 || !value.every((position) => Array.isArray(position) && position.length === 2 && isValidWgs84Position(position))) return false;
  const first = value[0] as number[];
  const last = value[value.length - 1] as number[];
  if (first[0] !== last[0] || first[1] !== last[1]) return false;
  let area = 0;
  for (let index = 0; index < value.length - 1; index++) {
    const left = value[index] as number[];
    const right = value[index + 1] as number[];
    area += left[0] * right[1] - right[0] * left[1];
  }
  return Math.abs(area) > 1e-10;
}

function validatePolygon(value: unknown) {
  return Array.isArray(value) && value.length > 0 && value.every(validateRing);
}

export function inspectRovaGeoJson(value: unknown, existingSlugs: ReadonlySet<string> = new Set()): GeoJsonImportPreview {
  if (!isRecord(value) || value.type !== "FeatureCollection" || !Array.isArray(value.features)) {
    return { featureCount: 0, acceptedCount: 0, rejectedCount: 1, errors: [{ feature: 0, message: "The file must contain a GeoJSON FeatureCollection." }] };
  }
  const features = value.features;
  const errors: GeoJsonImportIssue[] = [];
  if (features.length < 1 || features.length > 2000) {
    return { featureCount: features.length, acceptedCount: 0, rejectedCount: Math.max(1, features.length), errors: [{ feature: 0, message: "A batch must contain between 1 and 2,000 features." }] };
  }

  const batchSlugs = new Set<string>();
  let campusBoundaryCount = 0;
  features.forEach((feature, index) => {
    const fail = (message: string) => errors.push({ feature: index + 1, message });
    if (!isRecord(feature) || feature.type !== "Feature" || !isRecord(feature.geometry) || !isRecord(feature.properties)) {
      fail("Expected a GeoJSON Feature with geometry and properties.");
      return;
    }
    const { geometry, properties } = feature;
    const rovaType = properties.rova_type ?? (geometry.type === "Point" ? "location" : geometry.type === "LineString" ? "path" : "");
    if (rovaType === "location" && geometry.type === "Point") {
      const coords = geometry.coordinates;
      if (!Array.isArray(coords) || coords.length !== 2 || !isValidWgs84Position(coords)) {
        fail("Location points need exactly two valid WGS 84 coordinates (longitude, latitude).");
        return;
      }
      const name = typeof properties.name === "string" ? properties.name.trim() : "";
      const slug = typeof properties.slug === "string" ? properties.slug.trim() : "";
      if (name.length < 2 || name.length > 140) { fail("Location points need a name between 2 and 140 characters."); return; }
      if (!/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug) || slug.length > 140) { fail("Location points need a lowercase hyphenated slug."); return; }
      if (batchSlugs.has(slug) || existingSlugs.has(slug)) { fail(`Location slug “${slug}” already exists in this batch or campus.`); return; }
      if (properties.category_id !== undefined && properties.category_id !== null && (typeof properties.category_id !== "string" || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(properties.category_id))) {
        fail("category_id must be a UUID from this campus."); return;
      }
      batchSlugs.add(slug);
      return;
    }
    if (rovaType === "path" && geometry.type === "LineString") {
      const coordinates = geometry.coordinates;
      if (!Array.isArray(coordinates) || coordinates.length < 2 || !coordinates.every((position) => Array.isArray(position) && position.length === 2 && isValidWgs84Position(position))) {
        fail("Path lines need at least two valid WGS 84 coordinate pairs."); return;
      }
      if (coordinates[0][0] === coordinates[coordinates.length - 1][0] && coordinates[0][1] === coordinates[coordinates.length - 1][1]) {
        fail("Path start and end coordinates must be different."); return;
      }
      if (properties.segment_type !== undefined && (typeof properties.segment_type !== "string" || !pathTypes.has(properties.segment_type))) {
        fail("segment_type must be pedestrian, road, covered_walkway, stairs, ramp or other."); return;
      }
      if (properties.accessibility_status !== undefined && (typeof properties.accessibility_status !== "string" || !accessibilityStates.has(properties.accessibility_status))) {
        fail("accessibility_status is invalid."); return;
      }
      if (properties.oneway !== undefined && typeof properties.oneway !== "boolean") { fail("oneway must be true or false."); return; }
      return;
    }
    if (rovaType === "campus_boundary" && (geometry.type === "Polygon" || geometry.type === "MultiPolygon")) {
      campusBoundaryCount++;
      const polygons = geometry.type === "Polygon" ? [geometry.coordinates] : geometry.coordinates;
      if (!Array.isArray(polygons) || !polygons.length || !polygons.every(validatePolygon)) { fail("Campus boundaries need closed, valid Polygon or MultiPolygon rings."); return; }
      return;
    }
    fail("Supported feature types are location Point, path LineString and a single campus boundary Polygon/MultiPolygon.");
  });

  if (campusBoundaryCount > 0 && features.length !== 1) errors.push({ feature: 0, message: "Import a campus boundary by itself in a separate batch." });
  const rejectedCount = new Set(errors.filter((item) => item.feature > 0).map((item) => item.feature)).size;
  return { featureCount: features.length, acceptedCount: features.length - rejectedCount, rejectedCount, errors };
}

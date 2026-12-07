export type Wgs84Point = { longitude: number; latitude: number };

function validPoint(longitude: number, latitude: number): Wgs84Point | null {
  if (!Number.isFinite(longitude) || !Number.isFinite(latitude)) return null;
  if (longitude < -180 || longitude > 180 || latitude < -90 || latitude > 90) return null;
  return { longitude, latitude };
}

/** Decode a PostGIS point returned by PostgREST as EWKB, WKT, or GeoJSON. */
export function readWgs84Point(value: unknown): Wgs84Point | null {
  if (typeof value === "string") {
    const wkt = value.match(/^(?:SRID=\d+;)?\s*POINT(?:\s+Z|\s+M|\s+ZM)?\s*\(\s*([-+\d.eE]+)\s+([-+\d.eE]+)/i);
    if (wkt) return validPoint(Number(wkt[1]), Number(wkt[2]));

    const hex = value.trim().replace(/^\\x/i, "");
    if (!/^(?:[\da-f]{2}){21,}$/i.test(hex)) return null;
    const bytes = Uint8Array.from(hex.match(/.{2}/g) ?? [], (byte) => Number.parseInt(byte, 16));
    const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
    const littleEndian = view.getUint8(0) === 1;
    if (!littleEndian && view.getUint8(0) !== 0) return null;
    const type = view.getUint32(1, littleEndian);
    if ((type & 0xff) !== 1) return null;
    const hasSrid = (type & 0x20000000) !== 0;
    const headerBytes = 5 + (hasSrid ? 4 : 0);
    if (bytes.byteLength < headerBytes + 16) return null;
    if (hasSrid && view.getUint32(5, littleEndian) !== 4326) return null;
    return validPoint(view.getFloat64(headerBytes, littleEndian), view.getFloat64(headerBytes + 8, littleEndian));
  }

  if (value && typeof value === "object" && "coordinates" in value) {
    const coordinates = value.coordinates;
    if (Array.isArray(coordinates) && coordinates.length >= 2) {
      return validPoint(Number(coordinates[0]), Number(coordinates[1]));
    }
  }
  return null;
}

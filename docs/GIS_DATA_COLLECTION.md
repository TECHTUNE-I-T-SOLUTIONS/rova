# GIS data collection — UNILORIN Main Campus

This is a collection specification, not a campus dataset. ROVA currently contains no asserted campus feature geometry.

## Feature representations

| Feature | Geometry | Required fields |
|---|---|---|
| Campus boundary | MultiPolygon | campus name, source, capture date, verification state |
| Building/facility | Point and/or MultiPolygon | name, category, description, source, verification state |
| Entrance | Point | parent location, entrance label, accessibility state, source |
| Pedestrian path/road | LineString | type, endpoints, surface/accessibility when known, source |
| Junction/gate | Point | node type, source, verification state |

## Collection and verification

- Use WGS 84 longitude/latitude (EPSG:4326) for GeoJSON exchange. GeoJSON coordinate order is `[longitude, latitude]`.
- Collect geometry with institution-approved maps or field GPS. Record collection method, date, source, and estimated accuracy in import metadata or feature properties.
- Inspect source CRS and geometry validity in QGIS. Reproject to EPSG:4326 only after confirming source metadata.
- Validate geometry type, coordinate ranges, self-intersections, duplicates, required attributes, and path endpoint connectivity before import.
- A second person should check critical building entrances and pedestrian links against field observations. Imported data starts pending verification; it is never promoted automatically.
- Preserve original source files and import-batch identifiers for traceability.

## Import contract

Use a GeoJSON FeatureCollection with stable property keys `name`, `category`, `description`, `source`, and optional `building_code`, `accessibility_status`, and external `source_id`. Geometry must be Point, MultiPolygon, or LineString according to feature type. Preview validation errors before committing. See QGIS documentation and the import API plan in `API_DOCUMENTATION.md`.

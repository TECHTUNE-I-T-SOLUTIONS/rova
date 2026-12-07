# Routing engine

The routing engine is planned as a Next.js server-side service using a graph of routing nodes and path segments. A verified entrance resolves to a nearby verified graph node within a configured snap distance; a nearest node outside that bound is an error, not a silent straight-line route.

Dijkstra's algorithm is the initial shortest-path method. Edges carry distance/traversal cost, directionality, and accessibility state. A route response will contain origin/destination, ordered segments, GeoJSON LineString, distance, duration from a configurable walking-speed assumption, and instructions when the graph supports them.

Only active verified edges are routable. Missing/disconnected paths return a structured `NO_ROUTE` response. Duration is an estimate and must be labelled as such. The initial migration creates graph tables but no real edges, so no UNILORIN route is currently available.

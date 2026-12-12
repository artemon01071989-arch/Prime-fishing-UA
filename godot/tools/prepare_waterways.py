#!/usr/bin/env python3
"""Prepare a compact, attributed GeoJSON water layer from an Osmium GeoJSON export.

The input must come from OpenStreetMap data. This script keeps source coordinates;
it does not invent or geocode locations. Python standard library only.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

WATER_KEYS = {
    "waterway": {"river", "stream", "canal", "ditch", "drain", "riverbank"},
    "natural": {"water", "wetland"},
    "water": {"river", "lake", "reservoir", "pond", "basin", "oxbow"},
}


def is_water(properties: dict[str, Any]) -> bool:
    tags = properties.get("tags", {})
    if not isinstance(tags, dict):
        tags = {}
    merged = {**tags, **properties}
    for key, accepted in WATER_KEYS.items():
        value = merged.get(key)
        if isinstance(value, str) and value.lower() in accepted:
            return True
    return False


def perpendicular_distance(point: list[float], start: list[float], end: list[float]) -> float:
    x, y = point[0], point[1]
    x1, y1 = start[0], start[1]
    x2, y2 = end[0], end[1]
    dx, dy = x2 - x1, y2 - y1
    if dx == 0 and dy == 0:
        return ((x - x1) ** 2 + (y - y1) ** 2) ** 0.5
    t = max(0.0, min(1.0, ((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy)))
    px, py = x1 + t * dx, y1 + t * dy
    return ((x - px) ** 2 + (y - py) ** 2) ** 0.5


def simplify_line(points: list[list[float]], tolerance: float) -> list[list[float]]:
    if len(points) <= 2 or tolerance <= 0:
        return points
    max_distance, index = 0.0, 0
    for i in range(1, len(points) - 1):
        distance = perpendicular_distance(points[i], points[0], points[-1])
        if distance > max_distance:
            max_distance, index = distance, i
    if max_distance > tolerance:
        left = simplify_line(points[: index + 1], tolerance)
        right = simplify_line(points[index:], tolerance)
        return left[:-1] + right
    return [points[0], points[-1]]


def simplify_geometry(geometry: dict[str, Any], tolerance: float) -> dict[str, Any]:
    kind, coords = geometry.get("type"), geometry.get("coordinates")
    if tolerance <= 0 or coords is None:
        return geometry
    if kind == "LineString":
        return {**geometry, "coordinates": simplify_line(coords, tolerance)}
    if kind == "MultiLineString":
        return {**geometry, "coordinates": [simplify_line(line, tolerance) for line in coords]}
    if kind == "Polygon":
        rings = [simplify_line(ring, tolerance) for ring in coords]
        # GeoJSON linear rings must remain closed and contain at least four points.
        rings = [ring if len(ring) >= 4 else original for ring, original in zip(rings, coords)]
        for ring in rings:
            if ring and ring[0] != ring[-1]:
                ring.append(ring[0])
        return {**geometry, "coordinates": rings}
    if kind == "MultiPolygon":
        polygons = []
        for polygon in coords:
            rings = [simplify_line(ring, tolerance) for ring in polygon]
            rings = [ring if len(ring) >= 4 else original for ring, original in zip(rings, polygon)]
            for ring in rings:
                if ring and ring[0] != ring[-1]:
                    ring.append(ring[0])
            polygons.append(rings)
        return {**geometry, "coordinates": polygons}
    return geometry


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path, help="GeoJSON created from the filtered OSM extract")
    parser.add_argument("output", type=Path, help="Output compact water GeoJSON")
    parser.add_argument("--tolerance", type=float, default=0.00015,
                        help="Douglas-Peucker tolerance in degrees; use 0 for no simplification")
    args = parser.parse_args()

    source = json.loads(args.input.read_text(encoding="utf-8"))
    kept = []
    for feature in source.get("features", []):
        properties = feature.get("properties") or {}
        geometry = feature.get("geometry")
        if not geometry or not is_water(properties):
            continue
        kept.append({
            "type": "Feature",
            "id": feature.get("id") or properties.get("@id"),
            "properties": {
                "name": properties.get("name") or properties.get("name:uk") or properties.get("name:ru"),
                "waterway": properties.get("waterway"),
                "natural": properties.get("natural"),
                "water": properties.get("water"),
                "source": "© OpenStreetMap contributors",
            },
            "geometry": simplify_geometry(geometry, args.tolerance),
        })

    result = {
        "type": "FeatureCollection",
        "name": "Ukraine water features",
        "attribution": "© OpenStreetMap contributors",
        "license": "Open Database License (ODbL)",
        "features": kept,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Saved {len(kept)} water features to {args.output}")


if __name__ == "__main__":
    main()

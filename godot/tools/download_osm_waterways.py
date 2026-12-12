#!/usr/bin/env python3
"""Download a small, offline-ready OSM water extract through Overpass API.

Example:
  python download_osm_waterways.py --bbox 26.30,50.65,26.65,50.85 \
      --output ../data/horyn_oleksandriia_source.geojson
The bbox order is west,south,east,north (WGS84).
"""
from __future__ import annotations

import argparse
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

OVERPASS_ENDPOINTS = (
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
)


def parse_bbox(value: str) -> tuple[float, float, float, float]:
    try:
        west, south, east, north = (float(part.strip()) for part in value.split(","))
    except (ValueError, TypeError) as exc:
        raise argparse.ArgumentTypeError("bbox must be west,south,east,north") from exc
    if not (-180 <= west < east <= 180 and -90 <= south < north <= 90):
        raise argparse.ArgumentTypeError("bbox is outside WGS84 bounds or not ordered")
    if (east - west) * (north - south) > 1.0:
        raise argparse.ArgumentTypeError("Use a small local bbox; do not request a whole country")
    return west, south, east, north


def to_feature(element: dict) -> dict | None:
    if element.get("type") != "way" or not element.get("geometry"):
        return None
    tags = element.get("tags") or {}
    points = [[float(p["lon"]), float(p["lat"])] for p in element["geometry"]]
    if len(points) < 2:
        return None
    waterway = tags.get("waterway") in {"river", "stream", "canal", "ditch", "drain"}
    is_area = tags.get("natural") == "water" or tags.get("water") in {
        "lake", "reservoir", "pond", "basin", "oxbow"
    }
    if waterway:
        geometry = {"type": "LineString", "coordinates": points}
    elif is_area and len(points) >= 4 and points[0] == points[-1]:
        geometry = {"type": "Polygon", "coordinates": [points]}
    else:
        return None
    return {
        "type": "Feature",
        "id": f"osm-way-{element['id']}",
        "properties": {"osm_id": element["id"], "tags": tags},
        "geometry": geometry,
    }


def fetch(query: str) -> dict:
    body = urllib.parse.urlencode({"data": query}).encode()
    last_error = None
    for endpoint in OVERPASS_ENDPOINTS:
        request = urllib.request.Request(
            endpoint, data=body, headers={
                "User-Agent": "DidPetroFishingGame/1.0 (offline GIS preparation)",
                "Content-Type": "application/x-www-form-urlencoded",
            }
        )
        try:
            with urllib.request.urlopen(request, timeout=120) as response:
                return json.loads(response.read().decode("utf-8"))
        except Exception as exc:  # retry the second public Overpass instance
            last_error = exc
            time.sleep(2)
    raise RuntimeError(f"Overpass download failed: {last_error}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bbox", required=True, type=parse_bbox)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()
    west, south, east, north = args.bbox
    box = f"({south},{west},{north},{east})"
    query = f"""[out:json][timeout:120];
(
  way["waterway"~"^(river|stream|canal|ditch|drain)$"]{box};
  way["natural"="water"]{box};
  way["water"~"^(lake|reservoir|pond|basin|oxbow)$"]{box};
);
out body geom;"""
    data = fetch(query)
    features = [feature for element in data.get("elements", [])
                if (feature := to_feature(element)) is not None]
    result = {
        "type": "FeatureCollection",
        "name": "OpenStreetMap local waterways",
        "attribution": "© OpenStreetMap contributors",
        "license": "Open Database License (ODbL)",
        "source": "OpenStreetMap Overpass API",
        "bbox": [west, south, east, north],
        "features": features,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Saved {len(features)} water features to {args.output}")


if __name__ == "__main__":
    main()

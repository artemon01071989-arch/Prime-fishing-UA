import unittest

from download_osm_waterways import parse_bbox, to_feature


class DownloadOsmWaterwaysTests(unittest.TestCase):
    def test_bbox_uses_wgs84_order_and_rejects_large_area(self):
        self.assertEqual(parse_bbox("26.3,50.6,26.6,50.9"), (26.3, 50.6, 26.6, 50.9))
        with self.assertRaises(Exception):
            parse_bbox("20,40,50,60")

    def test_river_way_becomes_linestring(self):
        feature = to_feature({
            "type": "way", "id": 42,
            "tags": {"waterway": "river", "name": "Горинь"},
            "geometry": [{"lon": 26.4, "lat": 50.7}, {"lon": 26.5, "lat": 50.8}],
        })
        self.assertEqual(feature["geometry"]["type"], "LineString")
        self.assertEqual(feature["properties"]["osm_id"], 42)

    def test_closed_lake_way_becomes_polygon(self):
        points = [
            {"lon": 26.4, "lat": 50.7}, {"lon": 26.5, "lat": 50.7},
            {"lon": 26.5, "lat": 50.8}, {"lon": 26.4, "lat": 50.7},
        ]
        feature = to_feature({
            "type": "way", "id": 7, "tags": {"natural": "water", "name": "Став"},
            "geometry": points,
        })
        self.assertEqual(feature["geometry"]["type"], "Polygon")

    def test_ignores_unrelated_way(self):
        self.assertIsNone(to_feature({
            "type": "way", "id": 8, "tags": {"highway": "residential"},
            "geometry": [{"lon": 26.4, "lat": 50.7}, {"lon": 26.5, "lat": 50.8}],
        }))


if __name__ == "__main__":
    unittest.main()

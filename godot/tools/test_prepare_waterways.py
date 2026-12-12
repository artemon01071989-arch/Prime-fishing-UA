import unittest

from prepare_waterways import clip_line, clip_segment, clip_polygon, clip_geometry, parse_bbox, is_water


class WaterwayClipTests(unittest.TestCase):
    def setUp(self):
        self.bbox = (26.0, 50.0, 27.0, 51.0)

    def test_segment_crossing_bbox_is_clipped(self):
        clipped = clip_segment([25.0, 50.5], [28.0, 50.5], self.bbox)
        self.assertIsNotNone(clipped)
        start, end = clipped
        self.assertAlmostEqual(start[0], 26.0)
        self.assertAlmostEqual(end[0], 27.0)
        self.assertAlmostEqual(start[1], 50.5)
        self.assertAlmostEqual(end[1], 50.5)

    def test_segment_outside_bbox_is_removed(self):
        self.assertIsNone(clip_segment([25.0, 49.0], [25.5, 49.5], self.bbox))

    def test_line_is_split_when_it_leaves_and_reenters_bbox(self):
        parts = clip_line(
            [[26.5, 50.5], [28.0, 52.0], [27.5, 51.7], [26.5, 50.7]],
            self.bbox,
        )
        self.assertEqual(len(parts), 2)
        self.assertTrue(all(len(part) >= 2 for part in parts))
        for part in parts:
            for lon, lat in part:
                self.assertGreaterEqual(lon, self.bbox[0] - 1e-9)
                self.assertLessEqual(lon, self.bbox[2] + 1e-9)
                self.assertGreaterEqual(lat, self.bbox[1] - 1e-9)
                self.assertLessEqual(lat, self.bbox[3] + 1e-9)

    def test_polygon_crossing_bbox_is_clipped_and_closed(self):
        polygon = [[
            [25.5, 50.2], [26.5, 50.2], [26.5, 50.8],
            [25.5, 50.8], [25.5, 50.2]
        ]]
        clipped = clip_polygon(polygon, self.bbox)
        self.assertIsNotNone(clipped)
        ring = clipped["coordinates"][0]
        self.assertEqual(ring[0], ring[-1])
        for lon, lat in ring:
            self.assertGreaterEqual(lon, self.bbox[0] - 1e-9)
            self.assertLessEqual(lon, self.bbox[2] + 1e-9)
            self.assertGreaterEqual(lat, self.bbox[1] - 1e-9)
            self.assertLessEqual(lat, self.bbox[3] + 1e-9)

    def test_polygon_outside_bbox_is_removed(self):
        polygon = [[[24.0, 48.0], [24.5, 48.0], [24.5, 49.0], [24.0, 48.0]]]
        self.assertIsNone(clip_polygon(polygon, self.bbox))

    def test_bbox_parser_rejects_inverted_bounds(self):
        with self.assertRaises(Exception):
            parse_bbox("27,51,26,50")

    def test_nested_osm_tags_are_recognized(self):
        self.assertTrue(is_water({"tags": {"waterway": "river", "name:uk": "Горинь"}}))
        self.assertTrue(is_water({"tags": {"natural": "water"}}))
        self.assertFalse(is_water({"tags": {"highway": "residential"}}))


if __name__ == "__main__":
    unittest.main()

extends Control

signal location_selected(index: int)

var locations: Array = []
var player_level := 1
var selected_index := -1
var map_rect := Rect2()
var boundary_polygons: Array = []
var horyn_lines: Array = []

const GOLD := Color("#e9b949")
const LAND := Color("#1b3933")
const WATER := Color("#102d43")
const GRID := Color(0.55, 0.72, 0.67, 0.16)

func _ready() -> void:
	_load_boundary()
	_load_horyn_geometry()
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func _load_boundary() -> void:
	var path := "res://data/ukraine_boundary.geojson"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		return
	for feature in parsed.get("features", []):
		var geometry: Dictionary = feature.get("geometry", {})
		var coordinates = geometry.get("coordinates", [])
		if geometry.get("type", "") == "MultiPolygon":
			for polygon in coordinates:
				if polygon.size() > 0:
					boundary_polygons.append(polygon[0])
		elif geometry.get("type", "") == "Polygon":
			for ring in coordinates:
				boundary_polygons.append(ring)

func _load_horyn_geometry() -> void:
	var path := "res://data/horyn_start.geojson"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return
	for feature in parsed.get("features", []):
		var properties: Dictionary = feature.get("properties", {})
		if str(properties.get("name", "")) != "Горинь":
			continue
		var geometry: Dictionary = feature.get("geometry", {})
		var kind := str(geometry.get("type", ""))
		var coords = geometry.get("coordinates", [])
		if kind == "LineString":
			horyn_lines.append(coords)
		elif kind == "MultiLineString":
			for line in coords:
				horyn_lines.append(line)

func _geo_position(lon: float, lat: float) -> Vector2:
	var normalized := Vector2(inverse_lerp(22.0, 41.0, lon), 1.0 - inverse_lerp(44.0, 53.0, lat))
	return map_rect.position + normalized * map_rect.size

func _draw() -> void:
	var size := get_size()
	draw_rect(Rect2(Vector2.ZERO, size), Color("#07151d"), true)
	map_rect = Rect2(Vector2(12, 12), size - Vector2(24, 24))
	# Stylized geographic silhouette of Ukraine in normalized map coordinates.
	for polygon in boundary_polygons:
		var points := PackedVector2Array()
		for coordinate in polygon:
			var lon := float(coordinate[0])
			var lat := float(coordinate[1])
			var normalized := Vector2(inverse_lerp(22.0, 41.0, lon), 1.0 - inverse_lerp(44.0, 53.0, lat))
			points.append(map_rect.position + normalized * map_rect.size)
		if points.size() >= 3:
			draw_colored_polygon(points, LAND)
	for i in range(1, 5):
		var y := map_rect.position.y + map_rect.size.y * float(i) / 5.0
		draw_line(Vector2(map_rect.position.x, y), Vector2(map_rect.end.x, y), GRID, 1.0)
	for i in range(1, 6):
		var x := map_rect.position.x + map_rect.size.x * float(i) / 6.0
		draw_line(Vector2(x, map_rect.position.y), Vector2(x, map_rect.end.y), GRID, 1.0)
	# Major rivers are schematic guides, not navigational shore geometry.
	var river := PackedVector2Array([
		map_rect.position + Vector2(0.51,0.16) * map_rect.size,
		map_rect.position + Vector2(0.56,0.30) * map_rect.size,
		map_rect.position + Vector2(0.59,0.47) * map_rect.size,
		map_rect.position + Vector2(0.62,0.66) * map_rect.size,
		map_rect.position + Vector2(0.68,0.83) * map_rect.size
	])
	draw_polyline(river, Color("#397d9a"), 4.0, true)
	for line in horyn_lines:
		var horyn := PackedVector2Array()
		for coordinate in line:
			horyn.append(_geo_position(float(coordinate[0]), float(coordinate[1])))
		if horyn.size() >= 2:
			draw_polyline(horyn, Color("#58b7d2"), 2.8, true)
	draw_string(ThemeDB.fallback_font, map_rect.position + Vector2(0.43,0.51) * map_rect.size, "ДНІПРО", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9ac5d5"))
	draw_string(ThemeDB.fallback_font, map_rect.position + Vector2(0.21,0.36) * map_rect.size, "ЗАХІД", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#b7c5a8"))
	for i in range(locations.size()):
		var loc: Dictionary = locations[i]
		var pos := _location_position(loc)
		var unlocked := player_level >= int(loc.get("unlock_level", 1))
		var color := GOLD if unlocked else Color("#89949a")
		if i == selected_index:
			draw_circle(pos, 12.0, Color(1.0, 0.85, 0.3, 0.22))
		draw_circle(pos, 7.0, color)
		draw_arc(pos, 8.5, 0.0, TAU, 24, Color("#061017"), 1.5)
		draw_string(ThemeDB.fallback_font, pos + Vector2(11, 4), str(loc.get("short", loc.get("name", "Вода"))), HORIZONTAL_ALIGNMENT_LEFT, 170, 10, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, size.y - 14), "Контур: Natural Earth • Горинь: OSM • інші річки схематичні", HORIZONTAL_ALIGNMENT_LEFT, size.x - 30, 10, Color("#b7c5c9"))

func _location_position(loc: Dictionary) -> Vector2:
	var lat := float(loc.get("lat", 49.0))
	var lon := float(loc.get("lon", 32.0))
	return _geo_position(lon, lat)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_pick(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick(event.position)

func _pick(position: Vector2) -> void:
	var nearest := -1
	var best := 100000.0
	for i in range(locations.size()):
		var distance := position.distance_to(_location_position(locations[i]))
		if distance < best:
			best = distance
			nearest = i
	if nearest >= 0 and best <= 30.0:
		selected_index = nearest
		queue_redraw()
		location_selected.emit(nearest)

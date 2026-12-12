extends Node3D
## Відображає перевірені водні лінії з GeoJSON, експортованого з OpenStreetMap.
## GeoJSON координати — WGS84 (довгота, широта); жодних координат не генерує.

@export_file("*.geojson", "*.json") var geojson_path := "res://data/ukraine-water-overview.geojson"
@export var map_center_lat := 50.7430286
@export var map_center_lon := 26.4806956
@export var metres_per_world_unit := 20.0
@export var river_width := 1.8
@export var maximum_features := 6000

var loaded_feature_count := 0
var loaded_line_count := 0

func _ready() -> void:
	load_waterways()

func load_waterways() -> void:
	if not FileAccess.file_exists(geojson_path):
		push_warning("GeoJSON водойм ще не імпортовано: " + geojson_path)
		return
	var file := FileAccess.open(geojson_path, FileAccess.READ)
	if file == null:
		push_warning("Не вдалося відкрити GeoJSON водойм.")
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not parsed.has("features"):
		push_warning("GeoJSON має неправильну структуру FeatureCollection.")
		return

	var features: Array = parsed.features
	for feature in features:
		if loaded_feature_count >= maximum_features:
			break
		if not feature is Dictionary:
			continue
		var feature_line_count := loaded_line_count
		var geometry: Variant = feature.get("geometry")
		if not geometry is Dictionary:
			continue
		var kind: String = str(geometry.get("type", ""))
		var coords: Variant = geometry.get("coordinates")
		if kind == "LineString":
			_add_water_line(coords)
		elif kind == "MultiLineString" and coords is Array:
			for line in coords:
				_add_water_line(line)
		elif kind == "Polygon":
			_add_water_polygon(coords)
		elif kind == "MultiPolygon" and coords is Array:
			for polygon in coords:
				_add_water_polygon(polygon)
		if loaded_line_count > feature_line_count:
			loaded_feature_count += 1
	print("OSM waterways loaded: ", loaded_feature_count, " features / ", loaded_line_count, " lines")

func _add_water_line(coordinates: Variant) -> void:
	if not coordinates is Array or coordinates.size() < 2:
		return
	var points: Array[Vector3] = []
	for coordinate in coordinates:
		if not coordinate is Array or coordinate.size() < 2:
			continue
		var lon := float(coordinate[0])
		var lat := float(coordinate[1])
		points.append(_project_wgs84(lon, lat))
	if points.size() < 2:
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(points.size() - 1):
		var a := points[index]
		var b := points[index + 1]
		var segment := Vector2(b.x - a.x, b.z - a.z)
		if segment.length_squared() < 0.0001:
			continue
		var side := Vector3(-segment.y, 0.0, segment.x).normalized() * river_width * 0.5
		var a_left := a + side
		var a_right := a - side
		var b_left := b + side
		var b_right := b - side
		_add_triangle(tool, a_left, b_left, a_right)
		_add_triangle(tool, b_left, b_right, a_right)
	if points.size() < 2:
		return
	tool.generate_normals()
	var mesh := tool.commit()
	if mesh == null:
		return
	var river := MeshInstance3D.new()
	river.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.035, 0.24, 0.32, 0.96)
	material.roughness = 0.22
	material.metallic = 0.08
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	river.material_override = material
	add_child(river)
	loaded_line_count += 1

func _add_water_polygon(rings: Variant) -> void:
	# Triangulate the outer ring. Inner rings (islands/holes) are retained in source
	# GeoJSON but not cut out yet; this renderer is the first visual GIS pass.
	if not rings is Array or rings.is_empty():
		return
	var outer: Variant = rings[0]
	if not outer is Array or outer.size() < 4:
		return
	var points_2d := PackedVector2Array()
	var points_3d: Array[Vector3] = []
	for coordinate in outer:
		if not coordinate is Array or coordinate.size() < 2:
			continue
		var point := _project_wgs84(float(coordinate[0]), float(coordinate[1]))
		points_2d.append(Vector2(point.x, point.z))
		points_3d.append(point)
	if points_2d.size() > 2 and points_2d[0].is_equal_approx(points_2d[points_2d.size() - 1]):
		points_2d.remove_at(points_2d.size() - 1)
		points_3d.remove_at(points_3d.size() - 1)
	if points_2d.size() < 3:
		return
	var indices := Geometry2D.triangulate_polygon(points_2d)
	if indices.is_empty():
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(0, indices.size(), 3):
		var a := points_3d[indices[index]]
		var b := points_3d[indices[index + 1]]
		var c := points_3d[indices[index + 2]]
		_add_triangle(tool, a, b, c)
	tool.generate_normals()
	var mesh := tool.commit()
	if mesh == null:
		return
	var water_body := MeshInstance3D.new()
	water_body.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.035, 0.24, 0.32, 0.96)
	material.roughness = 0.22
	material.metallic = 0.08
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_body.material_override = material
	add_child(water_body)
	loaded_line_count += 1

func _add_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	tool.set_color(Color(0.05, 0.28, 0.36))
	tool.add_vertex(a)
	tool.add_vertex(b)
	tool.add_vertex(c)

func _project_wgs84(lon: float, lat: float) -> Vector3:
	# Local equirectangular projection is appropriate for a compact fishing-area scene.
	var latitude_radians := deg_to_rad(map_center_lat)
	var metres_x := (lon - map_center_lon) * 111320.0 * cos(latitude_radians)
	var metres_z := -(lat - map_center_lat) * 110540.0
	return Vector3(metres_x / metres_per_world_unit, 1.84, metres_z / metres_per_world_unit)

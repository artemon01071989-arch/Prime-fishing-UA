extends Node3D
## Перший 3D-майданчик «Пригоди діда Петра».
## Географічні дані та фінальні моделі будуть підключені окремими ресурсами.

const TERRAIN_SIZE := 180.0
const TERRAIN_CELLS := 48
const WATER_LEVEL := 1.8

var camera: Camera3D
var hud: CanvasLayer
var move_flags := {"forward": false, "back": false, "left": false, "right": false}
var yaw := 0.0
var pitch := -0.12
var touch_look_id := -1
var previous_touch := Vector2.ZERO

func _ready() -> void:
	_build_environment()
	_build_terrain()
	_build_water()
	_build_shore_details()
	_build_player_camera()
	_build_mobile_hud()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.31, 0.52)
	sky_material.sky_horizon_color = Color(0.72, 0.82, 0.86)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.42, 0.48, 0.38)
	environment.sky.sky_material = sky_material
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.72)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

func _height_at(x: float, z: float) -> float:
	var rolling := sin(x * 0.035) * 2.8 + cos(z * 0.028) * 2.2
	var bank := maxf(0.0, absf(x) - 22.0) * 0.075
	var detail := sin(x * 0.13 + z * 0.08) * 0.35
	return WATER_LEVEL + 0.8 + rolling + bank + detail

func _build_terrain() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z_index in range(TERRAIN_CELLS):
		for x_index in range(TERRAIN_CELLS):
			var x0 := -TERRAIN_SIZE * 0.5 + TERRAIN_SIZE * float(x_index) / TERRAIN_CELLS
			var x1 := -TERRAIN_SIZE * 0.5 + TERRAIN_SIZE * float(x_index + 1) / TERRAIN_CELLS
			var z0 := -TERRAIN_SIZE * 0.5 + TERRAIN_SIZE * float(z_index) / TERRAIN_CELLS
			var z1 := -TERRAIN_SIZE * 0.5 + TERRAIN_SIZE * float(z_index + 1) / TERRAIN_CELLS
			_add_ground_triangle(tool, Vector3(x0, _height_at(x0, z0), z0), Vector3(x1, _height_at(x1, z0), z0), Vector3(x1, _height_at(x1, z1), z1))
			_add_ground_triangle(tool, Vector3(x0, _height_at(x0, z0), z0), Vector3(x1, _height_at(x1, z1), z1), Vector3(x0, _height_at(x0, z1), z1))
	tool.generate_normals()
	var mesh := tool.commit()
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.19, 0.29, 0.16)
	material.roughness = 1.0
	material.vertex_color_use_as_albedo = true
	terrain.material_override = material
	add_child(terrain)

func _add_ground_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for point in [a, b, c]:
		var green := clampf(0.24 + point.y * 0.012, 0.18, 0.42)
		tool.set_color(Color(0.16, green, 0.12))
		tool.add_vertex(point)

func _build_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(48.0, TERRAIN_SIZE)
	water.mesh = plane
	water.position = Vector3(0.0, WATER_LEVEL, 0.0)
	var material := ShaderMaterial.new()
	var water_shader := Shader.new()
	water_shader.code = "shader_type spatial;\nrender_mode cull_disabled;\nuniform vec4 water_tint : source_color = vec4(0.035, 0.25, 0.37, 1.0);\nvoid fragment() {\n vec2 p = UV * 18.0;\n float a = sin(p.x * 1.7 + TIME * 0.75) * 0.035;\n float b = cos(p.y * 1.25 - TIME * 0.48) * 0.025;\n float shimmer = 0.92 + 0.08 * sin(p.x * 3.0 + p.y * 2.0 + TIME);\n ALBEDO = water_tint.rgb * shimmer + vec3(a + b);\n ROUGHNESS = 0.16;\n METALLIC = 0.18;\n}\n"
	material.shader = water_shader
	water.material_override = material
	add_child(water)

func _build_shore_details() -> void:
	# Тимчасові природні орієнтири сцени; замінюються фотограмметрією/якісними моделями.
	for index in range(28):
		var tree := MeshInstance3D.new()
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.16
		trunk.bottom_radius = 0.24
		trunk.height = 2.8 + float(index % 4) * 0.35
		tree.mesh = trunk
		var side := -1.0 if index % 2 == 0 else 1.0
		var x := side * (27.0 + float(index % 5) * 4.0)
		var z := -72.0 + float(index) * 5.2
		tree.position = Vector3(x, _height_at(x, z) + 1.2, z)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color(0.25, 0.17, 0.1)
		tree.material_override = bark
		add_child(tree)

		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.8 + float(index % 3) * 0.35
		crown_mesh.height = crown_mesh.radius * 1.7
		crown.mesh = crown_mesh
		crown.position = tree.position + Vector3(0.0, 2.0, 0.0)
		var leaves := StandardMaterial3D.new()
		leaves.albedo_color = Color(0.10 + float(index % 3) * 0.025, 0.24 + float(index % 4) * 0.025, 0.09)
		leaves.roughness = 0.92
		crown.material_override = leaves
		add_child(crown)

func _build_player_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0.0, WATER_LEVEL + 2.4, 16.0)
	camera.current = true
	add_child(camera)
	_apply_look()

func _apply_look() -> void:
	if camera:
		camera.rotation = Vector3(pitch, yaw, 0.0)

func _build_mobile_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	var title := Label.new()
	title.text = "ПРИГОДИ ДІДА ПЕТРА  •  ГОРИНЬ"
	title.position = Vector2(22, 18)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.36))
	hud.add_child(title)
	var hint := Label.new()
	hint.text = "Перший 3D-прототип • Проведи пальцем праворуч, щоб оглянутися"
	hint.position = Vector2(22, 50)
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.93, 0.95, 0.91))
	hud.add_child(hint)
	var controls := [{"key": "forward", "caption": "▲", "pos": Vector2(92, -178)}, {"key": "back", "caption": "▼", "pos": Vector2(92, -72)}, {"key": "left", "caption": "◀", "pos": Vector2(38, -125)}, {"key": "right", "caption": "▶", "pos": Vector2(146, -125)}]
	for item in controls:
		var button := Button.new()
		button.text = item.caption
		button.custom_minimum_size = Vector2(52, 52)
		button.anchor_top = 1.0
		button.anchor_bottom = 1.0
		button.position = item.pos
		button.modulate = Color(1, 1, 1, 0.78)
		button.button_down.connect(_set_move.bind(item.key, true))
		button.button_up.connect(_set_move.bind(item.key, false))
		hud.add_child(button)

func _set_move(direction: String, active: bool) -> void:
	move_flags[direction] = active

func _process(delta: float) -> void:
	if camera == null:
		return
	var forward_axis := float(move_flags.forward) - float(move_flags.back)
	var side_axis := float(move_flags.right) - float(move_flags.left)
	var direction := Vector3.ZERO
	direction += -camera.global_basis.z * forward_axis
	direction += camera.global_basis.x * side_axis
	direction.y = 0.0
	if direction.length() > 0.01:
		camera.position += direction.normalized() * 5.0 * delta
		camera.position.x = clampf(camera.position.x, -20.0, 20.0)
		camera.position.z = clampf(camera.position.z, -82.0, 82.0)
		camera.position.y = WATER_LEVEL + 2.4 + maxf(0.0, _height_at(camera.position.x, camera.position.z) - WATER_LEVEL - 1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.002
		pitch = clampf(pitch - event.relative.y * 0.002, -1.1, 0.7)
		_apply_look()
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			touch_look_id = event.index
			previous_touch = event.position
		elif not event.pressed and event.index == touch_look_id:
			touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		var delta := event.position - previous_touch
		previous_touch = event.position
		yaw -= delta.x * 0.004
		pitch = clampf(pitch - delta.y * 0.004, -1.1, 0.7)
		_apply_look()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

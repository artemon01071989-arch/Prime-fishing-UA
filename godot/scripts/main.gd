extends Node3D
## Перший 3D-майданчик «Пригоди діда Петра».
## Географічні дані та фінальні моделі будуть підключені окремими ресурсами.

const TERRAIN_SIZE := 180.0
const TERRAIN_CELLS := 48
const WATER_LEVEL := 1.8
const FISH_SPECIES := [
	{"name": "Щука", "min_kg": 0.7, "max_kg": 7.5, "min_cm": 35, "max_cm": 95, "color": Color(0.43, 0.49, 0.31)},
	{"name": "Окунь", "min_kg": 0.1, "max_kg": 1.8, "min_cm": 12, "max_cm": 42, "color": Color(0.62, 0.55, 0.34)},
	{"name": "Плітка", "min_kg": 0.08, "max_kg": 0.9, "min_cm": 12, "max_cm": 32, "color": Color(0.62, 0.62, 0.48)},
	{"name": "Лящ", "min_kg": 0.3, "max_kg": 4.5, "min_cm": 25, "max_cm": 65, "color": Color(0.55, 0.53, 0.42)}
]

var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var move_flags := {"forward": false, "back": false, "left": false, "right": false}
var yaw := PI / 2.0
var pitch := -0.12
var touch_look_id := -1
var previous_touch := Vector2.ZERO
var fishing_state := "idle"
var fishing_countdown := 0.0
var fish_fight := 0.0
var fishing_button: Button
var fishing_status: Label
var bobber: MeshInstance3D
var rod: MeshInstance3D
var caught_fish: MeshInstance3D
var fishing_line: MeshInstance3D
var catch_count := 0
var experience := 0
var player_level := 1
var progression_label: Label
var location_menu: PopupMenu

func _ready() -> void:
	_load_progress()
	_build_environment()
	_build_terrain()
	_build_water()
	_load_geographic_waterways()
	_build_shore_details()
	_build_player_camera()
	_build_mobile_hud()
	_build_fishing_equipment()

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
	var distance_from_river := absf(x)
	var bank_rise := smoothstep(2.5, 22.0, distance_from_river) * 3.5
	var rolling := sin(x * 0.035) * 0.45 + cos(z * 0.028) * 0.32
	var detail := sin(x * 0.13 + z * 0.08) * 0.10
	return WATER_LEVEL + 0.35 + bank_rise + rolling + detail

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
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainCollision"
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	add_child(terrain)
	add_child(terrain_body)

func _add_ground_triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for point in [a, b, c]:
		var green := clampf(0.24 + point.y * 0.012, 0.18, 0.42)
		tool.set_color(Color(0.16, green, 0.12))
		tool.add_vertex(point)

func _build_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.4, TERRAIN_SIZE)
	water.mesh = plane
	water.position = Vector3(0.0, WATER_LEVEL, 0.0)
	var material := ShaderMaterial.new()
	var water_shader := Shader.new()
	water_shader.code = "shader_type spatial;\nrender_mode cull_disabled;\nuniform vec4 water_tint : source_color = vec4(0.035, 0.25, 0.37, 1.0);\nvoid fragment() {\n vec2 p = UV * 18.0;\n float a = sin(p.x * 1.7 + TIME * 0.75) * 0.035;\n float b = cos(p.y * 1.25 - TIME * 0.48) * 0.025;\n float shimmer = 0.92 + 0.08 * sin(p.x * 3.0 + p.y * 2.0 + TIME);\n ALBEDO = water_tint.rgb * shimmer + vec3(a + b);\n ROUGHNESS = 0.16;\n METALLIC = 0.18;\n}\n"
	material.shader = water_shader
	water.material_override = material
	add_child(water)

func _load_geographic_waterways() -> void:
	var waterways := Node3D.new()
	waterways.name = "OSMWaterways"
	var layer_script: Script = load("res://scripts/waterway_layer.gd")
	if layer_script:
		waterways.set_script(layer_script)
		waterways.set("geojson_path", "res://data/horyn_start.geojson")
		add_child(waterways)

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
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(4.0, _height_at(4.0, 16.0) + 0.15, 16.0)
	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.75
	capsule.position.y = 0.88
	capsule.shape = capsule_shape
	player.add_child(capsule)
	add_child(player)

	camera = Camera3D.new()
	camera.position = Vector3(0.0, 1.58, 0.0)
	camera.current = true
	player.add_child(camera)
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
	progression_label = Label.new()
	progression_label.position = Vector2(-250, 18)
	progression_label.anchor_left = 1.0
	progression_label.anchor_right = 1.0
	progression_label.add_theme_font_size_override("font_size", 18)
	progression_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42))
	hud.add_child(progression_label)
	location_menu = PopupMenu.new()
	location_menu.add_item("Горинь — доступна", 0)
	location_menu.add_item("Дніпро — рівень 3 · геодані готуються", 1)
	location_menu.add_item("Десна — рівень 4 · геодані готуються", 2)
	location_menu.add_item("Дністер — рівень 5 · геодані готуються", 3)
	location_menu.add_item("Світязь — рівень 6 · геодані готуються", 4)
	location_menu.id_pressed.connect(_on_location_selected)
	hud.add_child(location_menu)
	var location_button := Button.new()
	location_button.text = "ЛОКАЦІЇ"
	location_button.position = Vector2(-150, 58)
	location_button.anchor_left = 1.0
	location_button.anchor_right = 1.0
	location_button.pressed.connect(func(): location_menu.position = Vector2i(120, 100); location_menu.popup())
	hud.add_child(location_button)
	_update_progression_label()
	fishing_status = Label.new()
	fishing_status.text = "Вудка готова. Обери місце та закидай!"
	fishing_status.position = Vector2(22, 82)
	fishing_status.add_theme_font_size_override("font_size", 18)
	fishing_status.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	hud.add_child(fishing_status)
	var controls := [{"key": "forward", "caption": "▲", "pos": Vector2(92, -178)}, {"key": "back", "caption": "▼", "pos": Vector2(92, -72)}, {"key": "left", "caption": "◀", "pos": Vector2(38, -125)}, {"key": "right", "caption": "▶", "pos": Vector2(146, -125)}]
	fishing_button = Button.new()
	fishing_button.text = "ЗАКИНУТИ"
	fishing_button.custom_minimum_size = Vector2(164, 64)
	fishing_button.anchor_left = 1.0
	fishing_button.anchor_right = 1.0
	fishing_button.anchor_top = 1.0
	fishing_button.anchor_bottom = 1.0
	fishing_button.position = Vector2(-190, -96)
	fishing_button.add_theme_font_size_override("font_size", 19)
	fishing_button.pressed.connect(_on_fishing_action)
	hud.add_child(fishing_button)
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

func _build_fishing_equipment() -> void:
	rod = MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.012
	rod_mesh.bottom_radius = 0.035
	rod_mesh.height = 2.25
	rod.mesh = rod_mesh
	rod.position = Vector3(0.48, -0.48, -0.88)
	rod.rotation_degrees = Vector3(24.0, 0.0, -18.0)
	var rod_material := StandardMaterial3D.new()
	rod_material.albedo_color = Color(0.16, 0.11, 0.065)
	rod_material.metallic = 0.25
	rod_material.roughness = 0.38
	rod.material_override = rod_material
	camera.add_child(rod)

	bobber = MeshInstance3D.new()
	var bobber_mesh := SphereMesh.new()
	bobber_mesh.radius = 0.12
	bobber_mesh.height = 0.24
	bobber.mesh = bobber_mesh
	var bobber_material := StandardMaterial3D.new()
	bobber_material.albedo_color = Color(0.92, 0.18, 0.08)
	bobber_material.roughness = 0.28
	bobber.material_override = bobber_material
	bobber.visible = false
	add_child(bobber)

	fishing_line = MeshInstance3D.new()
	fishing_line.mesh = ImmediateMesh.new()
	var line_material := StandardMaterial3D.new()
	line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_material.albedo_color = Color(0.82, 0.82, 0.72)
	fishing_line.material_override = line_material
	fishing_line.visible = false
	camera.add_child(fishing_line)

	caught_fish = MeshInstance3D.new()
	var fish_mesh := SphereMesh.new()
	fish_mesh.radius = 0.24
	fish_mesh.height = 0.42
	caught_fish.mesh = fish_mesh
	caught_fish.scale = Vector3(1.0, 0.7, 2.0)
	var fish_material := StandardMaterial3D.new()
	fish_material.albedo_color = Color(0.48, 0.52, 0.36)
	fish_material.metallic = 0.22
	caught_fish.material_override = fish_material
	caught_fish.position = Vector3(0.0, -100.0, 0.0)
	add_child(caught_fish)

func _on_fishing_action() -> void:
	match fishing_state:
		"idle":
			fishing_state = "waiting"
			fishing_countdown = randf_range(5.0, 11.0)
			var cast_direction := -camera.global_basis.z
			var cast_target := camera.global_position + cast_direction * 7.0
			bobber.position = Vector3(cast_target.x, WATER_LEVEL + 0.12, cast_target.z)
			bobber.visible = true
			fishing_line.visible = true
			fishing_button.text = "ЧЕКАЄМО КЛЬОВУ"
			fishing_status.text = "Поплавок на воді. Стеж за рухом!"
		"waiting":
			fishing_status.text = "Ще немає кльову — зачекай."
		"bite":
			fishing_state = "fight"
			fish_fight = 3.5
			fishing_button.text = "ВИВАЖУВАТИ"
			fishing_status.text = "Є! Тримай натяг волосіні та виважуй рибу!"
		"fight":
			fish_fight = maxf(0.0, fish_fight - 0.8)
			fishing_status.text = "Виважування... не послаблюй волосінь!"
		"caught":
			fishing_state = "idle"
			bobber.visible = false
			fishing_line.visible = false
			caught_fish.position.y = -100.0
			fishing_button.text = "ЗАКИНУТИ"
			fishing_status.text = "Можна закидати знову. Уловів: %d" % catch_count

func _update_fishing(delta: float) -> void:
	if fishing_state == "waiting":
		fishing_countdown -= delta
		bobber.position.y = WATER_LEVEL + 0.12 + sin(Time.get_ticks_msec() * 0.003) * 0.035
		_update_fishing_line()
		if fishing_countdown <= 0.0:
			fishing_state = "bite"
			fishing_button.text = "ПІДСІКАННЯ!"
			fishing_status.text = "КЛЬОВ! Швидко підсікай!"
	elif fishing_state == "bite":
		bobber.position.y = WATER_LEVEL - 0.18 + sin(Time.get_ticks_msec() * 0.025) * 0.11
		_update_fishing_line()
	elif fishing_state == "fight":
		fish_fight -= delta
		bobber.position.x += sin(Time.get_ticks_msec() * 0.006) * delta * 0.8
		_update_fishing_line()
		if fish_fight <= 0.0:
			fishing_state = "caught"
			catch_count += 1
			var species: Dictionary = FISH_SPECIES[randi_range(0, FISH_SPECIES.size() - 1)]
			var weight := randf_range(float(species.min_kg), float(species.max_kg))
			var length_cm := randf_range(float(species.min_cm), float(species.max_cm))
			experience += int(weight * 12.0) + 5
			var new_level := int(experience / 100.0) + 1
			var level_message := ""
			if new_level > player_level:
				player_level = new_level
				level_message = " Новий рівень: %d!" % player_level
			var fish_material := StandardMaterial3D.new()
			fish_material.albedo_color = species.color
			fish_material.metallic = 0.18
			caught_fish.material_override = fish_material
			caught_fish.scale = Vector3(0.65 + length_cm / 110.0, 0.55 + length_cm / 150.0, 0.8 + length_cm / 45.0)
			bobber.visible = false
			caught_fish.position = camera.global_position + camera.global_basis * Vector3(0.0, -0.62, -1.4)
			fishing_button.text = "НОВИЙ ЗАКИД"
			fishing_status.text = "%s • %.2f кг • %.0f см. Уловів: %d.%s" % [species.name, weight, length_cm, catch_count, level_message]
			_save_progress()
			_update_progression_label()

func _load_progress() -> void:
	var save := ConfigFile.new()
	if save.load("user://did_petro_save.cfg") == OK:
		experience = int(save.get_value("player", "experience", 0))
		catch_count = int(save.get_value("player", "catch_count", 0))
		player_level = maxi(1, int(save.get_value("player", "level", 1)))

func _save_progress() -> void:
	var save := ConfigFile.new()
	save.set_value("player", "experience", experience)
	save.set_value("player", "catch_count", catch_count)
	save.set_value("player", "level", player_level)
	save.save("user://did_petro_save.cfg")

func _update_progression_label() -> void:
	if progression_label:
		progression_label.text = "РІВЕНЬ %d  •  XP %d  •  УЛОВІВ %d" % [player_level, experience, catch_count]

func _on_location_selected(id: int) -> void:
	if id == 0:
		fishing_status.text = "Ти вже на Горині. Інші водойми відкриються після імпорту їхніх геоданих."
	else:
		var required_levels := [3, 4, 5, 6]
		var names := ["Дніпро", "Десна", "Дністер", "Світязь"]
		var index := id - 1
		if player_level < required_levels[index]:
			fishing_status.text = "%s відкриється на %d рівні." % [names[index], required_levels[index]]
		else:
			fishing_status.text = "%s ще готується: реальну геометрію водойми не імпортовано." % names[index]

func _update_fishing_line() -> void:
	if not is_instance_valid(fishing_line) or not bobber.visible:
		return
	var immediate := fishing_line.mesh as ImmediateMesh
	immediate.clear_surfaces()
	immediate.surface_begin(Mesh.PRIMITIVE_LINES)
	immediate.surface_add_vertex(Vector3(0.48, -0.48, -1.95))
	immediate.surface_add_vertex(camera.to_local(bobber.global_position))
	immediate.surface_end()

func _set_move(direction: String, active: bool) -> void:
	move_flags[direction] = active

func _process(delta: float) -> void:
	_update_fishing(delta)

func _physics_process(delta: float) -> void:
	if camera == null or player == null:
		return
	var forward_axis := float(move_flags.forward) - float(move_flags.back)
	var side_axis := float(move_flags.right) - float(move_flags.left)
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	var direction := forward * forward_axis + right * side_axis
	direction.y = 0.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	var target_velocity := direction * 4.2
	player.velocity.x = move_toward(player.velocity.x, target_velocity.x, 18.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, target_velocity.z, 18.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = -0.1
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -42.0, 42.0)
	player.position.z = clampf(player.position.z, -82.0, 82.0)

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

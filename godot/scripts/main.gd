extends Node3D

const GOLD := Color("#e9b949")
const DARK := Color("#08151b")
const PANEL := Color("#10252d")
const LOCATIONS := [
	{"name":"Річка Горинь — Олександрія","short":"Горинь","region":"Рівненська область","water":"Річка","fish":"Щука, окунь, судак, лящ, плітка","lat":50.7430286,"lon":26.4806956,"unlock_level":1},
	{"name":"Озеро Нобель","short":"Нобель","region":"Рівненська область","water":"Озеро","fish":"Щука, окунь, лин, карась","lat":51.858966,"lon":25.774908,"unlock_level":2},
	{"name":"Озеро Біле — Володимирецький район","short":"Біле","region":"Рівненська область","water":"Озеро","fish":"Окунь, щука, карась, короп","lat":51.48403,"lon":25.75792,"unlock_level":3},
	{"name":"Озеро Світязь — район Гряди","short":"Світязь","region":"Волинська область","water":"Озеро","fish":"Окунь, щука, лящ, плітка","lat":51.514474,"lon":23.888183,"unlock_level":5},
	{"name":"Дніпро — Київське водосховище","short":"Дніпро","region":"Київська область","water":"Водосховище","fish":"Судак, щука, лящ, сом","lat":50.82,"lon":30.46361,"unlock_level":7}
	,{"name":"Десна — Чернігів","short":"Десна","region":"Чернігівська область","water":"Річка","fish":"Щука, окунь, судак, лящ, плітка","lat":51.498,"lon":31.289,"unlock_level":4}
	,{"name":"Дністер — Заліщики","short":"Дністер","region":"Тернопільська область","water":"Річка","fish":"Щука, окунь, судак, сом, лящ","lat":48.646,"lon":25.733,"unlock_level":8}
	,{"name":"Південний Буг — Вінниця","short":"Південний Буг","region":"Вінницька область","water":"Річка","fish":"Щука, окунь, судак, карась, короп","lat":49.233,"lon":28.468,"unlock_level":6}
	,{"name":"Річка Стир — Луцьк","short":"Стир","region":"Волинська область","water":"Річка","fish":"Щука, окунь, лящ, плітка","lat":50.747,"lon":25.325,"unlock_level":4}
	,{"name":"Прип'ять — Любешів","short":"Прип'ять","region":"Волинська область","water":"Річка","fish":"Щука, окунь, сом, лящ","lat":51.765,"lon":25.500,"unlock_level":6}
	,{"name":"Псел — Полтава","short":"Псел","region":"Полтавська область","water":"Річка","fish":"Щука, окунь, судак, карась, короп","lat":49.589,"lon":34.551,"unlock_level":9}
	,{"name":"Озеро Синевир","short":"Синевир","region":"Закарпатська область","water":"Озеро","fish":"Окунь, плітка","lat":48.621,"lon":23.684,"unlock_level":10}
]
const GEAR := {
	"Вудки": ["Поплавкова махова","Болонська телескопічна","Фідерне вудилище","Коропове вудилище"],
	"Спінінги": ["Ультралайт 1–7 г","Лайт 3–15 г","Медіум 7–28 г","Хеві 20–60 г","Джиговий спінінг"],
	"Снасті": ["Безінерційна котушка","Плетений шнур","Моно волосінь","Гачки та повідці","Годівниці й грузила","Воблери та блешні","Силіконові приманки","Поплавки"],
	"Прикормки": ["Універсальна суміш","Коропова прикормка","Фідерна суміш","Пелетс","Бойли","Ароматизатор","Кукурудза","Опариш і черв'як"]
}

var player: CharacterBody3D
var camera: Camera3D
var move_flags := {"forward": false, "back": false, "left": false, "right": false}
var touch_look_id := -1
var previous_touch := Vector2.ZERO
var status_label: Label
var settings_panel: PanelContainer
var look_sensitivity := 0.004
var graphics_preset := 1
var cast_button: Button
var inventory_panel: PanelContainer
var current_location := 0
var cast_phase := 0
var inventory_open := false
var selected_category := "Вудки"
var catch_count := 0
var player_level := 1
var player_xp := 0
var fish_species: Array = []
var rng := RandomNumberGenerator.new()
var gear_catalog: Dictionary = {}
var fishing_state := "idle"
var bite_timer: Timer
var fight_timer: Timer
var current_fish_name := ""
var current_fish_weight := 0.0
var fight_progress := 0.0
var line_tension := 0.35
var coins := 2500
var catch_records: Array = []
var owned_gear: Array = []
var equipped_gear: Dictionary = {}
var selected_gear_index := -1
var gear_list: ItemList
var gear_info: Label
var fish_length_cm := 0.0
var world_environment: Environment
var sky_material: ProceduralSkyMaterial
var shoreline_materials: Array[StandardMaterial3D] = []
var sun_light: DirectionalLight3D
var water_material: ShaderMaterial
var water_surface: MeshInstance3D
var weather_index := 0
var season_index := 0
var world_clock := 0.0
var weather_clock := 0.0
var season_clock := 0.0
var weather_names := ["Ясно", "Хмарно", "Дощ", "Туман"]
var season_names := ["Весна", "Літо", "Осінь", "Зима"]
var fish_actor: Node3D
var fish_tail: MeshInstance3D
var fish_body: MeshInstance3D
var rod_mesh_instance: MeshInstance3D
var fish_stamina := 1.0
var reel_heat := 0.0
var rod_flex := 0.0
var tree_leaf_materials: Array[StandardMaterial3D] = []
var reed_materials: Array[StandardMaterial3D] = []
var rain_particles: CPUParticles3D

func _ready() -> void:
	rng.randomize()
	_load_gear_catalog()
	_load_fish_species()
	_load_profile()
	_load_settings()
	_ensure_starter_gear()
	_build_world()
	_build_hud()
	bite_timer = Timer.new()
	bite_timer.one_shot = true
	bite_timer.timeout.connect(_on_bite)
	add_child(bite_timer)
	fight_timer = Timer.new()
	fight_timer.one_shot = true
	fight_timer.timeout.connect(_on_fight_timeout)
	add_child(fight_timer)
	_set_status("Оберіть водойму та закидайте вудку • монети: %d" % coins)

func _build_world() -> void:
	player = CharacterBody3D.new()
	player.name = "Дід Петро — гравець від першої особи"
	player.position = Vector3(0.0, 0.9, 7.5)
	var capsule := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.34
	capsule_shape.height = 1.8
	capsule.position.y = 0.9
	capsule.shape = capsule_shape
	player.add_child(capsule)
	add_child(player)

	camera = Camera3D.new()
	camera.position = Vector3(0, 1.55, 0)
	camera.rotation_degrees = Vector3(-7, 0, 0)
	camera.current = true
	player.add_child(camera)

	var env := WorldEnvironment.new()
	var environment := Environment.new()
	world_environment = environment
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_material = sky_mat
	sky_mat.sky_top_color = Color("#17618a")
	sky_mat.sky_horizon_color = Color("#e5a96b")
	sky_mat.ground_bottom_color = Color("#142b2a")
	sky_mat.ground_horizon_color = Color("#7e856f")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#b9cbd0")
	environment.ambient_light_energy = 0.65
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = environment
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-38, -25, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

	_add_terrain_bank(-1)
	_add_terrain_bank(1)
	_add_horizon_hills()
	_add_water()
	_load_geographic_waterways()
	_add_reeds_and_trees()
	_add_shore_details()
	_add_rod()
	_add_fish_actor()
	_add_weather_particles()
	_apply_weather()
	_apply_season()

func _load_geographic_waterways() -> void:
	var path := "res://data/horyn_start.geojson"
	if not FileAccess.file_exists(path):
		push_warning("Геометрію русла Горині ще не імпортовано. Зараз працює береговий прототип.")
		return
	var layer := Node3D.new()
	layer.name = "Перевірена геометрія водойм OSM"
	layer.set_script(load("res://scripts/waterway_layer.gd"))
	layer.set("geojson_path", path)
	add_child(layer)
	if int(layer.get("loaded_feature_count")) > 0 and is_instance_valid(water_surface):
		water_surface.visible = false
		_set_status("Горинь: завантажено %d реальних водних геометрій OSM" % int(layer.get("loaded_feature_count")))

func _add_terrain_bank(far_bank: int) -> void:
	# Dense triangulated terrain with a natural shoreline profile.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 100
	var nz := 28
	var x_min := -42.0
	var x_max := 42.0
	var z_near := -13.5 if far_bank < 0 else 3.0
	var z_far := -25.0 if far_bank < 0 else 22.0
	var noise := FastNoiseLite.new()
	noise.seed = 441 + far_bank
	noise.frequency = 0.075
	for iz in range(nz):
		for ix in range(nx):
			var x0 := lerpf(x_min, x_max, float(ix) / nx)
			var x1 := lerpf(x_min, x_max, float(ix + 1) / nx)
			var z0 := lerpf(z_near, z_far, float(iz) / nz)
			var z1 := lerpf(z_near, z_far, float(iz + 1) / nz)
			var h00 := noise.get_noise_2d(x0, z0) * 0.48 + sin(x0 * 0.13) * 0.12
			var h10 := noise.get_noise_2d(x1, z0) * 0.48 + sin(x1 * 0.13) * 0.12
			var h01 := noise.get_noise_2d(x0, z1) * 0.48 + sin(x0 * 0.13) * 0.12
			var h11 := noise.get_noise_2d(x1, z1) * 0.48 + sin(x1 * 0.13) * 0.12
			if far_bank < 0:
				h00 += 0.18 + float(iz) / nz * 2.4
				h10 += 0.18 + float(iz) / nz * 2.4
				h01 += 0.18 + float(iz + 1) / nz * 2.4
				h11 += 0.18 + float(iz + 1) / nz * 2.4
			else:
				h00 += 0.12 + float(iz) / nz * 1.8
				h10 += 0.12 + float(iz) / nz * 1.8
				h01 += 0.12 + float(iz + 1) / nz * 1.8
				h11 += 0.12 + float(iz + 1) / nz * 1.8
			var a := Vector3(x0, h00, z0)
			var b := Vector3(x1, h10, z0)
			var c := Vector3(x0, h01, z1)
			var d := Vector3(x1, h11, z1)
			st.set_uv(Vector2(float(ix) / 8.0, float(iz) / 8.0)); st.add_vertex(a)
			st.set_uv(Vector2(float(ix + 1) / 8.0, float(iz) / 8.0)); st.add_vertex(b)
			st.set_uv(Vector2(float(ix) / 8.0, float(iz + 1) / 8.0)); st.add_vertex(c)
			st.set_uv(Vector2(float(ix + 1) / 8.0, float(iz) / 8.0)); st.add_vertex(b)
			st.set_uv(Vector2(float(ix + 1) / 8.0, float(iz + 1) / 8.0)); st.add_vertex(d)
			st.set_uv(Vector2(float(ix) / 8.0, float(iz + 1) / 8.0)); st.add_vertex(c)
	st.generate_normals()
	var terrain_mesh := st.commit()
	var ground := MeshInstance3D.new()
	ground.name = "Рельєфний берег із полігональною сіткою"
	ground.mesh = terrain_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#46533b") if far_bank > 0 else Color("#344b37")
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.material_override = mat
	add_child(ground)
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "Колізія берега"
	var terrain_collision := CollisionShape3D.new()
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	add_child(terrain_body)

func _add_horizon_hills() -> void:
	for i in range(16):
		var hill := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(5.0, 10.0)
		mesh.height = rng.randf_range(5.0, 10.0)
		hill.mesh = mesh
		hill.scale = Vector3(rng.randf_range(1.5, 3.2), 0.8, 0.7)
		hill.position = Vector3(-48.0 + i * 6.4, 1.0, -31.0 - rng.randf_range(0.0, 5.0))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#405c46").lerp(Color("#65765a"), rng.randf())
		m.roughness = 1.0
		hill.material_override = m
		add_child(hill)

func _add_water() -> void:
	var water := MeshInstance3D.new()
	water_surface = water
	water.name = "Процедурна вода — резерв до імпорту геоданих"
	var plane := PlaneMesh.new()
	plane.size = Vector2(100, 38)
	water.mesh = plane
	water.position = Vector3(0, 0.05, -3)
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec4 deep_color : source_color = vec4(0.015, 0.16, 0.22, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.38, 0.42, 1.0);
uniform float wave_scale = 0.09;
uniform float wave_speed = 0.45;
varying vec3 world_pos;
void vertex() {
	vec3 p = VERTEX;
	float w1 = sin(p.x * 0.22 + TIME * wave_speed) * 0.055;
	float w2 = cos(p.z * 0.34 - TIME * wave_speed * 0.72) * 0.035;
	float w3 = sin((p.x + p.z) * 0.48 + TIME * 0.7) * 0.018;
	VERTEX.y += (w1 + w2 + w3) * (wave_scale / 0.09);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float a = sin(UV.x * 95.0 + TIME * wave_speed) * cos(UV.y * 70.0 - TIME * 0.31);
	float b = sin(UV.x * 170.0 - TIME * 0.24 + UV.y * 40.0);
	float ripple = (a + b * 0.35) * wave_scale;
	float shore_factor = clamp(UV.y * 0.45 + ripple + 0.25, 0.0, 1.0);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, shore_factor);
	METALLIC = 0.28;
	ROUGHNESS = 0.12 + abs(ripple) * 0.15;
	SPECULAR = 0.92;
	float glint = pow(max(0.0, sin(world_pos.x * 1.8 + TIME * 0.7) * cos(world_pos.z * 2.4 - TIME)), 18.0);
	EMISSION = vec3(0.10, 0.16, 0.17) * glint * 0.16;
}
"""
	var mat := ShaderMaterial.new()
	water_material = mat
	mat.shader = shader
	plane.material = mat
	water.material_override = mat
	add_child(water)

func _add_reeds_and_trees() -> void:
	# Multi-part trees: tapered trunks, visible branches and layered foliage crowns.
	for i in range(58):
		var x := rng.randf_range(-39.0, 39.0)
		var z := rng.randf_range(-24.0, -16.0) if i < 38 else rng.randf_range(12.0, 20.0)
		var height := rng.randf_range(3.8, 7.2)
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.07
		trunk_mesh.bottom_radius = 0.22
		trunk_mesh.height = height
		trunk.mesh = trunk_mesh
		trunk.position = Vector3(x, height * 0.5, z)
		var bark := StandardMaterial3D.new()
		bark.albedo_color = Color("#49382a").lerp(Color("#72543a"), rng.randf())
		bark.roughness = 1.0
		trunk.material_override = bark
		add_child(trunk)
		for branch_index in range(3):
			var branch := MeshInstance3D.new()
			var bm := CylinderMesh.new()
			bm.top_radius = 0.025
			bm.bottom_radius = 0.075
			bm.height = rng.randf_range(1.0, 1.8)
			branch.mesh = bm
			branch.position = Vector3(x + rng.randf_range(-0.55, 0.55), height * rng.randf_range(0.52, 0.78), z)
			branch.rotation_degrees = Vector3(0, 0, rng.randf_range(-55.0, 55.0))
			branch.material_override = bark
			add_child(branch)
		for crown_index in range(5):
			var crown := MeshInstance3D.new()
			var foliage := SphereMesh.new()
			foliage.radius = rng.randf_range(0.85, 1.5)
			foliage.height = foliage.radius * rng.randf_range(1.4, 2.0)
			crown.mesh = foliage
			crown.position = Vector3(x + rng.randf_range(-1.0, 1.0), height * 0.72 + rng.randf_range(-0.25, 1.1), z + rng.randf_range(-0.8, 0.8))
			crown.scale = Vector3(1.0, 0.85, 1.0)
			var leaves := StandardMaterial3D.new()
			leaves.albedo_color = Color("#244b32").lerp(Color("#477448"), rng.randf() * 0.65)
			leaves.roughness = 0.94
			tree_leaf_materials.append(leaves)
			crown.material_override = leaves
			add_child(crown)
	# Reeds with individual blades, varied heights and clumps along the waterline.
	for clump in range(100):
		var cx := rng.randf_range(-40.0, 40.0)
		var cz := rng.randf_range(1.2, 3.6)
		for blade_index in range(rng.randi_range(3, 7)):
			var reed := MeshInstance3D.new()
			var blade := CylinderMesh.new()
			blade.top_radius = 0.006
			blade.bottom_radius = 0.035
			blade.height = rng.randf_range(0.75, 1.85)
			reed.mesh = blade
			reed.position = Vector3(cx + rng.randf_range(-0.35, 0.35), blade.height * 0.5, cz + rng.randf_range(-0.35, 0.35))
			reed.rotation_degrees.z = rng.randf_range(-8.0, 8.0)
			var green := StandardMaterial3D.new()
			green.albedo_color = Color("#66733c").lerp(Color("#a08b4b"), rng.randf() * 0.35)
			green.roughness = 1.0
			reed_materials.append(green)
			reed.material_override = green
			add_child(reed)

func _add_shore_details() -> void:
	# Rocks, driftwood and grass tufts break up the shoreline silhouette.
	for i in range(95):
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = rng.randf_range(0.16, 0.62)
		rock_mesh.height = rock_mesh.radius * rng.randf_range(0.55, 1.1)
		rock.mesh = rock_mesh
		rock.position = Vector3(rng.randf_range(-40.0, 40.0), 0.05, rng.randf_range(3.0, 7.0))
		rock.rotation_degrees = Vector3(rng.randf_range(-15, 15), rng.randf_range(0, 180), rng.randf_range(-15, 15))
		rock.scale = Vector3(1.4, 0.65, 0.9)
		var stone := StandardMaterial3D.new()
		stone.albedo_color = Color("#55564d").lerp(Color("#898477"), rng.randf() * 0.5)
		stone.roughness = 0.96
		rock.material_override = stone
		add_child(rock)
	for i in range(220):
		var grass := MeshInstance3D.new()
		var blade := PrismMesh.new()
		blade.size = Vector3(0.10, rng.randf_range(0.25, 0.7), 0.035)
		grass.mesh = blade
		grass.position = Vector3(rng.randf_range(-41.0, 41.0), 0.15, rng.randf_range(4.0, 12.0))
		grass.rotation_degrees.y = rng.randf_range(0, 180)
		var gm := StandardMaterial3D.new()
		gm.albedo_color = Color("#526a3d").lerp(Color("#8b9250"), rng.randf() * 0.5)
		gm.roughness = 1.0
		grass.material_override = gm
		add_child(grass)

func _add_rod() -> void:
	var rod := MeshInstance3D.new()
	rod.name = "Спінінг від першої особи"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.018
	cylinder.bottom_radius = 0.045
	cylinder.height = 3.2
	rod.mesh = cylinder
	rod_mesh_instance = rod
	rod.position = Vector3(0.72, -0.78, -1.25)
	rod.rotation_degrees = Vector3(12, 0, -24)
	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color("#171c20")
	carbon.metallic = 0.45
	carbon.roughness = 0.28
	rod.material_override = carbon
	camera.add_child(rod)
	var reel := MeshInstance3D.new()
	var reel_mesh := CylinderMesh.new()
	reel_mesh.top_radius = 0.18
	reel_mesh.bottom_radius = 0.18
	reel_mesh.height = 0.12
	reel.mesh = reel_mesh
	reel.position = Vector3(0.58, -0.68, -1.0)
	reel.rotation_degrees = Vector3(90, 0, 0)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = GOLD
	gold.metallic = 0.8
	reel.material_override = gold
	camera.add_child(reel)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Інтерфейс"
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 72
	top.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top.add_child(top_row)
	var brand := Label.new()
	brand.text = "🇺🇦 ПРИГОДИ ДІДА ПЕТРА"
	brand.add_theme_color_override("font_color", GOLD)
	brand.add_theme_font_size_override("font_size", 22)
	top_row.add_child(brand)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	status_label = Label.new()
	status_label.text = "Риболовля"
	status_label.add_theme_color_override("font_color", Color.WHITE)
	top_row.add_child(status_label)
	var profile_label := Label.new()
	profile_label.text = "РІВЕНЬ %d  •  %d ₴  •  УЛОВІВ %d" % [player_level, coins, catch_count]
	profile_label.add_theme_color_override("font_color", GOLD)
	top_row.add_child(profile_label)
	var weather_button := Button.new()
	weather_button.text = "ПОГОДА"
	weather_button.pressed.connect(_cycle_weather)
	top_row.add_child(weather_button)
	var settings_button := Button.new()
	settings_button.text = "⚙"
	settings_button.custom_minimum_size = Vector2(48, 44)
	settings_button.pressed.connect(_toggle_settings)
	top_row.add_child(settings_button)

	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -92
	bottom.add_theme_stylebox_override("panel", _panel_style())
	root.add_child(bottom)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	bottom.add_child(row)
	cast_button = _add_button(row, "🎣 ЗАКИНУТИ", _on_cast)
	_add_button(row, "🎒 ІНВЕНТАР", _toggle_inventory)
	_add_button(row, "🗺 ЛОКАЦІЇ", _show_locations)
	_add_button(row, "📖 САДОК", _show_catch_log)
	_add_touch_movement_controls(root)

func _toggle_settings() -> void:
	if is_instance_valid(settings_panel):
		settings_panel.queue_free()
		settings_panel = null
		return
	settings_panel = PanelContainer.new()
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.custom_minimum_size = Vector2(320, 300)
	settings_panel.position = -settings_panel.custom_minimum_size * 0.5
	settings_panel.add_theme_stylebox_override("panel", _panel_style())
	get_node("Інтерфейс").add_child(settings_panel)
	var column := VBoxContainer.new()
	settings_panel.add_child(column)
	var title := Label.new()
	title.text = "НАЛАШТУВАННЯ ГРИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", GOLD)
	column.add_child(title)
	var quality := OptionButton.new()
	quality.add_item("Економний — 60 FPS ціль", 0)
	quality.add_item("Збалансований — рекомендовано", 1)
	quality.add_item("Висока якість", 2)
	quality.select(graphics_preset)
	quality.item_selected.connect(_set_graphics_preset)
	column.add_child(quality)
	var sensitivity_label := Label.new()
	sensitivity_label.text = "Чутливість огляду: %.3f" % look_sensitivity
	column.add_child(sensitivity_label)
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.0015
	sensitivity.max_value = 0.009
	sensitivity.step = 0.0005
	sensitivity.value = look_sensitivity
	sensitivity.value_changed.connect(func(value: float):
		look_sensitivity = value
		sensitivity_label.text = "Чутливість огляду: %.3f" % look_sensitivity
		_save_settings()
	)
	column.add_child(sensitivity)
	var close := Button.new()
	close.text = "ЗБЕРЕГТИ ТА ЗАКРИТИ"
	close.pressed.connect(_toggle_settings)
	column.add_child(close)

func _set_graphics_preset(index: int) -> void:
	graphics_preset = clampi(index, 0, 2)
	var viewport := get_viewport()
	match graphics_preset:
		0:
			viewport.scaling_3d_scale = 0.72
			viewport.msaa_3d = Viewport.MSAA_DISABLED
			if is_instance_valid(sun_light): sun_light.shadow_enabled = false
		1:
			viewport.scaling_3d_scale = 0.88
			viewport.msaa_3d = Viewport.MSAA_2X
			if is_instance_valid(sun_light): sun_light.shadow_enabled = true
		2:
			viewport.scaling_3d_scale = 1.0
			viewport.msaa_3d = Viewport.MSAA_4X
			if is_instance_valid(sun_light): sun_light.shadow_enabled = true
	_save_settings()
	_set_status("Графіка: %s" % ["Економна", "Збалансована", "Висока"][graphics_preset])

func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		graphics_preset = clampi(int(config.get_value("graphics", "preset", 1)), 0, 2)
		look_sensitivity = clampf(float(config.get_value("controls", "look_sensitivity", 0.004)), 0.0015, 0.009)
	_set_graphics_preset(graphics_preset)

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "preset", graphics_preset)
	config.set_value("controls", "look_sensitivity", look_sensitivity)
	config.save("user://settings.cfg")

func _add_touch_movement_controls(root: Control) -> void:
	var pad := GridContainer.new()
	pad.columns = 3
	pad.position = Vector2(22, -218)
	pad.anchor_top = 1.0
	pad.anchor_bottom = 1.0
	pad.add_theme_constant_override("h_separation", 5)
	pad.add_theme_constant_override("v_separation", 5)
	root.add_child(pad)
	for key_name in ["", "forward", "", "left", "back", "right"]:
		var button := Button.new()
		button.custom_minimum_size = Vector2(54, 48)
		button.text = {"forward":"▲", "back":"▼", "left":"◀", "right":"▶"}.get(key_name, "")
		button.disabled = key_name == ""
		if key_name != "":
			button.button_down.connect(_set_move.bind(key_name, true))
			button.button_up.connect(_set_move.bind(key_name, false))
		pad.add_child(button)

func _set_move(direction: String, active: bool) -> void:
	move_flags[direction] = active

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.07, 0.09, 0.88)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	return style

func _add_button(parent: HBoxContainer, label_text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(88, 52)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_stylebox_override("normal", _button_style())
	button.add_theme_stylebox_override("hover", _button_style(true))
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _button_style(hover := false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#34452f") if hover else PANEL
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style

func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message

func _on_cast() -> void:
	match fishing_state:
		"idle":
			fishing_state = "waiting"
			fight_progress = 0.0
			line_tension = 0.35
			fish_stamina = 1.0
			reel_heat = 0.0
			var bite_delay := rng.randf_range(5.0, 13.0)
			if weather_index == 2: bite_delay *= 1.18
			if season_index == 1: bite_delay *= 0.92
			bite_timer.start(bite_delay)
			cast_button.text = "ПЕРЕВІРИТИ"
			_set_status("Закид виконано • стежте за поплавком / вершинкою")
			if is_instance_valid(camera):
				var tween := create_tween()
				tween.tween_property(camera, "rotation_degrees:x", -13.0, 0.18)
				tween.tween_property(camera, "rotation_degrees:x", -7.0, 0.35)
		"waiting":
			bite_timer.stop()
			_reset_fishing("Ви вимотали снасть без клювання. Спробуйте ще раз.")
		"bite":
			bite_timer.stop()
			fishing_state = "fight"
			if is_instance_valid(fish_actor):
				fish_actor.visible = true
				_configure_fish_actor()
			fight_timer.start(30.0)
			cast_button.text = "ПІДМОТУВАТИ"
			_set_status("ПІДСІЧКА! Тримайте натяг і підмотуйте рибу натисканням.")
		"fight":
			fight_progress = minf(1.0, fight_progress + rng.randf_range(0.10, 0.17) * _reel_efficiency())
			line_tension = minf(1.0, line_tension + rng.randf_range(0.04, 0.12))
			if line_tension > _line_break_threshold():
				fight_timer.stop()
				_reset_fishing("Риба зірвалася через надмірний натяг волосіні.")
			elif fight_progress >= 1.0:
				fight_timer.stop()
				_land_fish()
			else:
				_set_status("Виважування • %.0f%% • натяг %.0f%% • підмотуйте" % [fight_progress * 100.0, line_tension * 100.0])

func _on_bite() -> void:
	if fishing_state == "waiting":
		fishing_state = "bite"
		var species := _choose_fish()
		current_fish_name = str(species.get("name", "Окунь"))
		current_fish_weight = snappedf(rng.randf_range(float(species.get("min_weight_kg", 0.05)), float(species.get("max_weight_kg", 2.2))), 0.01)
		var min_len := float(species.get("min_length_cm", 8.0))
		var max_len := float(species.get("max_length_cm", 45.0))
		var weight_ratio := inverse_lerp(float(species.get("min_weight_kg", 0.05)), float(species.get("max_weight_kg", 2.2)), current_fish_weight)
		fish_length_cm = snappedf(lerpf(min_len, max_len, clampf(weight_ratio + rng.randf_range(-0.08, 0.08), 0.0, 1.0)), 1.0)
		cast_button.text = "ПІДСІКТИ!"
		_set_status("КЛЮЄ! %s • негайно підсікайте!" % current_fish_name)
		bite_timer.start(2.8)
	elif fishing_state == "bite":
		_reset_fishing("Запізно! Риба виплюнула наживку.")

func _choose_fish() -> Dictionary:
	var available: Array = []
	var local_names := str(LOCATIONS[current_location].get("fish", "")).split(",")
	for species in fish_species:
		var species_name := str(species.get("name", ""))
		for local_name in local_names:
			if species_name == str(local_name).strip_edges():
				available.append(species)
				break
	if available.is_empty():
		available = fish_species
	if available.is_empty():
		return {"name": "Окунь", "min_weight_kg": 0.05, "max_weight_kg": 2.2, "min_length_cm": 8, "max_length_cm": 50}
	return available[rng.randi_range(0, available.size() - 1)]

func _ensure_starter_gear() -> void:
	var starter := ["Поплавкова махова 4 м", "Безінерційна 1000", "Моно волосінь 0.18 мм", "Гачки №10–14", "Черв'як"]
	for item_name in starter:
		if not owned_gear.has(item_name):
			owned_gear.append(item_name)
	equipped_gear["float"] = "Поплавкова махова 4 м"
	equipped_gear["reel"] = "Безінерційна 1000"
	equipped_gear["line"] = "Моно волосінь 0.18 мм"
	equipped_gear["terminal"] = "Гачки №10–14"
	equipped_gear["bait"] = "Черв'як"
	_save_profile()

func _line_break_threshold() -> float:
	var line_name := str(equipped_gear.get("line", "Моно волосінь 0.18 мм"))
	if line_name.contains("0.22") or line_name.contains("0.35"):
		return 0.96
	if line_name.contains("0.16") or line_name.contains("0.25"):
		return 0.86
	if line_name.contains("0.10"):
		return 0.76
	return 0.68

func _reel_efficiency() -> float:
	var rod_name := ""
	for gear_class in ["float", "feeder", "carp", "spinning", "heavy"]:
		var candidate := str(equipped_gear.get(gear_class, ""))
		if not candidate.is_empty():
			rod_name = candidate
			break
	if rod_name.contains("Коропове") or rod_name.contains("посилене") or rod_name.contains("Хеві"):
		return 1.22
	if rod_name.contains("Фідер") or rod_name.contains("Медіум"):
		return 1.10
	return 1.0

func _on_fight_timeout() -> void:
	if fishing_state == "fight":
		_reset_fishing("Риба зійшла. Спробуйте змінити снасть або тактику.")

func _process(delta: float) -> void:
	world_clock += delta
	weather_clock += delta
	season_clock += delta
	if weather_clock >= 75.0:
		weather_clock = 0.0
		weather_index = rng.randi_range(0, weather_names.size() - 1)
		_apply_weather()
	if season_clock >= 240.0:
		season_clock = 0.0
		season_index = (season_index + 1) % season_names.size()
		_apply_season()
	if is_instance_valid(sun_light):
		sun_light.rotation_degrees.x = -28.0 - sin(world_clock * 0.012) * 22.0
	if is_instance_valid(rod_mesh_instance):
		rod_mesh_instance.rotation_degrees.z = -24.0 - rod_flex * 32.0
	if is_instance_valid(fish_actor) and fish_actor.visible:
		fish_actor.position.x = sin(world_clock * 2.8) * 0.32
		fish_actor.position.y = 0.22 + sin(world_clock * 4.2) * 0.08
		if is_instance_valid(fish_tail): fish_tail.rotation.z = sin(world_clock * 9.0) * 0.55
	if fishing_state == "fight":
		var drag_limit := _reel_drag_limit()
		line_tension = maxf(0.10, line_tension - delta * (0.08 + drag_limit * 0.06))
		reel_heat = maxf(0.0, reel_heat - delta * 0.12)
		if rng.randf() < delta * (0.35 + fish_stamina * 0.65):
			line_tension = minf(1.0, line_tension + rng.randf_range(0.06, 0.18) * (1.0 - drag_limit * 0.35))
			fish_stamina = maxf(0.0, fish_stamina - delta * 0.018)
		if line_tension > _line_break_threshold():
			fight_timer.stop()
			_reset_fishing("Обрив! Зменште натяг або встановіть міцнішу волосінь.")
		elif fish_stamina <= 0.0:
			fight_progress = minf(1.0, fight_progress + delta * 0.09)
			if fight_progress >= 1.0:
				fight_timer.stop()
				_land_fish()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	var forward_axis := float(move_flags.forward) - float(move_flags.back)
	var side_axis := float(move_flags.right) - float(move_flags.left)
	var forward := -camera.global_basis.z
	var right := camera.global_basis.x
	var direction := forward * forward_axis + right * side_axis
	direction.y = 0.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()
	var target := direction * 3.8
	player.velocity.x = move_toward(player.velocity.x, target.x, 16.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, target.z, 16.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= 18.0 * delta
	else:
		player.velocity.y = -0.1
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -40.0, 40.0)
	player.position.z = clampf(player.position.z, -22.0, 20.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.rotation.y -= event.relative.x * look_sensitivity * 0.5
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * look_sensitivity * 0.5, -1.0, 0.45)
	elif event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.42:
			touch_look_id = event.index
			previous_touch = event.position
		elif not event.pressed and event.index == touch_look_id:
			touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		var drag: Vector2 = event.position - previous_touch
		previous_touch = event.position
		camera.rotation.y -= drag.x * look_sensitivity
		camera.rotation.x = clampf(camera.rotation.x - drag.y * look_sensitivity, -1.0, 0.45)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _land_fish() -> void:
	fishing_state = "idle"
	if is_instance_valid(fish_actor): fish_actor.visible = false
	var reward := maxi(15, int(current_fish_weight * 42.0))
	coins += reward
	catch_count += 1
	_add_xp(25 + int(current_fish_weight * 5.0))
	catch_records.push_front({
		"fish": current_fish_name,
		"weight": current_fish_weight,
		"length_cm": fish_length_cm,
		"location": str(LOCATIONS[current_location].get("name", "Невідома водойма")),
		"date": Time.get_datetime_string_from_system(false, true),
		"reward": reward
	})
	if catch_records.size() > 100:
		catch_records.resize(100)
	_save_profile()
	cast_button.text = "ЗАКИНУТИ"
	_set_status("У САДКУ: %s • %.2f кг / %.0f см • +%d монет • рівень %d" % [current_fish_name, current_fish_weight, fish_length_cm, reward, player_level])

func _reset_fishing(message: String) -> void:
	fishing_state = "idle"
	if is_instance_valid(fish_actor): fish_actor.visible = false
	bite_timer.stop()
	fight_timer.stop()
	cast_button.text = "ЗАКИНУТИ"
	_set_status(message)

func _toggle_inventory() -> void:
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
		inventory_panel = null
		gear_list = null
		gear_info = null
		return
	inventory_panel = PanelContainer.new()
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	var viewport_size := get_viewport().get_visible_rect().size
	inventory_panel.custom_minimum_size = Vector2(maxf(300.0, minf(520.0, viewport_size.x - 24.0)), maxf(320.0, minf(450.0, viewport_size.y - 120.0)))
	inventory_panel.position = -inventory_panel.custom_minimum_size * 0.5
	inventory_panel.add_theme_stylebox_override("panel", _panel_style())
	get_node("Інтерфейс").add_child(inventory_panel)
	var column := VBoxContainer.new()
	inventory_panel.add_child(column)
	var heading := Label.new()
	heading.text = "МАГАЗИН ТА МОЄ СПОРЯДЖЕННЯ  •  %d ₴" % coins
	heading.add_theme_color_override("font_color", GOLD)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var categories := HFlowContainer.new()
	column.add_child(categories)
	for category in _gear_category_names():
		var b := Button.new()
		b.text = category
		b.pressed.connect(_select_category.bind(category))
		categories.add_child(b)
	gear_list = ItemList.new()
	gear_list.name = "GearList"
	gear_list.custom_minimum_size = Vector2(maxf(260.0, inventory_panel.custom_minimum_size.x - 40.0), 245)
	gear_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gear_list.item_selected.connect(_on_gear_selected)
	column.add_child(gear_list)
	gear_info = Label.new()
	gear_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gear_info.custom_minimum_size.y = 42
	column.add_child(gear_info)
	var actions := HBoxContainer.new()
	column.add_child(actions)
	var buy := Button.new()
	buy.text = "КУПИТИ"
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.pressed.connect(_buy_selected_gear)
	actions.add_child(buy)
	var equip := Button.new()
	equip.text = "ЕКІПІРУВАТИ"
	equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equip.pressed.connect(_equip_selected_gear)
	actions.add_child(equip)
	var close := Button.new()
	close.text = "ЗАКРИТИ"
	close.pressed.connect(_toggle_inventory)
	actions.add_child(close)
	_refresh_gear_list()

func _refresh_gear_list() -> void:
	if not is_instance_valid(gear_list):
		return
	gear_list.clear()
	selected_gear_index = -1
	var items := _gear_items_for_category(selected_category)
	for item in items:
		var item_name := str(item.get("name", "Спорядження"))
		var price := int(item.get("price_uah", 0))
		var required := int(item.get("unlock_level", 1))
		var owned := owned_gear.has(item_name)
		var equipped := str(equipped_gear.get(str(item.get("class", "")), "")) == item_name
		var state := " • ВСТАНОВЛЕНО" if equipped else (" • Є" if owned else (" • ЗАКРИТО" if player_level < required else ""))
		gear_list.add_item("%s  |  %d ₴  |  рів. %d%s" % [item_name, price, required, state])
		gear_list.set_item_tooltip(gear_list.item_count - 1, str(item.get("description", "")))
	if is_instance_valid(gear_info):
		gear_info.text = "Монети: %d ₴. Оберіть предмет, щоб побачити опис і придбати або встановити його." % coins

func _on_gear_selected(index: int) -> void:
	selected_gear_index = index
	var items := _gear_items_for_category(selected_category)
	if index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	var item_name := str(item.get("name", ""))
	var required := int(item.get("unlock_level", 1))
	var state := "У вас є цей предмет." if owned_gear.has(item_name) else "Ціна: %d ₴." % int(item.get("price_uah", 0))
	if player_level < required:
		state = "Потрібен рівень %d. " % required + state
	if is_instance_valid(gear_info):
		gear_info.text = "%s\n%s\n%s" % [item_name, str(item.get("description", "")), state]

func _buy_selected_gear() -> void:
	var items := _gear_items_for_category(selected_category)
	if selected_gear_index < 0 or selected_gear_index >= items.size():
		_set_status("Спочатку оберіть спорядження в каталозі.")
		return
	var item: Dictionary = items[selected_gear_index]
	var item_name := str(item.get("name", ""))
	var price := int(item.get("price_uah", 0))
	var required := int(item.get("unlock_level", 1))
	if owned_gear.has(item_name):
		_set_status("Цей предмет уже є у вашому інвентарі.")
	elif player_level < required:
		_set_status("Для покупки потрібен рівень %d." % required)
	elif coins < price:
		_set_status("Недостатньо монет. Потрібно ще %d ₴." % (price - coins))
	else:
		coins -= price
		owned_gear.append(item_name)
		_save_profile()
		_set_status("Придбано: %s • залишок %d ₴" % [item_name, coins])
	_refresh_gear_list()

func _equip_selected_gear() -> void:
	var items := _gear_items_for_category(selected_category)
	if selected_gear_index < 0 or selected_gear_index >= items.size():
		_set_status("Спочатку оберіть предмет.")
		return
	var item: Dictionary = items[selected_gear_index]
	var item_name := str(item.get("name", ""))
	if not owned_gear.has(item_name):
		_set_status("Спочатку придбайте цей предмет.")
		return
	var gear_class := str(item.get("class", selected_category))
	equipped_gear[gear_class] = item_name
	_save_profile()
	_set_status("Встановлено: %s" % item_name)
	_refresh_gear_list()

func _load_fish_species() -> void:
	var path := "res://data/fish_species.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		fish_species = parsed.get("species", [])

func _load_gear_catalog() -> void:
	var path := "res://data/gear_catalog.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		gear_catalog = parsed

func _gear_category_names() -> Array[String]:
	var result: Array[String] = []
	for category in gear_catalog.get("categories", []):
		result.append(str(category.get("name", "Інше")))
	if result.is_empty():
		for category in GEAR.keys():
			result.append(str(category))
	return result

func _gear_items_for_category(category_name: String) -> Array:
	for category in gear_catalog.get("categories", []):
		if str(category.get("name", "")) == category_name:
			return category.get("items", [])
	var fallback: Array = []
	for item_name in GEAR.get(category_name, []):
		fallback.append({"name": item_name, "price_uah": 0, "unlock_level": 1, "description": "Базове спорядження"})
	return fallback

func _select_category(category: String) -> void:
	selected_category = category
	if is_instance_valid(inventory_panel):
		inventory_panel.queue_free()
		inventory_panel = null
	_toggle_inventory()

func _show_locations() -> void:
	var popup := AcceptDialog.new()
	popup.title = "ІНТЕРАКТИВНА КАРТА ВОДОЙМ УКРАЇНИ"
	popup.min_size = Vector2i(620, 520)
	var map_view = Control.new()
	map_view.set_script(load("res://scripts/map_widget.gd"))
	map_view.locations = LOCATIONS
	map_view.player_level = player_level
	map_view.custom_minimum_size = Vector2(590, 480)
	map_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_view.location_selected.connect(_on_map_location_selected)
	popup.add_child(map_view)
	add_child(popup)
	popup.popup_centered()

func _on_map_location_selected(index: int) -> void:
	if index < 0 or index >= LOCATIONS.size(): return
	if player_level < int(LOCATIONS[index].get("unlock_level", 1)):
		_set_status("Водойма закрита. Потрібен рівень %d." % int(LOCATIONS[index].get("unlock_level", 1)))
		return
	_choose_location(index)

func _choose_location(index: int) -> void:
	if index < 0 or index >= LOCATIONS.size():
		return
	var item: Dictionary = LOCATIONS[index]
	if player_level < int(item.get("unlock_level", 1)):
		return
	var geometry_path := "res://data/horyn_start.geojson" if index == 0 else "res://data/location_%02d.geojson" % index
	if not FileAccess.file_exists(geometry_path):
		_set_status("%s є на карті, але її точна 3D-геометрія ще готується. Поки рибалимо на Горині." % str(item.get("name", "Водойма")))
		return
	current_location = index
	_set_status("Локація: %s" % str(item.name))
	_apply_location_environment()

func _cycle_weather() -> void:
	weather_index = (weather_index + 1) % weather_names.size()
	_apply_weather()
	_set_status("Погода: %s • Пора року: %s" % [weather_names[weather_index], season_names[season_index]])

func _add_weather_particles() -> void:
	rain_particles = CPUParticles3D.new()
	rain_particles.name = "Дощ"
	rain_particles.amount = 420
	rain_particles.lifetime = 1.35
	rain_particles.emitting = false
	rain_particles.position = Vector3(0, 10, -2)
	rain_particles.direction = Vector3(0, -1, 0)
	rain_particles.spread = 5.0
	rain_particles.gravity = Vector3(0, -22, 0)
	rain_particles.initial_velocity_min = 16.0
	rain_particles.initial_velocity_max = 23.0
	rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents = Vector3(28, 8, 22)
	var rain_mesh := QuadMesh.new()
	rain_mesh.size = Vector2(0.018, 0.32)
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.58, 0.76, 0.88, 0.55)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh.material = rain_mat
	rain_particles.mesh = rain_mesh
	add_child(rain_particles)

func _apply_weather() -> void:
	if not is_instance_valid(world_environment): return
	var energy: float = [1.35, 0.78, 0.52, 0.40][weather_index]
	world_environment.ambient_light_energy = [0.72, 0.48, 0.36, 0.28][weather_index]
	if is_instance_valid(sun_light): sun_light.light_energy = energy
	if is_instance_valid(water_material):
		water_material.set_shader_parameter("wave_scale", [0.07, 0.10, 0.18, 0.05][weather_index])
	if is_instance_valid(rain_particles):
		rain_particles.emitting = weather_index == 2
	world_environment.fog_enabled = weather_index == 3
	world_environment.fog_density = 0.018 if weather_index == 3 else 0.002

func _apply_season() -> void:
	var foliage := [Color("#477a48"), Color("#28613b"), Color("#a66c35"), Color("#9ca9a8")]
	var reeds := [Color("#81934c"), Color("#687b36"), Color("#9a7138"), Color("#aab5ad")]
	for material in tree_leaf_materials: material.albedo_color = foliage[season_index]
	for material in reed_materials: material.albedo_color = reeds[season_index]
	if is_instance_valid(water_material):
		var shallow := [Color("#24606a"), Color("#1d6875"), Color("#435e59"), Color("#536d77")]
		water_material.set_shader_parameter("shallow_color", shallow[season_index])

func _apply_location_environment() -> void:
	var shore_colors := [Color("#334b37"), Color("#526143"), Color("#46523d"), Color("#435f50"), Color("#4b4932"), Color("#53614a"), Color("#425b50"), Color("#625b40"), Color("#425d45"), Color("#52634a"), Color("#435a4e"), Color("#445c50")]
	var water_colors := [Color("#24606a"), Color("#1b5660"), Color("#225a67"), Color("#2a6570"), Color("#1d5367"), Color("#245d68"), Color("#1e5962"), Color("#2b5e66"), Color("#1f5362"), Color("#285f67"), Color("#205963"), Color("#35636b")]
	var index := clampi(current_location, 0, shore_colors.size() - 1)
	for material in shoreline_materials:
		material.albedo_color = shore_colors[index]
	if is_instance_valid(water_material):
		water_material.set_shader_parameter("deep_color", water_colors[index])
		water_material.set_shader_parameter("shallow_color", water_colors[index].lightened(0.24))
	if is_instance_valid(sky_material):
		sky_material.sky_horizon_color = Color("#d6b38b") if current_location % 3 == 0 else Color("#a8c3c6")
	_apply_season()
	_set_status("Ви на водоймі: %s" % str(LOCATIONS[current_location].get("name", "")))

func _add_fish_actor() -> void:
	fish_actor = Node3D.new()
	fish_actor.name = "Анімована 3D риба"
	fish_actor.position = Vector3(0.0, 0.22, -2.2)
	fish_actor.visible = false
	add_child(fish_actor)
	fish_body = MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 0.58
	fish_body.mesh = body_mesh
	fish_body.scale = Vector3(1.55, 0.72, 0.62)
	fish_actor.add_child(fish_body)
	fish_tail = MeshInstance3D.new()
	var tail_mesh := SphereMesh.new()
	tail_mesh.radius = 0.22
	tail_mesh.height = 0.42
	fish_tail.mesh = tail_mesh
	fish_tail.position = Vector3(-0.68, 0.0, 0.0)
	fish_tail.scale = Vector3(0.55, 1.0, 0.16)
	fish_actor.add_child(fish_tail)
	var dorsal := MeshInstance3D.new()
	var fin_mesh := PrismMesh.new()
	fin_mesh.size = Vector3(0.34, 0.22, 0.06)
	dorsal.mesh = fin_mesh
	dorsal.position = Vector3(-0.05, 0.28, 0.0)
	fish_actor.add_child(dorsal)
	for side in [-1.0, 1.0]:
		var pectoral := MeshInstance3D.new()
		var pectoral_mesh := PrismMesh.new()
		pectoral_mesh.size = Vector3(0.22, 0.12, 0.04)
		pectoral.mesh = pectoral_mesh
		pectoral.position = Vector3(0.08, -0.08, side * 0.19)
		pectoral.rotation_degrees.z = -22.0
		fish_actor.add_child(pectoral)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.045
		eye.mesh = eye_mesh
		eye.position = Vector3(0.43, 0.06, side * 0.16)
		var eye_mat := StandardMaterial3D.new()
		eye_mat.albedo_color = Color("#090b0d")
		eye.material_override = eye_mat
		fish_actor.add_child(eye)

func _configure_fish_actor() -> void:
	if not is_instance_valid(fish_body): return
	var colors := {"Щука": Color("#70805a"), "Окунь": Color("#a5a05a"), "Судак": Color("#8b967b"), "Сом": Color("#756e60"), "Короп": Color("#a58b58"), "Карась": Color("#b48a5d"), "Лящ": Color("#a49a75"), "Плітка": Color("#9da9a0"), "Лин": Color("#667c4f")}
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = colors.get(current_fish_name, Color("#83927a"))
	body_mat.metallic = 0.08
	body_mat.roughness = 0.32
	fish_body.material_override = body_mat
	fish_tail.material_override = body_mat.duplicate()
	match current_fish_name:
		"Щука":
			fish_body.scale = Vector3(1.95, 0.52, 0.52)
		"Сом":
			fish_body.scale = Vector3(1.85, 0.62, 0.72)
		"Короп", "Карась":
			fish_body.scale = Vector3(1.38, 1.02, 0.78)
		"Лящ":
			fish_body.scale = Vector3(1.25, 1.16, 0.58)
		"Окунь":
			fish_body.scale = Vector3(1.25, 0.82, 0.68)
		_:
			fish_body.scale = Vector3(1.55, 0.72, 0.62)
	fish_actor.scale = Vector3.ONE * clampf(fish_length_cm / 40.0, 0.55, 2.1)

func _reel_drag_limit() -> float:
	var reel_name := str(equipped_gear.get("reel", ""))
	if reel_name.contains("4000") or reel_name.contains("5000"): return 0.78
	if reel_name.contains("2500") or reel_name.contains("3000"): return 0.62
	return 0.42

func _open_location_map(latitude: float, longitude: float) -> void:
	var url := "https://www.google.com/maps/search/?api=1&query=%.6f,%.6f" % [latitude, longitude]
	OS.shell_open(url)

func _load_profile() -> void:
	var path := "user://profile.json"
	if not FileAccess.file_exists(path):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		player_level = max(1, int(parsed.get("player_level", 1)))
		catch_count = max(0, int(parsed.get("catch_count", 0)))
		player_xp = max(0, int(parsed.get("player_xp", 0)))
		coins = max(0, int(parsed.get("coins", 2500)))
		catch_records = parsed.get("catch_records", [])
		owned_gear = parsed.get("owned_gear", [])
		equipped_gear = parsed.get("equipped_gear", {})
		current_location = clampi(int(parsed.get("current_location", 0)), 0, LOCATIONS.size() - 1)

func _save_profile() -> void:
	var data := {
		"player_level": player_level,
		"catch_count": catch_count,
		"player_xp": player_xp,
		"coins": coins,
		"catch_records": catch_records,
		"owned_gear": owned_gear,
		"equipped_gear": equipped_gear,
		"current_location": current_location
	}
	var file := FileAccess.open("user://profile.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))

func _add_xp(amount: int) -> void:
	player_xp += amount
	var required := player_level * 100
	while player_xp >= required:
		player_xp -= required
		player_level += 1
		_set_status("НОВИЙ РІВЕНЬ! %d • відкрито нові водойми та спорядження" % player_level)
		required = player_level * 100
	_save_profile()

func _show_catch_log() -> void:
	var popup := AcceptDialog.new()
	popup.title = "МІЙ САДОК"
	var lines := ["Виловлено риби: %d" % catch_count, "Монети: %d" % coins, ""]
	for record in catch_records:
		lines.append("%s • %.2f кг • %.0f см" % [str(record.get("fish", "Риба")), float(record.get("weight", 0.0)), float(record.get("length_cm", 0.0))])
		lines.append("  %s • %s" % [str(record.get("location", "")), str(record.get("date", ""))])
	popup.dialog_text = "\n".join(lines)
	add_child(popup)
	popup.popup_centered()

extends Node3D

const WATER_BLUE := Color(0.10, 0.34, 0.43)
const BANK_GREEN := Color(0.20, 0.31, 0.18)
var camera: Camera3D
var status_label: Label
var cast_button: Button
var bite_timer := 0.0
var fishing_state := "ready"
var cast_distance := 0.0
var fish_caught := 0

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()

func _mat(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	n.mesh = mesh
	n.position = pos
	n.material_override = _mat(color)
	parent.add_child(n)
	return n

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ProceduralSkyMaterial.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	# Broad grassy banks on both sides of the river.
	_box(self, "Near riverbank", Vector3(0, -0.18, 5), Vector3(42, 0.35, 22), BANK_GREEN)
	_box(self, "Far riverbank", Vector3(0, -0.18, -27), Vector3(42, 0.35, 22), Color(0.24, 0.36, 0.20))
	_box(self, "River Horyn", Vector3(0, -0.08, -11), Vector3(42, 0.18, 11), WATER_BLUE)
	_box(self, "Far meadow", Vector3(0, -0.25, -42), Vector3(65, 0.3, 18), Color(0.25, 0.38, 0.20))

	# Riverbank stones and reeds.
	for i in range(24):
		var x := -19.0 + float(i) * 1.65
		var reed := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.045
		cyl.height = 1.25 + float(i % 4) * 0.18
		reed.mesh = cyl
		reed.position = Vector3(x, 0.55, -0.2 - float(i % 3) * 0.25)
		reed.rotation_degrees.z = float((i % 5) - 2) * 5.0
		reed.material_override = _mat(Color(0.42, 0.48, 0.19))
		add_child(reed)

	# Tree trunks and simple leafy crowns create a readable 3D forest line.
	for i in range(13):
		var x := -24.0 + float(i) * 4.0
		var z := -32.0 - float(i % 3) * 2.0
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.22
		tm.bottom_radius = 0.32
		tm.height = 3.5
		trunk.mesh = tm
		trunk.position = Vector3(x, 1.55, z)
		trunk.material_override = _mat(Color(0.27, 0.17, 0.10))
		add_child(trunk)
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.8
		sm.height = 3.2
		crown.mesh = sm
		crown.position = Vector3(x, 4.0, z)
		crown.material_override = _mat(Color(0.13, 0.27 + float(i % 3) * 0.035, 0.13))
		add_child(crown)

	# A wooden fishing platform at the water edge.
	_box(self, "Fishing platform", Vector3(0, 0.10, 2.0), Vector3(4.2, 0.22, 2.4), Color(0.34, 0.22, 0.12))
	for x in [-1.8, 1.8]:
		for z in [1.1, 2.9]:
			_box(self, "Platform support", Vector3(x, -0.35, z), Vector3(0.16, 0.8, 0.16), Color(0.25, 0.16, 0.09))

func _build_player() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.72, 5.2)
	camera.rotation_degrees = Vector3(-5, 0, 0)
	camera.current = true
	add_child(camera)

	# First-person rod visible at the lower-right edge of the view.
	var rod := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.018
	rod_mesh.bottom_radius = 0.045
	rod_mesh.height = 2.2
	rod.mesh = rod_mesh
	rod.position = Vector3(0.58, -0.52, -1.05)
	rod.rotation_degrees = Vector3(18, 0, -22)
	rod.material_override = _mat(Color(0.12, 0.10, 0.08))
	camera.add_child(rod)

	var handle := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.055
	hm.bottom_radius = 0.055
	hm.height = 0.42
	handle.mesh = hm
	handle.position = Vector3(0.67, -0.88, -0.88)
	handle.rotation_degrees = Vector3(18, 0, -22)
	handle.material_override = _mat(Color(0.48, 0.29, 0.13))
	camera.add_child(handle)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 22)
	panel.custom_minimum_size = Vector2(330, 92)
	layer.add_child(panel)
	var v := VBoxContainer.new()
	panel.add_child(v)
	var title := Label.new()
	title.text = "ПРИГОДИ ДІДА ПЕТРА  •  ГОРИНЬ"
	title.add_theme_font_size_override("font_size", 20)
	v.add_child(title)
	status_label = Label.new()
	status_label.text = "Риболовля: готово до закидання"
	status_label.add_theme_font_size_override("font_size", 16)
	v.add_child(status_label)

	cast_button = Button.new()
	cast_button.text = "ЗАКИНУТИ ВУДКУ"
	cast_button.position = Vector2(24, 620)
	cast_button.custom_minimum_size = Vector2(240, 66)
	cast_button.add_theme_font_size_override("font_size", 22)
	cast_button.pressed.connect(_cast_line)
	layer.add_child(cast_button)

	var hint := Label.new()
	hint.text = "Торкнись кнопки, щоб закинути. Дочекайся клювання!"
	hint.position = Vector2(24, 575)
	hint.add_theme_font_size_override("font_size", 16)
	layer.add_child(hint)

func _cast_line() -> void:
	if fishing_state == "waiting":
		fishing_state = "bite"
		status_label.text = "КЛЮЄ! ПІДСІКАЙ!"
		cast_button.text = "ПІДСІКТИ"
	elif fishing_state == "bite":
		fishing_state = "ready"
		fish_caught += 1
		status_label.text = "Є улов! Риба №%d  •  Можна закидати знову" % fish_caught
		cast_button.text = "ЗАКИНУТИ ВУДКУ"
	else:
		fishing_state = "waiting"
		bite_timer = 0.0
		status_label.text = "Поплавок на воді. Чекаємо клювання..."
		cast_button.text = "ЧЕКАЄМО КЛЮВАННЯ"

func _process(delta: float) -> void:
	if fishing_state == "waiting":
		bite_timer += delta
		if bite_timer > 5.0:
			fishing_state = "bite"
			status_label.text = "КЛЮЄ! ПІДСІКАЙ!"
			cast_button.text = "ПІДСІКТИ"
	elif fishing_state == "bite":
		bite_timer += delta
		if bite_timer > 9.0:
			fishing_state = "ready"
			status_label.text = "Риба зірвалася. Спробуй ще раз!"
			cast_button.text = "ЗАКИНУТИ ВУДКУ"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and camera:
		camera.rotate_y(-event.relative.x * 0.0025)
		camera.rotation.x = clamp(camera.rotation.x - event.relative.y * 0.002, -0.65, 0.35)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera.rotate_y(-event.relative.x * 0.003)
		camera.rotation.x = clamp(camera.rotation.x - event.relative.y * 0.002, -0.65, 0.35)

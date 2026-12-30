extends Node3D

# STUNNA CITY - casual roleplay prototype in a stylized Las Pinas city.
# The district layout is a gameplay placeholder, not a survey-accurate map.

const DISTRICTS := [
	"Almanza Uno", "Daniel Fajardo", "Elias Aldana", "Ilaya", "Manuyo Uno",
	"Pamplona Uno", "Pulang Lupa Uno", "Talon Uno", "Zapote", "Almanza Dos",
	"BF International Village", "Manuyo Dos", "Pamplona Dos", "Pamplona Tres", "Pilar",
	"Pulang Lupa Dos", "Talon Dos", "Talon Tres", "Talon Kuatro", "Talon Singko"
]
const MAIN_ROADS := ["Alabang-Zapote Road", "J. Aguilar Road", "CAA Road", "Padre Diego Cera Avenue", "Daang Hari Road", "Marcos Alvarez Road", "Naga Road"]
const CELL := 180.0
const GRID_W := 5
const GRID_H := 4
const TRASH_SPOTS := [Vector3(65, 0, 30), Vector3(-125, 0, 115), Vector3(245, 0, -55), Vector3(-300, 0, -130)]

var car: Node3D
var camera_3d: Camera3D
var left_down := false
var right_down := false
var forward_down := false
var back_down := false
var active := false
var cash := 0
var job_active := false
var trash_collected := 0
var trash_nodes: Array[Node3D] = []
var hud_cash: Label
var hud_job: Label
var message: Label
var interact_button: Button

func _ready() -> void:
	_build_world()
	_build_car()
	_build_camera()
	_build_hud()
	_show_start()

func _mat(color: Color, metal := 0.0, rough := 0.7) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.48, 0.66)
	env.ambient_light_energy = 0.8
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.4
	add_child(sun)

	var extent := CELL * GRID_W
	_box(self, Vector3(extent + 100, 0.5, CELL * GRID_H + 100), Vector3(0, -0.5, 0), _mat(Color("#172333")))
	for x in range(GRID_W + 1):
		var px := -extent / 2.0 + x * CELL
		_box(self, Vector3(22, 0.16, CELL * GRID_H + 30), Vector3(px, -0.12, 0), _mat(Color("#303746")))
		_box(self, Vector3(0.45, 0.2, CELL * GRID_H + 30), Vector3(px - 10.5, 0.0, 0), _mat(Color("#43cde5"), 0.25))
		_box(self, Vector3(0.45, 0.2, CELL * GRID_H + 30), Vector3(px + 10.5, 0.0, 0), _mat(Color("#43cde5"), 0.25))
	for z in range(GRID_H + 1):
		var pz := -CELL * GRID_H / 2.0 + z * CELL
		_box(self, Vector3(CELL * GRID_W + 30, 0.16, 22), Vector3(0, -0.1, pz), _mat(Color("#303746")))

	for i in range(DISTRICTS.size()):
		var col := i % GRID_W
		var row := i / GRID_W
		var center := Vector3(-extent / 2.0 + CELL * (col + 0.5), 0, -CELL * GRID_H / 2.0 + CELL * (row + 0.5))
		_build_barangay(center, DISTRICTS[i], i)

	for i in range(MAIN_ROADS.size()):
		var sign := Label3D.new()
		sign.text = MAIN_ROADS[i]
		sign.font_size = 42
		sign.pixel_size = 0.012
		sign.position = Vector3(-330 + i * 110, 5, -CELL * GRID_H / 2.0 - 28)
		sign.modulate = Color("#8cecff")
		add_child(sign)

	# Job board / municipal depot marker at the starting point.
	var depot := _box(self, Vector3(12, 5, 8), Vector3(0, 2.5, -18), _mat(Color("#247a55")))
	var depot_sign := Label3D.new()
	depot_sign.text = "BARANGAY SERVICE DEPOT"
	depot_sign.font_size = 36
	depot_sign.pixel_size = 0.014
	depot_sign.position = Vector3(0, 7, -18)
	depot_sign.modulate = Color("#a6ffd0")
	add_child(depot_sign)

	for spot in TRASH_SPOTS:
		var trash := Node3D.new()
		trash.position = spot
		add_child(trash)
		_box(trash, Vector3(2.0, 1.5, 1.6), Vector3(0, 0.8, 0), _mat(Color("#7b8b65")))
		_box(trash, Vector3(1.5, 0.8, 1.4), Vector3(1.0, 0.4, 0.3), _mat(Color("#a9b1a1")))
		var tag := Label3D.new()
		tag.text = "TRASH"
		tag.font_size = 28
		tag.pixel_size = 0.012
		tag.position = Vector3(0, 3, 0)
		tag.modulate = Color("#fff0a0")
		trash.add_child(tag)
		trash_nodes.append(trash)

func _build_barangay(center: Vector3, district_name: String, index: int) -> void:
	var sign := Label3D.new()
	sign.text = district_name.to_upper()
	sign.font_size = 48
	sign.pixel_size = 0.014
	sign.position = center + Vector3(0, 18, 0)
	sign.modulate = Color("#f3f7ff")
	sign.outline_size = 8
	add_child(sign)
	var rng := RandomNumberGenerator.new()
	rng.seed = index * 719 + 2026
	for n in range(12):
		var x := rng.randf_range(-68, 68)
		var z := rng.randf_range(-68, 68)
		var w := rng.randf_range(12, 24)
		var d := rng.randf_range(12, 24)
		var h := rng.randf_range(8, 38)
		var tint := Color.from_hsv(rng.randf_range(0.52, 0.68), 0.35, rng.randf_range(0.22, 0.42))
		_box(self, Vector3(w, h, d), center + Vector3(x, h / 2.0, z), _mat(tint, 0.15, 0.55))

func _build_car() -> void:
	car = Node3D.new()
	car.position = Vector3(0, 0, 0)
	add_child(car)
	_box(car, Vector3(2.4, 0.9, 4.2), Vector3(0, 1.0, 0), _mat(Color("#10a9c8"), 0.55, 0.25))
	_box(car, Vector3(1.7, 0.75, 1.9), Vector3(0, 1.78, -0.1), _mat(Color("#18334a"), 0.3, 0.2))
	for x in [-1.25, 1.25]:
		for z in [-1.3, 1.3]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.43
			cylinder.bottom_radius = 0.43
			cylinder.height = 0.28
			wheel.mesh = cylinder
			wheel.material_override = _mat(Color("#080b12"))
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.48, z)
			car.add_child(wheel)

func _build_camera() -> void:
	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 15, 22)
	camera_3d.current = true
	add_child(camera_3d)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.size = Vector2(330, 100)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	var title := Label.new()
	title.text = "STUNNA CITY ROLEPLAY"
	vbox.add_child(title)
	hud_cash = Label.new()
	hud_cash.text = "CASH: P0"
	vbox.add_child(hud_cash)
	hud_job = Label.new()
	hud_job.text = "SIDELINE: Wala pang trabaho"
	vbox.add_child(hud_job)

	message = Label.new()
	message.text = "FREE ROAM • LAS PINAS"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.anchor_left = 0.2
	message.anchor_right = 0.8
	message.anchor_top = 0.12
	message.anchor_bottom = 0.2
	layer.add_child(message)

	var controls := HBoxContainer.new()
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 10
	controls.offset_right = -10
	controls.offset_top = -92
	controls.offset_bottom = -12
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	layer.add_child(controls)
	var left_button := _make_button("◀")
	left_button.button_down.connect(func(): left_down = true)
	left_button.button_up.connect(func(): left_down = false)
	controls.add_child(left_button)
	var right_button := _make_button("▶")
	right_button.button_down.connect(func(): right_down = true)
	right_button.button_up.connect(func(): right_down = false)
	controls.add_child(right_button)
	var up_button := _make_button("▲")
	up_button.button_down.connect(func(): forward_down = true)
	up_button.button_up.connect(func(): forward_down = false)
	controls.add_child(up_button)
	var down_button := _make_button("▼")
	down_button.button_down.connect(func(): back_down = true)
	down_button.button_up.connect(func(): back_down = false)
	controls.add_child(down_button)
	interact_button = _make_button("INTERACT")
	interact_button.custom_minimum_size = Vector2(112, 64)
	interact_button.pressed.connect(_interact)
	controls.add_child(interact_button)

func _make_button(caption: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(62, 64)
	b.add_theme_font_size_override("font_size", 18)
	return b

func _show_start() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var cover := ColorRect.new()
	cover.color = Color(0.02, 0.04, 0.09, 0.92)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(cover)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 340
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	var title := Label.new()
	title.text = "STUNNA CITY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	box.add_child(title)
	var description := Label.new()
	description.text = "LAS PINAS ROLEPLAY\nFree roam, explore barangays, and take sideline jobs."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	var start := Button.new()
	start.text = "ENTER CITY"
	start.custom_minimum_size.y = 58
	start.pressed.connect(func():
		active = true
		layer.queue_free()
		message.text = "Welcome to Las Pinas! Visit the service depot."
	)
	box.add_child(start)

func _interact() -> void:
	if not active:
		return
	var at_depot := car.global_position.distance_to(Vector3(0, 0, -18)) < 24.0
	if not job_active:
		if at_depot:
			job_active = true
			trash_collected = 0
			for trash in trash_nodes:
				trash.visible = true
			message.text = "JOB ACCEPTED: Kolektahin ang 4 na tambak ng basura."
			_update_job_hud()
		else:
			message.text = "Pumunta sa BARANGAY SERVICE DEPOT para kumuha ng sideline."
		return

	if trash_collected >= TRASH_SPOTS.size():
		if at_depot:
			cash += 350
			job_active = false
			message.text = "Tapos ang trabaho! Bayad: P350."
			_update_job_hud()
		else:
			message.text = "Balik sa SERVICE DEPOT para kunin ang bayad."
		return

	for i in range(trash_nodes.size()):
		var trash := trash_nodes[i]
		if trash.visible and car.global_position.distance_to(trash.global_position) < 20.0:
			trash.visible = false
			trash_collected += 1
			message.text = "Nakolekta ang basura: %d/%d" % [trash_collected, TRASH_SPOTS.size()]
			_update_job_hud()
			return
	message.text = "Lumapit sa tambak ng basura at pindutin ang INTERACT."

func _update_job_hud() -> void:
	hud_cash.text = "CASH: P%d" % cash
	if job_active:
		hud_job.text = "SIDELINE: Basura %d/%d" % [trash_collected, TRASH_SPOTS.size()]
	else:
		hud_job.text = "SIDELINE: Wala pang trabaho"

func _process(delta: float) -> void:
	if active:
		var speed := 34.0
		var steer := float(right_down) - float(left_down)
		var drive := float(back_down) - float(forward_down)
		car.position.x += steer * speed * delta
		car.position.z += drive * speed * delta
		car.position.x = clampf(car.position.x, -CELL * GRID_W / 2.0 + 12, CELL * GRID_W / 2.0 - 12)
		car.position.z = clampf(car.position.z, -CELL * GRID_H / 2.0 + 12, CELL * GRID_H / 2.0 - 12)
		car.rotation.y = lerpf(car.rotation.y, steer * 0.22, minf(1.0, 5.0 * delta))
	camera_3d.position = camera_3d.position.lerp(car.position + Vector3(0, 15, 22), minf(1.0, 3.0 * delta))
	camera_3d.look_at(car.position + Vector3(0, 1, -10))

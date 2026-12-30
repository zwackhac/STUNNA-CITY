extends Node3D

# STUNNA CITY: stylized, explorable Las Pinas-inspired city prototype.
# The 20 barangay districts are arranged as a playable overview grid;
# this is not a survey-accurate street/GIS map yet.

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

var car: Node3D
var camera_3d: Camera3D
var left_down := false
var right_down := false
var forward_down := false
var back_down := false
var boost_down := false
var energy := 100.0
var score := 0.0
var collected := 0
var active := false
var orbs: Array[Node3D] = []
var hud_score: Label
var hud_energy: Label
var hud_orbs: Label
var message: Label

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
	# City blocks and broad connecting roads.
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

	# Main-road name boards at the city entrance.
	for i in range(MAIN_ROADS.size()):
		var sign := Label3D.new()
		sign.text = MAIN_ROADS[i]
		sign.font_size = 42
		sign.pixel_size = 0.012
		sign.position = Vector3(-330 + i * 110, 5, -CELL * GRID_H / 2.0 - 28)
		sign.modulate = Color("#8cecff")
		add_child(sign)

	for i in range(45):
		var orb := _make_orb()
		orb.position = Vector3(randf_range(-CELL * 2.35, CELL * 2.35), 1.2, randf_range(-CELL * 1.8, CELL * 1.8))
		add_child(orb)
		orbs.append(orb)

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

func _make_orb() -> Node3D:
	var orb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	orb.mesh = mesh
	var material := _mat(Color("#8affc4"), 0.25, 0.2)
	material.emission_enabled = true
	material.emission = Color("#13c978")
	material.emission_energy_multiplier = 2.0
	orb.material_override = material
	return orb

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
	panel.size = Vector2(300, 112)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	hud_score = Label.new()
	hud_score.text = "STUNNA CITY   SCORE 0000"
	vbox.add_child(hud_score)
	hud_orbs = Label.new()
	hud_orbs.text = "ENERGY ORBS 0"
	vbox.add_child(hud_orbs)
	hud_energy = Label.new()
	hud_energy.text = "BOOST 100%"
	vbox.add_child(hud_energy)
	message = Label.new()
	message.text = "LAS PINAS CITY DRIVE"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.anchor_left = 0.25
	message.anchor_right = 0.75
	message.anchor_top = 0.12
	message.anchor_bottom = 0.2
	layer.add_child(message)

	var controls := HBoxContainer.new()
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 12
	controls.offset_right = -12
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
	var boost_button := _make_button("BOOST")
	boost_button.custom_minimum_size = Vector2(100, 64)
	boost_button.button_down.connect(func(): boost_down = true)
	boost_button.button_up.connect(func(): boost_down = false)
	controls.add_child(boost_button)

func _make_button(caption: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(62, 64)
	b.add_theme_font_size_override("font_size", 22)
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
	description.text = "EXPLORE 20 BARANGAY DISTRICTS\nDrive around a stylized Las Pinas city."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	var start := Button.new()
	start.text = "START EXPLORING"
	start.custom_minimum_size.y = 58
	start.pressed.connect(func():
		active = true
		layer.queue_free()
		message.text = "EXPLORE LAS PINAS!"
	)
	box.add_child(start)

func _process(delta: float) -> void:
	if active:
		var speed := 52.0 if boost_down and energy > 0.0 else 28.0
		if boost_down and energy > 0.0:
			energy = maxf(0.0, energy - 15.0 * delta)
		else:
			energy = minf(100.0, energy + 7.0 * delta)
		var steer := float(right_down) - float(left_down)
		var drive := float(back_down) - float(forward_down)
		car.position.x += steer * speed * delta
		car.position.z += drive * speed * delta
		car.position.x = clampf(car.position.x, -CELL * GRID_W / 2.0 + 12, CELL * GRID_W / 2.0 - 12)
		car.position.z = clampf(car.position.z, -CELL * GRID_H / 2.0 + 12, CELL * GRID_H / 2.0 - 12)
		car.rotation.y = lerpf(car.rotation.y, steer * 0.22, minf(1.0, 5.0 * delta))
		for orb in orbs:
			orb.rotate_y(delta * 1.5)
			if orb.global_position.distance_to(car.global_position + Vector3(0, 1, 0)) < 4.0:
				collected += 1
				score += 100
				orb.position = Vector3(randf_range(-CELL * 2.35, CELL * 2.35), 1.2, randf_range(-CELL * 1.8, CELL * 1.8))
				message.text = "ENERGY ORB +100"
		score += delta * 2.0
		hud_score.text = "STUNNA CITY   SCORE " + str(int(score))
		hud_orbs.text = "ENERGY ORBS " + str(collected)
		hud_energy.text = "BOOST " + str(int(energy)) + "%"
	camera_3d.position = camera_3d.position.lerp(car.position + Vector3(0, 15, 22), minf(1.0, 3.0 * delta))
	camera_3d.look_at(car.position + Vector3(0, 1, -10))

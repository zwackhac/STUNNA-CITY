extends Node3D

const ROAD_LENGTH := 220.0
var car: Node3D
var camera_3d: Camera3D
var left_down := false
var right_down := false
var boost_down := false
var energy := 100.0
var score := 0.0
var collected := 0
var active := false
var orbs: Array[Node3D] = []
var blocks: Array[Node3D] = []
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
	env.ambient_light_color = Color(0.35, 0.48, 0.72)
	env.ambient_light_energy = 0.7
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -25, 0)
	sun.light_energy = 1.5
	add_child(sun)

	var ground := _box(self, Vector3(220, 0.3, ROAD_LENGTH), Vector3(0, -0.3, -75), _mat(Color("#101a2a")))
	var road := _box(self, Vector3(18, 0.12, ROAD_LENGTH), Vector3(0, -0.08, -75), _mat(Color("#202536")))
	for x in [-9.1, 9.1]:
		_box(self, Vector3(0.25, 0.18, ROAD_LENGTH), Vector3(x, 0.04, -75), _mat(Color("#38dff5"), 0.4))
	for x in [-3.0, 3.0]:
		for z in range(30, -190, -12):
			_box(self, Vector3(0.12, 0.04, 4.0), Vector3(x, 0.01, z), _mat(Color("#c5d7e8")))

	for z in range(24, -190, -14):
		for side in [-1.0, 1.0]:
			var width := randf_range(5.0, 9.0)
			var height := randf_range(10.0, 30.0)
			var depth := randf_range(7.0, 10.0)
			var building := _box(self, Vector3(width, height, depth), Vector3(side * (14.0 + width / 2.0), height / 2.0, z), _mat(Color.from_hsv(randf_range(0.55, 0.68), 0.35, 0.18)))
			for y in range(2, int(height) - 1, 3):
				for x in range(1, int(width) - 1, 2):
					if randf() > 0.25:
						var window := _box(self, Vector3(0.7, 1.0, 0.04), building.position + Vector3(-width / 2.0 + x, y - height / 2.0, depth / 2.0 + 0.03), _mat(Color("#54dfff"), 0.1, 0.25))
						window.material_override.emission_enabled = true
						window.material_override.emission = Color("#168bb4")

	for i in range(15):
		var orb := _make_orb()
		orb.position = Vector3(randf_range(-6, 6), 1.0, -15.0 - i * 13.0)
		add_child(orb)
		orbs.append(orb)
	for i in range(8):
		var block := _box(self, Vector3(2.5, 1.2, 2.5), Vector3(randf_range(-6, 6), 0.6, -30.0 - i * 25.0), _mat(Color("#ff557f")))
		blocks.append(block)

func _make_orb() -> Node3D:
	var orb := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	orb.mesh = mesh
	var material := _mat(Color("#8affc4"), 0.25, 0.2)
	material.emission_enabled = true
	material.emission = Color("#13c978")
	material.emission_energy_multiplier = 2.0
	orb.material_override = material
	return orb

func _build_car() -> void:
	car = Node3D.new()
	car.position = Vector3(0, 0, 5)
	add_child(car)
	_box(car, Vector3(2.1, 0.7, 3.6), Vector3(0, 0.8, 0), _mat(Color("#10a9c8"), 0.55, 0.25))
	_box(car, Vector3(1.5, 0.65, 1.7), Vector3(0, 1.42, -0.1), _mat(Color("#18334a"), 0.3, 0.2))
	for x in [-1.1, 1.1]:
		for z in [-1.1, 1.1]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.4
			cylinder.bottom_radius = 0.4
			cylinder.height = 0.24
			wheel.mesh = cylinder
			wheel.material_override = _mat(Color("#080b12"))
			wheel.rotation_degrees.z = 90
			wheel.position = Vector3(x, 0.45, z)
			car.add_child(wheel)

func _build_camera() -> void:
	camera_3d = Camera3D.new()
	camera_3d.position = Vector3(0, 8, 14)
	camera_3d.current = true
	add_child(camera_3d)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.size = Vector2(270, 94)
	layer.add_child(panel)
	var vbox := VBoxContainer.new()
	panel.add_child(vbox)
	hud_score = Label.new()
	hud_score.text = "STUNNA CITY   SCORE 0000"
	vbox.add_child(hud_score)
	hud_orbs = Label.new()
	hud_orbs.text = "ORBS 0"
	vbox.add_child(hud_orbs)
	hud_energy = Label.new()
	hud_energy.text = "ENERGY 100%"
	vbox.add_child(hud_energy)

	message = Label.new()
	message.text = "STUNNA CITY — READY"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.anchor_left = 0.25
	message.anchor_right = 0.75
	message.anchor_top = 0.16
	message.anchor_bottom = 0.23
	layer.add_child(message)

	var controls := HBoxContainer.new()
	controls.anchor_left = 0.0
	controls.anchor_right = 1.0
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.offset_left = 20
	controls.offset_right = -20
	controls.offset_top = -100
	controls.offset_bottom = -18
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
	var spacer := Control.new()
	spacer.custom_minimum_size.x = 35
	controls.add_child(spacer)
	var boost_button := _make_button("BOOST")
	boost_button.custom_minimum_size = Vector2(110, 68)
	boost_button.button_down.connect(func(): boost_down = true)
	boost_button.button_up.connect(func(): boost_down = false)
	controls.add_child(boost_button)

func _make_button(caption: String) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(76, 68)
	b.add_theme_font_size_override("font_size", 24)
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
	description.text = "3D CITY DRIVE\nCollect green energy orbs and avoid barriers."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(description)
	var start := Button.new()
	start.text = "START GAME"
	start.custom_minimum_size.y = 58
	start.pressed.connect(func():
		active = true
		layer.queue_free()
		message.text = "COLLECT THE GREEN ORBS!"
	)
	box.add_child(start)

func _process(delta: float) -> void:
	if active:
		var speed := 37.0 if boost_down and energy > 0.0 else 23.0
		if boost_down and energy > 0.0:
			energy = maxf(0.0, energy - 12.0 * delta)
		else:
			energy = minf(100.0, energy + 5.0 * delta)
		var steer := float(left_down) - float(right_down)
		car.position.x = clampf(car.position.x + steer * 11.0 * delta, -7.0, 7.0)
		car.rotation.z = lerpf(car.rotation.z, -steer * 0.12, minf(1.0, 7.0 * delta))
		for orb in orbs:
			orb.position.z += speed * delta
			orb.rotate_y(delta * 2.0)
			if orb.position.z > 8.0:
				orb.position = Vector3(randf_range(-6, 6), 1.0, -190.0 - randf_range(0, 30))
			if absf(orb.position.z - car.position.z) < 1.5 and absf(orb.position.x - car.position.x) < 1.8:
				score += 100.0
				collected += 1
				orb.position.z = -190.0 - randf_range(0, 30)
				message.text = "ORB COLLECTED  +100"
		for block in blocks:
			block.position.z += speed * delta
			if block.position.z > 9.0:
				block.position = Vector3(randf_range(-6, 6), 0.6, -190.0 - randf_range(0, 30))
			if absf(block.position.z - car.position.z) < 2.0 and absf(block.position.x - car.position.x) < 2.0:
				energy = maxf(0.0, energy - 22.0)
				block.position.z = -190.0
				message.text = "BARRIER HIT!"
		score += delta * 4.0
		hud_score.text = "STUNNA CITY   SCORE " + str(int(score))
		hud_orbs.text = "ORBS " + str(collected)
		hud_energy.text = "ENERGY " + str(int(energy)) + "%"
		if energy <= 0.0:
			active = false
			message.text = "DRIVE OVER — RESTART THE GAME"
	camera_3d.position.x = lerpf(camera_3d.position.x, car.position.x * 0.35, minf(1.0, 3.0 * delta))
	camera_3d.look_at(Vector3(car.position.x * 0.25, 1.0, -14.0))

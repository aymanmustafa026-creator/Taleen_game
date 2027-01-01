extends Node3D

var player: Node3D
var visual: Node3D
var arm_l: MeshInstance3D
var arm_r: MeshInstance3D
var leg_l: MeshInstance3D
var leg_r: MeshInstance3D
var pet: Node3D
var camera: Camera3D
var quest_label: Label
var hud: Control
var sf: SystemFont

var cam_yaw := 0.0
var cam_pitch := 0.45
var cam_dist := 6.5

var joy_id := -1
var cam_id := -1
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var cam_last := Vector2.ZERO
var move_input := Vector2.ZERO

var jump_vel := 0.0
var speed := 6.5
var time := 0.0
var walk_t := 0.0

var stars: Array[Node3D] = []
var stars_collected := 0

func _ready() -> void:
	_setup_env()
	_build_world()
	_build_taleen()
	_build_pet()
	_build_stars()
	_setup_camera()
	_build_ui()

func _make_mat(col: Color, emit := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.6
	if emit:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
	return m

func _add_part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _setup_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.76, 0.88, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1, 1, 1)
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 35, 0)
	light.shadow_enabled = true
	add_child(light)

func _build_world() -> void:
	var ground := CylinderMesh.new()
	ground.top_radius = 30.0
	ground.bottom_radius = 30.0
	ground.height = 1.0
	_add_part(self, ground, _make_mat(Color(0.48, 0.82, 0.52)), Vector3(0, -0.5, 0))

	var plaza := CylinderMesh.new()
	plaza.top_radius = 3.2
	plaza.bottom_radius = 3.2
	plaza.height = 0.08
	_add_part(self, plaza, _make_mat(Color(0.95, 0.85, 0.95)), Vector3(0, 0.02, 0))

	# قلعة السحر في الخلف
	var castle_mat := _make_mat(Color(0.96, 0.62, 0.82))
	var roof_mat := _make_mat(Color(1.0, 0.82, 0.25))
	var base := CylinderMesh.new()
	base.top_radius = 3.0
	base.bottom_radius = 3.4
	base.height = 4.0
	_add_part(self, base, castle_mat, Vector3(0, 2.0, -15))

	var roof := CylinderMesh.new()
	roof.top_radius = 0.0
	roof.bottom_radius = 3.6
	roof.height = 3.2
	_add_part(self, roof, roof_mat, Vector3(0, 5.6, -15))

	# شجر وأزهار
	var trunk_mat := _make_mat(Color(0.55, 0.35, 0.2))
	var leaf_mat := _make_mat(Color(0.25, 0.68, 0.35))
	for i in range(16):
		var ang := i * 1.15
		var rad := 9.0 + (i % 4) * 4.0
		var pos := Vector3(cos(ang) * rad, 0, sin(ang) * rad)
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.25
		trunk.bottom_radius = 0.35
		trunk.height = 2.4
		_add_part(self, trunk, trunk_mat, pos + Vector3(0, 1.2, 0))
		for j in range(2):
			var crown := SphereMesh.new()
			crown.radius = 1.3 - j * 0.3
			crown.height = 2.2 - j * 0.5
			_add_part(self, crown, leaf_mat, pos + Vector3(0, 2.8 + j * 1.0, 0))

	var fl_cols := [Color(1, 0.5, 0.75), Color(1, 0.9, 0.3), Color(0.8, 0.55, 1.0)]
	for i in range(24):
		var ang := i * 0.9
		var rad := 4.0 + (i % 5) * 2.5
		var pos := Vector3(cos(ang) * rad, 0.25, sin(ang) * rad)
		var f := SphereMesh.new()
		f.radius = 0.18
		f.height = 0.32
		_add_part(self, f, _make_mat(fl_cols[i % 3]), pos)

func _build_taleen() -> void:
	player = Node3D.new()
	player.position = Vector3(0, 0, 2)
	add_child(player)
	visual = Node3D.new()
	player.add_child(visual)

	var skin := _make_mat(Color(1.0, 0.84, 0.74))
	var hair := _make_mat(Color(0.28, 0.16, 0.1))
	var dress := _make_mat(Color(0.96, 0.42, 0.72))
	var trim := _make_mat(Color(1.0, 0.92, 0.98))
	var gold := _make_mat(Color(1.0, 0.85, 0.2), true)
	var dark := _make_mat(Color(0.15, 0.1, 0.15))
	var pink := _make_mat(Color(1.0, 0.55, 0.7))

	# الفستان
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.24
	skirt.bottom_radius = 0.62
	skirt.height = 0.85
	_add_part(visual, skirt, dress, Vector3(0, 0.62, 0))

	var hem := CylinderMesh.new()
	hem.top_radius = 0.63
	hem.bottom_radius = 0.65
	hem.height = 0.1
	_add_part(visual, hem, trim, Vector3(0, 0.24, 0))

	var torso := CylinderMesh.new()
	torso.top_radius = 0.18
	torso.bottom_radius = 0.24
	torso.height = 0.38
	_add_part(visual, torso, dress, Vector3(0, 1.18, 0))

	var belt := CylinderMesh.new()
	belt.top_radius = 0.245
	belt.bottom_radius = 0.25
	belt.height = 0.08
	_add_part(visual, belt, gold, Vector3(0, 1.02, 0))

	# الرأس والشعر
	var head := SphereMesh.new()
	head.radius = 0.38
	head.height = 0.76
	_add_part(visual, head, skin, Vector3(0, 1.78, 0))

	var hair_back := SphereMesh.new()
	hair_back.radius = 0.42
	hair_back.height = 0.86
	_add_part(visual, hair_back, hair, Vector3(0, 1.84, 0.1))

	var hair_long := CapsuleMesh.new()
	hair_long.radius = 0.24
	hair_long.height = 1.15
	_add_part(visual, hair_long, hair, Vector3(0, 1.35, 0.18))

	var bang := SphereMesh.new()
	bang.radius = 0.2
	bang.height = 0.35
	_add_part(visual, bang, hair, Vector3(0, 2.08, -0.18))

	# العيون والخدود
	for sx in [-0.13, 0.13]:
		var eye := SphereMesh.new()
		eye.radius = 0.06
		eye.height = 0.12
		_add_part(visual, eye, dark, Vector3(sx, 1.8, -0.34))
		var cheek := SphereMesh.new()
		cheek.radius = 0.055
		cheek.height = 0.08
		_add_part(visual, cheek, pink, Vector3(sx * 1.8, 1.68, -0.31))

	# فيونكة ذهبية
	var bow_c := SphereMesh.new()
	bow_c.radius = 0.09
	bow_c.height = 0.16
	_add_part(visual, bow_c, gold, Vector3(0, 2.2, 0.02))
	for sx in [-0.16, 0.16]:
		var bow_s := SphereMesh.new()
		bow_s.radius = 0.13
		bow_s.height = 0.18
		_add_part(visual, bow_s, dress, Vector3(sx, 2.22, 0.02))

	# الأيدي والأرجل
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.075
	arm_mesh.height = 0.48
	arm_l = _add_part(visual, arm_mesh, skin, Vector3(-0.34, 1.22, 0), Vector3(0, 0, -20))
	arm_r = _add_part(visual, arm_mesh, skin, Vector3(0.34, 1.22, 0), Vector3(0, 0, 20))

	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.08
	leg_mesh.height = 0.42
	leg_l = _add_part(visual, leg_mesh, trim, Vector3(-0.17, 0.18, 0))
	leg_r = _add_part(visual, leg_mesh, trim, Vector3(0.17, 0.18, 0))

	# عصا سحرية صغيرة
	var wand_stick := CylinderMesh.new()
	wand_stick.top_radius = 0.02
	wand_stick.bottom_radius = 0.02
	wand_stick.height = 0.5
	_add_part(visual, wand_stick, gold, Vector3(0.48, 1.05, -0.15), Vector3(20, 0, -15))
	var wand_star := SphereMesh.new()
	wand_star.radius = 0.09
	wand_star.height = 0.18
	_add_part(visual, wand_star, gold, Vector3(0.52, 1.3, -0.2))

func _build_pet() -> void:
	pet = Node3D.new()
	pet.position = Vector3(1.5, 0, 3)
	add_child(pet)
	var white := _make_mat(Color(1, 1, 1))
	var pink := _make_mat(Color(1.0, 0.6, 0.8))
	var dark := _make_mat(Color(0.1, 0.1, 0.1))

	var body := SphereMesh.new()
	body.radius = 0.26
	body.height = 0.48
	_add_part(pet, body, white, Vector3(0, 0.26, 0))
	var head := SphereMesh.new()
	head.radius = 0.2
	head.height = 0.38
	_add_part(pet, head, white, Vector3(0, 0.58, -0.05))
	for sx in [-0.18, 0.18]:
		var ear := CapsuleMesh.new()
		ear.radius = 0.05
		ear.height = 0.26
		_add_part(pet, ear, pink, Vector3(sx, 0.8, -0.02), Vector3(0, 0, sx * 60))
	for sx in [-0.08, 0.08]:
		var eye := SphereMesh.new()
		eye.radius = 0.03
		eye.height = 0.06
		_add_part(pet, eye, dark, Vector3(sx, 0.6, -0.23))

func _build_stars() -> void:
	var positions := [
		Vector3(4, 1.2, -4),
		Vector3(-5, 1.2, -3),
		Vector3(0, 1.2, -10),
		Vector3(7, 1.2, 4),
		Vector3(-6, 1.2, 6)
	]
	var star_mat := _make_mat(Color(1.0, 0.86, 0.2), true)
	for p in positions:
		var s := Node3D.new()
		s.position = p
		add_child(s)
		var core := SphereMesh.new()
		core.radius = 0.35
		core.height = 0.7
		_add_part(s, core, star_mat, Vector3.ZERO)
		var ring := BoxMesh.new()
		ring.size = Vector3(0.9, 0.12, 0.9)
		_add_part(s, ring, star_mat, Vector3.ZERO, Vector3(45, 0, 45))
		stars.append(s)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.position = Vector3(0, 4.5, 8.5)
	add_child(camera)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	sf = SystemFont.new()
	sf.font_names = PackedStringArray(["Noto Sans Arabic", "Droid Arabic Naskh", "Roboto", "sans-serif"])

	quest_label = Label.new()
	quest_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	quest_label.offset_top = 40
	quest_label.offset_bottom = 150
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_label.add_theme_font_override("font", sf)
	quest_label.add_theme_font_size_override("font_size", 24)
	quest_label.add_theme_color_override("font_color", Color(1, 1, 1))
	quest_label.add_theme_color_override("font_outline_color", Color(0.6, 0.2, 0.5))
	quest_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(quest_label)

	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud.bind(hud))
	layer.add_child(hud)

	_update_ui()

func _update_ui() -> void:
	if stars_collected >= stars.size():
		quest_label.text = "🌟 مبروك يا تالين! جمعتِ كل النجوم وخلصتِ المغامرة! 🌟"
	else:
		quest_label.text = "✨ مغامرات تالين ✨\nاجمعي النجوم السحرية: %d / %d" % [stars_collected, stars.size()]

func _draw_hud(c: Control) -> void:
	var sz := c.size
	var base_pos := joy_origin if joy_id != -1 else Vector2(140, sz.y - 190)
	var knob_pos := joy_pos if joy_id != -1 else base_pos

	c.draw_circle(base_pos, 78.0, Color(1, 1, 1, 0.25))
	c.draw_arc(base_pos, 78.0, 0, TAU, 48, Color(1, 1, 1, 0.7), 4.0)
	c.draw_circle(knob_pos, 34.0, Color(1.0, 0.55, 0.78, 0.85))

	var btn_pos := Vector2(sz.x - 130, sz.y - 180)
	c.draw_circle(btn_pos, 64.0, Color(1.0, 0.65, 0.25, 0.55))
	c.draw_arc(btn_pos, 64.0, 0, TAU, 48, Color(1, 1, 1, 0.8), 4.0)
	if sf:
		c.draw_string(sf, btn_pos + Vector2(-32, 12), "قفز", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)

func _unhandled_input(event: InputEvent) -> void:
	var sz := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < sz.x * 0.45 and joy_id == -1:
				joy_id = event.index
				joy_origin = event.position
				joy_pos = event.position
			elif event.position.x > sz.x * 0.65 and event.position.y > sz.y * 0.65:
				if player and player.position.y <= 0.05:
					jump_vel = 6.2
			elif cam_id == -1:
				cam_id = event.index
				cam_last = event.position
		else:
			if event.index == joy_id:
				joy_id = -1
			if event.index == cam_id:
				cam_id = -1
	elif event is InputEventScreenDrag:
		if event.index == joy_id:
			joy_pos = event.position
		elif event.index == cam_id:
			cam_yaw -= (event.position.x - cam_last.x) * 0.009
			cam_pitch = clamp(cam_pitch + (event.position.y - cam_last.y) * 0.008, 0.15, 1.15)
			cam_last = event.position

func _process(delta: float) -> void:
	time += delta

	if joy_id != -1:
		var diff := (joy_pos - joy_origin) / 75.0
		if diff.length() > 1.0:
			diff = diff.normalized()
		move_input = diff
	else:
		var kx := (1.0 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) else 0.0)
		var ky := (1.0 if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) else 0.0) - (1.0 if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) else 0.0)
		move_input = Vector2(kx, ky)

	var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := right * move_input.x - forward * move_input.y

	if dir.length() > 0.15:
		dir = dir.normalized()
		player.position.x = clamp(player.position.x + dir.x * speed * delta, -26.0, 26.0)
		player.position.z = clamp(player.position.z + dir.z * speed * delta, -26.0, 26.0)
		player.look_at(player.position + dir, Vector3.UP)
		walk_t += delta * 11.0
		visual.position.y = abs(sin(walk_t)) * 0.09
		arm_l.rotation_degrees.x = sin(walk_t) * 35.0
		arm_r.rotation_degrees.x = -sin(walk_t) * 35.0
		leg_l.rotation_degrees.x = -sin(walk_t) * 30.0
		leg_r.rotation_degrees.x = sin(walk_t) * 30.0
	else:
		visual.position.y = sin(time * 2.5) * 0.02
		arm_l.rotation_degrees.x = lerp(arm_l.rotation_degrees.x, 0.0, delta * 8.0)
		arm_r.rotation_degrees.x = lerp(arm_r.rotation_degrees.x, 0.0, delta * 8.0)
		leg_l.rotation_degrees.x = lerp(leg_l.rotation_degrees.x, 0.0, delta * 8.0)
		leg_r.rotation_degrees.x = lerp(leg_r.rotation_degrees.x, 0.0, delta * 8.0)

	if jump_vel != 0.0 or player.position.y > 0.0:
		jump_vel -= 18.0 * delta
		player.position.y += jump_vel * delta
		if player.position.y <= 0.0:
			player.position.y = 0.0
			jump_vel = 0.0

	if pet:
		var target := player.position + Vector3(1.2, 0, 1.2).rotated(Vector3.UP, player.rotation.y)
		pet.position.x = lerp(pet.position.x, target.x, delta * 3.0)
		pet.position.z = lerp(pet.position.z, target.z, delta * 3.0)
		pet.position.y = abs(sin(time * 4.0)) * 0.08
		pet.rotation.y = player.rotation.y

	for s in stars:
		if s.visible:
			s.rotation.y += delta * 2.5
			s.position.y = 1.2 + sin(time * 3.0 + s.position.x) * 0.18
			if player.position.distance_to(s.position) < 1.8:
				s.visible = false
				stars_collected += 1
				_update_ui()

	var desired := player.position + Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	camera.position = camera.position.lerp(desired, delta * 7.0)
	camera.look_at(player.position + Vector3(0, 1.4, 0), Vector3.UP)

	if hud:
		hud.queue_redraw()

extends Node3D

var kite: Node3D
var dor_line: MeshInstance3D
var dor_mesh: ImmediateMesh
var camera_fp: Camera3D
var camera_tp: Camera3D
var first_person_rig: Node3D
var spool_root: Node3D
var active_camera := 0
var yaw := 0.0
var pitch := -0.12
var wind := 0.35
var match_time := 0.0
var hud: Label
var kite_velocity := Vector3(0.0, 0.0, 0.0)
var steer_input := Vector2.ZERO
var kite_home := Vector3(0.0, 4.8, -7.0)
var flight_speed := 0.0
var opponent: Node3D
var cutting := false
var pulling := false
var time_label: Label
var cut_progress := 0.0
var enemy_progress := 0.0
var round_over := false
var combat_status := "RIVAL INCOMING"
var tournament_round := 1
var tournament_wins := 0
var rival_total := 3
var remote_kites: Dictionary = {}
var remote_targets: Dictionary = {}
var remote_cut_states: Dictionary = {}
var online_duel_finished := false
var network_tick := 0.0
var profile := ConfigFile.new()
var profile_coins := 0
var profile_xp := 0
var skin_index := 0
var last_daily_reward := ""
var skin_colors: Array[Color] = []
var unlocked_kites: Array = []
var inventory_overlay: Control
var inventory_count_label: Label
var inventory_coins_label: Label
var inventory_cards: Array[Button] = []
var result_panel: PanelContainer
var result_title: Label
var cut_bar: ProgressBar
var rival_bar: ProgressBar
var player_level_label: Label
var flight_sensitivity := 1.0
var master_volume := 0.8
var practice_mode := false
var paused_game := false
var wind_level := 1
var pause_panel: PanelContainer
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial
var game_started := false
var intro_layer: CanvasLayer
var intro_title: Label
var intro_subtitle: Label
var intro_hint: Label

func _ready() -> void:
	for i in range(104):
		skin_colors.append(Color.from_hsv(float(i) / 104.0, 0.78, 0.96))
	_build_world()
	_build_kite()
	_build_opponent()
	_build_cameras()
	_build_first_person_rig()
	_build_ui()
	_build_cinematic_intro()
	_load_profile()
	_setup_voice()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): network_status.text = "Connected to room.")
	multiplayer.connection_failed.connect(func(): network_status.text = "Connection failed. Check IP, port and host firewall.")
	multiplayer.server_disconnected.connect(func(): network_status.text = "Host disconnected.")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE


func _build_cinematic_intro() -> void:
	intro_layer = CanvasLayer.new()
	intro_layer.layer = 100
	add_child(intro_layer)
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.008, 0.018, 0.045, 0.24)
	intro_layer.add_child(backdrop)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.08, 0.15, 0.28)
	intro_layer.add_child(shade)
	var content := VBoxContainer.new()
	content.anchor_left = 0.08
	content.anchor_top = 0.18
	content.anchor_right = 0.92
	content.anchor_bottom = 0.82
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	intro_layer.add_child(content)
	var eyebrow := Label.new()
	eyebrow.text = "LAHORE • PAKISTAN"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 17)
	eyebrow.add_theme_color_override("font_color", Color(0.45, 0.82, 1.0))
	content.add_child(eyebrow)
	intro_title = Label.new()
	intro_title.text = "PATANG WARS"
	intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_title.add_theme_font_size_override("font_size", 54)
	intro_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	content.add_child(intro_title)
	intro_subtitle = Label.new()
	intro_subtitle.text = "OWN THE SKY. RULE THE ROOFTOPS."
	intro_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_subtitle.add_theme_font_size_override("font_size", 18)
	intro_subtitle.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	content.add_child(intro_subtitle)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 22
	content.add_child(spacer)
	var start := Button.new()
	start.text = "  START FLIGHT  "
	start.custom_minimum_size = Vector2(260, 64)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.add_theme_font_size_override("font_size", 22)
	content.add_child(start)
	start.pressed.connect(_start_game)
	intro_hint = Label.new()
	intro_hint.text = "CINEMATIC ROOFTOP EDITION"
	intro_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_hint.add_theme_font_size_override("font_size", 12)
	intro_hint.add_theme_color_override("font_color", Color(0.55, 0.68, 0.78))
	content.add_child(intro_hint)
	intro_title.modulate.a = 0.0
	intro_subtitle.modulate.a = 0.0
	intro_hint.modulate.a = 0.0
	var camera := camera_fp
	camera.position = Vector3(0, 13.0, 22.0)
	camera.rotation = Vector3(deg_to_rad(-22.0), 0.0, 0.0)
	var intro_tween := create_tween()
	intro_tween.set_parallel(true)
	intro_tween.tween_property(camera, "position", Vector3(0, 5.2, 13.5), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_tween.tween_property(camera, "rotation", Vector3(deg_to_rad(-10.0), 0.0, 0.0), 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro_tween.tween_property(intro_title, "modulate:a", 1.0, 1.2).set_delay(0.45)
	intro_tween.tween_property(intro_subtitle, "modulate:a", 1.0, 1.1).set_delay(1.25)
	intro_tween.tween_property(intro_hint, "modulate:a", 1.0, 1.0).set_delay(1.8)

func _start_game() -> void:
	if game_started:
		return
	game_started = true
	if is_instance_valid(intro_layer):
		var fade := create_tween()
		fade.tween_property(intro_layer, "modulate:a", 0.0, 0.55)
		fade.tween_callback(intro_layer.queue_free)
	camera_fp.position = Vector3(0, 2.2, 5.5)
	camera_fp.rotation = Vector3(pitch, yaw, 0.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if not game_started:
		return
	if paused_game:
		return
	match_time += delta
	if not practice_mode and not round_over and match_time >= 180.0:
		round_over = true
		combat_status = "TIME UP — ROUND LOST"
		_show_result(false)
	var wind_scale: float = [0.45, 1.0, 1.65][wind_level]
	wind = (0.35 + sin(match_time * 0.55) * 0.2) * wind_scale
	_update_world_lighting()
	_simulate_flight(delta)
	_animate_first_person_rig(delta)
	_update_dor_line()
	if multiplayer.multiplayer_peer == null:
		if not practice_mode:
			_simulate_combat(delta)
	else:
		_process_online_duel()
	_process_voice(delta)
	_process_network_state(delta)
	_update_remote_kites(delta)
	if hud:
		hud.text = "WIND %d km/h  •  %s  •  XP %d  •  🪙 %d" % [int(abs(wind) * 28.0 + 8.0), combat_status, profile_xp, profile_coins]
		if cut_bar:
			cut_bar.value = cut_progress * 100.0
		if rival_bar:
			rival_bar.value = enemy_progress * 100.0
		if player_level_label:
			player_level_label.text = "🏆  LEVEL %02d" % (1 + int(profile_xp / 250))
		if time_label:
			var remaining := maxi(0, 180 - int(match_time))
			time_label.text = "%d:%02d" % [remaining / 60, remaining % 60]

func _simulate_flight(delta: float) -> void:
	if not is_instance_valid(kite):
		return
	# Gusting wind and damped aerodynamic response make the kite feel less linear.
	var gust := sin(match_time * 2.1) * 0.18 + sin(match_time * 4.7 + 1.2) * 0.07
	var crosswind := sin(match_time * 0.7) * wind * 1.1 + gust
	var wind_force := Vector3(crosswind, 0.12 + sin(match_time * 1.3) * 0.16 + gust * 0.22, -0.22)
	var steering_force := Vector3(steer_input.x * 4.2, steer_input.y * 3.2, 0.0)
	var airspeed := kite_velocity.length()
	var lift_strength := 0.8 + abs(wind) * 1.1 + (1.25 if pulling else 0.0) + maxf(kite_velocity.z * -0.08, -0.25)
	var lift: Vector3 = Vector3.UP * lift_strength
	var tether := (kite_home - kite.position) * (0.42 + airspeed * 0.025)
	var aerodynamic_drag := kite_velocity * (0.58 + airspeed * 0.055)
	var acceleration: Vector3 = wind_force + steering_force + lift + tether - aerodynamic_drag
	kite_velocity += acceleration * delta
	kite_velocity = kite_velocity.limit_length(5.8)
	kite.position += kite_velocity * delta
	kite.position.y = clampf(kite.position.y, 2.8, 10.5)
	kite.position.x = clampf(kite.position.x, -9.0, 9.0)
	kite.position.z = clampf(kite.position.z, -13.0, -3.5)
	flight_speed = kite_velocity.length() / 5.8
	var bank := clampf(-kite_velocity.x * 0.13 - steer_input.x * 0.12, -0.48, 0.48)
	var pitch_angle := clampf(-0.12 + kite_velocity.y * 0.055 - steer_input.y * 0.08, -0.42, 0.36)
	kite.rotation = Vector3(pitch_angle, yaw * 0.18 + kite_velocity.x * 0.08, bank + cos(match_time * 2.0) * 0.035)
	var tail := kite.get_node_or_null("Tail")
	if tail:
		tail.rotation.z = sin(match_time * 5.2) * 0.12 + kite_velocity.x * 0.045 + gust * 0.12
		tail.rotation.x = cos(match_time * 3.7) * 0.07 + kite_velocity.y * 0.018
	if active_camera == 1 and camera_tp:
		camera_tp.position = camera_tp.position.lerp(Vector3(kite.position.x * 0.22, 7.5 + kite.position.y * 0.12, 13.0), delta * 2.0)
		camera_tp.look_at(kite.position + Vector3(0, 0.2, -1.0))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_steer(event.relative)
	elif event is InputEventScreenDrag:
		_steer(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_C:
		_switch_camera()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _steer(relative: Vector2) -> void:
	yaw -= relative.x * 0.003 * flight_sensitivity
	pitch = clampf(pitch - relative.y * 0.002 * flight_sensitivity, -0.55, 0.45)
	steer_input.x = clampf(-relative.x * 0.012 * flight_sensitivity, -1.0, 1.0)
	steer_input.y = clampf(-relative.y * 0.012 * flight_sensitivity, -1.0, 1.0)
	if camera_fp:
		camera_fp.rotation = Vector3(pitch, yaw, 0.0)


func _build_opponent() -> void:
	opponent = _make_diamond_kite(Color(0.06, 0.88, 0.52), Color(0.04, 0.52, 0.95), Color(0.98, 0.79, 0.12), Color(0.05, 0.72, 0.72))
	opponent.position = Vector3(4.0, 5.8, -9.0)
	add_child(opponent)

func _simulate_combat(delta: float) -> void:
	if not is_instance_valid(opponent) or round_over:
		return
	var difficulty := 1.0 + float(tournament_round - 1) * 0.22
	var rival_target := kite_home + Vector3(sin(match_time * (0.72 + difficulty * 0.12)) * (3.2 + difficulty) , 1.1 + sin(match_time * 1.1 * difficulty) * 1.0, -2.0 + cos(match_time * 0.5) * 2.0)
	opponent.position = opponent.position.lerp(rival_target, delta * (0.8 + float(tournament_round - 1) * 0.18))
	opponent.rotation = Vector3(sin(match_time) * 0.12, cos(match_time * 0.7) * 0.3, sin(match_time * 1.4) * 0.12)
	var rival_tail := opponent.get_node_or_null("Tail")
	if rival_tail:
		rival_tail.rotation.z = sin(match_time * 4.8 + 1.2) * 0.15
	var distance := kite.global_position.distance_to(opponent.global_position)
	if distance < 2.2 and cutting:
		cut_progress = minf(cut_progress + delta * (0.42 - float(tournament_round - 1) * 0.035), 1.0)
		combat_status = "STRING CLASH! KEEP CLOSE"
	elif distance < 2.8:
		cut_progress = maxf(cut_progress - delta * 0.08, 0.0)
		combat_status = "RIVAL NEAR — PRESS CUT"
	else:
		cut_progress = maxf(cut_progress - delta * 0.04, 0.0)
		combat_status = "CHASE THE RIVAL"
	if distance < 2.0 and not cutting:
		enemy_progress = minf(enemy_progress + delta * 0.16, 1.0)
	else:
		enemy_progress = maxf(enemy_progress - delta * 0.035, 0.0)
	if cut_progress >= 1.0:
		tournament_wins += 1
		profile_coins += 25
		profile_xp += 40
		_save_profile()
		if tournament_round >= rival_total:
			round_over = true
			combat_status = "CHAMPION! TOURNAMENT WON"
			_show_result(true)
		else:
			tournament_round += 1
			cut_progress = 0.0
			enemy_progress = 0.0
			opponent.position = Vector3(-4.0 if tournament_round % 2 == 0 else 4.0, 6.0, -10.0)
			combat_status = "ROUND CLEARED! NEXT RIVAL"
	elif enemy_progress >= 1.0:
		round_over = true
		combat_status = "DEFEAT — TOURNAMENT OVER"
		_show_result(false)

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_material = sky_mat
	sky_mat.sky_top_color = Color(0.055, 0.16, 0.34)
	sky_mat.sky_horizon_color = Color(0.78, 0.67, 0.56)
	sky_mat.ground_bottom_color = Color(0.12, 0.13, 0.17)
	sky_mat.ground_horizon_color = Color(0.45, 0.39, 0.34)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	world.sky = sky
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.72, 0.73, 0.78)
	world.ambient_light_energy = 0.72
	world.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.fog_enabled = true
	world.fog_light_color = Color(0.69, 0.65, 0.61)
	world.fog_density = 0.006
	env.environment = world
	world_environment = env
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)
	_add_box(Vector3(0, -0.72, 0), Vector3(38, 1.15, 38), Color(0.43, 0.34, 0.29))
	_add_visual_box(Vector3(0, -0.08, 0), Vector3(37.5, 0.18, 37.5), Color(0.72, 0.57, 0.43))
	for side in range(4):
		var rail := _add_visual_box(Vector3.ZERO, Vector3.ONE, Color(0.79, 0.66, 0.53))
		match side:
			0:
				rail.position = Vector3(0, 0.62, -18.1)
				rail.scale = Vector3(37.5, 1.35, 0.55)
			1:
				rail.position = Vector3(0, 0.62, 18.1)
				rail.scale = Vector3(37.5, 1.35, 0.55)
			2:
				rail.position = Vector3(-18.1, 0.62, 0)
				rail.scale = Vector3(0.55, 1.35, 37.5)
			3:
				rail.position = Vector3(18.1, 0.62, 0)
				rail.scale = Vector3(0.55, 1.35, 37.5)
	for i in range(-8, 9):
		_add_visual_box(Vector3(float(i) * 2.1, 0.025, 0), Vector3(0.035, 0.025, 35.0), Color(0.58, 0.43, 0.34))
		_add_visual_box(Vector3(0, 0.026, float(i) * 2.1), Vector3(35.0, 0.025, 0.035), Color(0.58, 0.43, 0.34))
	_add_box(Vector3(-10.8, 2.0, -10.5), Vector3(6.0, 4.2, 5.0), Color(0.68, 0.55, 0.48))
	_add_visual_box(Vector3(-10.8, 4.15, -10.5), Vector3(6.25, 0.22, 5.25), Color(0.48, 0.37, 0.32))
	_add_visual_box(Vector3(-10.8, 2.2, -7.94), Vector3(1.4, 2.4, 0.06), Color(0.20, 0.23, 0.25))
	for x in range(-3, 4):
		for z in range(-4, 3):
			if abs(x) <= 1 and z >= -1 and z <= 1:
				continue
			var seed := abs(x * 17 + z * 31)
			var h := 5.0 + float(seed % 5) * 1.25
			var w := 5.2 + float(seed % 3) * 0.7
			var d := 5.0 + float((seed + 1) % 3) * 0.65
			var center := Vector3(float(x) * 10.2, h * 0.5 - 0.25, float(z) * 10.0 - 25.0)
			var plaster := [Color(0.66, 0.48, 0.39), Color(0.75, 0.61, 0.49), Color(0.57, 0.48, 0.43), Color(0.79, 0.68, 0.56)][seed % 4]
			_add_textured_building(center, Vector3(w, h, d), plaster)
			_add_rooftop_life(center, h, w, d, seed)
			_add_visual_box(center + Vector3(0, h * 0.5 + 0.12, 0), Vector3(w + 0.25, 0.24, d + 0.25), plaster.darkened(0.2))
			for floor in range(maxi(1, int(h / 2.7))):
				for col in range(2):
					var wx := center.x + (float(col) - 0.5) * (w * 0.48)
					var wy := 0.9 + float(floor) * 2.45
					for face in [-1.0, 1.0]:
						var wz := center.z + face * (d * 0.5 + 0.035)
						_add_visual_box(Vector3(wx, wy, wz), Vector3(0.82, 1.25, 0.08), Color(0.18, 0.25, 0.29))
						_add_visual_box(Vector3(wx, wy, wz + face * 0.055), Vector3(0.94, 0.09, 0.12), Color(0.84, 0.72, 0.57))
						_add_visual_box(Vector3(wx, wy, wz + face * 0.055), Vector3(0.09, 1.34, 0.12), Color(0.84, 0.72, 0.57))
			if seed % 3 == 0:
				_add_water_tank(Vector3(center.x + 0.7, h + 1.0, center.z - 0.5))
			elif seed % 3 == 1:
				_add_visual_box(Vector3(center.x - 0.7, h + 0.75, center.z), Vector3(1.7, 1.4, 1.7), Color(0.72, 0.57, 0.43))
			if seed % 4 == 0:
				_add_antenna(Vector3(center.x, h + 0.35, center.z))
	for i in range(12):
		var x := -65.0 + float(i) * 11.5
		var height := 13.0 + float((i * 7) % 10)
		_add_visual_box(Vector3(x, height * 0.5 - 1.0, -83.0), Vector3(8.0, height, 5.0), Color(0.42, 0.43, 0.46))
	for i in range(7):
		var cloud := MeshInstance3D.new()
		var cloud_mesh := SphereMesh.new()
		cloud_mesh.radius = 3.0 + float(i % 3)
		cloud_mesh.height = 1.5
		cloud.mesh = cloud_mesh
		cloud.position = Vector3(-35.0 + float(i) * 12.0, 23.0 + float(i % 2) * 4.0, -55.0)
		var cloud_mat := StandardMaterial3D.new()
		cloud_mat.albedo_color = Color(0.88, 0.88, 0.86, 0.72)
		cloud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cloud_mat.roughness = 1.0
		cloud.material_override = cloud_mat
		add_child(cloud)

func _add_visual_box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	mesh.material_override = material
	add_child(mesh)
	return mesh

func _add_textured_building(pos: Vector3, size: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 plaster_tint : source_color = vec4(0.65, 0.48, 0.38, 1.0);
varying vec3 local_position;
void vertex() {
	local_position = VERTEX;
}
void fragment() {
	vec2 cell = fract(UV * vec2(4.0, 6.0));
	float wall = 1.0 - step(0.55, abs(NORMAL.y));
	float inside_window = step(0.17, cell.x) * (1.0 - step(0.83, cell.x)) * step(0.16, cell.y) * (1.0 - step(0.84, cell.y));
	float window_mask = inside_window * wall;
	float grain = fract(sin(dot(floor(UV * vec2(95.0, 145.0)), vec2(12.9898, 78.233))) * 43758.5453);
	float stain = sin(UV.y * 31.0 + UV.x * 13.0) * 0.035;
	vec3 plaster = plaster_tint.rgb * (0.82 + grain * 0.16 + stain);
	vec3 glass = mix(vec3(0.035, 0.075, 0.095), vec3(0.17, 0.22, 0.24), grain);
	float frame = inside_window * wall * (1.0 - step(0.24, cell.x) * (1.0 - step(0.76, cell.x)) * step(0.23, cell.y) * (1.0 - step(0.77, cell.y)));
	ALBEDO = mix(plaster, glass, window_mask);
	ALBEDO = mix(ALBEDO, plaster * 0.62, frame * 0.5);
	ROUGHNESS = mix(0.94, 0.34, window_mask);
	METALLIC = window_mask * 0.12;
	AO = 0.88 + grain * 0.12;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("plaster_tint", tint)
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _add_water_tank(pos: Vector3) -> void:
	var tank := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = 1.8
	tank.mesh = cylinder
	tank.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.34, 0.37)
	mat.metallic = 0.25
	mat.roughness = 0.5
	tank.material_override = mat
	add_child(tank)
	_add_visual_box(pos + Vector3(0, 0.95, 0), Vector3(2.0, 0.12, 2.0), Color(0.22, 0.27, 0.30))

func _add_antenna(pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.035
	cylinder.bottom_radius = 0.055
	cylinder.height = 3.0
	pole.mesh = cylinder
	pole.position = pos + Vector3(0, 1.5, 0)
	pole.material_override = _mat(Color(0.22, 0.23, 0.24))
	add_child(pole)
	_add_visual_box(pos + Vector3(0, 2.7, 0), Vector3(1.4, 0.06, 0.06), Color(0.18, 0.19, 0.2))

func _add_rooftop_life(center: Vector3, height: float, width: float, depth: float, seed: int) -> void:
	var roof_y := center.y + height * 0.5 + 0.16
	# Small rooftop utility room with a weathered concrete cap.
	var room_size := Vector3(1.7, 1.45, 1.5)
	var room_pos := Vector3(center.x - width * 0.23, roof_y + 0.72, center.z - depth * 0.20)
	_add_visual_box(room_pos, room_size, Color(0.66, 0.53, 0.43))
	_add_visual_box(room_pos + Vector3(0, 0.76, 0), Vector3(1.85, 0.12, 1.65), Color(0.43, 0.35, 0.30))
	_add_visual_box(room_pos + Vector3(0, -0.05, 0.77), Vector3(0.52, 0.92, 0.035), Color(0.20, 0.25, 0.28))
	# Air-conditioning condenser with visible grille slats.
	var ac_pos := Vector3(center.x + width * 0.25, roof_y + 0.38, center.z + depth * 0.24)
	_add_visual_box(ac_pos, Vector3(1.05, 0.72, 0.62), Color(0.72, 0.73, 0.69))
	for slat in range(5):
		_add_visual_box(ac_pos + Vector3(0, -0.25 + float(slat) * 0.12, 0.33), Vector3(0.72, 0.035, 0.025), Color(0.24, 0.29, 0.31))
	# Tilted solar panels on metal stands.
	if seed % 2 == 0:
		var solar := _add_visual_box(Vector3(center.x + width * 0.22, roof_y + 0.78, center.z - depth * 0.27), Vector3(1.65, 0.08, 1.05), Color(0.035, 0.11, 0.20))
		solar.rotation.x = deg_to_rad(-18.0)
		solar.rotation.y = deg_to_rad(float(seed % 4) * 9.0)
		for line in range(3):
			var grid_line := _add_visual_box(solar.position + Vector3(-0.52 + float(line) * 0.52, 0.055, 0), Vector3(0.025, 0.018, 0.92), Color(0.34, 0.63, 0.76))
			grid_line.rotation = solar.rotation
	# Satellite dish and a thin support mast.
	if seed % 3 == 0:
		var mast := MeshInstance3D.new()
		var mast_mesh := CylinderMesh.new()
		mast_mesh.top_radius = 0.025
		mast_mesh.bottom_radius = 0.035
		mast_mesh.height = 1.0
		mast.mesh = mast_mesh
		mast.position = Vector3(center.x - width * 0.28, roof_y + 0.5, center.z + depth * 0.27)
		mast.material_override = _mat(Color(0.34, 0.37, 0.38))
		add_child(mast)
		var dish := MeshInstance3D.new()
		var dish_mesh := SphereMesh.new()
		dish_mesh.radius = 0.62
		dish_mesh.height = 0.18
		dish.mesh = dish_mesh
		dish.position = mast.position + Vector3(0, 0.55, 0)
		dish.rotation_degrees = Vector3(-35, 0, 0)
		dish.material_override = _mat(Color(0.67, 0.69, 0.68))
		add_child(dish)
	# Clothesline and fabric sheets add lived-in rooftop character.
	if seed % 4 == 1:
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.025
			pole_mesh.bottom_radius = 0.04
			pole_mesh.height = 1.8
			pole.mesh = pole_mesh
			pole.position = Vector3(center.x + side * 1.45, roof_y + 0.9, center.z - 0.4)
			pole.material_override = _mat(Color(0.27, 0.25, 0.22))
			add_child(pole)
		_add_visual_box(Vector3(center.x, roof_y + 1.35, center.z - 0.4), Vector3(2.9, 0.025, 0.025), Color(0.24, 0.22, 0.20))
		for cloth in range(3):
			var fabric := _add_visual_box(Vector3(center.x - 0.75 + float(cloth) * 0.72, roof_y + 0.85, center.z - 0.4), Vector3(0.58, 0.95, 0.045), [Color(0.62, 0.22, 0.18), Color(0.20, 0.39, 0.55), Color(0.78, 0.67, 0.48)][cloth])
			fabric.rotation.z = sin(float(cloth) * 1.3) * 0.08

func _add_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_kite() -> void:
	kite = _make_diamond_kite(Color(0.95, 0.10, 0.16), Color(0.98, 0.68, 0.12), Color(0.08, 0.72, 0.92), Color(0.95, 0.86, 0.65))
	kite.position = kite_home
	add_child(kite)
	dor_mesh = ImmediateMesh.new()
	dor_line = MeshInstance3D.new()
	dor_line.mesh = dor_mesh
	var dor_material := StandardMaterial3D.new()
	dor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dor_material.albedo_color = Color(0.96, 0.84, 0.61)
	dor_material.no_depth_test = true
	dor_line.material_override = dor_material
	add_child(dor_line)

func _make_diamond_kite(top_color: Color, right_color: Color, bottom_color: Color, left_color: Color) -> Node3D:
	var model := Node3D.new()
	var points := [Vector3(0, 1.65, 0), Vector3(1.08, 0, 0), Vector3(0, -1.65, 0), Vector3(-1.08, 0, 0)]
	var colors := [top_color, right_color, bottom_color, left_color]
	# Slightly cambered fabric panels, each with its own UVs and color.
	for i in range(4):
		var p0: Vector3 = points[i]
		var p1: Vector3 = points[(i + 1) % 4]
		var center := Vector3(0, 0, -0.20)
		var vertices := PackedVector3Array([p0, p1, center])
		var indices := PackedInt32Array([0, 1, 2])
		var uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1)])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_INDEX] = indices
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		var panel_mesh := ArrayMesh.new()
		panel_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var panel := MeshInstance3D.new()
		panel.mesh = panel_mesh
		var fabric_shader := Shader.new()
		fabric_shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec4 fabric_color : source_color = vec4(0.8, 0.2, 0.2, 1.0);
uniform float panel_id = 0.0;
void fragment() {
	vec2 uv = UV;
	float weave_a = sin(uv.x * 210.0) * 0.025;
	float weave_b = sin(uv.y * 260.0) * 0.022;
	float grain = sin(uv.x * 31.0 + uv.y * 19.0) * 0.045;
	float edge = smoothstep(0.0, 0.08, uv.x) * smoothstep(0.0, 0.08, 1.0 - uv.x);
	float center_glow = 1.0 - smoothstep(0.0, 0.8, distance(uv, vec2(0.5, 0.48)));
	vec3 base = fabric_color.rgb * (0.91 + weave_a + weave_b + grain);
	vec3 accent = mix(vec3(0.95, 0.83, 0.55), vec3(0.94, 0.96, 1.0), panel_id);
	float stripe = 1.0 - smoothstep(0.035, 0.055, abs(uv.x - 0.5));
	float motif = smoothstep(0.42, 0.48, abs(sin(uv.x * 18.0 + panel_id) * cos(uv.y * 12.0)));
	base = mix(base, accent * fabric_color.rgb * 0.72, stripe * 0.22);
	base += accent * center_glow * motif * 0.045;
	ALBEDO = base * (0.88 + edge * 0.12);
	ROUGHNESS = 0.78;
	SPECULAR = 0.22;
}
"""
		var fabric := ShaderMaterial.new()
		fabric.shader = fabric_shader
		fabric.set_shader_parameter("fabric_color", colors[i])
		fabric.set_shader_parameter("panel_id", float(i) / 4.0)
		panel.material_override = fabric
		model.add_child(panel)
	# Bamboo perimeter and central spars.
	for i in range(4):
		var rod := MeshInstance3D.new()
		var beam := CylinderMesh.new()
		beam.top_radius = 0.026
		beam.bottom_radius = 0.035
		beam.height = points[i].distance_to(points[(i + 1) % 4])
		rod.mesh = beam
		rod.position = (points[i] + points[(i + 1) % 4]) * 0.5
		var edge := points[(i + 1) % 4] - points[i]
		rod.rotation.z = atan2(-edge.x, edge.y)
		rod.material_override = _mat(Color(0.36, 0.23, 0.12))
		model.add_child(rod)
	var spine := MeshInstance3D.new()
	var spine_mesh := CylinderMesh.new()
	spine_mesh.top_radius = 0.027
	spine_mesh.bottom_radius = 0.035
	spine_mesh.height = 3.3
	spine.mesh = spine_mesh
	spine.material_override = _mat(Color(0.34, 0.22, 0.12))
	model.add_child(spine)
	var cross := MeshInstance3D.new()
	var cross_mesh := CylinderMesh.new()
	cross_mesh.top_radius = 0.024
	cross_mesh.bottom_radius = 0.03
	cross_mesh.height = 2.12
	cross.mesh = cross_mesh
	cross.rotation.z = PI * 0.5
	cross.material_override = _mat(Color(0.34, 0.22, 0.12))
	model.add_child(cross)
	var tie := MeshInstance3D.new()
	var tie_mesh := SphereMesh.new()
	tie_mesh.radius = 0.075
	tie_mesh.height = 0.12
	tie.mesh = tie_mesh
	tie.material_override = _mat(Color(0.93, 0.82, 0.53))
	model.add_child(tie)
	# Cloth tail with alternating fabric ribbons.
	var tail_root := Node3D.new()
	tail_root.name = "Tail"
	tail_root.position = Vector3(0, -1.55, 0.05)
	model.add_child(tail_root)
	for i in range(10):
		var ribbon := MeshInstance3D.new()
		var ribbon_mesh := BoxMesh.new()
		ribbon_mesh.size = Vector3(0.22, 0.34, 0.045)
		ribbon.mesh = ribbon_mesh
		ribbon.position = Vector3(sin(float(i) * 0.8) * 0.18, -0.22 - float(i) * 0.32, sin(float(i) * 0.9) * 0.12)
		ribbon.rotation.z = sin(float(i) * 0.7) * 0.32
		var ribbon_mat := StandardMaterial3D.new()
		ribbon_mat.albedo_color = colors[i % 4].lightened(0.12)
		ribbon_mat.roughness = 0.82
		ribbon.material_override = ribbon_mat
		tail_root.add_child(ribbon)
	return model

func _update_dor_line() -> void:
	if dor_mesh == null or not is_instance_valid(kite):
		return
	dor_mesh.clear_surfaces()
	dor_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var start := kite.global_position
	var finish := kite_home
	for i in range(12):
		var t0 := float(i) / 12.0
		var t1 := float(i + 1) / 12.0
		var p0 := start.lerp(finish, t0)
		var p1 := start.lerp(finish, t1)
		var sag0 := sin(t0 * PI) * (0.10 + abs(wind) * 0.18)
		var sag1 := sin(t1 * PI) * (0.10 + abs(wind) * 0.18)
		p0.x += sin(match_time * 2.1 + t0 * 4.0) * sag0
		p1.x += sin(match_time * 2.1 + t1 * 4.0) * sag1
		p0.y -= sag0 * 0.35
		p1.y -= sag1 * 0.35
		dor_mesh.surface_add_vertex(p0)
		dor_mesh.surface_add_vertex(p1)
	dor_mesh.surface_end()

func _build_cameras() -> void:
	camera_fp = Camera3D.new()
	camera_fp.position = Vector3(0, 2.2, 5.5)
	camera_fp.rotation.x = -0.12
	camera_fp.current = true
	add_child(camera_fp)
	camera_tp = Camera3D.new()
	camera_tp.position = Vector3(0, 7.5, 13.0)
	add_child(camera_tp)
	camera_tp.look_at(Vector3(0, 3.5, -7))

func _switch_camera() -> void:
	active_camera = 1 - active_camera
	camera_fp.current = active_camera == 0
	camera_tp.current = active_camera == 1


func _build_first_person_rig() -> void:
	first_person_rig = Node3D.new()
	first_person_rig.name = "FirstPersonHandsAndCharkhi"
	camera_fp.add_child(first_person_rig)
	var sleeve_mat := _mat(Color(0.12, 0.20, 0.31))
	var skin_mat := _mat(Color(0.48, 0.29, 0.19))
	var cuff_mat := _mat(Color(0.76, 0.67, 0.48))
	for side in [-1.0, 1.0]:
		var sleeve := MeshInstance3D.new()
		var sleeve_mesh := CylinderMesh.new()
		sleeve_mesh.top_radius = 0.12
		sleeve_mesh.bottom_radius = 0.19
		sleeve_mesh.height = 0.68
		sleeve.mesh = sleeve_mesh
		sleeve.position = Vector3(side * 0.55, -0.63, -1.05)
		sleeve.rotation.z = side * deg_to_rad(58.0)
		sleeve.material_override = sleeve_mat
		first_person_rig.add_child(sleeve)
		var hand := MeshInstance3D.new()
		var hand_mesh := SphereMesh.new()
		hand_mesh.radius = 0.145
		hand_mesh.height = 0.22
		hand.mesh = hand_mesh
		hand.position = sleeve.position + Vector3(-side * 0.28, 0.40, -0.08)
		hand.scale = Vector3(1.0, 0.72, 0.78)
		hand.material_override = skin_mat
		first_person_rig.add_child(hand)
		var cuff := MeshInstance3D.new()
		var cuff_mesh := CylinderMesh.new()
		cuff_mesh.top_radius = 0.13
		cuff_mesh.bottom_radius = 0.13
		cuff_mesh.height = 0.12
		cuff.mesh = cuff_mesh
		cuff.position = sleeve.position + Vector3(-side * 0.15, 0.23, -0.015)
		cuff.rotation.z = sleeve.rotation.z
		cuff.material_override = cuff_mat
		first_person_rig.add_child(cuff)
	spool_root = Node3D.new()
	spool_root.position = Vector3(0.48, -0.48, -1.28)
	spool_root.rotation = Vector3(deg_to_rad(18.0), deg_to_rad(-18.0), deg_to_rad(-18.0))
	first_person_rig.add_child(spool_root)
	var spool := MeshInstance3D.new()
	var spool_mesh := CylinderMesh.new()
	spool_mesh.top_radius = 0.28
	spool_mesh.bottom_radius = 0.28
	spool_mesh.height = 0.34
	spool.mesh = spool_mesh
	spool.rotation.x = deg_to_rad(90.0)
	spool.material_override = _mat(Color(0.43, 0.25, 0.12))
	spool_root.add_child(spool)
	for side in [-1.0, 1.0]:
		var flange := MeshInstance3D.new()
		var flange_mesh := CylinderMesh.new()
		flange_mesh.top_radius = 0.39
		flange_mesh.bottom_radius = 0.39
		flange_mesh.height = 0.055
		flange.mesh = flange_mesh
		flange.rotation.x = deg_to_rad(90.0)
		flange.position.z = side * 0.19
		flange.material_override = _mat(Color(0.62, 0.39, 0.20))
		spool_root.add_child(flange)
	for turn in range(13):
		var thread := MeshInstance3D.new()
		var thread_mesh := TorusMesh.new()
		thread_mesh.inner_radius = 0.265
		thread_mesh.outer_radius = 0.275
		thread.mesh = thread_mesh
		thread.position.z = -0.15 + float(turn) * 0.025
		thread.rotation.x = deg_to_rad(90.0)
		thread.material_override = _mat(Color(0.86, 0.79, 0.62))
		spool_root.add_child(thread)

func _animate_first_person_rig(delta: float) -> void:
	if not is_instance_valid(first_person_rig):
		return
	var bob := sin(match_time * 2.4) * 0.018
	first_person_rig.position = Vector3(0.0, bob, 0.0)
	if is_instance_valid(spool_root):
		var reel_rate := 1.2 if pulling else 0.35
		spool_root.rotation.z = deg_to_rad(-18.0) + sin(match_time * reel_rate) * 0.035
		spool_root.rotation.x = deg_to_rad(18.0) + (0.08 if pulling else 0.0) + sin(match_time * 1.7) * 0.018

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)
	# Compact premium battle HUD, designed for portrait phones.
	var top := PanelContainer.new()
	top.anchor_left = 0.035
	top.anchor_top = 0.035
	top.anchor_right = 0.965
	top.anchor_bottom = 0.19
	top.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.075, 0.15, 0.88), Color(0.25, 0.62, 0.92, 0.9)))
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	top.add_child(row)
	var player := VBoxContainer.new()
	player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(player)
	var player_name := Label.new()
	player_name.text = "🇵🇰  SHADOW"
	player_name.add_theme_font_size_override("font_size", 17)
	player.add_child(player_name)
	var player_level := Label.new()
	player_level.text = "🏆  LEVEL 01"
	player_level.add_theme_font_size_override("font_size", 13)
	player.add_child(player_level)
	player_level_label = player_level
	var timer_box := PanelContainer.new()
	timer_box.custom_minimum_size = Vector2(94, 0)
	timer_box.add_theme_stylebox_override("panel", _hud_style(Color(0.02, 0.11, 0.20, 0.95), Color(0.85, 0.63, 0.22, 1.0)))
	row.add_child(timer_box)
	var timer_stack := VBoxContainer.new()
	timer_stack.add_theme_constant_override("separation", 0)
	timer_box.add_child(timer_stack)
	var timer_title := Label.new()
	timer_title.text = "TIME"
	timer_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_title.add_theme_font_size_override("font_size", 11)
	timer_stack.add_child(timer_title)
	time_label = Label.new()
	time_label.text = "03:00"
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", 25)
	time_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.26))
	timer_stack.add_child(time_label)
	var rival := VBoxContainer.new()
	rival.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(rival)
	var rival_name := Label.new()
	rival_name.text = "SKY MASTER"
	rival_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_name.add_theme_font_size_override("font_size", 16)
	rival.add_child(rival_name)
	var rival_level := Label.new()
	rival_level.text = "LEVEL 08  🏆"
	rival_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rival_level.add_theme_font_size_override("font_size", 13)
	rival.add_child(rival_level)
	hud = Label.new()
	hud.anchor_left = 0.10
	hud.anchor_top = 0.205
	hud.anchor_right = 0.90
	hud.anchor_bottom = 0.255
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hud.add_theme_font_size_override("font_size", 13)
	hud.add_theme_color_override("font_color", Color(1.0, 0.93, 0.68))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(hud)
	cut_bar = ProgressBar.new()
	cut_bar.show_percentage = false
	cut_bar.min_value = 0
	cut_bar.max_value = 100
	cut_bar.anchor_left = 0.23
	cut_bar.anchor_top = 0.245
	cut_bar.anchor_right = 0.76
	cut_bar.anchor_bottom = 0.255
	cut_bar.add_theme_stylebox_override("background", _hud_style(Color(0.07, 0.11, 0.17, 0.9), Color(0.35, 0.42, 0.52, 0.8)))
	cut_bar.add_theme_stylebox_override("fill", _hud_style(Color(0.12, 0.82, 0.53, 1.0), Color(0.35, 1.0, 0.72, 1.0)))
	root.add_child(cut_bar)
	rival_bar = ProgressBar.new()
	rival_bar.show_percentage = false
	rival_bar.min_value = 0
	rival_bar.max_value = 100
	rival_bar.anchor_left = 0.23
	rival_bar.anchor_top = 0.258
	rival_bar.anchor_right = 0.76
	rival_bar.anchor_bottom = 0.268
	rival_bar.add_theme_stylebox_override("background", _hud_style(Color(0.07, 0.11, 0.17, 0.9), Color(0.35, 0.42, 0.52, 0.8)))
	rival_bar.add_theme_stylebox_override("fill", _hud_style(Color(0.82, 0.15, 0.19, 1.0), Color(1.0, 0.38, 0.38, 1.0)))
	root.add_child(rival_bar)
	var camera_button := Button.new()
	camera_button.text = "CAM"
	camera_button.anchor_left = 0.04
	camera_button.anchor_top = 0.215
	camera_button.anchor_right = 0.18
	camera_button.anchor_bottom = 0.265
	camera_button.add_theme_font_size_override("font_size", 12)
	root.add_child(camera_button)
	camera_button.pressed.connect(_switch_camera)
	var inventory_button := Button.new()
	inventory_button.text = "KITES"
	inventory_button.anchor_left = 0.82
	inventory_button.anchor_top = 0.215
	inventory_button.anchor_right = 0.96
	inventory_button.anchor_bottom = 0.265
	inventory_button.add_theme_font_size_override("font_size", 12)
	root.add_child(inventory_button)
	inventory_button.pressed.connect(_toggle_inventory)
	# Virtual analogue joystick.
	var joystick := PanelContainer.new()
	joystick.anchor_left = 0.045
	joystick.anchor_top = 0.775
	joystick.anchor_right = 0.32
	joystick.anchor_bottom = 0.965
	joystick.add_theme_stylebox_override("panel", _hud_style(Color(0.08, 0.15, 0.22, 0.48), Color(0.8, 0.88, 0.95, 0.65)))
	root.add_child(joystick)
	var stick_label := Label.new()
	stick_label.text = "◉"
	stick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stick_label.add_theme_font_size_override("font_size", 56)
	stick_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0, 0.8))
	joystick.add_child(stick_label)
	joystick.gui_input.connect(func(event: InputEvent):
		if event is InputEventScreenTouch:
			if event.pressed:
				_update_joystick(event.position, joystick.size)
			else:
				steer_input = Vector2.ZERO
		elif event is InputEventScreenDrag:
			_update_joystick(event.position, joystick.size)
		elif event is InputEventMouseButton:
			if event.pressed:
				_update_joystick(event.position, joystick.size)
			else:
				steer_input = Vector2.ZERO
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_update_joystick(event.position, joystick.size)
	)
	var action_row := HBoxContainer.new()
	action_row.anchor_left = 0.48
	action_row.anchor_top = 0.79
	action_row.anchor_right = 0.97
	action_row.anchor_bottom = 0.965
	action_row.add_theme_constant_override("separation", 12)
	root.add_child(action_row)
	var release := Button.new()
	release.text = "✂\nRELEASE"
	release.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	release.size_flags_vertical = Control.SIZE_EXPAND_FILL
	release.add_theme_font_size_override("font_size", 17)
	release.add_theme_color_override("font_color", Color(1.0, 0.92, 0.92))
	release.add_theme_stylebox_override("normal", _hud_style(Color(0.62, 0.055, 0.09, 0.96), Color(1.0, 0.38, 0.38, 1.0)))
	action_row.add_child(release)
	release.button_down.connect(func(): cutting = true)
	release.button_up.connect(func(): cutting = false)
	var pull := Button.new()
	pull.text = "↗\nPULL"
	pull.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pull.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pull.add_theme_font_size_override("font_size", 18)
	pull.add_theme_color_override("font_color", Color(0.92, 1.0, 0.92))
	pull.add_theme_stylebox_override("normal", _hud_style(Color(0.035, 0.42, 0.19, 0.96), Color(0.35, 1.0, 0.58, 1.0)))
	action_row.add_child(pull)
	pull.button_down.connect(func(): pulling = true)
	pull.button_up.connect(func(): pulling = false)
	var pause := Button.new()
	pause.text = "Ⅱ"
	pause.anchor_left = 0.87
	pause.anchor_top = 0.035
	pause.anchor_right = 0.96
	pause.anchor_bottom = 0.085
	root.add_child(pause)
	pause.pressed.connect(_toggle_pause)
	pause_panel = PanelContainer.new()
	pause_panel.anchor_left = 0.14
	pause_panel.anchor_top = 0.25
	pause_panel.anchor_right = 0.86
	pause_panel.anchor_bottom = 0.75
	pause_panel.visible = false
	pause_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.07, 0.14, 0.97), Color(0.3, 0.7, 1.0, 1.0)))
	root.add_child(pause_panel)
	var pause_layout := VBoxContainer.new()
	pause_layout.add_theme_constant_override("separation", 12)
	pause_panel.add_child(pause_layout)
	var pause_title := Label.new()
	pause_title.text = "GAME PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 24)
	pause_layout.add_child(pause_title)
	var resume := Button.new()
	resume.text = "RESUME FLIGHT"
	resume.custom_minimum_size = Vector2(0, 54)
	pause_layout.add_child(resume)
	resume.pressed.connect(_toggle_pause)
	var restart := Button.new()
	restart.text = "RESTART ROUND"
	restart.custom_minimum_size = Vector2(0, 54)
	pause_layout.add_child(restart)
	restart.pressed.connect(func():
		_restart_tournament()
		paused_game = false
		pause_panel.visible = false
	)

	var sensitivity_title := Label.new()
	sensitivity_title.text = "FLIGHT SENSITIVITY"
	sensitivity_title.add_theme_font_size_override("font_size", 13)
	pause_layout.add_child(sensitivity_title)
	var sensitivity_slider := HSlider.new()
	sensitivity_slider.min_value = 0.5
	sensitivity_slider.max_value = 2.0
	sensitivity_slider.step = 0.1
	sensitivity_slider.value = flight_sensitivity
	sensitivity_slider.custom_minimum_size = Vector2(0, 28)
	pause_layout.add_child(sensitivity_slider)
	sensitivity_slider.value_changed.connect(func(value: float):
		flight_sensitivity = value
		_save_profile()
	)
	var volume_title := Label.new()
	volume_title.text = "MASTER VOLUME"
	volume_title.add_theme_font_size_override("font_size", 13)
	pause_layout.add_child(volume_title)
	var volume_slider := HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = master_volume
	volume_slider.custom_minimum_size = Vector2(0, 28)
	pause_layout.add_child(volume_slider)
	volume_slider.value_changed.connect(func(value: float):
		master_volume = value
		var bus := AudioServer.get_bus_index("Master")
		if bus >= 0:
			AudioServer.set_bus_volume_linear(bus, master_volume)
		_save_profile()
	)

	_build_inventory_ui(root)
	_build_chat_ui(layer)
	_build_progression_ui(layer)
	_build_game_options(layer)
	_build_result_ui(root)

func _build_inventory_ui(root: Control) -> void:
	inventory_overlay = Control.new()
	inventory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_overlay.visible = false
	inventory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(inventory_overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.005, 0.015, 0.04, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inventory_overlay.add_child(shade)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.035
	panel.anchor_top = 0.055
	panel.anchor_right = 0.965
	panel.anchor_bottom = 0.94
	panel.add_theme_stylebox_override("panel", _hud_style(Color(0.035, 0.075, 0.15, 0.99), Color(0.25, 0.58, 0.83, 1.0)))
	inventory_overlay.add_child(panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	var title := Label.new()
	title.text = "🪁  KITE INVENTORY"
	title.add_theme_font_size_override("font_size", 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Button.new()
	close.text = "✕"
	close.custom_minimum_size = Vector2(48, 44)
	header.add_child(close)
	close.pressed.connect(_toggle_inventory)
	var wallet := HBoxContainer.new()
	layout.add_child(wallet)
	inventory_coins_label = Label.new()
	inventory_coins_label.add_theme_font_size_override("font_size", 14)
	inventory_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wallet.add_child(inventory_coins_label)
	inventory_count_label = Label.new()
	inventory_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inventory_count_label.add_theme_font_size_override("font_size", 14)
	wallet.add_child(inventory_count_label)
	var divider := HSeparator.new()
	layout.add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	for i in range(104):
		var index := i
		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 112)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size", 12)
		card.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
		card.add_theme_stylebox_override("normal", _hud_style(Color(0.09, 0.16, 0.27, 1.0), Color(0.28, 0.47, 0.65, 1.0)))
		card.add_theme_stylebox_override("pressed", _hud_style(Color(0.13, 0.25, 0.38, 1.0), Color(0.96, 0.72, 0.27, 1.0)))
		card.text = "🪁\nKITE %02d\nTIER %d" % [index + 1, int(index / 20) + 1]
		inventory_cards.append(card)
		grid.add_child(card)
		card.pressed.connect(_select_inventory_kite.bind(index))
	_refresh_inventory()

func _toggle_inventory() -> void:
	if not is_instance_valid(inventory_overlay):
		return
	inventory_overlay.visible = not inventory_overlay.visible
	if inventory_overlay.visible:
		_refresh_inventory()

func _refresh_inventory() -> void:
	if not is_instance_valid(inventory_count_label):
		return
	inventory_count_label.text = "%d / 104 UNLOCKED" % unlocked_kites.size()
	inventory_coins_label.text = "🪙  %d COINS" % profile_coins
	for i in range(inventory_cards.size()):
		var card := inventory_cards[i]
		var tier := int(i / 20) + 1
		var state := "EQUIPPED" if i == skin_index else ("UNLOCKED" if unlocked_kites.has(i) else "LOCK %d" % (50 + int(i / 14) * 35))
		card.text = "🪁\nKITE %02d\nTIER %d  •  %s" % [i + 1, tier, state]
		var tint := skin_colors[i]
		var fill := Color(0.09, 0.16, 0.27, 1.0).lerp(tint, 0.13)
		if i == skin_index:
			fill = fill.lerp(Color(0.78, 0.57, 0.18), 0.35)
		card.add_theme_stylebox_override("normal", _hud_style(fill, tint.lightened(0.2)))

func _select_inventory_kite(index: int) -> void:
	if index < 0 or index >= skin_colors.size():
		return
	if not unlocked_kites.has(index):
		var price := 50 + int(index / 14) * 35
		if profile_coins < price:
			combat_status = "NEED %d COINS TO UNLOCK KITE %02d" % [price, index + 1]
			return
		profile_coins -= price
		unlocked_kites.append(index)
	skin_index = index
	_apply_kite_skin()
	_save_profile()
	_refresh_inventory()
	combat_status = "KITE %02d EQUIPPED" % [index + 1]

func _hud_style(fill: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(16)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func _update_joystick(pos: Vector2, size: Vector2) -> void:
	var center := size * 0.5
	var half := maxf(minf(size.x, size.y) * 0.42, 1.0)
	steer_input = (Vector2((pos.x - center.x) / half, -(pos.y - center.y) / half) * flight_sensitivity).limit_length(1.0)


var chat_log: RichTextLabel
var chat_input: LineEdit
var chat_panel: PanelContainer
var network_status: Label
var address_input: LineEdit
var voice_button_ref: Button
var mic_player: AudioStreamPlayer
var voice_capture: AudioEffectCapture
var voice_output: AudioStreamPlayer
var voice_generator: AudioStreamGenerator
var voice_playback: AudioStreamGeneratorPlayback
var voice_enabled := false
var voice_accumulator := 0.0
const GAME_PORT := 24567

func _build_chat_ui(layer: CanvasLayer) -> void:
	var chat_toggle := Button.new()
	chat_toggle.text = "ONLINE"
	chat_toggle.anchor_left = 0.79
	chat_toggle.anchor_top = 0.275
	chat_toggle.anchor_right = 0.96
	chat_toggle.anchor_bottom = 0.325
	layer.add_child(chat_toggle)
	chat_panel = PanelContainer.new()
	chat_panel.anchor_left = 0.055
	chat_panel.anchor_top = 0.31
	chat_panel.anchor_right = 0.945
	chat_panel.anchor_bottom = 0.76
	chat_panel.visible = false
	chat_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.065, 0.13, 0.98), Color(0.25, 0.62, 0.92, 1.0)))
	layer.add_child(chat_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	chat_panel.add_child(layout)
	var heading := Label.new()
	heading.text = "ONLINE BATTLE / PILOT CHAT"
	heading.add_theme_font_size_override("font_size", 19)
	layout.add_child(heading)
	chat_log = RichTextLabel.new()
	chat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chat_log.bbcode_enabled = true
	chat_log.text = "[color=sky_blue]System:[/color] Host a room or enter the host IP to play online."
	layout.add_child(chat_log)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Write a message..."
	layout.add_child(chat_input)
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	var send_button := Button.new()
	send_button.text = "SEND"
	send_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(send_button)
	var voice_button := Button.new()
	voice_button.text = "MIC OFF"
	voice_button.tooltip_text = "Microphone is only used in an online room."
	voice_button_ref = voice_button
	voice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(voice_button)
	var connection_row := HBoxContainer.new()
	layout.add_child(connection_row)
	address_input = LineEdit.new()
	address_input.placeholder_text = "Host IP"
	address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connection_row.add_child(address_input)
	var host_button := Button.new()
	host_button.text = "HOST"
	connection_row.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "JOIN"
	connection_row.add_child(join_button)
	network_status = Label.new()
	network_status.text = "Offline • Port 24567"
	network_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(network_status)
	chat_toggle.pressed.connect(func(): chat_panel.visible = not chat_panel.visible)
	host_button.pressed.connect(_host_room)
	join_button.pressed.connect(_join_room)
	voice_button.pressed.connect(_toggle_voice)
	send_button.pressed.connect(_send_chat_message)
	chat_input.text_submitted.connect(func(_value: String): _send_chat_message())


func _send_chat_message() -> void:
	if chat_input == null or chat_log == null:
		return
	var message := chat_input.text.strip_edges().substr(0, 180)
	if message.is_empty():
		return
	if multiplayer.multiplayer_peer != null and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		if multiplayer.is_server():
			_broadcast_chat(multiplayer.get_unique_id(), message)
		else:
			_submit_chat.rpc_id(1, message)
	else:
		_append_chat("You (local)", message)
	chat_input.clear()
	chat_log.scroll_to_line(chat_log.get_line_count())



func _update_remote_kites(delta: float) -> void:
	for peer_id in remote_kites.keys():
		if not remote_targets.has(peer_id):
			continue
		var remote: Node3D = remote_kites[peer_id]
		var target: Dictionary = remote_targets[peer_id]
		remote.global_position = remote.global_position.lerp(target.position, minf(delta * 12.0, 1.0))
		remote.global_rotation = remote.global_rotation.lerp(target.rotation, minf(delta * 12.0, 1.0))

func _process_network_state(delta: float) -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	network_tick += delta
	if network_tick < 0.05:
		return
	network_tick = 0.0
	var pos := kite.global_position
	var rot := kite.global_rotation
	if multiplayer.is_server():
		_relay_player_state(multiplayer.get_unique_id(), pos, rot, cutting)
		_check_online_duel()
	else:
		_submit_player_state.rpc_id(1, pos, rot, cutting)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func _submit_player_state(pos: Vector3, rot: Vector3, is_cutting: bool) -> void:
	if multiplayer.is_server():
		var sender := multiplayer.get_remote_sender_id()
		remote_targets[sender] = {"position": pos, "rotation": rot}
		_relay_player_state(sender, pos, rot, is_cutting)
		remote_cut_states[sender] = is_cutting
		_check_online_duel()

func _relay_player_state(sender: int, pos: Vector3, rot: Vector3, is_cutting: bool) -> void:
	for peer_id in multiplayer.get_peers():
		if peer_id != sender:
			_receive_player_state.rpc_id(peer_id, sender, pos, rot, is_cutting)

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_player_state(sender: int, pos: Vector3, rot: Vector3, is_cutting: bool) -> void:
	remote_cut_states[sender] = is_cutting
	if not remote_kites.has(sender):
		var remote := Node3D.new()
		var points := PackedVector3Array([Vector3(0, 1.5, 0), Vector3(1.0, 0, 0), Vector3(0, -1.5, 0), Vector3(-1.0, 0, 0)])
		var colors := [Color(0.05, 0.95, 0.85), Color(0.12, 0.55, 1.0), Color(0.85, 0.2, 1.0), Color(0.05, 0.75, 0.55)]
		for i in range(4):
			var mesh := ArrayMesh.new()
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([points[0], points[(i + 1) % 4], points[(i + 2) % 4]])
			arrays[Mesh.ARRAY_COLOR] = PackedColorArray([colors[i], colors[i], colors[i]])
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var panel := MeshInstance3D.new()
			panel.mesh = mesh
			var material := StandardMaterial3D.new()
			material.vertex_color_use_as_albedo = true
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			panel.material_override = material
			remote.add_child(panel)
		var spine := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.025
		rod.bottom_radius = 0.025
		rod.height = 3.1
		spine.mesh = rod
		spine.material_override = _mat(Color(0.08, 0.08, 0.1))
		remote.add_child(spine)
		add_child(remote)
		remote_kites[sender] = remote
	var remote_kite: Node3D = remote_kites[sender]
	remote_targets[sender] = {"position": pos, "rotation": rot}


func _process_online_duel() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if multiplayer.is_server():
		_check_online_duel()

func _check_online_duel() -> void:
	if not multiplayer.is_server() or online_duel_finished or round_over:
		return
	for peer_id in remote_targets.keys():
		var target: Dictionary = remote_targets[peer_id]
		var distance := kite.global_position.distance_to(target.position)
		var rival_cutting := bool(remote_cut_states.get(peer_id, false))
		if distance <= 2.2 and (cutting or rival_cutting):
			var winner_id: int = multiplayer.get_unique_id() if cutting else int(peer_id)
			if cutting and rival_cutting:
				winner_id = multiplayer.get_unique_id() if kite.global_position.distance_to(target.position) < 1.5 else peer_id
			_online_duel_result.rpc(winner_id)
			_apply_online_duel_result(winner_id)
			return

@rpc("authority", "call_remote", "reliable")
func _online_duel_result(winner_id: int) -> void:
	_apply_online_duel_result(winner_id)

func _apply_online_duel_result(winner_id: int) -> void:
	if online_duel_finished:
		return
	online_duel_finished = true
	round_over = true
	if winner_id == multiplayer.get_unique_id():
		combat_status = "ONLINE DUEL WON! +25 COINS"
		_show_result(true)
		profile_coins += 25
		profile_xp += 40
		_save_profile()
	else:
		combat_status = "ONLINE DUEL LOST — REMATCH TO PLAY AGAIN"
		_show_result(false)

func _host_room() -> void:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(GAME_PORT, 16)
	if error != OK:
		network_status.text = "Host failed: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	network_status.text = "Room hosted • Share your public IP • Port " + str(GAME_PORT)
	_append_chat("System", "Room hosted. Share your IP address and port " + str(GAME_PORT) + ".")

func _join_room() -> void:
	var host := address_input.text.strip_edges()
	if host.is_empty():
		network_status.text = "Enter the host IP address first."
		return
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host, GAME_PORT)
	if error != OK:
		network_status.text = "Join failed: " + error_string(error)
		return
	multiplayer.multiplayer_peer = peer
	online_duel_finished = false
	round_over = false
	network_status.text = "Connecting to " + host + ":" + str(GAME_PORT)

func _on_peer_connected(id: int) -> void:
	network_status.text = "Online • " + str(multiplayer.get_peers().size() + 1) + " players"
	_append_chat("System", "Player " + str(id) + " joined.")

func _on_peer_disconnected(id: int) -> void:
	_append_chat("System", "Player " + str(id) + " left.")
	if remote_kites.has(id):
		remote_kites[id].queue_free()
		remote_kites.erase(id)
	if remote_targets.has(id):
		remote_targets.erase(id)
	if remote_cut_states.has(id):
		remote_cut_states.erase(id)
	online_duel_finished = false
	round_over = false

@rpc("any_peer", "call_remote", "reliable")
func _submit_chat(message: String) -> void:
	if not multiplayer.is_server() or message.length() > 180:
		return
	var sender := multiplayer.get_remote_sender_id()
	_broadcast_chat(sender, message)

func _broadcast_chat(sender: int, message: String) -> void:
	_append_chat("Player " + str(sender), message)
	_deliver_chat.rpc(sender, message)

@rpc("authority", "call_remote", "reliable")
func _deliver_chat(sender: int, message: String) -> void:
	_append_chat("Player " + str(sender), message)

func _append_chat(sender: String, message: String) -> void:
	if chat_log == null:
		return
	var safe_message := message.replace("[", "[​").replace("]", "]​")
	chat_log.append_text("\\n[color=light_green]" + sender + ":[/color] " + safe_message)
	chat_log.scroll_to_line(chat_log.get_line_count())

func _setup_voice() -> void:
	var bus_index := AudioServer.get_bus_index("VoiceCapture")
	if bus_index == -1:
		bus_index = AudioServer.bus_count
		AudioServer.add_bus(bus_index)
		AudioServer.set_bus_name(bus_index, "VoiceCapture")
		AudioServer.set_bus_mute(bus_index, false)
	voice_capture = AudioEffectCapture.new()
	voice_capture.buffer_length = 0.25
	AudioServer.add_bus_effect(bus_index, voice_capture)
	mic_player = AudioStreamPlayer.new()
	mic_player.stream = AudioStreamMicrophone.new()
	mic_player.bus = "VoiceCapture"
	add_child(mic_player)
	voice_generator = AudioStreamGenerator.new()
	voice_generator.mix_rate = AudioServer.get_mix_rate()
	voice_generator.buffer_length = 0.35
	voice_output = AudioStreamPlayer.new()
	voice_output.stream = voice_generator
	add_child(voice_output)
	voice_output.play()
	voice_playback = voice_output.get_stream_playback() as AudioStreamGeneratorPlayback

func _toggle_voice() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		network_status.text = "Join a room before enabling voice."
		return
	voice_enabled = not voice_enabled
	if voice_enabled:
		if OS.has_feature("android"):
			OS.request_permissions()
		mic_player.play()
		voice_button_ref.text = "MIC ON"
		_append_chat("System", "Microphone enabled. Use mute to stop sending voice.")
	else:
		mic_player.stop()
		voice_button_ref.text = "MIC OFF"
		_append_chat("System", "Microphone muted.")

func _process_voice(delta: float) -> void:
	if not voice_enabled or voice_capture == null:
		return
	voice_accumulator += delta
	if voice_accumulator < 0.04:
		return
	voice_accumulator = 0.0
	var available := voice_capture.get_frames_available()
	if available <= 0:
		return
	var frames := mini(available, 960)
	var samples := voice_capture.get_buffer(frames)
	if samples.is_empty():
		return
	if multiplayer.is_server():
		_relay_voice(multiplayer.get_unique_id(), samples)
	else:
		_submit_voice.rpc_id(1, samples)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _submit_voice(samples: PackedVector2Array) -> void:
	if multiplayer.is_server() and samples.size() <= 1200:
		_relay_voice(multiplayer.get_remote_sender_id(), samples)

func _relay_voice(sender: int, samples: PackedVector2Array) -> void:
	for peer_id in multiplayer.get_peers():
		if peer_id != sender:
			_receive_voice.rpc_id(peer_id, sender, samples)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_voice(_sender: int, samples: PackedVector2Array) -> void:
	if voice_playback != null and samples.size() <= 1200:
		voice_playback.push_buffer(samples)

func _build_progression_ui(layer: CanvasLayer) -> void:
	var reward := Button.new()
	reward.text = "DAILY BONUS"
	reward.anchor_left = 0.04
	reward.anchor_top = 0.275
	reward.anchor_right = 0.22
	reward.anchor_bottom = 0.325
	layer.add_child(reward)
	reward.pressed.connect(_claim_daily_reward)

func _build_game_options(layer: CanvasLayer) -> void:
	var mode_button := Button.new()
	mode_button.text = "TOURNAMENT"
	mode_button.anchor_left = 0.27
	mode_button.anchor_top = 0.275
	mode_button.anchor_right = 0.48
	mode_button.anchor_bottom = 0.325
	layer.add_child(mode_button)
	mode_button.pressed.connect(func():
		practice_mode = not practice_mode
		mode_button.text = "PRACTICE" if practice_mode else "TOURNAMENT"
		combat_status = "FREE FLIGHT PRACTICE" if practice_mode else "TOURNAMENT MODE"
		opponent.visible = not practice_mode
		cut_progress = 0.0
		enemy_progress = 0.0
		round_over = false
		if is_instance_valid(result_panel):
			result_panel.visible = false
	)
	var wind_button := Button.new()
	wind_button.text = "WIND: NORMAL"
	wind_button.anchor_left = 0.52
	wind_button.anchor_top = 0.275
	wind_button.anchor_right = 0.75
	wind_button.anchor_bottom = 0.325
	layer.add_child(wind_button)
	wind_button.pressed.connect(func():
		wind_level = (wind_level + 1) % 3
		wind_button.text = ["WIND: CALM", "WIND: NORMAL", "WIND: STRONG"][wind_level]
	)

func _build_result_ui(root: Control) -> void:
	result_panel = PanelContainer.new()
	result_panel.anchor_left = 0.12
	result_panel.anchor_top = 0.37
	result_panel.anchor_right = 0.88
	result_panel.anchor_bottom = 0.61
	result_panel.visible = false
	result_panel.add_theme_stylebox_override("panel", _hud_style(Color(0.025, 0.07, 0.14, 0.98), Color(0.96, 0.72, 0.27, 1.0)))
	root.add_child(result_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	result_panel.add_child(layout)
	result_title = Label.new()
	result_title.text = "ROUND COMPLETE"
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 25)
	layout.add_child(result_title)
	var reward := Label.new()
	reward.text = "Your progress is saved on this device."
	reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(reward)
	var again := Button.new()
	again.text = "PLAY AGAIN"
	again.custom_minimum_size = Vector2(0, 52)
	layout.add_child(again)
	again.pressed.connect(_restart_tournament)

func _show_result(won: bool) -> void:
	if not is_instance_valid(result_panel):
		return
	result_title.text = "VICTORY! 🏆" if won else "MATCH OVER"
	result_panel.visible = true


func _toggle_pause() -> void:
	paused_game = not paused_game
	if pause_panel:
		pause_panel.visible = paused_game

func _update_world_lighting() -> void:
	if not is_instance_valid(sun_light) or not is_instance_valid(sky_material):
		return
	var daylight := 0.58 + 0.42 * sin(match_time * 0.025)
	sun_light.light_energy = 0.35 + daylight * 1.1
	sky_material.sky_top_color = Color(0.025, 0.045, 0.13).lerp(Color(0.12, 0.31, 0.62), daylight)
	sky_material.sky_horizon_color = Color(0.12, 0.1, 0.22).lerp(Color(0.65, 0.82, 0.96), daylight)

func _load_profile() -> void:
	profile.load("user://profile.cfg")
	profile_coins = int(profile.get_value("player", "coins", 0))
	unlocked_kites = profile.get_value("player", "unlocked_kites", [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13])
	if unlocked_kites.is_empty():
		unlocked_kites = [0]
	profile_xp = int(profile.get_value("player", "xp", 0))
	skin_index = int(profile.get_value("player", "skin", 0)) % skin_colors.size()
	last_daily_reward = str(profile.get_value("player", "daily_date", ""))
	flight_sensitivity = float(profile.get_value("settings", "sensitivity", 1.0))
	master_volume = float(profile.get_value("settings", "volume", 0.8))
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0:
		AudioServer.set_bus_volume_linear(master_bus, master_volume)
	_apply_kite_skin()
	_refresh_inventory()

func _save_profile() -> void:
	profile.set_value("player", "coins", profile_coins)
	profile.set_value("player", "unlocked_kites", unlocked_kites)
	profile.set_value("player", "xp", profile_xp)
	profile.set_value("player", "skin", skin_index)
	profile.set_value("player", "daily_date", last_daily_reward)
	profile.set_value("settings", "sensitivity", flight_sensitivity)
	profile.set_value("settings", "volume", master_volume)
	profile.save("user://profile.cfg")

func _claim_daily_reward() -> void:
	var today := Time.get_date_string_from_system()
	if last_daily_reward == today:
		combat_status = "DAILY REWARD ALREADY CLAIMED"
		return
	last_daily_reward = today
	profile_coins += 100
	profile_xp += 50
	_save_profile()
	combat_status = "DAILY BONUS: +100 COINS, +50 XP"

func _next_skin() -> void:
	var next_index := (skin_index + 1) % skin_colors.size()
	if not unlocked_kites.has(next_index):
		var price := 50 + int(next_index / 14) * 35
		if profile_coins < price:
			combat_status = "NEED %d COINS TO UNLOCK THIS KITE" % price
			return
		profile_coins -= price
		unlocked_kites.append(next_index)
	skin_index = next_index
	_apply_kite_skin()
	_save_profile()
	combat_status = "KITE SKIN CHANGED"

func _apply_kite_skin() -> void:
	if not is_instance_valid(kite):
		return
	var chosen: Color = skin_colors[skin_index]
	for child in kite.get_children():
		if child is MeshInstance3D:
			if child.material_override is ShaderMaterial:
				child.material_override.set_shader_parameter("fabric_color", chosen)
			elif child.mesh is CylinderMesh or child.mesh is SphereMesh:
				var material := _mat(chosen.darkened(0.48))
				material.roughness = 0.72
				child.material_override = material
	_refresh_inventory()

func _restart_tournament() -> void:
	match_time = 0.0
	if is_instance_valid(result_panel):
		result_panel.visible = false
	tournament_round = 1
	tournament_wins = 0
	cut_progress = 0.0
	enemy_progress = 0.0
	round_over = false
	online_duel_finished = false
	combat_status = "RIVAL INCOMING"
	opponent.position = Vector3(4.0, 5.8, -9.0)
	kite.position = kite_home
	kite_velocity = Vector3.ZERO
	_save_profile()

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material

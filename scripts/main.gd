extends Node3D

var kite: Node3D
var dor_line: MeshInstance3D
var dor_mesh: ImmediateMesh
var camera_fp: Camera3D
var camera_tp: Camera3D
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
var practice_mode := false
var paused_game := false
var wind_level := 1
var pause_panel: PanelContainer
var world_environment: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial

func _ready() -> void:
	for i in range(60):
		skin_colors.append(Color.from_hsv(float(i) / 60.0, 0.82, 0.98))
	_build_world()
	_build_kite()
	_build_opponent()
	_build_cameras()
	_build_ui()
	_load_profile()
	_setup_voice()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): network_status.text = "Connected to room.")
	multiplayer.connection_failed.connect(func(): network_status.text = "Connection failed. Check IP, port and host firewall.")
	multiplayer.server_disconnected.connect(func(): network_status.text = "Host disconnected.")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not OS.has_feature("mobile") else Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if paused_game:
		return
	match_time += delta
	var wind_scale: float = [0.45, 1.0, 1.65][wind_level]
	wind = (0.35 + sin(match_time * 0.55) * 0.2) * wind_scale
	_update_world_lighting()
	_simulate_flight(delta)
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
		hud.text = "PATANG WARS   •   ROOFTOP TOURNAMENT\nROUND  %d / %d     WINS  %d\nCOINS  %d     XP  %d     KITE  %d/60\nWIND  %d%%     SPEED  %d%%\nCUT  %d%%     RIVAL CUT  %d%%\n%s\nCAMERA  %s  •  Drag / buttons to steer" % [tournament_round, rival_total, tournament_wins, profile_coins, profile_xp, skin_index + 1, int(abs(wind) * 100.0), int(flight_speed * 100.0), int(cut_progress * 100.0), int(enemy_progress * 100.0), combat_status, "FIRST PERSON" if active_camera == 0 else "THIRD PERSON"]

func _simulate_flight(delta: float) -> void:
	if not is_instance_valid(kite):
		return
	var wind_force := Vector3(sin(match_time * 0.7) * wind * 1.1, 0.12 + sin(match_time * 1.3) * 0.16, -0.22)
	var steering_force := Vector3(steer_input.x * 4.2, steer_input.y * 3.2, 0.0)
	var lift: Vector3 = Vector3.UP * (0.8 + abs(wind) * 1.1 + maxf(kite_velocity.z * -0.08, -0.25))
	var tether := (kite_home - kite.position) * 0.42
	var acceleration: Vector3 = wind_force + steering_force + lift + tether - kite_velocity * 0.72
	kite_velocity += acceleration * delta
	kite_velocity = kite_velocity.limit_length(5.0)
	kite.position += kite_velocity * delta
	kite.position.y = clampf(kite.position.y, 2.8, 10.5)
	kite.position.x = clampf(kite.position.x, -9.0, 9.0)
	kite.position.z = clampf(kite.position.z, -13.0, -3.5)
	flight_speed = kite_velocity.length() / 5.0
	kite.rotation = Vector3(-0.12 + kite_velocity.y * 0.045, yaw * 0.18 + kite_velocity.x * 0.08, -kite_velocity.x * 0.11 + cos(match_time * 2.0) * 0.035)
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
	yaw -= relative.x * 0.003
	pitch = clampf(pitch - relative.y * 0.002, -0.55, 0.45)
	steer_input.x = clampf(-relative.x * 0.012, -1.0, 1.0)
	steer_input.y = clampf(-relative.y * 0.012, -1.0, 1.0)
	if camera_fp:
		camera_fp.rotation = Vector3(pitch, yaw, 0.0)


func _build_opponent() -> void:
	opponent = Node3D.new()
	opponent.position = Vector3(4.0, 5.8, -9.0)
	add_child(opponent)
	var points := PackedVector3Array([Vector3(0, 1.25, 0), Vector3(0.85, 0, 0), Vector3(0, -1.25, 0), Vector3(-0.85, 0, 0)])
	var colors := [Color(0.08, 0.9, 0.55), Color(0.05, 0.55, 0.95), Color(0.95, 0.85, 0.12), Color(0.1, 0.75, 0.65)]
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
		opponent.add_child(panel)
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.02
	rod_mesh.bottom_radius = 0.02
	rod_mesh.height = 2.6
	var rod := MeshInstance3D.new()
	rod.mesh = rod_mesh
	rod.material_override = _mat(Color(0.08, 0.08, 0.1))
	opponent.add_child(rod)

func _simulate_combat(delta: float) -> void:
	if not is_instance_valid(opponent) or round_over:
		return
	var difficulty := 1.0 + float(tournament_round - 1) * 0.22
	var rival_target := kite_home + Vector3(sin(match_time * (0.72 + difficulty * 0.12)) * (3.2 + difficulty) , 1.1 + sin(match_time * 1.1 * difficulty) * 1.0, -2.0 + cos(match_time * 0.5) * 2.0)
	opponent.position = opponent.position.lerp(rival_target, delta * (0.8 + float(tournament_round - 1) * 0.18))
	opponent.rotation = Vector3(sin(match_time) * 0.12, cos(match_time * 0.7) * 0.3, sin(match_time * 1.4) * 0.12)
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
		else:
			tournament_round += 1
			cut_progress = 0.0
			enemy_progress = 0.0
			opponent.position = Vector3(-4.0 if tournament_round % 2 == 0 else 4.0, 6.0, -10.0)
			combat_status = "ROUND CLEARED! NEXT RIVAL"
	elif enemy_progress >= 1.0:
		round_over = true
		combat_status = "DEFEAT — TOURNAMENT OVER"

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_material = sky_mat
	sky_mat.sky_top_color = Color(0.12, 0.31, 0.62)
	sky_mat.sky_horizon_color = Color(0.65, 0.82, 0.96)
	sky_mat.ground_bottom_color = Color(0.12, 0.16, 0.22)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.68)
	sky.sky_material = sky_mat
	world.sky = sky
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color(0.72, 0.79, 0.92)
	world.ambient_light_energy = 0.8
	env.environment = world
	world_environment = env
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun_light = sun
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_energy = 1.25
	add_child(sun)
	_add_box(Vector3(0, -0.6, 0), Vector3(34, 1, 34), Color(0.83, 0.57, 0.34))
	for x in range(-3, 4):
		for z in range(-3, 4):
			if x == 0 and z == 0:
				continue
			var h := 2.0 + float(abs(x * 3 + z * 2) % 4)
			_add_box(Vector3(x * 5.0, h * 0.5 - 0.2, z * 5.0 - 8.0), Vector3(3.8, h, 3.8), Color(0.82, 0.68, 0.54) if (x + z) % 2 == 0 else Color(0.72, 0.58, 0.49))
	_add_box(Vector3(0, 0.1, 0), Vector3(8, 0.25, 8), Color(0.93, 0.73, 0.48))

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
	kite = Node3D.new()
	kite.position = kite_home
	add_child(kite)
	var colors := [Color(0.95, 0.12, 0.2), Color(1.0, 0.72, 0.12), Color(0.12, 0.8, 0.9), Color(0.58, 0.22, 0.95)]
	var points := PackedVector3Array([Vector3(0, 1.5, 0), Vector3(1.0, 0, 0), Vector3(0, -1.5, 0), Vector3(-1.0, 0, 0)])
	for i in range(4):
		var tri := ArrayMesh.new()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([points[0], points[(i + 1) % 4], points[(i + 2) % 4]])
		arrays[Mesh.ARRAY_COLOR] = PackedColorArray([colors[i], colors[i], colors[i]])
		tri.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var panel := MeshInstance3D.new()
		panel.mesh = tri
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		panel.material_override = material
		kite.add_child(panel)
	var spine := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.025
	rod.bottom_radius = 0.025
	rod.height = 3.1
	spine.mesh = rod
	spine.material_override = _mat(Color(0.12, 0.08, 0.05))
	kite.add_child(spine)
	dor_mesh = ImmediateMesh.new()
	dor_line = MeshInstance3D.new()
	dor_line.mesh = dor_mesh
	var dor_material := StandardMaterial3D.new()
	dor_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dor_material.albedo_color = Color(0.96, 0.82, 0.48)
	dor_material.no_depth_test = true
	dor_line.material_override = dor_material
	add_child(dor_line)

func _update_dor_line() -> void:
	if dor_mesh == null or not is_instance_valid(kite):
		return
	dor_mesh.clear_surfaces()
	dor_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	dor_mesh.surface_add_vertex(kite.global_position)
	dor_mesh.surface_add_vertex(kite_home)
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

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(24, 20)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color.WHITE)
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	hud.add_theme_constant_override("shadow_offset_x", 2)
	hud.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(hud)
	var switch := Button.new()
	switch.text = "CAMERA"
	switch.position = Vector2(24, 145)
	switch.size = Vector2(150, 52)
	switch.pressed.connect(_switch_camera)
	layer.add_child(switch)
	var steer_left := Button.new()
	steer_left.text = "◀"
	steer_left.position = Vector2(24, 560)
	steer_left.size = Vector2(90, 90)
	layer.add_child(steer_left)
	steer_left.button_down.connect(func(): steer_input.x = -1.0)
	steer_left.button_up.connect(func(): steer_input.x = 0.0)
	var steer_right := Button.new()
	steer_right.text = "▶"
	steer_right.position = Vector2(130, 560)
	steer_right.size = Vector2(90, 90)
	layer.add_child(steer_right)
	steer_right.button_down.connect(func(): steer_input.x = 1.0)
	steer_right.button_up.connect(func(): steer_input.x = 0.0)
	var up_button := Button.new()
	up_button.text = "UP"
	up_button.position = Vector2(130, 455)
	up_button.size = Vector2(90, 70)
	layer.add_child(up_button)
	up_button.button_down.connect(func(): steer_input.y = 1.0)
	up_button.button_up.connect(func(): steer_input.y = 0.0)
	var cut_button := Button.new()
	cut_button.text = "HOLD  CUT"
	cut_button.position = Vector2(1010, 560)
	cut_button.size = Vector2(190, 90)
	layer.add_child(cut_button)
	cut_button.button_down.connect(func(): cutting = true)
	cut_button.button_up.connect(func(): cutting = false)
	var down_button := Button.new()
	down_button.text = "DOWN"
	down_button.position = Vector2(24, 455)
	down_button.size = Vector2(90, 70)
	layer.add_child(down_button)
	down_button.button_down.connect(func(): steer_input.y = -1.0)
	down_button.button_up.connect(func(): steer_input.y = 0.0)
	_build_chat_ui(layer)
	_build_progression_ui(layer)
	_build_game_options(layer)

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
	chat_toggle.text = "CHAT"
	chat_toggle.position = Vector2(1090, 24)
	chat_toggle.size = Vector2(150, 52)
	layer.add_child(chat_toggle)
	chat_panel = PanelContainer.new()
	chat_panel.position = Vector2(820, 90)
	chat_panel.size = Vector2(420, 390)
	chat_panel.visible = false
	layer.add_child(chat_panel)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	chat_panel.add_child(layout)
	var heading := Label.new()
	heading.text = "PILOT CHAT"
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)
	chat_log = RichTextLabel.new()
	chat_log.custom_minimum_size = Vector2(380, 245)
	chat_log.bbcode_enabled = true
	chat_log.text = "[color=sky_blue]System:[/color] Chat ready. Host or join a room for online chat."
	layout.add_child(chat_log)
	chat_input = LineEdit.new()
	chat_input.placeholder_text = "Type a message..."
	chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(chat_input)
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	var send_button := Button.new()
	send_button.text = "SEND"
	send_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(send_button)
	var voice_button := Button.new()
	voice_button.text = "MIC OFF"
	voice_button.disabled = false
	voice_button.tooltip_text = "Enable or mute microphone while connected to a room."
	voice_button_ref = voice_button
	voice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(voice_button)
	var connection_row := HBoxContainer.new()
	layout.add_child(connection_row)
	address_input = LineEdit.new()
	address_input.placeholder_text = "Host IP address"
	address_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	connection_row.add_child(address_input)
	var host_button := Button.new()
	host_button.text = "HOST"
	connection_row.add_child(host_button)
	var join_button := Button.new()
	join_button.text = "JOIN"
	connection_row.add_child(join_button)
	network_status = Label.new()
	network_status.text = "Offline • Host a room or enter host IP"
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
		profile_coins += 25
		profile_xp += 40
		_save_profile()
	else:
		combat_status = "ONLINE DUEL LOST — REMATCH TO PLAY AGAIN"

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
	reward.text = "DAILY REWARD"
	reward.position = Vector2(24, 215)
	reward.size = Vector2(170, 48)
	layer.add_child(reward)
	reward.pressed.connect(_claim_daily_reward)
	var skin := Button.new()
	skin.text = "NEXT KITE COLOR"
	skin.position = Vector2(24, 270)
	skin.size = Vector2(170, 48)
	layer.add_child(skin)
	skin.pressed.connect(_next_skin)
	var restart := Button.new()
	restart.text = "RESTART ROUND"
	restart.position = Vector2(24, 325)
	restart.size = Vector2(170, 48)
	layer.add_child(restart)
	restart.pressed.connect(_restart_tournament)


func _build_game_options(layer: CanvasLayer) -> void:
	var mode_button := Button.new()
	mode_button.text = "MODE: TOURNAMENT"
	mode_button.position = Vector2(24, 385)
	mode_button.size = Vector2(190, 46)
	layer.add_child(mode_button)
	mode_button.pressed.connect(func():
		practice_mode = not practice_mode
		mode_button.text = "MODE: PRACTICE" if practice_mode else "MODE: TOURNAMENT"
		combat_status = "FREE FLIGHT PRACTICE" if practice_mode else "TOURNAMENT MODE"
		opponent.visible = not practice_mode
	)
	var wind_button := Button.new()
	wind_button.text = "WIND: NORMAL"
	wind_button.position = Vector2(24, 438)
	wind_button.size = Vector2(190, 46)
	layer.add_child(wind_button)
	wind_button.pressed.connect(func():
		wind_level = (wind_level + 1) % 3
		wind_button.text = ["WIND: CALM", "WIND: NORMAL", "WIND: STRONG"][wind_level]
	)
	var pause_button := Button.new()
	pause_button.text = "PAUSE"
	pause_button.position = Vector2(24, 491)
	pause_button.size = Vector2(190, 46)
	layer.add_child(pause_button)
	pause_button.pressed.connect(_toggle_pause)
	pause_panel = PanelContainer.new()
	pause_panel.position = Vector2(430, 190)
	pause_panel.size = Vector2(420, 300)
	pause_panel.visible = false
	layer.add_child(pause_panel)
	var pause_layout := VBoxContainer.new()
	pause_panel.add_child(pause_layout)
	var pause_title := Label.new()
	pause_title.text = "GAME PAUSED"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_title.add_theme_font_size_override("font_size", 30)
	pause_layout.add_child(pause_title)
	var resume := Button.new()
	resume.text = "RESUME FLIGHT"
	resume.custom_minimum_size = Vector2(0, 60)
	pause_layout.add_child(resume)
	resume.pressed.connect(_toggle_pause)
	var restart := Button.new()
	restart.text = "RESTART TOURNAMENT"
	restart.custom_minimum_size = Vector2(0, 60)
	pause_layout.add_child(restart)
	restart.pressed.connect(func():
		_restart_tournament()
		paused_game = false
		pause_panel.visible = false
	)
	var save_note := Label.new()
	save_note.text = "Progress saves automatically on this device."
	save_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_layout.add_child(save_note)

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
	profile_xp = int(profile.get_value("player", "xp", 0))
	skin_index = int(profile.get_value("player", "skin", 0)) % skin_colors.size()
	last_daily_reward = str(profile.get_value("player", "daily_date", ""))
	_apply_kite_skin()

func _save_profile() -> void:
	profile.set_value("player", "coins", profile_coins)
	profile.set_value("player", "xp", profile_xp)
	profile.set_value("player", "skin", skin_index)
	profile.set_value("player", "daily_date", last_daily_reward)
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
	if next_index >= 2 and profile_coins < 50:
		combat_status = "NEED 50 COINS TO UNLOCK THIS SKIN"
		return
	if next_index >= 2:
		profile_coins -= 50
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
			var material := StandardMaterial3D.new()
			material.albedo_color = chosen if child.mesh is ArrayMesh else chosen.darkened(0.55)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			child.material_override = material

func _restart_tournament() -> void:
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

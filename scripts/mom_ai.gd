class_name MomAI
extends Node3D

## Expressive Indian Mom AI with patrol, noise checking, bathroom shower lure/lock-in, good-kid study redemption, and iconic Flying Chappal throw!

enum State { PATROL, INSPECT_NOISE, CHECK_BATHROOM, LOCKED_BATHROOM, CHASE, CHAPPAL_WINDUP, PROUD_ENDING }

var state: State = State.PATROL
var player_ref: Node3D = null
var speed: float = 2.4
var target_pos: Vector3 = Vector3(3.8, 0.0, 2.2)
var state_timer: float = 0.0
var _wp_idx: int = 0
var _walk_t: float = 0.0
var _chappal_cd: float = 2.5
var _lock_ending_timer: float = 0.0
var _bang_timer: float = 0.0

var body_pivot: Node3D = null
var right_arm: Node3D = null
var left_arm: Node3D = null
var chappal_hand: Node3D = null
var legs: Array[Node3D] = []
var speech_label: Label3D = null

var _patrol_points := [
	Vector3(3.8, 0.0, 2.5),  # Kitchen
	Vector3(-2.6, 0.0, 2.8), # Living Room
	Vector3(-1.8, 0.0, -1.6),# Stair Hall
	Vector3(3.4, 0.0, 0.8),  # Near Bath/Kitchen
	Vector3(-3.0, 0.0, 4.2), # Main Door check
]


func _ready() -> void:
	_build_mom_mesh()
	NoiseMgr.noise_emitted.connect(_on_noise_heard)
	reset_mom()


func reset_mom() -> void:
	state = State.PATROL
	global_position = Vector3(3.8, 0.0, 2.5)
	target_pos = _patrol_points[0]
	state_timer = 0.0
	_chappal_cd = 3.0
	_lock_ending_timer = 0.0
	GameState.mom_in_bathroom = false
	_update_status_ui()


func _mat(col: Color, rough: float = 0.65) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _fabric_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/fabric_normal.png")
	m.normal_scale = 0.85
	m.roughness_texture = load("res://assets/textures/fabric_rough.png")
	m.roughness = 1.0
	m.uv1_scale = Vector3(3.2, 3.2, 3.2)
	return m


func _build_mom_mesh() -> void:
	var skin := _mat(Color("#E3A882"), 0.58)
	var kurta := _fabric_mat(Color("#009B8C"))
	var dupatta := _fabric_mat(Color("#EE5A5A"))
	var hair := _mat(Color("#2D3436"), 0.42)
	hair.clearcoat_enabled = true
	hair.clearcoat = 0.32
	var spec := _mat(Color("#2D3436"), 0.12)
	spec.clearcoat_enabled = true
	spec.clearcoat = 0.85

	# Grounded soft contact AO shadow disc
	var ao := MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(1.05, 1.05)
	ao.mesh = aq
	var am := StandardMaterial3D.new()
	am.albedo_texture = load("res://assets/textures/ao_blob.png")
	am.albedo_color = Color(1, 1, 1, 0.58)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ao.material_override = am
	ao.position = Vector3(0, 0.025, 0)
	ao.rotation_degrees = Vector3(-90, 0, 0)
	add_child(ao)

	body_pivot = Node3D.new()
	add_child(body_pivot)

	# Flowing woven teal kurta body + coral dupatta sash
	_box(body_pivot, Vector3(0.46, 0.88, 0.30), Vector3(0, 0.86, 0), kurta)
	var sash := _box(body_pivot, Vector3(0.18, 0.88, 0.34), Vector3(-0.08, 0.90, 0.0), dupatta)
	sash.rotation_degrees = Vector3(0, 0, -16)

	# Head + cute hair bun + spectacles + red bindi!
	var head := Node3D.new()
	head.position = Vector3(0, 1.50, 0)
	body_pivot.add_child(head)
	var sp := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.21
	sm.height = 0.42
	sp.mesh = sm
	sp.material_override = skin
	head.add_child(sp)
	# Hair cap & bun
	var hcap := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.22
	hm.height = 0.30
	hcap.mesh = hm
	hcap.material_override = hair
	hcap.position = Vector3(0, 0.08, -0.02)
	head.add_child(hcap)
	var bun := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.11
	bm.height = 0.22
	bun.mesh = bm
	bun.material_override = hair
	bun.position = Vector3(0, 0.12, -0.22)
	head.add_child(bun)
	# Glasses + Bindi + Angry cute brows
	_box(head, Vector3(0.28, 0.06, 0.04), Vector3(0, 0.03, 0.20), spec)
	_box(head, Vector3(0.045, 0.045, 0.04), Vector3(0, 0.09, 0.205), _mat(Color("#E17055")))

	# Arms (right arm holds iconic pink Hawai Chappal!)
	left_arm = Node3D.new()
	left_arm.position = Vector3(-0.30, 1.24, 0)
	body_pivot.add_child(left_arm)
	_box(left_arm, Vector3(0.13, 0.56, 0.13), Vector3(0, -0.24, 0), kurta)
	_box(left_arm, Vector3(0.11, 0.12, 0.11), Vector3(0, -0.54, 0), skin)

	right_arm = Node3D.new()
	right_arm.position = Vector3(0.30, 1.24, 0)
	body_pivot.add_child(right_arm)
	_box(right_arm, Vector3(0.13, 0.56, 0.13), Vector3(0, -0.24, 0), kurta)
	_box(right_arm, Vector3(0.11, 0.12, 0.11), Vector3(0, -0.54, 0), skin)

	chappal_hand = Node3D.new()
	chappal_hand.position = Vector3(0.0, -0.56, 0.12)
	chappal_hand.visible = false
	right_arm.add_child(chappal_hand)
	_box(chappal_hand, Vector3(0.15, 0.05, 0.34), Vector3.ZERO, _mat(Color("#FF6B9D")))
	_box(chappal_hand, Vector3(0.13, 0.04, 0.08), Vector3(0, 0.04, 0.02), _mat(Color("#4ECDC4")))

	# Legs
	legs.clear()
	for sx in [-0.12, 0.12]:
		var lp := Node3D.new()
		lp.position = Vector3(sx, 0.44, 0)
		body_pivot.add_child(lp)
		_box(lp, Vector3(0.14, 0.42, 0.14), Vector3(0, -0.21, 0), _mat(Color("#FFF8EC")))
		legs.append(lp)

	# Expressive floating comic bubble!
	speech_label = Label3D.new()
	speech_label.position = Vector3(0, 2.18, 0)
	speech_label.font_size = 38
	speech_label.outline_size = 10
	speech_label.outline_modulate = Color("#2D3436")
	speech_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	speech_label.text = ""
	speech_label.modulate = Color("#FFFFFF")
	add_child(speech_label)


func _on_noise_heard(pos: Vector3, radius: float, kind: String, _loudness: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	if state == State.LOCKED_BATHROOM:
		return
	if kind == "shower":
		state = State.CHECK_BATHROOM
		target_pos = Vector3(4.5, 0.0, -3.2) # Walk right inside the Bathroom!
		state_timer = 14.0
		speech_label.text = "Who left the shower on?!"
		speech_label.modulate = Color("#74B9FF")
		return
	if global_position.distance_to(Vector3(pos.x, global_position.y, pos.z)) <= radius + 4.5:
		if kind in ["tv", "cooker", "alarm", "bark", "whistle", "footstep_loud", "door"]:
			if state not in [State.CHASE, State.CHAPPAL_WINDUP]:
				state = State.INSPECT_NOISE
				target_pos = Vector3(pos.x, 0.0, pos.z)
				state_timer = 6.5
				speech_label.text = "Rohan?! What was that?!"
				speech_label.modulate = Color("#FFB347")


func trigger_locked_bathroom() -> void:
	state = State.LOCKED_BATHROOM
	GameState.mom_in_bathroom = true
	_lock_ending_timer = 2.6
	_bang_timer = 0.2
	speech_label.text = "ROHAN!! OPEN THIS DOOR!!"
	speech_label.modulate = Color("#FF6B6B")
	_update_status_ui()


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	_chappal_cd = max(0.0, _chappal_cd - delta)
	state_timer = max(0.0, state_timer - delta)

	# Track whether Mom is physically inside the Bathroom (Z < -0.7, X > 0.7)
	GameState.mom_in_bathroom = (global_position.z < -0.75 and global_position.x > 0.8 and global_position.y < 1.5)

	if state == State.LOCKED_BATHROOM:
		_bang_timer -= delta
		if _bang_timer <= 0.0:
			_bang_timer = 0.85
			AudioMgr.play_sfx("door_bang", -2.0)
			body_pivot.position.x = sin(Time.get_ticks_msec() * 0.08) * 0.06
		_lock_ending_timer -= delta
		if _lock_ending_timer <= 0.0:
			AudioMgr.play_sfx("win", -2.0)
			GameState.trigger_ending("mom_locked_bathroom")
		_update_status_ui()
		return

	# Check Good Kid Redemption ending!
	if GameState.study_fixed and player_ref != null and global_position.distance_to(player_ref.global_position) < 3.4:
		state = State.PROUD_ENDING
		speech_label.text = "95/100?! Go enjoy the party!"
		speech_label.modulate = Color("#55EFC4")
		AudioMgr.play_sfx("win", -2.0)
		GameState.trigger_ending("good_kid_study")
		return

	# Line-of-sight detection on ground floor / yard
	if player_ref != null and not GameState.player_hiding and state not in [State.CHAPPAL_WINDUP, State.CHECK_BATHROOM]:
		var same_floor := player_ref.global_position.y < 2.2
		var dist := global_position.distance_to(Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z))
		var sight_range := 6.0 if GameState.player_crouching else 11.2
		if same_floor and dist < sight_range:
			if state != State.CHASE:
				AudioMgr.play_sfx("gasp", -3.0)
			state = State.CHASE
			target_pos = Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z)
			if dist < 9.0 and dist > 2.4 and _chappal_cd <= 0.0:
				state = State.CHAPPAL_WINDUP
				state_timer = 0.85
				chappal_hand.visible = true
				speech_label.text = "HOLD STILL! CHAPPAL TIME!"
				speech_label.modulate = Color("#FF6B6B")
		elif state == State.CHASE and dist > 13.0:
			state = State.PATROL

	match state:
		State.PATROL:
			chappal_hand.visible = false
			right_arm.rotation.x = 0.0
			speed = 2.25 if GameState.difficulty == "cozy" else 2.7
			if global_position.distance_to(target_pos) < 0.7:
				_wp_idx = (_wp_idx + 1) % _patrol_points.size()
				target_pos = _patrol_points[_wp_idx]
			_move_toward(target_pos, delta)
			speech_label.text = ""
		State.INSPECT_NOISE:
			speed = 3.1
			_move_toward(target_pos, delta)
			if state_timer <= 0.0 or global_position.distance_to(target_pos) < 0.9:
				state = State.PATROL
		State.CHECK_BATHROOM:
			speed = 3.2
			# Walk straight through bathroom doorway first if outside!
			if global_position.z > -0.2:
				_move_toward(Vector3(3.1, 0.0, -0.2), delta)
			else:
				_move_toward(Vector3(4.5, 0.0, -3.2), delta)
			if state_timer <= 0.0:
				state = State.PATROL
		State.CHASE:
			speed = 3.3 if GameState.difficulty == "cozy" else 3.85
			speech_label.text = "ROHAN!! COME BACK!"
			speech_label.modulate = Color("#FF6B6B")
			_move_toward(target_pos, delta)
			if player_ref != null and global_position.distance_to(Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z)) < 1.25 and player_ref.global_position.y < 1.8:
				var end_id := "caught_messy" if (GameState.player_in_yard or GameState.main_door_unlocked or GameState.noises_made >= 8) else "flying_chappal"
				GameState.damage_heart("Caught by Mom!", end_id)
				state = State.PATROL
				target_pos = _patrol_points[0]
				_chappal_cd = 3.2
		State.CHAPPAL_WINDUP:
			# Raise chappal high and face Rohan before launching!
			right_arm.rotation.x = lerpf(right_arm.rotation.x, -2.55, delta * 10.0)
			if player_ref != null:
				var to := Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z) - Vector3(global_position.x, 0.0, global_position.z)
				rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), delta * 12.0)
			if state_timer <= 0.0:
				_launch_chappal()
				right_arm.rotation.x = 0.0
				chappal_hand.visible = false
				_chappal_cd = 4.6 if GameState.difficulty == "cozy" else 3.2
				state = State.CHASE

	_update_status_ui()


func _launch_chappal() -> void:
	if player_ref == null:
		return
	var proj := ChappalProjectile.new()
	proj.position = global_position + Vector3(0, 1.55, 0) + (global_transform.basis.z * 0.5)
	var aim := (player_ref.global_position + Vector3(0, 1.3, 0)) - proj.position
	proj.velocity = aim.normalized() * 11.2
	proj.target = player_ref
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	host.add_child(proj)
	AudioMgr.play_sfx("chappal_throw", -1.5)
	GameState.toast_requested.emit("INCOMING FLYING CHAPPAL!! Dodge!", "warn")


func _move_toward(dest: Vector3, delta: float) -> void:
	var flat := Vector3(dest.x, 0.0, dest.z)
	var to := flat - Vector3(global_position.x, 0.0, global_position.z)
	if to.length() < 0.08:
		return
	var dir := to.normalized()
	global_position.x = clampf(global_position.x + dir.x * speed * delta, -11.5, 11.5)
	global_position.z = clampf(global_position.z + dir.z * speed * delta, -9.2, 11.8)
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), delta * 7.5)

	_walk_t += delta * speed * 3.0
	for i in range(legs.size()):
		var ph := 0.0 if i == 0 else PI
		legs[i].rotation.x = sin(_walk_t + ph) * 0.45
	left_arm.rotation.x = sin(_walk_t + PI) * 0.35
	if state != State.CHAPPAL_WINDUP:
		right_arm.rotation.x = sin(_walk_t) * 0.35


func _update_status_ui() -> void:
	match state:
		State.PATROL:
			GameState.mom_status = "Patrolling"
		State.INSPECT_NOISE:
			GameState.mom_status = "Checking Noise!"
		State.CHECK_BATHROOM:
			GameState.mom_status = "Going to Bath!"
		State.LOCKED_BATHROOM:
			GameState.mom_status = "Locked in Bath!"
		State.CHASE:
			GameState.mom_status = "Chasing You!"
		State.CHAPPAL_WINDUP:
			GameState.mom_status = "CHAPPAL AIM!!"
		State.PROUD_ENDING:
			GameState.mom_status = "So Proud!"

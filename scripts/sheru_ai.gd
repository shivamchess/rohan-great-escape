class_name SheruAI
extends Node3D

## Articulated cute 3D Desi/Golden dog (Sheru) with needs, moods, snack eating, milk naps, ball fetch, bark alerts, and friendship!

enum State { PATROL, CURIOUS, CHASE, EATING, NAPPING, FETCH_BALL, BARK_ALERT, FRIEND_FOLLOW }

var state: State = State.PATROL
var player_ref: Node3D = null
var mom_ref: Node = null

var speed: float = 2.6
var target_pos: Vector3 = Vector3(-3.4, 0.0, 2.0)
var state_timer: float = 0.0
var _walk_t: float = 0.0
var _waypoint_idx: int = 0
var _bark_cd: float = 0.0

var body_pivot: Node3D = null
var tail_pivot: Node3D = null
var head_pivot: Node3D = null
var legs: Array[Node3D] = []
var mood_label: Label3D = null

var _patrol_points := [
	Vector3(-3.2, 0.0, 2.2),  # Living Room Rug
	Vector3(3.2, 0.0, 2.6),   # Kitchen
	Vector3(-2.6, 0.0, 8.8),  # Front Yard
	Vector3(3.8, 0.0, 8.6),   # Near Bicycle
	Vector3(-2.0, 0.0, -1.6), # Stair Hall
]


func _ready() -> void:
	_build_cute_dog_mesh()
	NoiseMgr.noise_emitted.connect(_on_noise_heard)
	reset_sheru()


func reset_sheru() -> void:
	state = State.PATROL
	global_position = Vector3(-3.2, 0.0, 2.2)
	target_pos = _patrol_points[0]
	state_timer = 0.0
	_bark_cd = 0.0
	if body_pivot != null:
		body_pivot.position.y = 0.42
		body_pivot.rotation = Vector3.ZERO
	_update_mood_ui()


func _mat(col: Color, rough: float = 0.72) -> StandardMaterial3D:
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


var _ao_disc: MeshInstance3D = null
var _spring_y: float = 0.0
var _spring_vy: float = 0.0
var _heart_particles: CPUParticles3D = null

func _fur_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/fur_golden.png")
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/fur_golden_normal.png")
	m.normal_scale = 1.05
	m.roughness_texture = load("res://assets/textures/fur_golden_rough.png")
	m.roughness = 1.0
	m.uv1_scale = Vector3(1.6, 1.6, 1.6)
	return m


func _build_cute_dog_mesh() -> void:
	var fur := _fur_mat(Color("#FFF5E4"))
	var fur_dark := _fur_mat(Color("#B87B44"))
	var belly := _mat(Color("#FFF3DC"), 0.88)
	var ink := _mat(Color("#2D3436"), 0.12)
	ink.clearcoat_enabled = true
	ink.clearcoat = 0.85
	var collar := _mat(Color("#FF5E57"), 0.35)
	collar.clearcoat_enabled = true
	collar.clearcoat = 0.45
	var bell := _mat(Color("#FFD166"), 0.18)
	bell.metallic = 0.82

	# Grounded soft contact AO shadow disc beneath paws
	_ao_disc = MeshInstance3D.new()
	var aq := QuadMesh.new()
	aq.size = Vector2(1.1, 1.35)
	_ao_disc.mesh = aq
	var am := StandardMaterial3D.new()
	am.albedo_texture = load("res://assets/textures/ao_blob.png")
	am.albedo_color = Color(1, 1, 1, 0.58)
	am.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ao_disc.material_override = am
	_ao_disc.position = Vector3(0, 0.025, 0)
	_ao_disc.rotation_degrees = Vector3(-90, 0, 0)
	add_child(_ao_disc)

	body_pivot = Node3D.new()
	body_pivot.position = Vector3(0, 0.42, 0)
	add_child(body_pivot)

	# Chubby plush golden body
	_box(body_pivot, Vector3(0.42, 0.34, 0.74), Vector3(0, 0, 0), fur)
	_box(body_pivot, Vector3(0.32, 0.14, 0.56), Vector3(0, -0.14, 0), belly)
	# Red collar + shiny brass bell
	_box(body_pivot, Vector3(0.44, 0.09, 0.10), Vector3(0, 0.06, 0.34), collar)
	var b := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.055
	bm.height = 0.11
	b.mesh = bm
	b.material_override = bell
	b.position = Vector3(0, -0.02, 0.41)
	body_pivot.add_child(b)

	# Head with cute snout, floppy ears, glossy clearcoat puppy eyes, pink tongue!
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 0.18, 0.42)
	body_pivot.add_child(head_pivot)
	_box(head_pivot, Vector3(0.38, 0.34, 0.36), Vector3(0, 0.06, 0.06), fur)
	_box(head_pivot, Vector3(0.20, 0.16, 0.22), Vector3(0, -0.01, 0.28), belly)
	_box(head_pivot, Vector3(0.09, 0.07, 0.06), Vector3(0, 0.04, 0.40), ink) # Nose
	# Tongue
	_box(head_pivot, Vector3(0.08, 0.03, 0.10), Vector3(0, -0.08, 0.34), _mat(Color("#FF7675"), 0.3))
	# Eyes + cute tiny white catchlight sparkle!
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.04
		em.height = 0.08
		eye.mesh = em
		eye.material_override = ink
		eye.position = Vector3(side * 0.10, 0.11, 0.25)
		head_pivot.add_child(eye)
		var spec := MeshInstance3D.new()
		var spm := SphereMesh.new()
		spm.radius = 0.012
		spm.height = 0.024
		spec.mesh = spm
		var spmat := StandardMaterial3D.new()
		spmat.albedo_color = Color.WHITE
		spmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		spec.material_override = spmat
		spec.position = Vector3(side * 0.112, 0.128, 0.282)
		head_pivot.add_child(spec)
		# Floppy ears
		var ear := _box(head_pivot, Vector3(0.11, 0.26, 0.14), Vector3(side * 0.22, 0.0, 0.02), fur_dark)
		ear.rotation_degrees = Vector3(8, 0, side * -18)

	# Happy floating golden sparkle particles when eating / befriended!
	_heart_particles = CPUParticles3D.new()
	_heart_particles.position = Vector3(0, 0.9, 0.1)
	_heart_particles.amount = 10
	_heart_particles.lifetime = 1.4
	_heart_particles.emitting = false
	_heart_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_heart_particles.emission_sphere_radius = 0.35
	_heart_particles.gravity = Vector3(0, 0.9, 0)
	var hsm := SphereMesh.new()
	hsm.radius = 0.045
	hsm.height = 0.09
	_heart_particles.mesh = hsm
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color("#FF78C4")
	hmat.emission_enabled = true
	hmat.emission = Color("#FF78C4")
	hmat.emission_energy_multiplier = 1.8
	_heart_particles.material_override = hmat
	add_child(_heart_particles)

	# Wagging curly tail
	tail_pivot = Node3D.new()
	tail_pivot.position = Vector3(0, 0.12, -0.36)
	body_pivot.add_child(tail_pivot)
	var tail := _box(tail_pivot, Vector3(0.09, 0.28, 0.09), Vector3(0, 0.12, -0.08), fur_dark)
	tail.rotation_degrees = Vector3(-32, 0, 0)

	# 4 cute legs
	legs.clear()
	for pos in [Vector3(-0.14, -0.14, 0.24), Vector3(0.14, -0.14, 0.24), Vector3(-0.14, -0.14, -0.24), Vector3(0.14, -0.14, -0.24)]:
		var lp := Node3D.new()
		lp.position = pos
		body_pivot.add_child(lp)
		_box(lp, Vector3(0.11, 0.28, 0.11), Vector3(0, -0.14, 0), fur)
		_box(lp, Vector3(0.12, 0.07, 0.15), Vector3(0, -0.27, 0.03), belly)
		legs.append(lp)

	# Cute floating mood tag (no tofu emojis!)
	mood_label = Label3D.new()
	mood_label.position = Vector3(0, 1.18, 0)
	mood_label.font_size = 38
	mood_label.outline_size = 10
	mood_label.outline_modulate = Color("#2D3436")
	mood_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mood_label.text = "WOOF!"
	mood_label.modulate = Color("#FFD166")
	add_child(mood_label)


func _on_noise_heard(pos: Vector3, radius: float, kind: String, _loudness: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	if state == State.NAPPING:
		if kind in ["alarm", "cooker", "whistle"]:
			state = State.CURIOUS
			target_pos = Vector3(pos.x, 0.0, pos.z)
			state_timer = 4.0
		return
	if global_position.distance_to(Vector3(pos.x, global_position.y, pos.z)) <= radius + 4.0:
		if kind == "biscuits":
			state = State.EATING
			target_pos = Vector3(pos.x, 0.0, pos.z)
			state_timer = 7.5
			GameState.sheru_trust = minf(100.0, GameState.sheru_trust + 45.0)
			AudioMgr.play_sfx("munch", -3.0)
			GameState.toast_requested.emit("Sheru LOVES the biscuits! (+Friendship)", "good")
		elif kind == "milk":
			state = State.EATING
			target_pos = Vector3(pos.x, 0.0, pos.z)
			state_timer = 4.5
			GameState.sheru_trust = minf(100.0, GameState.sheru_trust + 40.0)
			GameState.toast_requested.emit("Sheru drinks warm milk... sleepy time soon!", "good")
		elif kind in ["ball", "squeaky"]:
			state = State.FETCH_BALL
			target_pos = Vector3(pos.x, 0.0, pos.z)
			state_timer = 7.0
			GameState.sheru_trust = minf(100.0, GameState.sheru_trust + 28.0)
			AudioMgr.play_sfx("bark", -4.0, 1.25)
		elif kind in ["tv", "cooker", "alarm", "whistle"]:
			if state != State.EATING and state != State.FRIEND_FOLLOW:
				state = State.CURIOUS
				target_pos = Vector3(pos.x, 0.0, pos.z)
				state_timer = 5.0
				AudioMgr.play_sfx("bark", -6.0, 1.05)


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		# Cute idle tail wag even on title screen!
		if tail_pivot != null:
			tail_pivot.rotation.y = sin(Time.get_ticks_msec() * 0.01) * 0.55
		return

	_bark_cd = max(0.0, _bark_cd - delta)
	state_timer = max(0.0, state_timer - delta)

	# Promote to loyal best friend if trust maxed!
	if GameState.sheru_trust >= 90.0 and state != State.NAPPING and state != State.EATING:
		state = State.FRIEND_FOLLOW

	# Detect Rohan on ground floor / yard
	if player_ref != null and not GameState.player_hiding and state not in [State.EATING, State.NAPPING, State.FETCH_BALL, State.FRIEND_FOLLOW]:
		var same_floor := player_ref.global_position.y < 2.2
		var dist := global_position.distance_to(Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z))
		var detect_r := 4.2 if GameState.player_crouching else 7.8
		if same_floor and dist < detect_r:
			state = State.CHASE
			target_pos = Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z)
			if _bark_cd <= 0.0:
				_bark_cd = 3.5
				AudioMgr.play_sfx("bark", -3.0)
				NoiseMgr.emit_noise(global_position, 18.0, "bark", 0.85)
		elif state == State.CHASE and dist > 11.5:
			state = State.PATROL

	match state:
		State.PATROL:
			speed = 2.4
			if global_position.distance_to(target_pos) < 0.7:
				_waypoint_idx = (_waypoint_idx + 1) % _patrol_points.size()
				target_pos = _patrol_points[_waypoint_idx]
			_move_toward(target_pos, delta)
		State.CURIOUS:
			speed = 3.2
			_move_toward(target_pos, delta)
			if state_timer <= 0.0 or global_position.distance_to(target_pos) < 1.0:
				state = State.PATROL
		State.FETCH_BALL:
			speed = 4.9
			_move_toward(target_pos, delta)
			if state_timer <= 0.0:
				state = State.FRIEND_FOLLOW if GameState.sheru_trust >= 90.0 else State.PATROL
		State.EATING:
			speed = 3.4
			if global_position.distance_to(target_pos) > 0.8:
				_move_toward(target_pos, delta)
			else:
				head_pivot.rotation.x = sin(Time.get_ticks_msec() * 0.018) * 0.25 + 0.35
			if state_timer <= 0.0:
				if GameState.sheru_trust >= 55.0:
					state = State.NAPPING
					state_timer = 16.0
					GameState.toast_requested.emit("Sheru fell fast asleep! Zzz...", "good")
				else:
					state = State.PATROL
		State.NAPPING:
			body_pivot.position.y = lerpf(body_pivot.position.y, 0.22, delta * 6.0)
			body_pivot.rotation.z = lerpf(body_pivot.rotation.z, 0.35, delta * 6.0)
			if state_timer <= 0.0:
				state = State.PATROL
		State.CHASE:
			speed = 4.35
			_move_toward(target_pos, delta)
			if player_ref != null and global_position.distance_to(Vector3(player_ref.global_position.x, 0.0, player_ref.global_position.z)) < 1.05 and player_ref.global_position.y < 1.6:
				AudioMgr.play_sfx("bark", -1.0, 1.3)
				if player_ref.has_method("trigger_bonk"):
					player_ref.trigger_bonk("dog")
				GameState.damage_heart("SLURP! Sheru tackled Rohan!", "puppy_jail")
				state = State.CURIOUS
				target_pos = _patrol_points[0]
				state_timer = 2.8
		State.FRIEND_FOLLOW:
			speed = 3.9
			if player_ref != null and player_ref.global_position.y < 2.2:
				var desired := Vector3(player_ref.global_position.x + 1.1, 0.0, player_ref.global_position.z + 0.8)
				if global_position.distance_to(desired) > 1.3:
					_move_toward(desired, delta)

	if state != State.NAPPING:
		# Damped spring-bounce suspension feel when trotting/excited!
		var bounce_target := 0.42 + (absf(sin(_walk_t)) * 0.06 if state in [State.CHASE, State.FETCH_BALL, State.PATROL, State.FRIEND_FOLLOW] else 0.0)
		var stiffness := 180.0
		var damping := 14.0
		_spring_vy += ((bounce_target - _spring_y) * stiffness - _spring_vy * damping) * delta
		_spring_y += _spring_vy * delta
		body_pivot.position.y = clampf(_spring_y if _spring_y > 0.1 else 0.42, 0.25, 0.65)
		body_pivot.rotation.z = lerpf(body_pivot.rotation.z, 0.0, delta * 6.0)
		tail_pivot.rotation.y = sin(Time.get_ticks_msec() * (0.02 if state in [State.EATING, State.FRIEND_FOLLOW, State.FETCH_BALL] else 0.011)) * 0.65
	if _heart_particles != null:
		_heart_particles.emitting = state in [State.EATING, State.FRIEND_FOLLOW]

	_update_mood_ui()


func _move_toward(dest: Vector3, delta: float) -> void:
	var flat := Vector3(dest.x, 0.0, dest.z)
	var to := flat - Vector3(global_position.x, 0.0, global_position.z)
	if to.length() < 0.08:
		return
	var dir := to.normalized()
	global_position.x = clampf(global_position.x + dir.x * speed * delta, -11.5, 11.5)
	global_position.z = clampf(global_position.z + dir.z * speed * delta, -9.2, 11.8)
	var desired_yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, desired_yaw, delta * 8.0)

	_walk_t += delta * speed * 3.5
	for i in range(legs.size()):
		var phase := 0.0 if (i == 0 or i == 3) else PI
		legs[i].rotation.x = sin(_walk_t + phase) * 0.52
	head_pivot.rotation.x = sin(_walk_t * 0.5) * 0.06


func _update_mood_ui() -> void:
	match state:
		State.PATROL:
			GameState.sheru_mood = "Guarding"
			mood_label.text = "GUARD"
			mood_label.modulate = Color("#FFD166")
		State.CURIOUS:
			GameState.sheru_mood = "Curious?"
			mood_label.text = "?"
			mood_label.modulate = Color("#FFB347")
		State.FETCH_BALL:
			GameState.sheru_mood = "Chasing Ball!"
			mood_label.text = "FETCH!"
			mood_label.modulate = Color("#4ECDC4")
		State.EATING:
			GameState.sheru_mood = "Yum Eating"
			mood_label.text = "YUM!"
			mood_label.modulate = Color("#55EFC4")
		State.NAPPING:
			GameState.sheru_mood = "Napping Zzz"
			mood_label.text = "Zzz..."
			mood_label.modulate = Color("#A29BFE")
		State.CHASE:
			GameState.sheru_mood = "Spotted You!"
			mood_label.text = "WOOF!"
			mood_label.modulate = Color("#FF6B6B")
		State.FRIEND_FOLLOW:
			GameState.sheru_mood = "Best Friend!"
			mood_label.text = "BFF <3"
			mood_label.modulate = Color("#FF78C4")

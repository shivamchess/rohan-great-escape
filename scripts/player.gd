class_name PlayerController
extends CharacterBody3D

## First-person kid-friendly stealth controller for Rohan (WASD, look, crouch, sprint, interact, throw, whistle, hide).

signal prompt_changed(text: String)
signal hit_flash(kind: String)

const WALK_SPEED := 4.8
const SPRINT_SPEED := 7.2
const CROUCH_SPEED := 2.6
const JUMP_VEL := 5.2
const GRAVITY := 15.0

var cam: Camera3D = null
var ray: RayCast3D = null
var head: Node3D = null
var col_shape: CollisionShape3D = null

var yaw: float = 0.0
var pitch: float = 0.0
var mouse_sens: float = 0.0028
var touch_sens: float = 0.0052
var touch_move_vec: Vector2 = Vector2.ZERO
var _touch_jump_queued: bool = false
var crouching: bool = false
var step_timer: float = 0.0
var current_target: Interactable = null
var _hide_spot: Interactable = null
var _saved_pos: Vector3 = Vector3.ZERO
var _bob_t: float = 0.0
var _shake_amp: float = 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1

	col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.62
	col_shape.shape = cap
	col_shape.position = Vector3(0, 0.81, 0)
	add_child(col_shape)

	head = Node3D.new()
	head.position = Vector3(0, 1.52, 0)
	add_child(head)

	cam = Camera3D.new()
	cam.fov = 72.0
	cam.near = 0.08
	cam.far = 160.0
	head.add_child(cam)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -3.4)
	ray.collision_mask = 2
	ray.collide_with_areas = true
	ray.collide_with_bodies = false
	cam.add_child(ray)


func reset_spawn() -> void:
	GameState.player_hiding = false
	_hide_spot = null
	crouching = false
	touch_move_vec = Vector2.ZERO
	_touch_jump_queued = false
	global_position = Vector3(-3.6, 3.55, 3.4)
	yaw = deg_to_rad(18.0) # Face Study Desk (28/100 Report Card), Bed & Doorway!
	pitch = deg_to_rad(-8.0)
	rotation.y = yaw
	head.rotation.x = pitch
	velocity = Vector3.ZERO
	_shake_amp = 0.0


func apply_touch_look(rel: Vector2) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	yaw -= rel.x * touch_sens
	pitch = clampf(pitch - rel.y * touch_sens, deg_to_rad(-72.0), deg_to_rad(72.0))
	rotation.y = yaw
	head.rotation.x = pitch


func trigger_mobile_interact() -> void:
	if GameState.mode == GameState.Mode.PLAYING:
		_try_interact()


func trigger_mobile_use() -> void:
	if GameState.mode == GameState.Mode.PLAYING:
		_try_use_selected_item()


func trigger_mobile_jump() -> void:
	if GameState.mode == GameState.Mode.PLAYING:
		_touch_jump_queued = true


func trigger_mobile_crouch() -> void:
	if GameState.mode == GameState.Mode.PLAYING and not GameState.player_hiding:
		crouching = not crouching
		GameState.player_crouching = crouching
		AudioMgr.play_sfx("ui_pop", -12.0, 0.78 if crouching else 1.1)


func trigger_mobile_whistle() -> void:
	if GameState.mode == GameState.Mode.PLAYING:
		_do_whistle()


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sens
		pitch = clampf(pitch - event.relative.y * mouse_sens, deg_to_rad(-72.0), deg_to_rad(72.0))
		rotation.y = yaw
		head.rotation.x = pitch
	if event.is_action_pressed("slot_1"):
		GameState.select_slot(0)
	elif event.is_action_pressed("slot_2"):
		GameState.select_slot(1)
	elif event.is_action_pressed("slot_3"):
		GameState.select_slot(2)
	elif event.is_action_pressed("slot_4"):
		GameState.select_slot(3)
	elif event.is_action_pressed("crouch") and not GameState.player_hiding:
		crouching = not crouching
		GameState.player_crouching = crouching
		AudioMgr.play_sfx("ui_pop", -12.0, 0.78 if crouching else 1.1)
	elif event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("use_item"):
		_try_use_selected_item()
	elif event.is_action_pressed("drop_item"):
		_try_drop_item()
	elif event.is_action_pressed("whistle"):
		_do_whistle()


func _physics_process(delta: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return

	# Check yard entry flag for messy caught ending!
	GameState.player_in_yard = global_position.z > 5.8 or absf(global_position.x) > 7.8

	# Camera shake decay
	if _shake_amp > 0.0:
		_shake_amp = max(0.0, _shake_amp - delta * 2.5)
		cam.h_offset = randf_range(-_shake_amp, _shake_amp) * 0.14
		cam.v_offset = randf_range(-_shake_amp, _shake_amp) * 0.14
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	if GameState.player_hiding:
		_update_raycast()
		return

	# Smooth crouch camera height
	var target_h := 0.96 if crouching else 1.52
	head.position.y = lerpf(head.position.y, target_h, delta * 10.0)

	# Gravity & Jump
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
		_touch_jump_queued = false
	elif Input.is_action_just_pressed("jump") or _touch_jump_queued:
		_touch_jump_queued = false
		velocity.y = JUMP_VEL
		NoiseMgr.emit_noise(global_position, 7.0, "footstep_loud", 0.45)

	# Movement input (keyboard + mobile virtual joystick!)
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_move_vec.length() > 0.08:
		iv = touch_move_vec
	var dir := (transform.basis * Vector3(iv.x, 0, iv.y)).normalized()
	var sprinting := (Input.is_action_pressed("sprint") or touch_move_vec.length() > 0.88) and not crouching and iv.y < -0.2
	var spd := CROUCH_SPEED if crouching else (SPRINT_SPEED if sprinting else WALK_SPEED)
	cam.fov = lerpf(cam.fov, 80.0 if (sprinting and dir.length() > 0.1) else 72.0, delta * 6.5)

	if dir.length() > 0.05:
		velocity.x = lerpf(velocity.x, dir.x * spd, delta * 12.0)
		velocity.z = lerpf(velocity.z, dir.z * spd, delta * 12.0)
		_bob_t += delta * (12.0 if sprinting else 8.0)
		cam.position.y = sin(_bob_t) * (0.045 if not crouching else 0.02)
		step_timer -= delta
		if step_timer <= 0.0 and is_on_floor():
			step_timer = 0.28 if sprinting else (0.58 if crouching else 0.42)
			AudioMgr.play_sfx("step", -16.0 if crouching else (-8.0 if sprinting else -12.0), randf_range(0.9, 1.12))
			if sprinting:
				NoiseMgr.emit_noise(global_position, 12.0, "footstep_loud", 0.65, true)
			elif not crouching:
				NoiseMgr.emit_noise(global_position, 5.2, "footstep_quiet", 0.22, false)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
		cam.position.y = lerpf(cam.position.y, 0.0, delta * 8.0)

	move_and_slide()

	# Check auto-escape if walking straight past open Front Gate into Party Street!
	if GameState.gate_unlocked and global_position.z > 13.6:
		AudioMgr.play_sfx("win", -3.0)
		if GameState.sheru_trust >= 90.0:
			GameState.trigger_ending("sheru_party")
		elif GameState.back_door_unlocked and not GameState.main_door_unlocked:
			GameState.trigger_ending("back_door_escape")
		else:
			GameState.trigger_ending("front_door_escape")

	_update_raycast()


func _update_raycast() -> void:
	if GameState.player_hiding and _hide_spot != null:
		current_target = _hide_spot
		prompt_changed.emit(_hide_spot.get_prompt())
		return
	ray.force_raycast_update()
	if ray.is_colliding():
		var col := ray.get_collider()
		if col != null and col.has_meta("interactable"):
			var it := col.get_meta("interactable") as Interactable
			if it != null:
				current_target = it
				prompt_changed.emit(it.get_prompt())
				return
	current_target = null
	prompt_changed.emit("")


func _try_interact() -> void:
	if GameState.player_hiding and _hide_spot != null:
		toggle_hide(_hide_spot)
		return
	if current_target != null:
		current_target.interact(self)


func toggle_hide(spot: Interactable) -> void:
	if GameState.player_hiding:
		GameState.player_hiding = false
		global_position = spot.hide_exit_pos
		col_shape.disabled = false
		_hide_spot = null
		AudioMgr.play_sfx("drawer", -7.0, 1.1)
		GameState.toast_requested.emit("Stepped out of %s." % spot.display_name, "info")
	else:
		_saved_pos = global_position
		GameState.player_hiding = true
		_hide_spot = spot
		global_position = spot.hide_camera_pos - Vector3(0, 1.4, 0)
		col_shape.disabled = true
		AudioMgr.play_sfx("drawer", -7.0, 0.85)
		GameState.toast_requested.emit("Hiding in %s! Shhh..." % spot.display_name, "good")


func _try_use_selected_item() -> void:
	var item_id := GameState.get_selected_item()
	if item_id == "":
		GameState.toast_requested.emit("No item selected! Explore drawers & tables.", "info")
		return
	var forward := -cam.global_transform.basis.z.normalized()
	var spawn_pos := cam.global_position + forward * 0.7
	match item_id:
		"ball", "squeaky", "biscuits", "milk", "alarm":
			GameState.remove_item(item_id)
			_throw_prop(item_id, spawn_pos, forward * 8.5 + Vector3(0, 2.8, 0))
		"notes":
			GameState.toast_requested.emit("Bring Study Notes to Rohan's Study Desk upstairs!", "info")
		"bedsheet", "ladder":
			GameState.toast_requested.emit("Bring this to Rohan's bedroom Escape Window!", "info")
		_:
			GameState.toast_requested.emit("Use this key on the matching locked door or gate!", "info")


func _try_drop_item() -> void:
	var item_id := GameState.get_selected_item()
	if item_id == "":
		return
	GameState.remove_item(item_id)
	var forward := -cam.global_transform.basis.z.normalized()
	_throw_prop(item_id, cam.global_position + forward * 0.65, forward * 2.5 + Vector3(0, 0.5, 0), true)


func _throw_prop(item_id: String, pos: Vector3, vel: Vector3, is_drop: bool = false) -> void:
	var rb := RigidBody3D.new()
	rb.position = pos
	rb.mass = 0.45
	var cs := CollisionShape3D.new()
	var ss := SphereShape3D.new()
	ss.radius = 0.16
	cs.shape = ss
	rb.add_child(cs)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15 if item_id in ["ball", "squeaky"] else 0.18
	sm.height = sm.radius * 2.0
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = GameState.ITEM_DEFS.get(item_id, {}).get("color", Color("#FFD166"))
	mat.roughness = 0.4
	mi.material_override = mat
	rb.add_child(mi)
	rb.set_meta("distraction_kind", item_id)
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	host.add_child(rb)
	rb.linear_velocity = vel

	if not is_drop:
		if item_id == "ball":
			AudioMgr.play_sfx("ball_bounce", -4.0)
			NoiseMgr.emit_noise(pos + vel * 0.35, 19.0, "ball", 0.72)
			GameState.toast_requested.emit("Threw Cricket Ball! Go fetch, Sheru!", "good")
		elif item_id == "squeaky":
			AudioMgr.play_sfx("squeak", -3.0)
			NoiseMgr.emit_noise(pos + vel * 0.35, 22.0, "squeaky", 0.8)
			GameState.toast_requested.emit("SQUEAK! Sheru's ears perked up!", "good")
		elif item_id == "biscuits":
			AudioMgr.play_sfx("munch", -4.0)
			NoiseMgr.emit_noise(pos + vel * 0.25, 20.0, "biscuits", 0.65)
			GameState.toast_requested.emit("Tossed yummy biscuits for Sheru!", "good")
		elif item_id == "milk":
			AudioMgr.play_sfx("pickup", -5.0)
			NoiseMgr.emit_noise(pos + vel * 0.25, 20.0, "milk", 0.62)
			GameState.toast_requested.emit("Left Warm Milk for Sheru — nap time soon!", "good")
		elif item_id == "alarm":
			GameState.toast_requested.emit("Alarm clock armed! Rings in 2.5 seconds!", "good")
			var timer := rb.get_tree().create_timer(2.5)
			timer.timeout.connect(func():
				if is_instance_valid(rb):
					AudioMgr.play_sfx("alarm", -2.0)
					NoiseMgr.emit_noise(rb.global_position, 26.0, "alarm", 0.96)
					rb.queue_free()
			)
	if item_id != "alarm":
		rb.get_tree().create_timer(10.0).timeout.connect(func():
			if is_instance_valid(rb):
				rb.queue_free()
		)


func _do_whistle() -> void:
	AudioMgr.play_sfx("whistle", -3.0)
	NoiseMgr.emit_noise(global_position, 22.0, "whistle", 0.82)
	GameState.toast_requested.emit("Whistled loudly to lure them over!", "info")


func trigger_bonk(kind: String) -> void:
	_shake_amp = 1.0
	hit_flash.emit(kind)


func get_look_point() -> Vector3:
	return cam.global_position

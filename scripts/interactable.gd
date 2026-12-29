class_name Interactable
extends Node3D

## Unified interactive object: drawers, items, doors, latches, hiding spots, appliances, window, bicycle, study desk.

enum Kind {
	ITEM_PICKUP,
	CONTAINER,
	DOOR,
	GATE,
	BATH_LATCH,
	APPLIANCE_TV,
	APPLIANCE_COOKER,
	APPLIANCE_SHOWER,
	HIDE_SPOT,
	ESCAPE_WINDOW,
	STUDY_DESK,
	BICYCLE,
	MOM_TALK,
}

@export var kind: Kind = Kind.ITEM_PICKUP
@export var display_name: String = "Object"
@export var item_id: String = ""
@export var contained_item: String = ""
@export var required_key: String = ""
@export var is_open: bool = false
@export var is_locked: bool = false
@export var is_on: bool = false
@export var hinge_angle_deg: float = 92.0
@export var slide_offset: Vector3 = Vector3(0, 0, 0.42)
@export var hide_camera_pos: Vector3 = Vector3.ZERO
@export var hide_exit_pos: Vector3 = Vector3.ZERO
@export var door_id: String = ""

var moving_part: Node3D = null
var visual_extra: Node3D = null
var ladder_visual: Node3D = null
var rope_visual: Node3D = null
var screen_mesh: MeshInstance3D = null
var _base_pos: Vector3 = Vector3.ZERO
var _base_rot_y: float = 0.0
var _opened_once: bool = false
var _spawned_item_node: Interactable = null
var _sfx_timer: float = 0.0
var _house_ref: Node = null


func setup_base_transform() -> void:
	if moving_part != null:
		_base_pos = moving_part.position
		_base_rot_y = moving_part.rotation.y


func get_prompt() -> String:
	match kind:
		Kind.ITEM_PICKUP:
			var nm := display_name
			if GameState.ITEM_DEFS.has(item_id):
				nm = GameState.ITEM_DEFS[item_id]["name"]
			return "[E] Pick up %s" % nm
		Kind.CONTAINER:
			if is_open:
				if contained_item != "":
					var nm2: String = GameState.ITEM_DEFS.get(contained_item, {}).get("name", contained_item)
					return "[E] Take %s" % nm2
				return "[E] Close %s" % display_name
			return "[E] Open %s" % display_name
		Kind.DOOR:
			if door_id == "bathroom" and GameState.bathroom_latched:
				return "Bathroom Bolted Shut!"
			if is_locked:
				var kn: String = GameState.ITEM_DEFS.get(required_key, {}).get("name", "Key")
				if GameState.has_item(required_key):
					return "[E] Unlock %s (%s)" % [display_name, kn]
				return "%s Locked — Need %s" % [display_name, kn]
			return "[E] %s %s" % ["Close" if is_open else "Open", display_name]
		Kind.GATE:
			if is_locked:
				if GameState.has_item(required_key):
					return "[E] Unlock Front Gate!"
				return "Gate Locked — Need Gate Key"
			return "[E] Run to Aarav's Party!"
		Kind.BATH_LATCH:
			if GameState.bathroom_latched:
				return "[E] Unbolt Bathroom Door"
			if GameState.mom_in_bathroom:
				return "[E] SLAM & BOLT MOM INSIDE!!"
			return "[E] Bolt Bathroom Door"
		Kind.APPLIANCE_TV:
			return "[E] Turn TV %s (Sound Lure)" % ("OFF" if is_on else "ON")
		Kind.APPLIANCE_COOKER:
			return "[E] Whistle Pressure Cooker! (Loud Lure)"
		Kind.APPLIANCE_SHOWER:
			return "[E] Turn Shower %s (Lures Mom!)" % ("OFF" if is_on else "ON")
		Kind.HIDE_SPOT:
			if GameState.player_hiding:
				return "[E] Come Out of %s" % display_name
			return "[E] Hide inside %s" % display_name
		Kind.ESCAPE_WINDOW:
			if GameState.window_ladder_placed:
				return "[E] Climb Down Wooden Ladder!"
			if GameState.window_rope_tied:
				return "[E] Rappel Down Bedsheet Rope!"
			if GameState.has_item("ladder"):
				return "[E] Place Wooden Ladder Here"
			if GameState.has_item("bedsheet"):
				return "[E] Tie Bedsheet Rope Here"
			return "[E] Jump Out Window (No Ladder!)"
		Kind.STUDY_DESK:
			if GameState.study_fixed:
				return "Maths Revised! Go Show Mom!"
			if GameState.has_item("notes"):
				return "[E] Fix 28/100 Marks with Notes!"
			return "Report Card: 28/100! (Find Study Notes)"
		Kind.BICYCLE:
			if GameState.gate_unlocked:
				return "[E] Ride Bicycle to the Party!"
			return "Unlock Front Gate first to ride out!"
		Kind.MOM_TALK:
			if GameState.study_fixed:
				return "[E] Show Fixed Test Sheet to Mom!"
			return "Mom looks busy... don't get spotted!"
	return "[E] Interact"


func interact(player: Node) -> void:
	match kind:
		Kind.ITEM_PICKUP:
			if GameState.add_item(item_id):
				AudioMgr.play_sfx("key_jingle" if item_id.begins_with("key_") else "pickup", -4.0)
				if item_id == "bedsheet":
					GameState.toast_requested.emit("Bedsheet ready! Tie it to Rohan's bedroom window!", "good")
				elif item_id == "ladder":
					GameState.toast_requested.emit("Got the Ladder! Place it at Rohan's bedroom window!", "good")
				queue_free()

		Kind.CONTAINER:
			if not is_open:
				is_open = true
				AudioMgr.play_sfx("drawer", -5.0)
				NoiseMgr.emit_noise(global_position, 6.5, "drawer", 0.35)
				if not _opened_once:
					_opened_once = true
					GameState.drawers_opened += 1
				_animate_open(true)
				if contained_item != "":
					var item_nm: String = GameState.ITEM_DEFS.get(contained_item, {}).get("name", contained_item)
					GameState.toast_requested.emit("Found %s inside %s!" % [item_nm, display_name], "good")
			else:
				if contained_item != "":
					if GameState.add_item(contained_item):
						AudioMgr.play_sfx("key_jingle" if contained_item.begins_with("key_") else "pickup", -4.0)
						contained_item = ""
						if visual_extra != null:
							visual_extra.visible = false
				else:
					is_open = false
					AudioMgr.play_sfx("drawer", -8.0, 0.9)
					_animate_open(false)

		Kind.DOOR:
			if door_id == "bathroom" and GameState.bathroom_latched:
				AudioMgr.play_sfx("door_bang", -4.0)
				GameState.toast_requested.emit("The outer bolt latch is keeping it shut!", "warn")
				return
			if is_locked:
				if GameState.has_item(required_key):
					is_locked = false
					is_open = true
					AudioMgr.play_sfx("unlock", -3.0)
					NoiseMgr.emit_noise(global_position, 7.5, "door", 0.4)
					if door_id == "main":
						GameState.main_door_unlocked = true
						GameState.toast_requested.emit("Main Door UNLOCKED! Now unlock the Front Gate!", "good")
					elif door_id == "back":
						GameState.back_door_unlocked = true
						GameState.toast_requested.emit("Back Door UNLOCKED! Sneak round to the gate!", "good")
					_animate_door(true)
				else:
					AudioMgr.play_sfx("drawer", -8.0, 0.7)
					var kn: String = GameState.ITEM_DEFS.get(required_key, {}).get("name", "Key")
					GameState.toast_requested.emit("Locked! Search drawers for %s." % kn, "warn")
			else:
				is_open = not is_open
				AudioMgr.play_sfx("drawer", -6.0, 1.1 if is_open else 0.85)
				NoiseMgr.emit_noise(global_position, 6.0, "door", 0.3)
				if door_id == "bathroom":
					GameState.bathroom_door_closed = not is_open
				_animate_door(is_open)

		Kind.GATE:
			if is_locked:
				if GameState.has_item(required_key):
					is_locked = false
					is_open = true
					GameState.gate_unlocked = true
					AudioMgr.play_sfx("unlock", -2.0)
					_animate_door(true)
					GameState.toast_requested.emit("Front Gate OPEN! Party time — step through or grab your bike!", "good")
				else:
					AudioMgr.play_sfx("drawer", -8.0, 0.7)
					GameState.toast_requested.emit("Find the Gate Key first!", "warn")
			else:
				AudioMgr.play_sfx("win", -3.0)
				if GameState.sheru_trust >= 90.0:
					GameState.trigger_ending("sheru_party")
				elif GameState.back_door_unlocked and not GameState.main_door_unlocked:
					GameState.trigger_ending("back_door_escape")
				else:
					GameState.trigger_ending("front_door_escape")

		Kind.BATH_LATCH:
			if GameState.bathroom_latched:
				GameState.bathroom_latched = false
				AudioMgr.play_sfx("unlock", -6.0, 0.85)
				if visual_extra != null:
					visual_extra.position.x = 0.0
				GameState.toast_requested.emit("Bathroom door unbolted.", "info")
				return
			# Slam bathroom door shut & slide outer bolt!
			if _house_ref != null and _house_ref.has_method("close_bathroom_door"):
				_house_ref.close_bathroom_door()
			GameState.bathroom_door_closed = true
			GameState.bathroom_latched = true
			AudioMgr.play_sfx("unlock", -2.0, 1.15)
			if visual_extra != null:
				visual_extra.position.x = 0.36
			if GameState.mom_in_bathroom:
				AudioMgr.play_sfx("door_bang", -2.0)
				GameState.toast_requested.emit("GOTCHA! Mom is LOCKED IN THE BATHROOM!!", "good")
				if _house_ref != null and _house_ref.has_method("on_mom_locked_bathroom"):
					_house_ref.on_mom_locked_bathroom()
			else:
				GameState.toast_requested.emit("Latch bolted! Lure Mom inside with the shower first!", "info")

		Kind.APPLIANCE_TV:
			is_on = not is_on
			GameState.tv_on = is_on
			if screen_mesh != null:
				var m := screen_mesh.material_override as StandardMaterial3D
				if m != null:
					if is_on:
						var tv_tex := load("res://assets/textures/tv_cartoon.png")
						m.albedo_texture = tv_tex
						m.albedo_color = Color.WHITE
						m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
						m.emission_enabled = false
					else:
						m.albedo_texture = null
						m.albedo_color = Color(0.12, 0.14, 0.18)
						m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
						m.emission_enabled = false
			if is_on:
				AudioMgr.play_sfx("tv", -3.0)
				NoiseMgr.emit_noise(global_position, 18.0, "tv", 0.78)
				GameState.toast_requested.emit("Cartoon TV blasting! Mom & Sheru will check it!", "good")
			else:
				AudioMgr.play_sfx("ui_pop", -6.0)

		Kind.APPLIANCE_COOKER:
			GameState.cooker_triggered_count += 1
			AudioMgr.play_sfx("cooker", -2.0)
			NoiseMgr.emit_noise(global_position, 22.0, "cooker", 0.92)
			GameState.toast_requested.emit("SEEEETIIII! Pressure cooker whistle alerted the house!", "good")
			_spawn_steam_puff()

		Kind.APPLIANCE_SHOWER:
			is_on = not is_on
			GameState.shower_on = is_on
			if visual_extra != null:
				visual_extra.visible = is_on
			if is_on:
				AudioMgr.play_sfx("shower", -4.0)
				NoiseMgr.emit_noise(global_position, 24.0, "shower", 0.85)
				GameState.toast_requested.emit("Shower ON! Wait for Mom to go inside, then bolt the door!", "good")
			else:
				AudioMgr.play_sfx("ui_pop", -6.0)

		Kind.HIDE_SPOT:
			if player != null and player.has_method("toggle_hide"):
				player.toggle_hide(self)

		Kind.ESCAPE_WINDOW:
			if GameState.window_ladder_placed:
				AudioMgr.play_sfx("win", -3.0)
				GameState.trigger_ending("ladder_escape")
			elif GameState.window_rope_tied:
				AudioMgr.play_sfx("win", -3.0)
				GameState.trigger_ending("rope_escape")
			elif GameState.has_item("ladder"):
				GameState.remove_item("ladder")
				GameState.window_ladder_placed = true
				if ladder_visual != null:
					ladder_visual.visible = true
				AudioMgr.play_sfx("unlock", -3.0)
				GameState.toast_requested.emit("Wooden Ladder placed! Interact again to climb down safely!", "good")
			elif GameState.has_item("bedsheet"):
				GameState.remove_item("bedsheet")
				GameState.window_rope_tied = true
				if rope_visual != null:
					rope_visual.visible = true
				AudioMgr.play_sfx("pickup", -3.0)
				GameState.toast_requested.emit("Bedsheet Rope tied! Interact again to rappel down!", "good")
			else:
				AudioMgr.play_sfx("boing", -2.0)
				GameState.trigger_ending("window_fall")

		Kind.STUDY_DESK:
			if GameState.study_fixed:
				GameState.toast_requested.emit("Already revised! Show your sheet to Mom downstairs!", "good")
			elif GameState.has_item("notes"):
				GameState.remove_item("notes")
				GameState.study_fixed = true
				AudioMgr.play_sfx("win", -4.0, 1.15)
				GameState.toast_requested.emit("Maths revised 28 -> 95! Go show Mom to earn the key!", "good")
			else:
				AudioMgr.play_sfx("ui_pop", -6.0)
				GameState.toast_requested.emit("Maths: 28/100! Find Study Notes in a drawer to fix it!", "info")

		Kind.BICYCLE:
			if GameState.gate_unlocked:
				AudioMgr.play_sfx("win", -2.0, 1.08)
				GameState.trigger_ending("bicycle_escape")
			else:
				AudioMgr.play_sfx("ui_pop", -6.0)
				GameState.toast_requested.emit("Unlock the Front Gate first so you can zoom out!", "warn")


func _process(delta: float) -> void:
	if GameState.mode != GameState.Mode.PLAYING:
		return
	if kind == Kind.APPLIANCE_TV and is_on:
		_sfx_timer -= delta
		if _sfx_timer <= 0.0:
			_sfx_timer = 3.2
			NoiseMgr.emit_noise(global_position, 18.0, "tv", 0.72, true)
	elif kind == Kind.APPLIANCE_SHOWER and is_on:
		_sfx_timer -= delta
		if _sfx_timer <= 0.0:
			_sfx_timer = 2.8
			NoiseMgr.emit_noise(global_position, 24.0, "shower", 0.78, true)


func _animate_open(open_state: bool) -> void:
	if moving_part == null:
		return
	var target := _base_pos + (slide_offset if open_state else Vector3.ZERO)
	var tw := moving_part.create_tween()
	tw.tween_property(moving_part, "position", target, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate_door(open_state: bool) -> void:
	if moving_part == null:
		return
	var target_y := _base_rot_y + (deg_to_rad(hinge_angle_deg) if open_state else 0.0)
	var tw := moving_part.create_tween()
	tw.tween_property(moving_part, "rotation:y", target_y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func force_close_door() -> void:
	is_open = false
	_animate_door(false)


func _spawn_steam_puff() -> void:
	for i in range(4):
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1, 1, 1, 0.85)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sp.mesh = sm
		sp.material_override = mat
		sp.position = global_position + Vector3(randf_range(-0.1, 0.1), 0.3, randf_range(-0.1, 0.1))
		var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_tree().root
		host.add_child(sp)
		var tw := sp.create_tween()
		tw.set_parallel(true)
		tw.tween_property(sp, "position:y", sp.position.y + 1.2 + i * 0.2, 0.7)
		tw.tween_property(sp, "scale", Vector3(2.2, 2.2, 2.2), 0.7)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.7)
		tw.set_parallel(false)
		tw.tween_callback(sp.queue_free)

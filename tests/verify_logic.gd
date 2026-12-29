extends SceneTree

## Headless verification test suite for Rohan's Great Escape (all 12 endings, loot randomization, AI states, saves).

var passed := 0
var failed := 0

func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", label)
	else:
		failed += 1
		printerr("[FAIL] ", label)


func _initialize() -> void:
	# Wait 2 frames for autoloads to initialize
	await process_frame
	await process_frame

	var scene := load("res://scenes/main.tscn") as PackedScene
	_check(scene != null, "Main scene loads cleanly")
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var gs := root.get_node("GameState")
	var nm := root.get_node("NoiseMgr")
	_check(gs != null and nm != null, "Autoloads GameState and NoiseMgr active")
	_check(gs.ENDINGS.size() == 12, "Catalog contains exactly 12 endings")
	_check(gs.ITEM_DEFS.size() >= 11, "Catalog contains >= 11 interactive items")

	# Test starting run & loot randomization
	main.start_new_run()
	await process_frame
	_check(gs.mode == gs.Mode.PLAYING, "Game transitions to PLAYING mode")
	_check(main.house._containers.size() >= 5, "House has >= 5 lootable containers/fridge")

	# Collect key verification from containers
	var found_items: Array[String] = []
	for c in main.house._containers:
		if c.contained_item != "":
			found_items.append(c.contained_item)
	_check(found_items.has("key_main"), "Main Door Key spawned in containers")
	_check(found_items.has("key_gate"), "Gate Key spawned in containers")
	_check(found_items.has("key_back"), "Back Door Key spawned in containers")
	_check(found_items.has("notes"), "Study Notes spawned in containers")
	_check(found_items.has("alarm"), "Alarm Clock spawned in containers")

	# Test Sheru biscuit & milk friendship reaction
	var before_trust: float = gs.sheru_trust
	nm.emit_noise(main.sheru.global_position, 15.0, "biscuits", 0.6, false)
	await process_frame
	_check(gs.sheru_trust > before_trust, "Sheru trust increases when fed biscuits")
	_check(main.sheru.state == SheruAI.State.EATING, "Sheru switches to EATING state on biscuits")

	# Test Mom shower lure -> locked bathroom
	nm.emit_noise(Vector3(5.8, 0.5, -4.3), 24.0, "shower", 0.85, false)
	await process_frame
	_check(main.mom.state == MomAI.State.CHECK_BATHROOM, "Mom responds to running shower by heading to Bathroom")

	# Test Mom chappal launch projectile
	main.mom.player_ref = main.player
	main.mom._launch_chappal()
	await process_frame
	_check(gs.chappals_thrown >= 1, "Mom launches spinning Flying Chappal projectile")

	# Test all 12 endings + dynamic tag generation
	var test_ids := [
		"front_door_escape", "back_door_escape", "ladder_escape", "rope_escape",
		"window_fall", "flying_chappal", "mom_locked_bathroom", "sheru_party",
		"bicycle_escape", "good_kid_study", "puppy_jail", "caught_messy"
	]
	gs.discovered_endings.clear()
	for eid in test_ids:
		gs.reset_run(123)
		gs.tv_on = (eid == "front_door_escape")
		gs.study_fixed = (eid == "good_kid_study")
		gs.chappals_dodged = 2 if eid == "flying_chappal" else 0
		gs.trigger_ending(eid)
		_check(gs.last_ending_payload.get("id", "") == eid, "Ending triggers: " + eid)
		_check(gs.last_ending_payload.get("tags", []).size() >= 1, "Dynamic tags generated for: " + eid)
	_check(gs.discovered_endings.size() == 12, "All 12 endings persisted to discovery dictionary")

	# Clean test save so player starts fresh!
	if FileAccess.file_exists(gs.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.SAVE_PATH))

	print("SUMMARY: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)

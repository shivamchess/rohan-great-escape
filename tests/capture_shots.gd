extends SceneTree

## Automated 3D screenshot capture tour for Rohan's Great Escape (OpenGL3 Compatibility + Xvfb).

const OUT_DIR := "/home/antigravity/rohan-party-escape/screenshots"
var main: Node = null
var gs: Node = null


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _shot(filename: String) -> void:
	await _wait_frames(6)
	var img := root.get_texture().get_image()
	var path := OUT_DIR.path_join(filename)
	var err := img.save_png(path)
	if err == OK:
		print("[SHOT] Saved ", path, " (", img.get_width(), "x", img.get_height(), ")")
	else:
		printerr("[SHOT FAIL] ", path, " err=", err)


func _place_cam(cam: Camera3D, pos: Vector3, look: Vector3) -> void:
	cam.current = true
	cam.position = pos
	cam.look_at(look, Vector3.UP)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	await _wait_frames(3)
	gs = root.get_node("GameState")
	# Pre-discover 3 endings so album screenshot looks vibrant & showcases unlocked + mystery cards!
	gs.discovered_endings = {
		"front_door_escape": true,
		"flying_chappal": true,
		"mom_locked_bathroom": true,
		"window_fall": true,
	}

	var scene := load("res://scenes/main.tscn") as PackedScene
	main = scene.instantiate()
	root.add_child(main)
	await _wait_frames(6)

	# 1. Title Screen — sunlit orbiting 3D Indian house & cute hero card
	await _shot("01_title_screen.png")

	# 2. Endings Album modal
	main.menus.open_album()
	await _shot("02_endings_album.png")
	main.menus.album_view.visible = false

	# Start gameplay!
	main.start_new_run()
	# Populate hotbar with cute showcase items
	gs.add_item("key_main")
	gs.add_item("biscuits")
	gs.add_item("ball")
	gs.add_item("bedsheet")
	await _wait_frames(4)

	# Make sure free camera doesn't lock mouse in headless capture
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var shot_cam := Camera3D.new()
	shot_cam.fov = 66.0
	main.add_child(shot_cam)

	# 3. Rohan's Bedroom — Mint walls, 28/100 Report Card, Study Desk, Bed & Bedsheet, Escape Window
	main.hud.set_prompt("[E] Fix 28/100 Marks with Notes!")
	_place_cam(shot_cam, Vector3(-3.8, 5.15, 4.5), Vector3(-1.5, 4.75, -0.35))
	await _shot("03_rohan_bedroom.png")

	# 4. Living Room Interior — Mandala rug, Teal Sofa, Cartoon TV ON, Lotus painting, Spinning Fan, Chappal rack!
	main.house.tv_unit.interact(main.player)
	gs.current_noise = 0.65
	main.hud.set_prompt("[E] Turn TV OFF (Sound Lure)")
	_place_cam(shot_cam, Vector3(-5.8, 1.85, 4.7), Vector3(-0.4, 1.15, 2.1))
	await _shot("04_living_room_tv.png")

	# 5. Kitchen & Bathroom Lure — Door open showing Mom standing inside Bathroom under running shower + red bolt latch!
	main.house.bathroom_door.is_open = true
	main.house.bathroom_door.moving_part.rotation.y = deg_to_rad(-92.0)
	main.mom.state = MomAI.State.CHECK_BATHROOM
	main.mom.state_timer = 10.0
	main.mom.global_position = Vector3(4.2, 0.0, -3.2)
	main.mom.rotation.y = deg_to_rad(-18.0)
	main.mom.speech_label.text = "Who left the shower on?!"
	main.mom.speech_label.modulate = Color("#74B9FF")
	gs.mom_in_bathroom = true
	if main.house.shower_water != null:
		main.house.shower_water.visible = true
	main.hud.set_prompt("[E] SLAM & BOLT MOM INSIDE!!")
	_place_cam(shot_cam, Vector3(3.15, 1.65, 2.5), Vector3(4.2, 1.15, -3.2))
	await _shot("05_kitchen_bathroom_trap.png")

	# 5b. Inside Bathroom close-up showcasing wet puddle shader, falling spray droplets, steam & glossy bucket!
	_place_cam(shot_cam, Vector3(2.5, 1.45, -1.7), Vector3(5.6, 0.72, -4.3))
	await _shot("13_bathroom_wet_puddle.png")

	# 6. Sheru Cute Close-up Eating Biscuits in Front Yard!
	main.sheru.global_position = Vector3(-1.4, 0.0, 8.6)
	main.sheru.target_pos = Vector3(-1.4, 0.0, 8.6)
	main.sheru.rotation.y = deg_to_rad(32.0)
	main.sheru.state = SheruAI.State.EATING
	main.sheru.state_timer = 10.0
	main.sheru._update_mood_ui()
	gs.sheru_trust = 92.0
	gs.current_noise = 0.25
	main.hud.set_prompt("")
	_place_cam(shot_cam, Vector3(-0.15, 1.05, 10.6), Vector3(-1.4, 0.55, 8.6))
	await _shot("06_sheru_closeup.png")

	# 7. Mom Throwing Spinning Flying Chappal Action Shot!
	main.mom.state = MomAI.State.CHAPPAL_WINDUP
	main.mom.state_timer = 5.0
	main.mom.global_position = Vector3(-2.6, 0.0, 8.6)
	main.mom.rotation.y = deg_to_rad(25.0)
	main.mom.right_arm.rotation.x = -2.15
	main.mom.chappal_hand.visible = false
	main.mom.speech_label.text = "HOLD STILL! CHAPPAL TIME!"
	main.mom.speech_label.modulate = Color("#FF6B6B")
	gs.current_noise = 0.92
	var proj := ChappalProjectile.new()
	proj.position = Vector3(-1.6, 1.48, 9.75)
	proj.velocity = Vector3(0.05, 0.02, 0.0)
	proj.rotation_degrees = Vector3(32, 38, 18)
	main.add_child(proj)
	proj._spawn_trail_puff()
	_place_cam(shot_cam, Vector3(-0.55, 1.65, 11.4), Vector3(-2.35, 1.35, 8.9))
	await _shot("07_flying_chappal_action.png")
	if is_instance_valid(proj):
		proj.queue_free()

	# 8. Backyard / Party Gate View — Open Gate & full Aarav's Birthday Party banner!
	main.house.escape_window.ladder_visual.visible = true
	main.house.front_gate.is_locked = false
	main.house.front_gate._animate_door(true)
	await _wait_frames(12)
	_place_cam(shot_cam, Vector3(0.0, 2.0, 10.6), Vector3(0.0, 3.6, 17.5))
	await _shot("08_party_gate_view.png")

	# 9. Ending Postcard: Oops! Forgot the Ladder!
	gs.tv_on = true
	gs.chappals_dodged = 2
	gs.elapsed_time = 64.0
	gs.trigger_ending("window_fall")
	await _shot("09_ending_window_fall.png")

	# 10. Ending Postcard: Flying Chappal Bullseye!
	gs.reset_run(42)
	gs.tv_on = true
	gs.cooker_triggered_count = 1
	gs.mom_in_bathroom = false
	gs.elapsed_time = 88.0
	gs.sheru_trust = 65.0
	gs.trigger_ending("flying_chappal")
	await _shot("10_ending_chappal.png")

	# 11. Ending Postcard: Mom Locked in Bathroom!
	gs.reset_run(42)
	gs.mom_in_bathroom = true
	gs.bathroom_latched = true
	gs.shower_on = true
	gs.elapsed_time = 52.0
	gs.trigger_ending("mom_locked_bathroom")
	await _shot("11_ending_bathroom_lock.png")

	# 12. Ending Postcard: Sheru Came to the Party!
	gs.reset_run(42)
	gs.sheru_trust = 100.0
	gs.window_ladder_placed = true
	gs.elapsed_time = 71.0
	gs.trigger_ending("sheru_party")
	await _shot("12_ending_sheru_party.png")

	# Clean test save so user starts fresh
	if FileAccess.file_exists(gs.SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.SAVE_PATH))

	print("All screenshots captured successfully!")
	quit(0)

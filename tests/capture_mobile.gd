extends SceneTree

func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame

func _initialize() -> void:
	await _wait_frames(3)
	var gs := root.get_node("GameState")
	var scene := load("res://scenes/main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _wait_frames(5)
	main.mobile_ui.force_show = true
	main.start_new_run()
	gs.add_item("key_main")
	gs.add_item("biscuits")
	gs.add_item("ball")
	gs.add_item("bedsheet")
	main.mobile_ui.visible = true
	main.mobile_ui.set_interact_highlighted(true)
	main.hud.set_prompt("[E] Fix 28/100 Marks with Notes!")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Hide desktop keycap hint in mobile preview
	for c in main.hud.root.get_children():
		if c is VBoxContainer and c.position.y > 500:
			for sub in c.get_children():
				if sub is PanelContainer and sub != main.hud.crouch_badge:
					sub.visible = false
	var cam := Camera3D.new()
	cam.fov = 68.0
	main.add_child(cam)
	cam.current = true
	cam.position = Vector3(-5.8, 1.85, 4.7)
	cam.look_at(Vector3(-0.4, 1.15, 2.1), Vector3.UP)
	await _wait_frames(8)
	var img := root.get_texture().get_image()
	img.save_png("/home/antigravity/rohan-party-escape/screenshots/14_mobile_touch_ui.png")
	print("[SHOT] Saved 14_mobile_touch_ui.png")
	quit(0)

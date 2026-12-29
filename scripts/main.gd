extends Node3D

## Root game orchestrator: wires HouseBuilder, Player, Sheru, Mom, live Title orbit camera, HudUI, MenusUI, and optional screenshot tour.

var house: HouseBuilder = null
var player: PlayerController = null
var sheru: SheruAI = null
var mom: MomAI = null
var hud: HudUI = null
var menus: MenusUI = null
var mobile_ui: MobileControls = null
var title_cam: Camera3D = null
var rings_root: Node3D = null
var _orbit_t: float = 0.0


func _ready() -> void:
	rings_root = Node3D.new()
	rings_root.name = "SoundRings"
	add_child(rings_root)
	NoiseMgr.ring_parent = rings_root

	house = HouseBuilder.new()
	house.name = "House"
	add_child(house)

	player = PlayerController.new()
	player.name = "Player"
	add_child(player)

	sheru = SheruAI.new()
	sheru.name = "Sheru"
	sheru.player_ref = player
	add_child(sheru)

	mom = MomAI.new()
	mom.name = "Mom"
	mom.player_ref = player
	add_child(mom)

	sheru.mom_ref = mom
	house.mom_ref = mom
	house.sheru_ref = sheru

	title_cam = Camera3D.new()
	title_cam.fov = 52.0
	title_cam.current = true
	add_child(title_cam)
	_update_title_camera(0.0)

	hud = HudUI.new()
	add_child(hud)
	mobile_ui = MobileControls.new()
	add_child(mobile_ui)
	menus = MenusUI.new()
	add_child(menus)

	player.prompt_changed.connect(func(txt: String):
		hud.set_prompt(txt)
		mobile_ui.set_interact_highlighted(txt != "")
	)
	player.hit_flash.connect(hud.trigger_flash)
	mobile_ui.interact_pressed.connect(player.trigger_mobile_interact)
	mobile_ui.use_pressed.connect(player.trigger_mobile_use)
	mobile_ui.jump_pressed.connect(player.trigger_mobile_jump)
	mobile_ui.crouch_toggled.connect(player.trigger_mobile_crouch)
	mobile_ui.whistle_pressed.connect(player.trigger_mobile_whistle)
	mobile_ui.look_dragged.connect(player.apply_touch_look)
	hud.pause_pressed.connect(_pause_game)
	menus.play_pressed.connect(start_new_run)
	menus.restart_pressed.connect(start_new_run)
	menus.resume_pressed.connect(_resume_game)
	menus.home_pressed.connect(go_home)

	GameState.set_mode(GameState.Mode.TITLE)


func _process(delta: float) -> void:
	if GameState.mode == GameState.Mode.TITLE:
		_orbit_t += delta * 0.16
		_update_title_camera(_orbit_t)
	elif GameState.mode == GameState.Mode.PLAYING and mobile_ui != null:
		player.touch_move_vec = mobile_ui.move_vec


func _update_title_camera(t: float) -> void:
	var ang := 0.42 + sin(t) * 0.22
	var radius := 24.5
	title_cam.position = Vector3(sin(ang) * radius + 5.5, 9.8, cos(ang) * radius + 4.5)
	title_cam.look_at(Vector3(-2.6, 3.0, 3.8), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if GameState.mode == GameState.Mode.PLAYING:
			_pause_game()
		elif GameState.mode == GameState.Mode.PAUSED:
			_resume_game()


func _is_mobile_platform() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")


func start_new_run() -> void:
	GameState.reset_run()
	house.reset_world_interactables()
	player.reset_spawn()
	sheru.reset_sheru()
	mom.reset_mom()
	player.cam.current = true
	GameState.set_mode(GameState.Mode.PLAYING)
	if not _is_mobile_platform():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	GameState.toast_requested.emit("Sneak out to Aarav's party! Use distractors & keys." if _is_mobile_platform() else "Sneak out to Aarav's party! Press [G] for ideas.", "good")


func _pause_game() -> void:
	GameState.set_mode(GameState.Mode.PAUSED)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _resume_game() -> void:
	GameState.set_mode(GameState.Mode.PLAYING)
	if not _is_mobile_platform():
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func go_home() -> void:
	GameState.set_mode(GameState.Mode.TITLE)
	title_cam.current = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

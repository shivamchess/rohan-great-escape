class_name MobileControls
extends CanvasLayer

## Cute & modern multi-touch mobile controls: left joystick, right swipe look, and rounded pastel action buttons.

signal interact_pressed()
signal use_pressed()
signal jump_pressed()
signal crouch_toggled()
signal whistle_pressed()
signal look_dragged(relative: Vector2)

var root: Control = null
var move_vec: Vector2 = Vector2.ZERO
var force_show: bool = false

var _joy_base: Panel = null
var _joy_knob: Panel = null
var _joy_center: Vector2 = Vector2.ZERO
var _joy_radius: float = 58.0
var _joy_finger: int = -1
var _look_finger: int = -1

var _btn_interact: Button = null
var _btn_crouch: Button = null
var _active: bool = false


func _ready() -> void:
	layer = 8
	_active = OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_joystick()
	_build_action_buttons()

	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed("title")


func should_show() -> bool:
	return _active or force_show


func _build_joystick() -> void:
	_joy_base = Panel.new()
	_joy_base.custom_minimum_size = Vector2(148, 148)
	_joy_base.size = Vector2(148, 148)
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.offset_left = 44
	_joy_base.offset_top = -190
	_joy_base.offset_right = 192
	_joy_base.offset_bottom = -42
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(1.0, 0.973, 0.925, 0.42)
	bsb.border_color = Color(1.0, 1.0, 1.0, 0.85)
	bsb.set_border_width_all(4)
	bsb.set_corner_radius_all(74)
	_joy_base.add_theme_stylebox_override("panel", bsb)
	root.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(62, 62)
	_joy_knob.position = Vector2(43, 43)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ksb := StyleBoxFlat.new()
	ksb.bg_color = Color(1.0, 0.42, 0.42, 0.92)
	ksb.border_color = UITheme.WHITE
	ksb.set_border_width_all(4)
	ksb.set_corner_radius_all(31)
	ksb.shadow_color = Color(0.18, 0.14, 0.10, 0.22)
	ksb.shadow_size = 8
	_joy_knob.add_theme_stylebox_override("panel", ksb)
	_joy_base.add_child(_joy_knob)


func _build_action_buttons() -> void:
	var cluster := Control.new()
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -280
	cluster.offset_top = -245
	cluster.offset_right = -24
	cluster.offset_bottom = -28
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cluster)

	# Big primary Interact button (top-right of cluster)
	_btn_interact = _round_btn("USE", UITheme.MINT, UITheme.WHITE, 78, 17, "res://assets/icons/play.svg")
	_btn_interact.position = Vector2(158, 56)
	_btn_interact.pressed.connect(func(): interact_pressed.emit())
	cluster.add_child(_btn_interact)

	# Jump button
	var btn_jump := _round_btn("JUMP", UITheme.SKY, UITheme.WHITE, 62, 13)
	btn_jump.position = Vector2(174, 146)
	btn_jump.pressed.connect(func(): jump_pressed.emit())
	cluster.add_child(btn_jump)

	# Throw / Use item button
	var btn_use := _round_btn("THROW", UITheme.MANGO, UITheme.INK, 66, 12, "res://assets/icons/ball.svg")
	btn_use.position = Vector2(82, 74)
	btn_use.pressed.connect(func(): use_pressed.emit())
	cluster.add_child(btn_use)

	# Sneak / Crouch toggle
	_btn_crouch = _round_btn("SNEAK", UITheme.CREAM_GLASS, UITheme.INK, 64, 12, "res://assets/icons/stealth.svg")
	_btn_crouch.position = Vector2(92, 148)
	_btn_crouch.pressed.connect(func(): crouch_toggled.emit())
	cluster.add_child(_btn_crouch)

	# Whistle sound lure button
	var btn_whistle := _round_btn("CALL", UITheme.CORAL, UITheme.WHITE, 58, 12, "res://assets/icons/sound.svg")
	btn_whistle.position = Vector2(150, -8)
	btn_whistle.pressed.connect(func(): whistle_pressed.emit())
	cluster.add_child(btn_whistle)


func _round_btn(label_txt: String, bg: Color, fg: Color, sz: int, font_sz: int, icon_path: String = "") -> Button:
	var b := Button.new()
	b.text = label_txt
	b.custom_minimum_size = Vector2(sz, sz)
	b.size = Vector2(sz, sz)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UITheme.title_font())
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_hover_color", fg)
	b.add_theme_color_override("font_pressed_color", fg)
	if icon_path != "":
		b.icon = load(icon_path)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var r := sz / 2
	var n := UITheme.pill_style(Color(bg.r, bg.g, bg.b, 0.90), UITheme.WHITE, r, 3)
	n.content_margin_left = 4
	n.content_margin_right = 4
	n.content_margin_top = 6
	n.content_margin_bottom = 4
	var p := UITheme.pill_style(bg.darkened(0.12), UITheme.WHITE, r, 3)
	p.content_margin_left = 4
	p.content_margin_right = 4
	p.content_margin_top = 6
	p.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", p)
	return b


func _process(_delta: float) -> void:
	if not visible:
		return
	var sb := _btn_crouch.get_theme_stylebox("normal") as StyleBoxFlat
	if sb != null:
		sb.bg_color = Color(0.42, 0.36, 0.90, 0.94) if GameState.player_crouching else Color(1.0, 0.973, 0.925, 0.88)
	_btn_crouch.add_theme_color_override("font_color", UITheme.WHITE if GameState.player_crouching else UITheme.INK)


func set_interact_highlighted(active: bool) -> void:
	var sb := _btn_interact.get_theme_stylebox("normal") as StyleBoxFlat
	if sb != null:
		sb.bg_color = Color(0.18, 0.86, 0.72, 0.98) if active else Color(0.31, 0.80, 0.77, 0.78)
		sb.border_color = UITheme.GOLD if active else UITheme.WHITE


func _input(event: InputEvent) -> void:
	if not visible or GameState.mode != GameState.Mode.PLAYING:
		return
	var vp_w := root.get_viewport_rect().size.x
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var base_rect := _joy_base.get_global_rect().grow(36.0)
		if st.pressed:
			if _joy_finger == -1 and base_rect.has_point(st.position):
				_joy_finger = st.index
				_joy_center = _joy_base.get_global_rect().get_center()
				_update_joy(st.position)
			elif _look_finger == -1 and st.position.x > vp_w * 0.36:
				_look_finger = st.index
		else:
			if st.index == _joy_finger:
				_joy_finger = -1
				move_vec = Vector2.ZERO
				_joy_knob.position = Vector2(43, 43)
			elif st.index == _look_finger:
				_look_finger = -1
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _joy_finger:
			_update_joy(sd.position)
		elif sd.index == _look_finger:
			look_dragged.emit(sd.relative)


func _update_joy(finger_pos: Vector2) -> void:
	var delta := finger_pos - _joy_center
	if delta.length() > _joy_radius:
		delta = delta.normalized() * _joy_radius
	move_vec = delta / _joy_radius
	_joy_knob.position = Vector2(43, 43) + delta


func _on_state_changed(st: String) -> void:
	visible = (st == "playing") and should_show()
	if not visible:
		move_vec = Vector2.ZERO
		_joy_finger = -1
		_look_finger = -1
		if _joy_knob != null:
			_joy_knob.position = Vector2(43, 43)

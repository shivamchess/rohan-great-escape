class_name HudUI
extends CanvasLayer

## Cute & modern pastel glass in-game HUD: hearts, timer, noise pill, Sheru/Mom badges, reticle, context prompt, 4-slot hotbar, toasts, and flash.

signal pause_pressed()

var root: Control = null
var hearts_box: HBoxContainer = null
var timer_label: Label = null
var noise_bar: ProgressBar = null
var noise_fill: StyleBoxFlat = null
var sheru_label: Label = null
var sheru_panel: PanelContainer = null
var mom_label: Label = null
var mom_panel: PanelContainer = null
var prompt_panel: PanelContainer = null
var prompt_label: Label = null
var hotbar_slots: Array[PanelContainer] = []
var hotbar_icons: Array[TextureRect] = []
var item_caption: Label = null
var crouch_badge: PanelContainer = null
var toast_container: VBoxContainer = null
var journal_card: PanelContainer = null
var flash_rect: ColorRect = null


func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_flash()
	_build_top_left()
	_build_top_right()
	_build_center_reticle_and_prompt()
	_build_bottom_hotbar()
	_build_bottom_left_controls()
	_build_journal_card()
	_build_toast_area()

	GameState.hearts_changed.connect(_on_hearts_changed)
	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.toast_requested.connect(_on_toast_requested)
	GameState.state_changed.connect(_on_state_changed)
	_on_hearts_changed(GameState.hearts, GameState.max_hearts)
	_on_inventory_changed(GameState.inventory, GameState.selected_slot)
	visible = false


func _build_flash() -> void:
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1.0, 0.42, 0.42, 0.0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)


func _build_top_left() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(22, 18)
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	col.add_child(top_row)

	# Hearts card
	var h_card := PanelContainer.new()
	h_card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.WHITE, 20, 3, 8))
	hearts_box = HBoxContainer.new()
	hearts_box.add_theme_constant_override("separation", 6)
	h_card.add_child(hearts_box)
	top_row.add_child(h_card)

	# Timer pill
	var t_card := PanelContainer.new()
	t_card.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.GOLD, UITheme.WHITE, 20, 3))
	timer_label = UITheme.make_label("00:00", 19, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	t_card.add_child(timer_label)
	top_row.add_child(t_card)

	# Noise Meter Pill
	var n_card := PanelContainer.new()
	n_card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.WHITE, 18, 3, 6))
	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 8)
	nh.add_child(UITheme.icon_rect("res://assets/icons/sound.svg", 24))
	noise_bar = ProgressBar.new()
	noise_bar.custom_minimum_size = Vector2(140, 16)
	noise_bar.show_percentage = false
	noise_bar.max_value = 100.0
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("#EDE2D3")
	bg_sb.set_corner_radius_all(8)
	noise_fill = StyleBoxFlat.new()
	noise_fill.bg_color = UITheme.MINT
	noise_fill.set_corner_radius_all(8)
	noise_bar.add_theme_stylebox_override("background", bg_sb)
	noise_bar.add_theme_stylebox_override("fill", noise_fill)
	nh.add_child(noise_bar)
	n_card.add_child(nh)
	col.add_child(n_card)


func _build_top_right() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	col.offset_left = -310
	col.offset_right = -22
	col.offset_top = 18
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)

	var top_h := HBoxContainer.new()
	top_h.alignment = BoxContainer.ALIGNMENT_END
	top_h.add_theme_constant_override("separation", 10)
	col.add_child(top_h)

	# Sheru Mood Pill
	sheru_panel = PanelContainer.new()
	sheru_panel.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.GOLD, 20, 3, 8))
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	sh.add_child(UITheme.icon_rect("res://assets/icons/dog.svg", 28))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", -2)
	sv.add_child(UITheme.make_label("SHERU", 11, UITheme.INK_SOFT, true))
	sheru_label = UITheme.make_label("Guarding", 15, UITheme.INK, true)
	sv.add_child(sheru_label)
	sh.add_child(sv)
	sheru_panel.add_child(sh)
	top_h.add_child(sheru_panel)

	# Pause icon button
	var pb := UITheme.make_button("", UITheme.CREAM_GLASS, UITheme.INK, 14, Vector2(50, 50), UITheme.WHITE)
	pb.icon = load("res://assets/icons/pause.svg")
	pb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb.expand_icon = true
	pb.pressed.connect(func(): pause_pressed.emit())
	top_h.add_child(pb)

	# Mom Status Pill
	var mom_wrap := HBoxContainer.new()
	mom_wrap.alignment = BoxContainer.ALIGNMENT_END
	mom_panel = PanelContainer.new()
	mom_panel.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.CORAL, 20, 3, 8))
	var mh := HBoxContainer.new()
	mh.add_theme_constant_override("separation", 8)
	mh.add_child(UITheme.icon_rect("res://assets/icons/mom.svg", 28))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", -2)
	mv.add_child(UITheme.make_label("MOM", 11, UITheme.INK_SOFT, true))
	mom_label = UITheme.make_label("Patrolling", 15, UITheme.INK, true)
	mv.add_child(mom_label)
	mh.add_child(mv)
	mom_panel.add_child(mh)
	mom_wrap.add_child(mom_panel)
	col.add_child(mom_wrap)


func _build_center_reticle_and_prompt() -> void:
	# Cute centered reticle dot
	var dot := Panel.new()
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -6
	dot.offset_right = 6
	dot.offset_top = -6
	dot.offset_bottom = 6
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(1, 1, 1, 0.92)
	dsb.border_color = UITheme.INK
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(6)
	dot.add_theme_stylebox_override("panel", dsb)
	root.add_child(dot)

	# Rounded context interaction pill beneath center
	var pwrap := CenterContainer.new()
	pwrap.set_anchors_preset(Control.PRESET_CENTER)
	pwrap.offset_left = -260
	pwrap.offset_right = 260
	pwrap.offset_top = 26
	pwrap.offset_bottom = 78
	pwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pwrap)

	prompt_panel = PanelContainer.new()
	prompt_panel.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.CREAM_GLASS, UITheme.INK, 20, 2))
	prompt_label = UITheme.make_label("[E] Interact", 17, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_panel.add_child(prompt_label)
	prompt_panel.visible = false
	pwrap.add_child(prompt_panel)


func _build_bottom_hotbar() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -126
	wrap.offset_bottom = -14
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(wrap)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	wrap.add_child(v)

	item_caption = UITheme.make_label("", 15, UITheme.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	item_caption.add_theme_color_override("font_outline_color", UITheme.INK)
	item_caption.add_theme_constant_override("outline_size", 5)
	v.add_child(item_caption)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	v.add_child(hb)

	hotbar_slots.clear()
	hotbar_icons.clear()
	for i in range(GameState.MAX_SLOTS):
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(72, 72)
		slot.mouse_filter = Control.MOUSE_FILTER_STOP
		slot.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.WHITE, 18, 3, 8))
		var idx := i
		slot.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
				GameState.select_slot(idx)
				AudioMgr.play_sfx("ui_pop", -12.0, 1.05)
		)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(42, 42)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		hb.add_child(slot)
		hotbar_slots.append(slot)
		hotbar_icons.append(icon)


func _build_bottom_left_controls() -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	v.offset_left = 22
	v.offset_top = -92
	v.offset_right = 350
	v.offset_bottom = -18
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)

	crouch_badge = PanelContainer.new()
	crouch_badge.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.BERRY, UITheme.WHITE, 16, 2))
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 6)
	ch.add_child(UITheme.icon_rect("res://assets/icons/stealth.svg", 20))
	ch.add_child(UITheme.make_label("SNEAKING QUIETLY", 13, UITheme.WHITE, true))
	crouch_badge.add_child(ch)
	crouch_badge.visible = false
	v.add_child(crouch_badge)

	var is_mob := OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile")
	var hint_p := PanelContainer.new()
	hint_p.add_theme_stylebox_override("panel", UITheme.pill_style(Color(0.18, 0.2, 0.22, 0.72), Color(1, 1, 1, 0.25), 14, 1))
	hint_p.add_child(UITheme.make_label("[C] Sneak   [V] Whistle   [F] Use/Throw   [G] Ideas", 13, UITheme.WHITE, false))
	hint_p.visible = not is_mob
	v.add_child(hint_p)


func _build_journal_card() -> void:
	journal_card = PanelContainer.new()
	journal_card.set_anchors_preset(Control.PRESET_TOP_LEFT)
	journal_card.position = Vector2(22, 138)
	journal_card.custom_minimum_size = Vector2(290, 0)
	journal_card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM_GLASS, UITheme.MINT, 18, 3, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.add_child(UITheme.make_label("PARTY ESCAPE IDEAS", 14, UITheme.MINT_DARK, true))
	v.add_child(UITheme.make_label("• Search drawers for Gate & Door Keys", 13, UITheme.INK))
	v.add_child(UITheme.make_label("• Feed Sheru biscuits, milk, or throw ball", 13, UITheme.INK))
	v.add_child(UITheme.make_label("• Turn ON shower & bolt Mom in bathroom!", 13, UITheme.INK))
	v.add_child(UITheme.make_label("• Bedroom window: Ladder / Rope / Oops!", 13, UITheme.INK))
	v.add_child(UITheme.make_label("• Fix 28/100 sheet with Study Notes!", 13, UITheme.INK))
	journal_card.add_child(v)
	journal_card.visible = false
	root.add_child(journal_card)


func _build_toast_area() -> void:
	toast_container = VBoxContainer.new()
	toast_container.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_container.offset_top = 20
	toast_container.offset_bottom = 180
	toast_container.alignment = BoxContainer.ALIGNMENT_BEGIN
	toast_container.add_theme_constant_override("separation", 8)
	toast_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_container)


func _process(_delta: float) -> void:
	if not visible:
		return
	timer_label.text = GameState.format_time(GameState.elapsed_time)
	noise_bar.value = GameState.current_noise * 100.0
	if GameState.current_noise > 0.72:
		noise_fill.bg_color = UITheme.CORAL
	elif GameState.current_noise > 0.42:
		noise_fill.bg_color = UITheme.MANGO
	else:
		noise_fill.bg_color = UITheme.MINT

	sheru_label.text = GameState.sheru_mood
	mom_label.text = GameState.mom_status
	var mom_alert := GameState.mom_status in ["Chasing You!", "CHAPPAL AIM!!", "Locked in Bath!"]
	(mom_panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UITheme.CORAL if mom_alert else UITheme.SKY
	crouch_badge.visible = GameState.player_crouching or GameState.player_hiding


func _unhandled_input(event: InputEvent) -> void:
	if GameState.mode == GameState.Mode.PLAYING and event.is_action_pressed("journal"):
		journal_card.visible = not journal_card.visible
		AudioMgr.play_sfx("ui_pop", -10.0)


func set_prompt(text: String) -> void:
	if text == "":
		prompt_panel.visible = false
	else:
		prompt_label.text = text
		prompt_panel.visible = true


func trigger_flash(kind: String) -> void:
	var c := Color(1.0, 0.42, 0.56, 0.5) if kind == "chappal" else Color(1.0, 0.82, 0.35, 0.45)
	flash_rect.color = c
	var tw := flash_rect.create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.42)


func _on_hearts_changed(hearts: int, max_h: int) -> void:
	for c in hearts_box.get_children():
		c.queue_free()
	for i in range(max_h):
		var p := "res://assets/icons/heart.svg" if i < hearts else "res://assets/icons/heart_empty.svg"
		hearts_box.add_child(UITheme.icon_rect(p, 26))


func _on_inventory_changed(items: Array, sel: int) -> void:
	for i in range(GameState.MAX_SLOTS):
		var sb := hotbar_slots[i].get_theme_stylebox("panel") as StyleBoxFlat
		if i == sel and i < items.size():
			sb.border_color = UITheme.MANGO
			sb.border_width_left = 4
			sb.border_width_right = 4
			sb.border_width_top = 4
			sb.border_width_bottom = 4
		else:
			sb.border_color = UITheme.WHITE
			sb.border_width_left = 3
			sb.border_width_right = 3
			sb.border_width_top = 3
			sb.border_width_bottom = 3
		if i < items.size():
			var iid: String = items[i]
			hotbar_icons[i].texture = load(GameState.ITEM_DEFS[iid]["icon"])
			hotbar_icons[i].visible = true
		else:
			hotbar_icons[i].visible = false
	if items.size() > 0 and sel < items.size():
		var cur: String = items[sel]
		item_caption.text = "%s — %s" % [GameState.ITEM_DEFS[cur]["name"], GameState.ITEM_DEFS[cur]["hint"]]
	else:
		item_caption.text = ""


func _on_toast_requested(msg: String, color_key: String) -> void:
	while toast_container.get_child_count() >= 2:
		var oldest := toast_container.get_child(0)
		toast_container.remove_child(oldest)
		oldest.queue_free()
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := PanelContainer.new()
	var bg := UITheme.SAGE if color_key == "good" else (UITheme.BLUSH if color_key == "warn" else UITheme.CREAM_GLASS)
	var bdr := UITheme.MINT if color_key == "good" else (UITheme.CORAL if color_key == "warn" else UITheme.SKY)
	p.add_theme_stylebox_override("panel", UITheme.pill_style(bg, bdr, 18, 3))
	p.add_child(UITheme.make_label(msg, 16, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	cc.add_child(p)
	toast_container.add_child(cc)
	cc.modulate.a = 0.0
	var tw := cc.create_tween()
	tw.tween_property(cc, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.6)
	tw.tween_property(cc, "modulate:a", 0.0, 0.45)
	tw.tween_callback(cc.queue_free)


func _on_state_changed(st: String) -> void:
	visible = (st == "playing")

class_name MenusUI
extends CanvasLayer

## Cute & modern Title Screen, Ending Postcard (with dynamic life tags!), 12-Ending Album, How To Play, and Pause modals.

signal play_pressed()
signal restart_pressed()
signal resume_pressed()
signal home_pressed()

var root: Control = null
var title_view: Control = null
var ending_view: Control = null
var album_view: Control = null
var controls_view: Control = null
var pause_view: Control = null

var diff_cozy_btn: Button = null
var diff_norm_btn: Button = null
var title_album_btn: Button = null

# Ending dynamic nodes
var end_card: PanelContainer = null
var end_new_pill: PanelContainer = null
var end_icon: TextureRect = null
var end_title: Label = null
var end_sub: Label = null
var end_story: Label = null
var end_meta: Label = null
var end_tags_flow: HFlowContainer = null
var end_stars_box: HBoxContainer = null
var album_grid: GridContainer = null
var album_progress: Label = null


func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	_build_title_view()
	_build_ending_view()
	_build_album_view()
	_build_controls_view()
	_build_pause_view()

	GameState.state_changed.connect(_on_state_changed)
	GameState.ending_triggered.connect(show_ending)
	_on_state_changed("title")


func _build_title_view() -> void:
	title_view = Control.new()
	title_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(title_view)

	# Floating soft left-bottom hero card so the sunlit 3D Indian house shines on the right!
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	card.offset_left = 54
	card.offset_right = 560
	card.offset_top = -230
	card.offset_bottom = 230
	card.add_theme_stylebox_override("panel", UITheme.card_style(Color(1.0, 0.973, 0.925, 0.93), UITheme.WHITE, 28, 4, 20))
	title_view.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)

	# Cute eyebrow pill
	var eb_wrap := HBoxContainer.new()
	var eb := PanelContainer.new()
	eb.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.BLUSH, UITheme.CORAL, 16, 2))
	var ebh := HBoxContainer.new()
	ebh.add_theme_constant_override("separation", 6)
	ebh.add_child(UITheme.icon_rect("res://assets/icons/party.svg", 20))
	ebh.add_child(UITheme.make_label("KID-FRIENDLY 3D SANDBOX", 13, UITheme.CORAL_DARK, true))
	eb.add_child(ebh)
	eb_wrap.add_child(eb)
	v.add_child(eb_wrap)

	# Big bouncy title
	var t := UITheme.make_label("Rohan's\nGreat Escape!", 48, UITheme.INK, true)
	t.add_theme_constant_override("line_spacing", -8)
	v.add_child(t)

	# Funny story hook
	var desc := UITheme.make_label("Maths: 28/100. Grounded from Aarav's party!\nOutsmart Sheru, make noise lures, dodge Mom's flying chappal & discover 12 wild endings.", 16, UITheme.INK_SOFT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)

	# Difficulty pills
	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 10)
	diff_cozy_btn = UITheme.make_button("Cozy (4 Hearts)", UITheme.MINT, UITheme.WHITE, 15, Vector2(165, 40))
	diff_norm_btn = UITheme.make_button("Normal (3 Hearts)", UITheme.CREAM, UITheme.INK, 15, Vector2(175, 40), UITheme.INK_SOFT)
	diff_cozy_btn.pressed.connect(func():
		GameState.set_difficulty("cozy")
		_refresh_diff_btns()
		AudioMgr.play_sfx("ui_pop", -6.0)
	)
	diff_norm_btn.pressed.connect(func():
		GameState.set_difficulty("normal")
		_refresh_diff_btns()
		AudioMgr.play_sfx("ui_pop", -6.0)
	)
	d_row.add_child(diff_cozy_btn)
	d_row.add_child(diff_norm_btn)
	v.add_child(d_row)
	_refresh_diff_btns()

	# Primary PLAY button
	var play_btn := UITheme.make_button("PLAY NOW!", UITheme.CORAL, UITheme.WHITE, 24, Vector2(260, 60), UITheme.WHITE)
	play_btn.icon = load("res://assets/icons/play.svg")
	play_btn.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -4.0, 1.1)
		play_pressed.emit()
	)
	v.add_child(play_btn)

	# Secondary row
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	title_album_btn = UITheme.make_button("Endings (%d/12)" % GameState.discovered_endings.size(), UITheme.MANGO, UITheme.INK, 16, Vector2(180, 44), UITheme.WHITE)
	title_album_btn.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -5.0)
		open_album()
	)
	var how_btn := UITheme.make_button("How to Play", UITheme.SKY, UITheme.WHITE, 16, Vector2(160, 44), UITheme.WHITE)
	how_btn.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -5.0)
		controls_view.visible = true
	)
	sub_row.add_child(title_album_btn)
	sub_row.add_child(how_btn)
	v.add_child(sub_row)

	# Bottom-right floating cute teaser pills!
	var teasers := HBoxContainer.new()
	teasers.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	teasers.offset_left = -560
	teasers.offset_right = -36
	teasers.offset_top = -66
	teasers.offset_bottom = -22
	teasers.alignment = BoxContainer.ALIGNMENT_END
	teasers.add_theme_constant_override("separation", 10)
	title_view.add_child(teasers)
	for pair in [["dog.svg", "Befriend Sheru"], ["chappal.svg", "Flying Chappal"], ["shower.svg", "Trap Mom"]]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.CREAM_GLASS, UITheme.WHITE, 18, 2))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		h.add_child(UITheme.icon_rect("res://assets/icons/" + pair[0], 20))
		h.add_child(UITheme.make_label(pair[1], 14, UITheme.INK, true))
		p.add_child(h)
		teasers.add_child(p)


func _refresh_diff_btns() -> void:
	var cozy := GameState.difficulty == "cozy"
	diff_cozy_btn.add_theme_stylebox_override("normal", UITheme.pill_style(UITheme.MINT if cozy else UITheme.WHITE, UITheme.MINT_DARK if cozy else Color("#DDD"), 20, 3))
	diff_cozy_btn.add_theme_color_override("font_color", UITheme.WHITE if cozy else UITheme.INK_SOFT)
	diff_norm_btn.add_theme_stylebox_override("normal", UITheme.pill_style(UITheme.BERRY if not cozy else UITheme.WHITE, UITheme.INK if not cozy else Color("#DDD"), 20, 3))
	diff_norm_btn.add_theme_color_override("font_color", UITheme.WHITE if not cozy else UITheme.INK_SOFT)


func _build_ending_view() -> void:
	ending_view = ColorRect.new()
	ending_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_view.color = Color(0.14, 0.16, 0.22, 0.56)
	ending_view.visible = false
	root.add_child(ending_view)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ending_view.add_child(cc)

	end_card = PanelContainer.new()
	end_card.custom_minimum_size = Vector2(640, 0)
	end_card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM, UITheme.CORAL, 30, 5, 24))
	cc.add_child(end_card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	end_card.add_child(v)

	# New discovery pill
	var new_wrap := CenterContainer.new()
	end_new_pill = PanelContainer.new()
	end_new_pill.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.GOLD, UITheme.WHITE, 16, 2))
	end_new_pill.add_child(UITheme.make_label("NEW ENDING UNLOCKED!", 13, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	new_wrap.add_child(end_new_pill)
	v.add_child(new_wrap)

	# Icon badge circle
	var icon_wrap := CenterContainer.new()
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(96, 96)
	badge.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.WHITE, UITheme.MANGO, 48, 4))
	end_icon = UITheme.icon_rect("res://assets/icons/party.svg", 64)
	badge.add_child(end_icon)
	icon_wrap.add_child(badge)
	v.add_child(icon_wrap)

	end_title = UITheme.make_label("Ending Title", 38, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(end_title)
	end_sub = UITheme.make_label("Subtitle", 17, UITheme.CORAL_DARK, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(end_sub)

	end_stars_box = HBoxContainer.new()
	end_stars_box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_stars_box.add_theme_constant_override("separation", 8)
	v.add_child(end_stars_box)

	end_story = UITheme.make_label("", 17, UITheme.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
	end_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(end_story)

	end_meta = UITheme.make_label("", 15, UITheme.BERRY, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(end_meta)

	var tags_title := UITheme.make_label("REAL-LIFE RUN DETAILS", 12, UITheme.INK_SOFT, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(tags_title)

	end_tags_flow = HFlowContainer.new()
	end_tags_flow.alignment = FlowContainer.ALIGNMENT_CENTER
	end_tags_flow.add_theme_constant_override("h_separation", 8)
	end_tags_flow.add_theme_constant_override("v_separation", 8)
	v.add_child(end_tags_flow)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	var replay := UITheme.make_button("PLAY AGAIN", UITheme.CORAL, UITheme.WHITE, 19, Vector2(180, 52), UITheme.WHITE)
	replay.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -5.0)
		restart_pressed.emit()
	)
	var alb := UITheme.make_button("ALL ENDINGS", UITheme.MANGO, UITheme.INK, 18, Vector2(175, 52), UITheme.WHITE)
	alb.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -5.0)
		open_album()
	)
	var home := UITheme.make_button("HOME", UITheme.SKY, UITheme.WHITE, 18, Vector2(120, 52), UITheme.WHITE)
	home.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -5.0)
		home_pressed.emit()
	)
	btn_row.add_child(replay)
	btn_row.add_child(alb)
	btn_row.add_child(home)
	v.add_child(btn_row)


func _build_album_view() -> void:
	album_view = ColorRect.new()
	album_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	album_view.color = Color(0.14, 0.16, 0.22, 0.62)
	album_view.visible = false
	root.add_child(album_view)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	album_view.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(960, 560)
	card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM, UITheme.GOLD, 28, 4, 24))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var hdr := HBoxContainer.new()
	hdr.add_child(UITheme.icon_rect("res://assets/icons/trophy.svg", 36))
	hdr.add_child(UITheme.make_label("  ENDINGS ALBUM", 30, UITheme.INK, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(spacer)
	album_progress = UITheme.make_label("0 / 12 Found", 18, UITheme.CORAL_DARK, true)
	hdr.add_child(album_progress)
	var close_b := UITheme.make_button("Close", UITheme.CORAL, UITheme.WHITE, 16, Vector2(100, 40))
	close_b.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -6.0)
		album_view.visible = false
	)
	hdr.add_child(close_b)
	v.add_child(hdr)

	album_grid = GridContainer.new()
	album_grid.columns = 4
	album_grid.add_theme_constant_override("h_separation", 12)
	album_grid.add_theme_constant_override("v_separation", 12)
	v.add_child(album_grid)


func open_album() -> void:
	for c in album_grid.get_children():
		c.queue_free()
	var count := 0
	for eid in GameState.ENDINGS.keys():
		var data: Dictionary = GameState.ENDINGS[eid]
		var found := GameState.discovered_endings.has(eid)
		if found:
			count += 1
		var cell := PanelContainer.new()
		cell.custom_minimum_size = Vector2(218, 128)
		var border_col: Color = data["accent"] if found else Color("#D8CEC0")
		var bg_col: Color = UITheme.WHITE if found else Color("#F1E9DC")
		cell.add_theme_stylebox_override("panel", UITheme.card_style(bg_col, border_col, 18, 3, 6))
		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		var iw := CenterContainer.new()
		iw.add_child(UITheme.icon_rect(data["icon"] if found else "res://assets/icons/lock.svg", 36))
		cv.add_child(iw)
		cv.add_child(UITheme.make_label(data["title"] if found else "???", 14, UITheme.INK if found else UITheme.INK_SOFT, true, HORIZONTAL_ALIGNMENT_CENTER))
		var hl := UITheme.make_label(data["subtitle"] if found else data["hint"], 11, UITheme.INK_SOFT, false, HORIZONTAL_ALIGNMENT_CENTER)
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(hl)
		cell.add_child(cv)
		album_grid.add_child(cell)
	album_progress.text = "%d / %d Found  " % [count, GameState.ENDINGS.size()]
	album_view.visible = true


func _build_controls_view() -> void:
	controls_view = ColorRect.new()
	controls_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls_view.color = Color(0.14, 0.16, 0.22, 0.62)
	controls_view.visible = false
	root.add_child(controls_view)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	controls_view.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM, UITheme.SKY, 28, 4, 24))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	v.add_child(UITheme.make_label("HOW TO PLAY", 28, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
	var rows := [
		["WASD / Arrows", "Walk around the cozy house"],
		["Mouse", "Look around"],
		["E", "Open drawers, pick up items, doors, shower, latch!"],
		["C", "Crouch stealth (quiet footsteps!)"],
		["Shift", "Sprint (faster, makes louder footsteps)"],
		["F", "Use / Throw selected item (ball, biscuits, alarm!)"],
		["V", "Whistle loudly to lure Mom or Sheru!"],
		["Q / 1-4", "Drop item / Select hotbar pocket"],
		["G", "Toggle Party Escape Ideas card"],
	]
	for r in rows:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		var kp := PanelContainer.new()
		kp.custom_minimum_size = Vector2(142, 34)
		kp.add_theme_stylebox_override("panel", UITheme.pill_style(UITheme.GOLD, UITheme.WHITE, 12, 2))
		kp.add_child(UITheme.make_label(r[0], 14, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(kp)
		h.add_child(UITheme.make_label(r[1], 15, UITheme.INK_SOFT))
		v.add_child(h)

	var close_wrap := CenterContainer.new()
	var cb := UITheme.make_button("GOT IT!", UITheme.MINT, UITheme.WHITE, 18, Vector2(160, 46))
	cb.pressed.connect(func():
		AudioMgr.play_sfx("ui_pop", -6.0)
		controls_view.visible = false
	)
	close_wrap.add_child(cb)
	v.add_child(close_wrap)


func _build_pause_view() -> void:
	pause_view = ColorRect.new()
	pause_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_view.color = Color(0.14, 0.16, 0.22, 0.52)
	pause_view.visible = false
	root.add_child(pause_view)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_view.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	card.add_theme_stylebox_override("panel", UITheme.card_style(UITheme.CREAM, UITheme.WHITE, 28, 4, 20))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	v.add_child(UITheme.make_label("PAUSED", 30, UITheme.INK, true, HORIZONTAL_ALIGNMENT_CENTER))

	var rb := UITheme.make_button("RESUME", UITheme.MINT, UITheme.WHITE, 19, Vector2(220, 50))
	rb.pressed.connect(func(): resume_pressed.emit())
	var re := UITheme.make_button("RESTART RUN", UITheme.MANGO, UITheme.INK, 18, Vector2(220, 48))
	re.pressed.connect(func(): restart_pressed.emit())
	var ab := UITheme.make_button("ENDINGS ALBUM", UITheme.SKY, UITheme.WHITE, 17, Vector2(220, 46))
	ab.pressed.connect(func(): open_album())
	var hm := UITheme.make_button("HOME", UITheme.CORAL, UITheme.WHITE, 17, Vector2(220, 46))
	hm.pressed.connect(func(): home_pressed.emit())
	for b in [rb, re, ab, hm]:
		var cw := CenterContainer.new()
		cw.add_child(b)
		v.add_child(cw)


func show_ending(data: Dictionary) -> void:
	var accent: Color = data.get("accent", UITheme.CORAL)
	(end_card.get_theme_stylebox("panel") as StyleBoxFlat).border_color = accent
	end_new_pill.visible = bool(data.get("new_discovery", false))
	end_icon.texture = load(data.get("icon", "res://assets/icons/party.svg"))
	end_title.text = data.get("title", "Ending")
	end_sub.text = data.get("subtitle", "")
	end_sub.add_theme_color_override("font_color", accent.darkened(0.2))
	end_story.text = data.get("story", "")
	end_meta.text = "Time: %s  •  Endings Found: %d / %d" % [
		GameState.format_time(float(data.get("time", 0.0))),
		int(data.get("discovered_count", 1)),
		int(data.get("total_endings", 12)),
	]
	for c in end_stars_box.get_children():
		c.queue_free()
	var stars := int(data.get("stars", 1))
	for i in range(3):
		var p := UITheme.pill_style(UITheme.GOLD if i < stars else Color("#E8E0D4"), UITheme.WHITE, 14, 2)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", p)
		pc.add_child(UITheme.make_label("★" if i < stars else "☆", 20, UITheme.INK if i < stars else UITheme.INK_SOFT, true))
		end_stars_box.add_child(pc)

	for c in end_tags_flow.get_children():
		c.queue_free()
	var t_cols := [UITheme.SAGE, UITheme.BLUSH, Color("#FFF3B0"), Color("#E8E2FF")]
	var tags: Array = data.get("tags", [])
	for i in range(tags.size()):
		var tp := PanelContainer.new()
		tp.add_theme_stylebox_override("panel", UITheme.pill_style(t_cols[i % t_cols.size()], UITheme.WHITE, 14, 2))
		tp.add_child(UITheme.make_label(str(tags[i]), 13, UITheme.INK, true))
		end_tags_flow.add_child(tp)

	ending_view.visible = true
	title_album_btn.text = "Endings (%d/12)" % GameState.discovered_endings.size()


func _on_state_changed(st: String) -> void:
	title_view.visible = (st == "title")
	pause_view.visible = (st == "paused")
	ending_view.visible = (st == "ending")
	if st == "title":
		album_view.visible = false
		controls_view.visible = false
		title_album_btn.text = "Endings (%d/12)" % GameState.discovered_endings.size()

extends CanvasLayer
## All menus + touch HUD, built in code. Arabic (Cairo font) / English.

var main: Node = null
var font: Font
var overlay: Control
var menu_panel: PanelContainer
var help_panel: PanelContainer
var settings_panel: PanelContainer
var pause_panel: PanelContainer
var result_panel: PanelContainer
var hud_root: Control
var title_label: Label
var subtitle_label: Label
var stats_label: Label
var play_button: Button
var help_button: Button
var settings_button: Button
var info_button: Button
var info_panel: PanelContainer
var info_open := false
var info_link_buttons: Array = []
var status_label: Label
var feed_label: Label
var banner_label: Label
var weapon_label: Label
var ammo_label: Label
var heal_button: Control
var pickup_button: Button
var vehicle_button: Button
var attach_label: Label
var weapon_cards: Array = []
var aim_press_msec := 0
var layout_buttons := {}
var editing_layout := false
var selected_button: Control = null
var editor_panel: PanelContainer
var editor_slider: HSlider
var editor_title: Label
var prone_button: Control
var throw_button: Control
var aim_before_press := false
var fire_button: Control
var aim_button: Control
var crouch_button: Control
var sprint_button: Control
var result_title: Label
var result_body: Label
var settings_return_pause := false
var joy_index := -1
var joy_origin := Vector2.ZERO
var look_index := -1
var look_last := Vector2.ZERO

class Overlay:
	extends Control
	var hud: CanvasLayer
	func _draw() -> void:
		if hud:
			hud.draw_overlay(self)

class RoundButton:
	extends Control
	signal down
	signal up
	signal tapped
	signal dragged(relative: Vector2)
	var icon := "fire"
	var label_text := ""
	var active := false
	var accent := false
	var font: Font
	var is_down := false
	var touch_index := -1
	var edit_mode := false
	var layout_name := ""
	signal selected(btn: Control)
	func _init(p_icon: String = "fire", p_font: Font = null) -> void:
		icon = p_icon
		font = p_font
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed and not is_down:
				is_down = true
				touch_index = touch.index
				if edit_mode:
					selected.emit(self)
				else:
					down.emit()
			elif not touch.pressed and touch.index == touch_index:
				is_down = false
				touch_index = -1
				if not edit_mode:
					up.emit()
					tapped.emit()
			accept_event()
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			if is_down and drag.index == touch_index:
				if edit_mode:
					position += drag.relative
				else:
					dragged.emit(drag.relative)
			accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and not is_down:
					is_down = true
					if edit_mode:
						selected.emit(self)
					else:
						down.emit()
				elif not mb.pressed and is_down:
					is_down = false
					if not edit_mode:
						up.emit()
						tapped.emit()
				accept_event()
		elif event is InputEventMouseMotion and is_down:
			if edit_mode:
				position += (event as InputEventMouseMotion).relative
			else:
				dragged.emit((event as InputEventMouseMotion).relative)
			accept_event()
	func _process(_delta: float) -> void:
		queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 2.0
		var bg := Color(0.95, 0.48, 0.14, 0.62) if accent else Color(0.06, 0.09, 0.12, 0.46)
		if active:
			bg = Color(0.98, 0.62, 0.16, 0.78)
		if is_down:
			bg = bg.lightened(0.25)
		draw_circle(c, r, bg)
		draw_arc(c, r - 1.0, 0, TAU, 56,
			Color(1, 0.85, 0.3, 0.95) if edit_mode else Color(1, 1, 1, 0.65),
			3.2 if edit_mode else 2.2)
		draw_arc(c, r * 0.78, 0, TAU, 48, Color(1, 1, 1, 0.20), 1.6)
		_draw_icon(c, r)
		if label_text != "" and font:
			var fs := int(clampf(r * 0.34, 13.0, 22.0))
			draw_string(font, Vector2(c.x - r, c.y + r * 0.74), label_text,
				HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fs, Color(1, 1, 1, 0.92))
	func _draw_icon(c: Vector2, r: float) -> void:
		var col := Color(1, 1, 1, 0.95)
		var u := r / 50.0
		match icon:
			"fire":
				var pts := PackedVector2Array([
					c + Vector2(-9, 20) * u, c + Vector2(-9, -8) * u,
					c + Vector2(0, -26) * u, c + Vector2(9, -8) * u,
					c + Vector2(9, 20) * u])
				draw_colored_polygon(pts, col)
				draw_rect(Rect2(c + Vector2(-11, 20) * u, Vector2(22, 7) * u),
					Color(1, 0.8, 0.35, 0.95))
			"scope":
				draw_arc(c, 21 * u, 0, TAU, 40, col, 3.4 * u)
				draw_line(c + Vector2(-30, 0) * u, c + Vector2(-12, 0) * u, col, 3.4 * u)
				draw_line(c + Vector2(12, 0) * u, c + Vector2(30, 0) * u, col, 3.4 * u)
				draw_line(c + Vector2(0, -30) * u, c + Vector2(0, -12) * u, col, 3.4 * u)
				draw_line(c + Vector2(0, 12) * u, c + Vector2(0, 30) * u, col, 3.4 * u)
				draw_circle(c, 3.4 * u, Color(1, 0.45, 0.3))
			"jump":
				draw_circle(c + Vector2(2, -20) * u, 7 * u, col)
				draw_line(c + Vector2(0, -12) * u, c + Vector2(-4, 6) * u, col, 5 * u)
				draw_line(c + Vector2(-4, 6) * u, c + Vector2(-16, 20) * u, col, 5 * u)
				draw_line(c + Vector2(-4, 6) * u, c + Vector2(10, 14) * u, col, 5 * u)
				draw_line(c + Vector2(0, -8) * u, c + Vector2(16, -18) * u, col, 5 * u)
				draw_line(c + Vector2(-24, 28) * u, c + Vector2(24, 28) * u,
					Color(1, 1, 1, 0.55), 3 * u)
			"crouch":
				draw_circle(c + Vector2(10, -16) * u, 7 * u, col)
				draw_line(c + Vector2(6, -8) * u, c + Vector2(-8, 2) * u, col, 5 * u)
				draw_line(c + Vector2(-8, 2) * u, c + Vector2(6, 12) * u, col, 5 * u)
				draw_line(c + Vector2(6, 12) * u, c + Vector2(6, 24) * u, col, 5 * u)
				draw_line(c + Vector2(-8, 2) * u, c + Vector2(-18, 22) * u, col, 5 * u)
				draw_line(c + Vector2(-24, 28) * u, c + Vector2(24, 28) * u,
					Color(1, 1, 1, 0.55), 3 * u)
			"reload":
				draw_arc(c, 19 * u, -0.4, 4.4, 36, col, 5 * u)
				var tip: Vector2 = c + Vector2(cos(-0.4), sin(-0.4)) * 19 * u
				draw_colored_polygon(PackedVector2Array([
					tip + Vector2(12, -4) * u, tip + Vector2(-6, -12) * u,
					tip + Vector2(-4, 10) * u]), col)
			"heal":
				draw_rect(Rect2(c + Vector2(-6, -22) * u, Vector2(12, 44) * u),
					Color(0.45, 1.0, 0.55, 0.95))
				draw_rect(Rect2(c + Vector2(-22, -6) * u, Vector2(44, 12) * u),
					Color(0.45, 1.0, 0.55, 0.95))
			"sprint":
				for i in range(2):
					var x := (-20 + i * 20) * u
					draw_line(c + Vector2(x, -18) * u, c + Vector2(x + 16 * u, 0), col, 6 * u)
					draw_line(c + Vector2(x + 16 * u, 0), c + Vector2(x, 18) * u, col, 6 * u)
			"camera":
				draw_arc(c, 20 * u, 0.5, PI - 0.5, 24, col, 3.6 * u)
				draw_arc(c, 20 * u, PI + 0.5, TAU - 0.5, 24, col, 3.6 * u)
				draw_circle(c, 8 * u, col)
				draw_circle(c, 3.6 * u, Color(0.08, 0.1, 0.14))
			"prone":
				draw_circle(c + Vector2(-20, 8) * u, 7 * u, col)
				draw_line(c + Vector2(-14, 12) * u, c + Vector2(8, 14) * u, col, 6 * u)
				draw_line(c + Vector2(8, 14) * u, c + Vector2(24, 8) * u, col, 5 * u)
				draw_line(c + Vector2(-24, 26) * u, c + Vector2(26, 26) * u,
					Color(1, 1, 1, 0.55), 3 * u)
			"lean_left":
				draw_line(c + Vector2(14, -20) * u, c + Vector2(-14, 0), col, 7 * u)
				draw_line(c + Vector2(-14, 0), c + Vector2(14, 20) * u, col, 7 * u)
			"lean_right":
				draw_line(c + Vector2(-14, -20) * u, c + Vector2(14, 0), col, 7 * u)
				draw_line(c + Vector2(14, 0), c + Vector2(-14, 20) * u, col, 7 * u)
			"throw":
				draw_circle(c + Vector2(0, 8) * u, 15 * u, Color(0.45, 0.62, 0.35, 0.95))
				draw_rect(Rect2(c + Vector2(-5, -16) * u, Vector2(10, 12) * u), col)
				draw_arc(c + Vector2(10, -14) * u, 10 * u, -1.8, 0.6, 16,
					Color(1, 0.8, 0.35), 3.4 * u)
			"pause":
				draw_rect(Rect2(c + Vector2(-14, -18) * u, Vector2(9, 36) * u), col)
				draw_rect(Rect2(c + Vector2(5, -18) * u, Vector2(9, 36) * u), col)

class SocialIcon:
	extends Control
	var kind := "whatsapp"
	func _init(p_kind: String = "whatsapp") -> void:
		kind = p_kind
		custom_minimum_size = Vector2(52, 52)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.5 - 2.0
		var bg := Color(0.15, 0.75, 0.35)
		match kind:
			"telegram", "channel":
				bg = Color(0.15, 0.65, 0.95)
			"instagram":
				bg = Color(0.85, 0.25, 0.55)
			"youtube":
				bg = Color(0.9, 0.15, 0.12)
			"github":
				bg = Color(0.92, 0.94, 0.97)
		draw_circle(c, r, bg)
		draw_arc(c, r - 1.0, 0, TAU, 48, Color(1, 1, 1, 0.55), 2.0)
		var w := Color.WHITE
		var u := r / 26.0
		match kind:
			"whatsapp":
				# speech bubble with a phone notch
				draw_arc(c + Vector2(0, -2) * u, 14 * u, 0, TAU, 40, w, 4.0 * u)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-10, 10) * u, c + Vector2(-16, 20) * u,
					c + Vector2(-2, 14) * u]), w)
				draw_circle(c + Vector2(-5, -4) * u, 3.2 * u, w)
				draw_circle(c + Vector2(6, 5) * u, 3.2 * u, w)
				draw_line(c + Vector2(-5, -4) * u, c + Vector2(6, 5) * u, w, 3.4 * u)
			"telegram", "channel":
				# paper plane
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-16, 2) * u, c + Vector2(16, -12) * u,
					c + Vector2(6, 14) * u, c + Vector2(0, 4) * u]), w)
				draw_line(c + Vector2(0, 4) * u, c + Vector2(16, -12) * u,
					Color(0.15, 0.65, 0.95), 2.4 * u)
			"instagram":
				draw_arc(c, 8 * u, 0, TAU, 36, w, 3.6 * u)
				draw_rect(Rect2(c + Vector2(-15, -15) * u, Vector2(30, 30) * u),
					w, false, 3.6 * u)
				draw_circle(c + Vector2(10, -10) * u, 2.6 * u, w)
			"youtube":
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-8, -11) * u, c + Vector2(-8, 11) * u,
					c + Vector2(13, 0) * u]), w)
			"github":
				# branch mark: two nodes joined to a trunk
				var ink := Color(0.08, 0.1, 0.14)
				draw_line(c + Vector2(-9, -12) * u, c + Vector2(-9, 14) * u, ink, 4.0 * u)
				draw_arc(c + Vector2(2, -2) * u, 11 * u, PI * 0.5, PI * 1.5, 24, ink, 4.0 * u)
				draw_circle(c + Vector2(-9, -13) * u, 5.0 * u, ink)
				draw_circle(c + Vector2(-9, 15) * u, 5.0 * u, ink)
				draw_circle(c + Vector2(13, -13) * u, 5.0 * u, ink)
				draw_line(c + Vector2(13, -13) * u, c + Vector2(13, -4) * u, ink, 4.0 * u)

func _ready() -> void:
	font = load("res://assets/fonts/Cairo.ttf")
	overlay = Overlay.new()
	overlay.hud = self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	hud_root = Control.new()
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	_build_hud()
	_build_menus()
	refresh()
	await get_tree().process_frame
	for name in layout_buttons.keys():
		var b: Control = layout_buttons[name]
		b.set_meta("default_center", b.position + b.size * 0.5)
		b.set_meta("default_size", b.size.x)
	apply_saved_layout()

func t(ar: String, en: String) -> String:
	return main.t(ar, en)

func _style(bg: Color, border: Color = Color(1, 1, 1, 0.25), radius: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _label(parent: Node, text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l

func _button(parent: Node, text: String, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	var bg := Color(0.92, 0.45, 0.12, 0.95) if primary else Color(0.08, 0.12, 0.16, 0.82)
	b.add_theme_stylebox_override("normal", _style(bg, Color(1, 0.75, 0.4, 0.8) if primary else Color(1, 1, 1, 0.3)))
	b.add_theme_stylebox_override("hover", _style(bg.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", _style(bg.darkened(0.15), Color(1, 0.85, 0.5, 0.95)))
	b.custom_minimum_size = Vector2(0, 58)
	parent.add_child(b)
	return b

func _place(c: Control, anchor: Vector4, offsets: Vector4) -> void:
	c.anchor_left = anchor.x
	c.anchor_top = anchor.y
	c.anchor_right = anchor.z
	c.anchor_bottom = anchor.w
	c.offset_left = offsets.x
	c.offset_top = offsets.y
	c.offset_right = offsets.z
	c.offset_bottom = offsets.w

func _round(parent: Node, icon: String, anchor: Vector4, offsets: Vector4,
		accent: bool = false) -> Control:
	var b := RoundButton.new(icon, font)
	b.accent = accent
	b.layout_name = icon
	parent.add_child(b)
	_place(b, anchor, offsets)
	layout_buttons[icon] = b
	b.selected.connect(func(btn: Control) -> void:
		selected_button = btn
		if editor_slider:
			editor_slider.value = btn.size.x
		if editor_title:
			editor_title.text = t("اسحب الأزرار لمكانها، واختر زرًا لتكبيره: ",
				"Drag buttons, select one to resize: ") + btn.label_text)
	return b

func apply_saved_layout() -> void:
	if main == null:
		return
	for name in layout_buttons.keys():
		if main.hud_layout.has(name):
			var saved: Array = main.hud_layout[name]
			if saved.size() == 3:
				var b: Control = layout_buttons[name]
				var center := b.position + b.size * 0.5
				b.size = Vector2(float(saved[2]), float(saved[2]))
				b.position = Vector2(float(saved[0]), float(saved[1])) - b.size * 0.5 \
					if false else center + Vector2(float(saved[0]), float(saved[1])) - b.size * 0.5

func save_layout() -> void:
	for name in layout_buttons.keys():
		var b: Control = layout_buttons[name]
		var def_center: Vector2 = b.get_meta("default_center")
		var center := b.position + b.size * 0.5
		main.hud_layout[name] = [center.x - def_center.x, center.y - def_center.y, b.size.x]
	main.save_settings()

func reset_layout() -> void:
	main.hud_layout.clear()
	main.save_settings()
	for name in layout_buttons.keys():
		var b: Control = layout_buttons[name]
		var def_size: float = b.get_meta("default_size")
		var def_center: Vector2 = b.get_meta("default_center")
		b.size = Vector2(def_size, def_size)
		b.position = def_center - b.size * 0.5

func set_editing(on: bool) -> void:
	editing_layout = on
	hud_root.visible = on or main.state in [main.State.PLAYING, main.State.PAUSED]
	if editor_panel:
		editor_panel.visible = on
	for name in layout_buttons.keys():
		layout_buttons[name].edit_mode = on
	if on:
		menu_panel.visible = false
		settings_panel.visible = false
		help_panel.visible = false
		info_open = false
		if info_panel:
			info_panel.visible = false
		pause_panel.visible = false
		result_panel.visible = false
	else:
		save_layout()
		refresh()

func _build_hud() -> void:
	status_label = _label(hud_root, "", 25)
	_place(status_label, Vector4(0, 0, 0, 0), Vector4(20, 176, 360, 216))
	feed_label = _label(hud_root, "", 21, Color(1, 0.92, 0.8))
	feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(feed_label, Vector4(1, 0, 1, 0), Vector4(-470, 84, -20, 220))
	banner_label = _label(hud_root, "", 34, Color(1, 0.88, 0.5))
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(banner_label, Vector4(0.5, 0, 0.5, 0), Vector4(-420, 108, 420, 160))
	weapon_label = _label(hud_root, "", 1)
	weapon_label.visible = false
	ammo_label = _label(hud_root, "", 1)
	ammo_label.visible = false
	attach_label = _label(hud_root, "", 20, Color(0.85, 0.8, 1.0))
	attach_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(attach_label, Vector4(0.5, 1, 0.5, 1), Vector4(-330, -178, 330, -150))
	# PUBG-style weapon slot cards, bottom centre
	for slot in range(2):
		var card := _button(hud_root, "")
		card.add_theme_font_size_override("font_size", 21)
		var x0 := -352.0 + slot * 182.0
		_place(card, Vector4(0.5, 1, 0.5, 1), Vector4(x0, -116, x0 + 172, -44))
		var captured := slot
		card.pressed.connect(func() -> void:
			if main.player and main.player.slot_weapon[captured] >= 0 \
					and main.player.cur_slot != captured:
				main.switch_weapon())
		weapon_cards.append(card)
	var pause_b := _round(hud_root, "pause", Vector4(1, 0, 1, 0), Vector4(-78, 14, -18, 74))
	pause_b.tapped.connect(func() -> void:
		if main.state == main.State.PLAYING:
			main.state = main.State.PAUSED
			main.firing = false
			refresh())
	var cam_b := _round(hud_root, "camera", Vector4(1, 0, 1, 0), Vector4(-150, 14, -90, 74))
	cam_b.tapped.connect(func() -> void: main.toggle_camera())
	# big round fire button, drag on it to aim like PUBG
	fire_button = _round(hud_root, "fire", Vector4(1, 1, 1, 1),
		Vector4(-182, -182, -26, -26), true)
	fire_button.down.connect(func() -> void: main.firing = true)
	fire_button.up.connect(func() -> void: main.firing = false)
	fire_button.dragged.connect(func(rel: Vector2) -> void: main.apply_look(rel.x, rel.y))
	# scope button: hold = aim while held, quick tap = toggle aim
	aim_button = _round(hud_root, "scope", Vector4(1, 1, 1, 1),
		Vector4(-302, -158, -202, -58))
	aim_button.down.connect(func() -> void:
		aim_before_press = main.aiming
		aim_press_msec = Time.get_ticks_msec()
		main.aiming = true)
	aim_button.up.connect(func() -> void:
		var held := Time.get_ticks_msec() - aim_press_msec
		if held < 280:
			main.aiming = not aim_before_press
		else:
			main.aiming = false)
	var jump_b := _round(hud_root, "jump", Vector4(1, 1, 1, 1),
		Vector4(-124, -292, -36, -204))
	jump_b.tapped.connect(func() -> void:
		if main.player:
			main.player.jump())
	crouch_button = _round(hud_root, "crouch", Vector4(1, 1, 1, 1),
		Vector4(-222, -292, -134, -204))
	crouch_button.tapped.connect(func() -> void:
		main.crouch_toggle = not main.crouch_toggle
		refresh_texts())
	var reload_b := _round(hud_root, "reload", Vector4(1, 1, 1, 1),
		Vector4(-396, -148, -314, -66))
	reload_b.tapped.connect(func() -> void:
		if main.player:
			main.start_reload(main.player))
	sprint_button = _round(hud_root, "sprint", Vector4(0, 1, 0, 1),
		Vector4(236, -208, 320, -124))
	sprint_button.tapped.connect(func() -> void:
		main.sprinting = not main.sprinting
		refresh_texts())
	heal_button = _round(hud_root, "heal", Vector4(0, 1, 0, 1),
		Vector4(236, -302, 320, -218))
	heal_button.tapped.connect(func() -> void: main.use_heal())
	prone_button = _round(hud_root, "prone", Vector4(1, 1, 1, 1),
		Vector4(-320, -292, -232, -204))
	prone_button.tapped.connect(func() -> void:
		main.prone_toggle = not main.prone_toggle
		if main.prone_toggle:
			main.crouch_toggle = false
		refresh_texts())
	throw_button = _round(hud_root, "throw", Vector4(1, 1, 1, 1),
		Vector4(-418, -292, -330, -204))
	throw_button.tapped.connect(func() -> void: main.throw_grenade(false))
	var smoke_b := _round(hud_root, "smoke", Vector4(1, 1, 1, 1),
		Vector4(-418, -382, -330, -294))
	smoke_b.icon = "throw"
	smoke_b.tapped.connect(func() -> void: main.throw_grenade(true))
	var lean_l := _round(hud_root, "lean_left", Vector4(1, 1, 1, 1),
		Vector4(-292, -202, -252, -162))
	lean_l.down.connect(func() -> void: main.lean = -1.0)
	lean_l.up.connect(func() -> void: main.lean = 0.0)
	var lean_r := _round(hud_root, "lean_right", Vector4(1, 1, 1, 1),
		Vector4(-242, -202, -202, -162))
	lean_r.down.connect(func() -> void: main.lean = 1.0)
	lean_r.up.connect(func() -> void: main.lean = 0.0)
	pickup_button = _button(hud_root, "", true)
	_place(pickup_button, Vector4(0.5, 1, 0.5, 1), Vector4(-210, -208, 210, -140))
	pickup_button.pressed.connect(func() -> void: main.pickup_nearest())
	vehicle_button = _button(hud_root, "", true)
	_place(vehicle_button, Vector4(0.5, 1, 0.5, 1), Vector4(-190, -288, 190, -220))
	vehicle_button.pressed.connect(func() -> void: main.toggle_vehicle())
	# layout editor panel (top centre)
	editor_panel = PanelContainer.new()
	editor_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.11, 0.92),
		Color(1, 0.72, 0.38, 0.7), 18))
	add_child(editor_panel)
	_place(editor_panel, Vector4(0.5, 0, 0.5, 0), Vector4(-430, 12, 430, 150))
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	editor_panel.add_child(ev)
	editor_title = _label(ev, "", 24, Color(1, 0.88, 0.55))
	editor_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	editor_slider = HSlider.new()
	editor_slider.min_value = 44
	editor_slider.max_value = 220
	editor_slider.step = 2
	editor_slider.custom_minimum_size = Vector2(0, 40)
	ev.add_child(editor_slider)
	editor_slider.value_changed.connect(func(v: float) -> void:
		if selected_button:
			var center := selected_button.position + selected_button.size * 0.5
			selected_button.size = Vector2(v, v)
			selected_button.position = center - selected_button.size * 0.5)
	var erow := HBoxContainer.new()
	erow.add_theme_constant_override("separation", 12)
	ev.add_child(erow)
	var reset_b := _button(erow, "")
	reset_b.name = "layout_reset"
	reset_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_b.pressed.connect(func() -> void: reset_layout())
	var done_b := _button(erow, "", true)
	done_b.name = "layout_done"
	done_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done_b.pressed.connect(func() -> void: set_editing(false))
	editor_panel.visible = false

func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.11, 0.88),
		Color(1, 0.72, 0.38, 0.55), 20))
	add_child(p)
	return p

func _build_menus() -> void:
	# main menu
	menu_panel = _panel()
	_place(menu_panel, Vector4(0, 0.5, 0, 0.5), Vector4(36, -302, 472, 302))
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	menu_panel.add_child(mv)
	title_label = _label(mv, "", 62, Color(1, 0.82, 0.45))
	subtitle_label = _label(mv, "", 24, Color(0.88, 0.93, 1.0))
	subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats_label = _label(mv, "", 22, Color(0.75, 0.9, 1.0))
	play_button = _button(mv, "", true)
	play_button.custom_minimum_size = Vector2(0, 74)
	play_button.add_theme_font_size_override("font_size", 34)
	play_button.pressed.connect(func() -> void:
		main.start_match()
		refresh())
	help_button = _button(mv, "")
	help_button.pressed.connect(func() -> void:
		main.state = main.State.HELP
		refresh())
	settings_button = _button(mv, "")
	settings_button.pressed.connect(func() -> void:
		settings_return_pause = false
		main.state = main.State.SETTINGS
		refresh())
	info_button = _button(mv, "")
	info_button.pressed.connect(func() -> void:
		info_open = true
		refresh())
	_build_info_panel()
	# help
	help_panel = _panel()
	_place(help_panel, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-430, -300, 430, 300))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 12)
	help_panel.add_child(hv)
	var help_title := _label(hv, "", 40, Color(1, 0.82, 0.45))
	help_title.name = "help_title"
	var help_body := _label(hv, "", 24)
	help_body.name = "help_body"
	help_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_body.custom_minimum_size = Vector2(800, 400)
	var help_back := _button(hv, "", true)
	help_back.name = "back"
	help_back.pressed.connect(func() -> void:
		main.state = main.State.MENU
		refresh())
	# settings
	settings_panel = _panel()
	_place(settings_panel, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-360, -308, 360, 308))
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 13)
	settings_panel.add_child(sv)
	var settings_title := _label(sv, "", 40, Color(1, 0.82, 0.45))
	settings_title.name = "settings_title"
	var lang_b := _button(sv, "")
	lang_b.name = "lang"
	lang_b.pressed.connect(func() -> void:
		main.arabic = not main.arabic
		main.save_settings()
		refresh())
	var sens_label := _label(sv, "", 24)
	sens_label.name = "sens_label"
	var sens := HSlider.new()
	sens.name = "sens"
	sens.min_value = 0.4
	sens.max_value = 2.2
	sens.step = 0.05
	sens.custom_minimum_size = Vector2(0, 44)
	sv.add_child(sens)
	sens.value_changed.connect(func(v: float) -> void:
		main.sensitivity = v
		main.save_settings()
		refresh_texts())
	var quality_b := _button(sv, "")
	quality_b.name = "quality"
	quality_b.pressed.connect(func() -> void:
		main.quality = (main.quality + 1) % 3
		main.apply_quality()
		main.save_settings()
		refresh_texts())
	var sound_b := _button(sv, "")
	sound_b.name = "sound"
	sound_b.pressed.connect(func() -> void:
		main.sound_on = not main.sound_on
		main.save_settings()
		refresh_texts())
	var invert_b := _button(sv, "")
	invert_b.name = "invert"
	invert_b.pressed.connect(func() -> void:
		main.invert_y = not main.invert_y
		main.save_settings()
		refresh_texts())
	var layout_b := _button(sv, "")
	layout_b.name = "layout"
	layout_b.pressed.connect(func() -> void: set_editing(true))
	var settings_back := _button(sv, "", true)
	settings_back.name = "back"
	settings_back.pressed.connect(func() -> void:
		main.state = main.State.PAUSED if settings_return_pause else main.State.MENU
		refresh())
	# pause
	pause_panel = _panel()
	_place(pause_panel, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-240, -220, 240, 220))
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	pause_panel.add_child(pv)
	var pause_title := _label(pv, "", 42, Color(1, 0.82, 0.45))
	pause_title.name = "pause_title"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume_b := _button(pv, "", true)
	resume_b.name = "resume"
	resume_b.pressed.connect(func() -> void:
		main.state = main.State.PLAYING
		refresh())
	var pause_settings := _button(pv, "")
	pause_settings.name = "settings"
	pause_settings.pressed.connect(func() -> void:
		settings_return_pause = true
		main.state = main.State.SETTINGS
		refresh())
	var pause_menu := _button(pv, "")
	pause_menu.name = "menu"
	pause_menu.pressed.connect(func() -> void:
		main.go_menu()
		refresh())
	# result
	result_panel = _panel()
	_place(result_panel, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-320, -250, 320, 250))
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 14)
	result_panel.add_child(rv)
	result_title = _label(rv, "", 46, Color(1, 0.82, 0.45))
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_body = _label(rv, "", 28)
	result_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var again_b := _button(rv, "", true)
	again_b.name = "again"
	again_b.pressed.connect(func() -> void:
		main.start_match()
		refresh())
	var result_menu := _button(rv, "")
	result_menu.name = "menu"
	result_menu.pressed.connect(func() -> void:
		main.go_menu()
		refresh())

func _build_info_panel() -> void:
	# «معلوماتي» — developer credits in the game's own panel style.
	# Icons are drawn in code (SocialIcon); no new binary assets.
	info_panel = _panel()
	_place(info_panel, Vector4(0.5, 0.5, 0.5, 0.5), Vector4(-400, -330, 400, 330))
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 10)
	info_panel.add_child(iv)
	var info_title := _label(iv, "", 40, Color(1, 0.82, 0.45))
	info_title.name = "info_title"
	info_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dev_label := _label(iv, "Dev Mishari", 30, Color(0.88, 0.93, 1.0))
	dev_label.name = "info_dev"
	dev_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var links := [
		["whatsapp", "واتساب", "WhatsApp", "https://wa.me/967784419191"],
		["telegram", "تيليغرام  @TheLoneSpider", "Telegram  @TheLoneSpider",
			"https://t.me/TheLoneSpider"],
		["channel", "قناة تيليغرام  TheLoneSpiderDev",
			"Telegram channel  TheLoneSpiderDev", "https://t.me/TheLoneSpiderDev"],
		["instagram", "إنستغرام  @dev_mishari", "Instagram  @dev_mishari",
			"https://instagram.com/dev_mishari"],
		["youtube", "يوتيوب  @thelonespiderdev", "YouTube  @thelonespiderdev",
			"https://youtube.com/@thelonespiderdev"],
		["github", "GitHub  github.com/devmishari2007/LastSurvivor",
			"GitHub  github.com/devmishari2007/LastSurvivor",
			"https://github.com/devmishari2007/LastSurvivor"],
	]
	for entry in links:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		iv.add_child(row)
		row.add_child(SocialIcon.new(entry[0]))
		var b := _button(row, "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 23)
		var url: String = entry[3]
		b.pressed.connect(func() -> void: OS.shell_open(url))
		info_link_buttons.append({"btn": b, "ar": entry[1], "en": entry[2]})
	var info_back := _button(iv, "", true)
	info_back.name = "info_back"
	info_back.pressed.connect(func() -> void:
		info_open = false
		refresh())
	info_panel.visible = false

func refresh() -> void:
	if main == null:
		return
	menu_panel.visible = main.state == main.State.MENU and not info_open
	if info_panel:
		info_panel.visible = info_open and main.state == main.State.MENU
	help_panel.visible = main.state == main.State.HELP
	settings_panel.visible = main.state == main.State.SETTINGS
	pause_panel.visible = main.state == main.State.PAUSED
	result_panel.visible = main.state == main.State.RESULT
	hud_root.visible = main.state in [main.State.PLAYING, main.State.PAUSED]
	refresh_texts()

func refresh_texts() -> void:
	if main == null:
		return
	title_label.text = t("الصامد الأخير", "LAST SURVIVOR")
	subtitle_label.text = t("باتل رويال أوفلاين ضد 19 مقاتلًا آليًا. اغنم، قاتل، وكن آخر صامد داخل المنطقة الآمنة.",
		"Offline battle royale vs 19 AI fighters. Loot, fight, and be the last one inside the safe zone.")
	if main.best_placement > 0:
		stats_label.text = t("أفضل مركز: #%d   •   أكثر إقصاءات: %d   •   مباريات: %d",
			"Best: #%d   •   Most kills: %d   •   Matches: %d") % [
			main.best_placement, main.best_kills, main.matches_played]
	else:
		stats_label.text = t("أول مباراة لك تنتظرك!", "Your first match awaits!")
	play_button.text = t("▶  العب الآن", "▶  Play now")
	help_button.text = t("طريقة اللعب", "How to play")
	settings_button.text = t("الإعدادات", "Settings")
	info_button.text = t("معلوماتي", "My info")
	if info_panel:
		var info_title := info_panel.find_child("info_title", true, false) as Label
		if info_title:
			info_title.text = t("معلوماتي", "My info")
		for entry in info_link_buttons:
			(entry.btn as Button).text = t(entry.ar, entry.en)
		var info_back := info_panel.find_child("info_back", true, false) as Button
		if info_back:
			info_back.text = t("رجوع", "Back")
	fire_button.label_text = t("إطلاق", "FIRE")
	aim_button.label_text = t("تصويب", "AIM")
	crouch_button.label_text = t("انحناء", "Crouch")
	crouch_button.active = main.crouch_toggle
	sprint_button.label_text = t("ركض", "Sprint")
	sprint_button.active = main.sprinting
	heal_button.label_text = t("علاج", "Heal")
	prone_button.label_text = t("انبطاح", "Prone")
	prone_button.active = main.prone_toggle
	throw_button.label_text = t("قنبلة", "Frag")
	if layout_buttons.has("smoke"):
		layout_buttons["smoke"].label_text = t("دخان", "Smoke")
	var layout_b := settings_panel.find_child("layout", true, false) as Button
	if layout_b:
		layout_b.text = t("تعديل أماكن الأزرار وحجمها", "Edit button layout & size")
	if editor_title and not editing_layout:
		editor_title.text = t("اسحب الأزرار لمكانها، واختر زرًا لتكبيره بالمنزلق",
			"Drag buttons to place them; select one and resize with the slider")
	if editor_panel:
		var reset_b := editor_panel.find_child("layout_reset", true, false) as Button
		if reset_b:
			reset_b.text = t("إعادة الافتراضي", "Reset default")
		var done_b := editor_panel.find_child("layout_done", true, false) as Button
		if done_b:
			done_b.text = t("حفظ وتمام", "Save & done")
	var help_title := help_panel.find_child("help_title", true, false) as Label
	if help_title:
		help_title.text = t("طريقة اللعب", "How to play")
	var help_body := help_panel.find_child("help_body", true, false) as Label
	if help_body:
		help_body.text = t("• العصا اليسرى للحركة، واسحب بيمين الشاشة للنظر والتصويب.\n• زر الإطلاق الكبير يطلق النار واسحب عليه للتصويب أثناء الإطلاق. زر المنظار: اضغط مطولًا للتصويب وسيّب يبتعد، أو انقره نقرة سريعة يثبت التصويب وانقره ثانية يلغي.\n• زر العين يبدل بين منظور الشخص الأول والثالث.\n• قف قرب الغنيمة واضغط زر الالتقاط: أسلحة ودرع وعلاج وذخيرة.\n• المنطقة الزرقاء تتقلص — ابقَ داخلها وإلا نزف دمك.\n• ادخل المباني واختبئ خلف السيارات والصخور، وعالج نفسك بزر العلاج.\n• السيارات على الطرق تنقاد: قف جنبها واضغط «اركب»، والعصا تقود وتوجّه، والدهس بسرعة يقصي.
• الملحقات (سكوب/كاتم/مخزن موسّع/قبضة) تركب على سلاحك الحالي عند التقاطها.
• الخريطة كبرت: معسكر عسكري ومزرعة ومحطة بنزين وقرى بعيدة — الغنائم الأقوى هناك.
• آخر مقاتل حي يفوز!",
			"• Left stick moves, drag right side to look and aim.\n• Big fire button shoots; drag on it to aim while firing. Scope button: hold to aim and release to stop, or quick-tap to toggle aim on/off.\n• The eye button toggles first/third person.\n• Stand near loot and tap pickup: weapons, armor, healing, ammo.\n• The blue zone shrinks — stay inside or bleed.\n• Enter buildings, use cars and rocks as cover, heal with the heal button.\n• Cars on roads are drivable: stand beside one, tap Drive, stick steers; ramming at speed eliminates.
• Attachments (scope/silencer/extended mag/grip) fit your current weapon on pickup.
• Bigger map: military camp, farm, gas station, far villages — best loot is there.
• Last fighter alive wins!")
	for panel in [help_panel, settings_panel]:
		var back := panel.find_child("back", true, false) as Button
		if back:
			back.text = t("رجوع", "Back")
	var settings_title := settings_panel.find_child("settings_title", true, false) as Label
	if settings_title:
		settings_title.text = t("الإعدادات", "Settings")
	var lang_b := settings_panel.find_child("lang", true, false) as Button
	if lang_b:
		lang_b.text = t("اللغة: العربية", "Language: English")
	var sens_label := settings_panel.find_child("sens_label", true, false) as Label
	if sens_label:
		sens_label.text = t("حساسية النظر: %.2f", "Look sensitivity: %.2f") % main.sensitivity
	var sens := settings_panel.find_child("sens", true, false) as HSlider
	if sens and abs(sens.value - main.sensitivity) > 0.001:
		sens.value = main.sensitivity
	var quality_b := settings_panel.find_child("quality", true, false) as Button
	if quality_b:
		var qnames := [t("منخفضة", "Low"), t("متوسطة", "Medium"), t("عالية", "High")]
		quality_b.text = t("جودة الرسوم: ", "Graphics: ") + qnames[main.quality]
	var sound_b := settings_panel.find_child("sound", true, false) as Button
	if sound_b:
		sound_b.text = t("الصوت: يعمل", "Sound: On") if main.sound_on else t("الصوت: صامت", "Sound: Off")
	var invert_b := settings_panel.find_child("invert", true, false) as Button
	if invert_b:
		invert_b.text = t("عكس النظر: يعمل", "Invert look: On") if main.invert_y else t("عكس النظر: متوقف", "Invert look: Off")
	var pause_title := pause_panel.find_child("pause_title", true, false) as Label
	if pause_title:
		pause_title.text = t("إيقاف مؤقت", "Paused")
	var resume_b := pause_panel.find_child("resume", true, false) as Button
	if resume_b:
		resume_b.text = t("استئناف", "Resume")
	var pause_settings := pause_panel.find_child("settings", true, false) as Button
	if pause_settings:
		pause_settings.text = t("الإعدادات", "Settings")
	var pause_menu := pause_panel.find_child("menu", true, false) as Button
	if pause_menu:
		pause_menu.text = t("القائمة الرئيسية", "Main menu")
	if main.state == main.State.RESULT and main.player:
		var won: bool = main.placement == 1
		result_title.text = t("أنت الصامد الأخير!", "LAST SURVIVOR!") if won else \
			t("انتهت مباراتك", "Match over")
		var secs := int(main.match_time)
		result_body.text = t("المركز #%d من %d\nالإقصاءات: %d\nالوقت: %d:%02d\nأفضل مركز: #%d",
			"Placement #%d of %d\nKills: %d\nTime: %d:%02d\nBest: #%d") % [
			main.placement, main.TOTAL, main.player.kills, secs / 60, secs % 60,
			main.best_placement]
	var again_b := result_panel.find_child("again", true, false) as Button
	if again_b:
		again_b.text = t("▶  العب مرة أخرى", "▶  Play again")
	var result_menu := result_panel.find_child("menu", true, false) as Button
	if result_menu:
		result_menu.text = t("القائمة الرئيسية", "Main menu")

func _process(_delta: float) -> void:
	if main == null:
		return
	if main.state in [main.State.PLAYING, main.State.PAUSED] and main.player:
		var p: CharacterBody3D = main.player
		status_label.text = "%s %d    ✕ %d    •    %s" % [
			t("المتبقون", "Alive"), main.alive_count(), p.kills, main.zone_status_text()]
		var feed_text := ""
		for entry in main.feed:
			feed_text += entry.text + "\n"
		feed_label.text = feed_text
		banner_label.text = main.banner if main.banner_t > 0.0 else ""
		aim_button.active = main.aiming
		crouch_button.active = main.crouch_toggle
		sprint_button.active = main.sprinting
		heal_button.label_text = "%s ✚%d" % [t("علاج", "Heal"), p.medkits + p.bandages]
		prone_button.active = main.prone_toggle
		throw_button.label_text = "%s %d" % [t("قنبلة", "Frag"), main.frags]
		if layout_buttons.has("smoke"):
			layout_buttons["smoke"].label_text = "%s %d" % [t("دخان", "Smoke"), main.smokes]
		for slot in range(2):
			var card: Button = weapon_cards[slot]
			var sw: int = p.slot_weapon[slot]
			if sw < 0:
				card.text = "—"
				card.modulate = Color(1, 1, 1, 0.45)
			else:
				var wname: String = main.WEAPONS[sw].ar if main.arabic else main.WEAPONS[sw].en
				if main.arabic:
					card.text = "%s\n%d / %d" % [wname, p.slot_reserve[slot], p.slot_mag[slot]]
				else:
					card.text = "%s\n%d / %d" % [wname, p.slot_mag[slot], p.slot_reserve[slot]]
				card.modulate = Color(1.25, 1.1, 0.85) if slot == p.cur_slot else Color(1, 1, 1, 0.75)
		var near: Dictionary = main.nearest_loot()
		pickup_button.visible = not near.is_empty() and main.state == main.State.PLAYING \
			and main.in_vehicle.is_empty()
		if pickup_button.visible:
			pickup_button.text = t("التقاط: ", "Pick up: ") + main.loot_label(near)
		attach_label.text = main.player_attach_text()
		if not main.in_vehicle.is_empty():
			vehicle_button.visible = true
			vehicle_button.text = t("انزل من السيارة  •  %d كم/س", "Exit car  •  %d km/h") % int(abs(main.vehicle_speed) * 3.6)
			pass
		elif not main.nearest_vehicle().is_empty() and main.state == main.State.PLAYING:
			vehicle_button.visible = true
			vehicle_button.text = t("اركب السيارة", "Drive car")
		else:
			vehicle_button.visible = false
	overlay.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if main == null or main.state != main.State.PLAYING:
		return
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < vp.x * 0.42 and touch.position.y > vp.y * 0.35 and joy_index == -1:
				joy_index = touch.index
				joy_origin = touch.position
			elif look_index == -1:
				look_index = touch.index
				look_last = touch.position
		else:
			if touch.index == joy_index:
				joy_index = -1
				main.move_input = Vector2.ZERO
				main.sprinting = false
				refresh_texts()
			if touch.index == look_index:
				look_index = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == joy_index:
			var offset := drag.position - joy_origin
			var max_r := 95.0
			if offset.length() > max_r:
				offset = offset.normalized() * max_r
			main.move_input = Vector2(offset.x / max_r, -offset.y / max_r)
			if main.move_input.y > 0.92:
				main.sprinting = true
		elif drag.index == look_index:
			main.apply_look(drag.relative.x, drag.relative.y)
			look_last = drag.position

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if main == null:
			return
		match main.state:
			main.State.PLAYING:
				main.state = main.State.PAUSED
				main.firing = false
				refresh()
			main.State.PAUSED:
				main.state = main.State.PLAYING
				refresh()
			main.State.HELP, main.State.SETTINGS:
				main.state = main.State.MENU
				refresh()
			main.State.MENU:
				if info_open:
					info_open = false
					refresh()

# ------------------------------------------------------------------ overlay drawing
func draw_overlay(c: Control) -> void:
	if main == null or main.state not in [main.State.PLAYING, main.State.PAUSED]:
		return
	var size := c.size
	var center := size * 0.5
	var p: CharacterBody3D = main.player
	if p == null:
		return
	# low health vignette
	if p.alive and p.hp < 32.0:
		var alpha: float = (32.0 - p.hp) / 32.0 * 0.4 * (0.8 + 0.2 * sin(main.time * 6.0))
		c.draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.05, 0.05, alpha), false, 46.0)
	# sniper scope
	var scoped: bool = main.aiming and p.alive and (p.weapon() == 3 or int(p.slot_attach[p.cur_slot].get("scope", -1)) == 1) and main.in_vehicle.is_empty()
	if scoped:
		var r := minf(size.x, size.y) * 0.46
		c.draw_circle(center, r + 900.0, Color(0, 0, 0, 0.0))
		c.draw_arc(center, r, 0, TAU, 72, Color(0, 0, 0, 0.92), 900.0)
		c.draw_line(center - Vector2(r, 0), center + Vector2(r, 0), Color(0, 0, 0, 0.85), 2.0)
		c.draw_line(center - Vector2(0, r), center + Vector2(0, r), Color(0, 0, 0, 0.85), 2.0)
		for i in range(-3, 4):
			if i != 0:
				c.draw_line(center + Vector2(i * r * 0.22, -7), center + Vector2(i * r * 0.22, 7),
					Color(0, 0, 0, 0.8), 2.0)
	else:
		# crosshair
		var gap: float = 9.0 + main.spread_ui
		var len := 15.0
		var col := Color(1, 1, 1, 0.92)
		c.draw_line(center + Vector2(-gap - len, 0), center + Vector2(-gap, 0), col, 2.6)
		c.draw_line(center + Vector2(gap, 0), center + Vector2(gap + len, 0), col, 2.6)
		c.draw_line(center + Vector2(0, -gap - len), center + Vector2(0, -gap), col, 2.6)
		c.draw_line(center + Vector2(0, gap), center + Vector2(0, gap + len), col, 2.6)
		c.draw_circle(center, 2.2, col)
	# hitmarker
	if main.hitmarker_t > 0.0 or main.hitmarker_kill > 0.0:
		var col := Color(1, 0.35, 0.25) if main.hitmarker_kill > 0.0 else Color(1, 0.9, 0.5)
		for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			c.draw_line(center + d * 13.0, center + d * 24.0, col, 3.4)
	# enemy proximity sense: arc toward nearest enemy, stronger when closer
	if main.nearest_enemy_dist < 32.0 and p.alive and main.in_vehicle.is_empty() \
			and not main.dropping:
		var closeness: float = 1.0 - main.nearest_enemy_dist / 32.0
		var a2: float = -main.nearest_enemy_angle - PI * 0.5
		var pulse: float = 0.65 + 0.35 * sin(main.time * (4.0 + closeness * 7.0))
		c.draw_arc(center, 118.0, a2 - 0.42, a2 + 0.42, 28,
			Color(1, 0.55, 0.2, (0.25 + closeness * 0.65) * pulse), 7.0 + closeness * 7.0)
		if main.nearest_enemy_dist < 18.0:
			var label_pos := center + Vector2(cos(a2), sin(a2)) * 150.0
			c.draw_string(font, label_pos + Vector2(-40, 6),
				"%dم" % int(main.nearest_enemy_dist), HORIZONTAL_ALIGNMENT_CENTER,
				80, 24, Color(1, 0.7, 0.4, pulse))
	# damage direction
	if main.damage_dir_t > 0.0:
		var a: float = -main.damage_dir_angle - PI * 0.5
		c.draw_arc(center, 86.0, a - 0.5, a + 0.5, 24,
			Color(1, 0.25, 0.2, clamp(main.damage_dir_t, 0.0, 1.0) * 0.9), 9.0)
	_draw_minimap(c)
	_draw_compass(c, size)
	# health / armor bars
	var bar_w := 340.0
	var bar_pos := Vector2(size.x * 0.5 - bar_w * 0.5, size.y - 142)
	c.draw_rect(Rect2(bar_pos, Vector2(bar_w, 22)), Color(0.05, 0.07, 0.09, 0.78))
	var hp_frac := clampf(p.hp / 100.0, 0.0, 1.0)
	var hp_col := Color(0.35, 0.85, 0.4) if hp_frac > 0.45 else \
		(Color(1.0, 0.78, 0.3) if hp_frac > 0.22 else Color(1.0, 0.35, 0.3))
	c.draw_rect(Rect2(bar_pos + Vector2(2, 2), Vector2((bar_w - 4) * hp_frac, 18)), hp_col)
	if p.armor > 0.0:
		c.draw_rect(Rect2(bar_pos + Vector2(0, -14), Vector2(bar_w, 10)), Color(0.05, 0.07, 0.09, 0.78))
		c.draw_rect(Rect2(bar_pos + Vector2(2, -12),
			Vector2((bar_w - 4) * clamp(p.armor / 100.0, 0.0, 1.0), 6)), Color(0.45, 0.8, 1.0))
	if p.reload_t > 0.0:
		var total: float = main.WEAPONS[p.weapon()].reload
		var frac: float = 1.0 - p.reload_t / total
		c.draw_arc(center, 34.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 40,
			Color(1, 0.85, 0.4, 0.95), 5.0)
	if p.heal_t > 0.0:
		c.draw_arc(center, 44.0, -PI * 0.5, -PI * 0.5 + TAU * 0.75, 40,
			Color(0.5, 1.0, 0.6, 0.9), 5.0)
	# joystick
	var joy_center := joy_origin if joy_index != -1 else Vector2(138, size.y - 138)
	c.draw_circle(joy_center, 82.0, Color(0.05, 0.08, 0.11, 0.34))
	c.draw_arc(joy_center, 82.0, 0, TAU, 56, Color(1, 1, 1, 0.5), 2.5)
	c.draw_arc(joy_center, 58.0, 0, TAU, 48, Color(1, 1, 1, 0.18), 2.0)
	for dirv in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var tip: Vector2 = joy_center + dirv * 72.0
		var side := Vector2(dirv.y, dirv.x) * 8.0
		c.draw_colored_polygon(PackedVector2Array([tip, tip - dirv * 14.0 + side,
			tip - dirv * 14.0 - side]), Color(1, 1, 1, 0.55))
	var knob := joy_center + Vector2(main.move_input.x, -main.move_input.y) * 54.0
	c.draw_circle(knob, 36.0, Color(0.1, 0.13, 0.17, 0.55))
	c.draw_arc(knob, 36.0, 0, TAU, 44, Color(1, 1, 1, 0.75), 2.5)
	c.draw_circle(knob, 15.0, Color(1, 1, 1, 0.5))

func _draw_minimap(c: Control) -> void:
	var rect := Rect2(16, 16, 152, 152)
	c.draw_rect(rect, Color(0.08, 0.14, 0.1, 0.78))
	c.draw_rect(rect, Color(1, 1, 1, 0.45), false, 2.0)
	var scale := rect.size.x / 320.0
	var to_map := func(wx: float, wz: float) -> Vector2:
		return rect.position + Vector2((wx + 160.0) * scale, (wz + 160.0) * scale)
	# roads
	c.draw_rect(Rect2(to_map.call(-4.5, -150), Vector2(9 * scale, 300 * scale)), Color(0.4, 0.42, 0.45, 0.9))
	c.draw_rect(Rect2(to_map.call(-150, -4.5), Vector2(300 * scale, 9 * scale)), Color(0.4, 0.42, 0.45, 0.9))
	c.draw_rect(Rect2(to_map.call(-115.5, -120), Vector2(7 * scale, 240 * scale)), Color(0.4, 0.42, 0.45, 0.7))
	c.draw_rect(Rect2(to_map.call(108.5, -120), Vector2(7 * scale, 240 * scale)), Color(0.4, 0.42, 0.45, 0.7))
	c.draw_rect(Rect2(to_map.call(-120, -115.5), Vector2(240 * scale, 7 * scale)), Color(0.4, 0.42, 0.45, 0.7))
	c.draw_rect(Rect2(to_map.call(-120, 108.5), Vector2(240 * scale, 7 * scale)), Color(0.4, 0.42, 0.45, 0.7))
	for b in main.building_rects:
		var tl: Vector2 = to_map.call(b.x - b.w * 0.5, b.z - b.d * 0.5)
		c.draw_rect(Rect2(tl, Vector2(b.w * scale, b.d * scale)), Color(0.85, 0.8, 0.7, 0.85))
	# zone
	var zc: Vector2 = to_map.call(main.zone_center.x, main.zone_center.y)
	c.draw_arc(zc, main.zone_r * scale, 0, TAU, 64, Color(0.4, 0.75, 1.0), 2.5)
	if main.zone_shrinking:
		var tc: Vector2 = to_map.call(main.zone_to.x, main.zone_to.y)
		c.draw_arc(tc, main.zone_to_r * scale, 0, TAU, 64, Color(1, 1, 1, 0.9), 2.0)
	# recent shooters
	for f in main.fighters:
		if f.is_player or not f.alive:
			continue
		if main.match_time - f.last_shot_at < 2.5 or \
				(main.player and f.global_position.distance_to(main.player.global_position) < 24.0
				and f.speed_now > 3.5):
			c.draw_circle(to_map.call(f.global_position.x, f.global_position.z), 3.4,
				Color(1, 0.4, 0.3))
	for ad in main.airdrops:
		if is_instance_valid(ad.node):
			var ap: Vector2 = to_map.call(ad.node.global_position.x, ad.node.global_position.z)
			c.draw_circle(ap, 6.0, Color(0.9, 0.25, 0.2))
			c.draw_arc(ap, 9.0 + sin(main.time * 5.0) * 2.0, 0, TAU, 24,
				Color(1, 0.6, 0.4), 2.0)
	for v in main.vehicles:
		c.draw_circle(to_map.call(v.body.global_position.x, v.body.global_position.z), 2.6,
			Color(0.55, 0.85, 1.0))
	# player arrow
	if main.player:
		var pp: Vector2 = to_map.call(main.player.global_position.x, main.player.global_position.z)
		var dir := Vector2(sin(main.cam_yaw), cos(main.cam_yaw))
		var side := Vector2(dir.y, -dir.x)
		var points := PackedVector2Array([pp + dir * 9.0, pp - dir * 6.0 + side * 5.0,
			pp - dir * 6.0 - side * 5.0])
		c.draw_colored_polygon(points, Color(1, 0.85, 0.35))

func _draw_compass(c: Control, size: Vector2) -> void:
	var center_x := size.x * 0.5
	var width := 380.0
	c.draw_rect(Rect2(center_x - width * 0.5, 14, width, 34), Color(0.05, 0.08, 0.11, 0.55))
	var bearing := fposmod(rad_to_deg(atan2(sin(main.cam_yaw), -cos(main.cam_yaw))) + 360.0, 360.0)
	var names := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}
	for deg in range(0, 360, 15):
		var diff := wrapf(float(deg) - bearing, -180.0, 180.0)
		if abs(diff) > 62.0:
			continue
		var x := center_x + diff * (width / 130.0)
		if names.has(deg):
			var text: String = names[deg]
			var col := Color(1, 0.5, 0.4) if deg == 0 else Color(1, 1, 1, 0.92)
			c.draw_string(font, Vector2(x - 22, 40), text, HORIZONTAL_ALIGNMENT_CENTER,
				44, 21, col)
		else:
			c.draw_line(Vector2(x, 38), Vector2(x, 46), Color(1, 1, 1, 0.6), 2.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(center_x - 7, 10),
		Vector2(center_x + 7, 10), Vector2(center_x, 20)]), Color(1, 0.85, 0.35))

class_name UI
extends RefCounted
## Look of the interface and small helpers to build it.

const INK := Color("43261a")
const FAINT := Color("7a5a45")
const PAPER := Color("fbf1dc")
const PAPER_DARK := Color("f0dfbd")
const GOLD := Color("c9973f")
const RED := Color("9c2326")
const GREEN := Color("23603a")

static var _title_font: Font
static var _emoji: FontFile
static var _text_scale := 1.0


static func make_theme() -> Theme:
	var body := _font("lora-latin-400", "lora-latin-ext-400")
	var bold := _font("lora-latin-600", "lora-latin-ext-600")
	_title_font = _font("berkshire-swash-latin-400", "berkshire-swash-latin-ext-400")

	var theme := Theme.new()
	theme.default_font = body
	# On a phone the whole width of the picture is only as wide as a thumb is long.
	_text_scale = 1.18 if Web.active() and Web.js().small() else 1.0
	theme.default_font_size = roundi(27 * _text_scale)
	for type: String in ["Label", "CheckBox", "LineEdit", "TextEdit", "OptionButton"]:
		theme.set_color("font_color", type, INK)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		theme.set_color(state, "CheckBox", INK)
		theme.set_color(state, "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "CheckBox", Color(INK, 0.4))
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.5))
	theme.set_color("icon_disabled_color", "Button", Color(1, 1, 1, 0.35))
	theme.set_font("font", "Button", bold)
	theme.set_color("font_color", "Button", Color.WHITE)
	theme.set_constant("h_separation", "Button", 12)
	theme.set_constant("h_separation", "CheckBox", 14)

	_buttons(theme, "Button", RED)
	theme.set_type_variation("GreenButton", "Button")
	_buttons(theme, "GreenButton", GREEN)
	theme.set_type_variation("QuietButton", "Button")
	_buttons(theme, "QuietButton", FAINT)
	theme.set_type_variation("IconButton", "Button")
	_buttons(theme, "IconButton", FAINT, 10)
	theme.set_type_variation("RoundButton", "Button")
	_buttons(theme, "RoundButton", Color(0.23, 0.1, 0.06, 0.82), 15, 40, GOLD)

	theme.set_stylebox("panel", "PanelContainer", box(PAPER, 26, GOLD, 4, 30))
	theme.set_type_variation("Row", "PanelContainer")
	theme.set_stylebox("panel", "Row", box(PAPER_DARK, 14, Color(GOLD, 0.5), 1, 16))
	theme.set_type_variation("Note", "PanelContainer")
	theme.set_stylebox("panel", "Note", box(Color(PAPER, 0.95), 22, GOLD, 3, 26))

	for type: String in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", type, box(Color.WHITE, 12, Color(GOLD, 0.7), 2, 14))
		theme.set_stylebox("focus", type, box(Color.TRANSPARENT, 12, GREEN, 3, 14))
		theme.set_color("caret_color", type, INK)
		theme.set_constant("caret_width", type, 3)  # 1 vanishes between the pixels of small windows
		theme.set_color("selection_color", type, Color(GOLD, 0.45))
		theme.set_color("font_placeholder_color", type, Color(FAINT, 0.7))

	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "CheckBox", _padding(StyleBoxEmpty.new(), 6))
	for icon: Array in [["checked", GREEN, true, false], ["unchecked", FAINT, false, false],
			["radio_checked", GREEN, true, true], ["radio_unchecked", FAINT, false, true]]:
		theme.set_icon(icon[0], "CheckBox", _tick(icon[1], icon[2], icon[3]))
		theme.set_icon(icon[0] + "_disabled", "CheckBox", _tick(Color(icon[1], 0.35), icon[2], icon[3]))

	var bar := box(PAPER_DARK, 6, Color(GOLD, 0.5), 1, 0)
	bar.content_margin_top = 6
	bar.content_margin_bottom = 6
	theme.set_stylebox("slider", "HSlider", bar)
	for area: String in ["grabber_area", "grabber_area_highlight"]:
		theme.set_stylebox(area, "HSlider", box(GOLD, 6, GOLD, 0, 0))
	for grabber: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(grabber, "HSlider", _tick(RED, true, true, 40))

	theme.set_stylebox("background", "ProgressBar", box(PAPER_DARK, 10, Color(GOLD, 0.5), 1, 4))
	theme.set_stylebox("fill", "ProgressBar", box(GREEN, 10, GREEN, 0, 4))
	theme.set_color("font_color", "ProgressBar", INK)

	for type: String in ["VScrollBar"]:
		theme.set_stylebox("scroll", type, _padding(box(Color(GOLD, 0.15), 6, GOLD, 0, 0), 5))
		for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			theme.set_stylebox(state, type, box(GOLD, 6, GOLD, 0, 0))

	theme.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	theme.set_stylebox("tab_focus", "TabContainer", StyleBoxEmpty.new())
	theme.set_font("font", "TabContainer", bold)
	theme.set_stylebox("tab_selected", "TabContainer", _padding(box(GREEN, 14, GREEN, 0, 0), 14, 22))
	for state: String in ["tab_unselected", "tab_hovered"]:
		theme.set_stylebox(state, "TabContainer", _padding(box(PAPER_DARK, 14, GOLD, 0, 0), 14, 22))
	theme.set_color("font_selected_color", "TabContainer", Color.WHITE)
	theme.set_color("font_unselected_color", "TabContainer", INK)
	theme.set_color("font_hovered_color", "TabContainer", INK)
	return theme


static func _font(file: String, extension: String) -> Font:
	var font: FontFile = load("res://assets/fonts/%s.woff2" % file)
	var more: FontFile = load("res://assets/fonts/%s.woff2" % extension)
	font.fallbacks = [more] as Array[Font]
	# Elsewhere Godot finds emojis among the fonts of the system.
	if Web.active():
		if _emoji == null:
			_emoji = FontFile.new()
			_emoji.data = FileAccess.get_file_as_bytes("/tmp/twemoji.woff2")  # from web/start.js
		if not _emoji.data.is_empty():
			font.fallbacks = [more, _emoji] as Array[Font]
	return font


static func _buttons(theme: Theme, type: String, color: Color, padding := 14, radius := 14, border := Color.TRANSPARENT) -> void:
	var states := {"normal": color, "hover": color.lightened(0.14), "pressed": color.darkened(0.2),
		"disabled": Color(color, color.a * 0.45)}
	for state: String in states:
		var style := box(states[state], radius, border, 2 if border.a > 0 else 0, padding)
		if type != "IconButton" and type != "RoundButton":
			style.content_margin_left = 24
			style.content_margin_right = 24
		theme.set_stylebox(state, type, style)
	theme.set_stylebox("focus", type, box(Color.TRANSPARENT, radius, GOLD, 3, padding))


static func box(color: Color, radius: int, border: Color, width: int, padding: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.border_color = border
	style.set_border_width_all(width)
	style.set_content_margin_all(padding)
	return style


static func _padding(style: StyleBox, vertical: int, horizontal := -1) -> StyleBox:
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	style.content_margin_left = vertical if horizontal < 0 else horizontal
	style.content_margin_right = style.content_margin_left
	return style


## Check box, radio button or slider knob.
static func _tick(color: Color, filled: bool, round_shape: bool, size := 34) -> ImageTexture:
	var shape := '<circle cx="12" cy="12" r="9.5" %s/>' if round_shape else '<rect x="2.5" y="2.5" width="19" height="19" rx="4" %s/>'
	var paint := 'fill="#%s" fill-opacity="%f" stroke="#%s" stroke-opacity="%f" stroke-width="2"' % [
		color.to_html(false) if filled else "ffffff", color.a, color.to_html(false), color.a]
	var mark := ""
	if filled and size == 34:
		mark = '<circle cx="12" cy="12" r="4" fill="#fff"/>' if round_shape \
			else '<path d="M7 12.5l3.5 3.5L17 8.5" fill="none" stroke="#fff" stroke-width="2.6"/>'
	var image := Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24">%s%s</svg>'
		% [shape % paint, mark], size / 24.0)
	return ImageTexture.create_from_image(image)


# --- Building blocks -----------------------------------------------------

static func icon(name: String) -> Texture2D:
	return load("res://assets/icons/%s.svg" % name)


static func title(text: String, size := 42) -> Label:
	var result := label(text)
	result.add_theme_font_override("font", _title_font)
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", RED)
	return result


static func label(text: String, faint := false) -> Label:
	var result := Label.new()
	result.text = text
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if faint:
		result.add_theme_color_override("font_color", FAINT)
		result.add_theme_font_size_override("font_size", roundi(22 * _text_scale))
	return result


## Shows text written by people: never treated as a translation key.
static func user_text(text: String) -> Label:
	var result := label(text)
	result.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return result


static func button(text: String, action: Callable, variation := "", icon_name := "") -> Button:
	var result := Button.new()
	result.text = text
	result.theme_type_variation = variation
	if icon_name:
		result.icon = icon(icon_name)
		result.add_theme_constant_override("icon_max_width", 32)
		result.expand_icon = false
	result.pressed.connect(func() -> void:
		Sound.play("click")
		action.call())
	return result


static func row(children: Array, centred := false) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", 14)
	if centred:
		result.alignment = BoxContainer.ALIGNMENT_CENTER
	for child: Control in children:
		result.add_child(child)
	return result


static func column(children: Array, separation := 14) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result.add_theme_constant_override("separation", separation)
	for child: Control in children:
		result.add_child(child)
	return result


static func scroll(content: Control) -> ScrollContainer:
	var result := ScrollContainer.new()
	result.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	result.size_flags_vertical = Control.SIZE_EXPAND_FILL
	result.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_child(content)
	result.add_child(margin)
	return result


## As high as the text, but at most this many lines; the rest can be scrolled.
static func growing(text: Label, max_lines: int) -> ScrollContainer:
	var result := scroll(text)
	var fit := func() -> void:
		var height := text.get_combined_minimum_size().y
		result.custom_minimum_size.y = minf(height, max_lines * (text.get_line_height() + text.get_theme_constant("line_spacing")))
	text.minimum_size_changed.connect(fit)
	return result


static func panel_row(content: Control) -> PanelContainer:
	var result := PanelContainer.new()
	result.theme_type_variation = "Row"
	result.mouse_filter = Control.MOUSE_FILTER_PASS
	result.add_child(content)
	return result


static func section(heading: String, hint: String, content: Control) -> Control:
	return panel_row(column([title(heading, 30), label(hint, true), content], 10))


static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()


## Space that notches and rounded corners need: (left, top, right, bottom) in UI units.
static func safe_margins(control: Control) -> Vector4:
	if Web.active():
		var view := control.get_viewport_rect().size
		return Web.insets() * Vector4(view.x, view.y, view.x, view.y)
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var window := Vector2(control.get_window().size)
	var safe := DisplayServer.get_display_safe_area()
	var unit := control.get_viewport_rect().size.x / maxf(1, window.x)
	return Vector4(safe.position.x, safe.position.y, window.x - safe.end.x, window.y - safe.end.y).max(Vector4.ZERO) * unit

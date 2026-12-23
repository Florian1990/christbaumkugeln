extends Control
## Puts room, buttons and dialogs together and runs the game.

var room := Room.new()
var overlays := Control.new()

var _backdrop := TextureRect.new()
var _shadows: Array[TextureRect] = []
var _bar := MarginContainer.new()
var _note := PanelContainer.new()
var _busy := false


func _ready() -> void:
	_fit_window()
	I18n.apply(Store.settings.language)
	theme = UI.make_theme()

	_backdrop.texture = preload("res://assets/art/room_blur.jpg")
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.modulate = Color(0.55, 0.55, 0.55)
	_backdrop.mouse_filter = MOUSE_FILTER_IGNORE
	_backdrop.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_backdrop)
	for i in 4:
		_add_shadow(i)
	add_child(room)
	room.ornament_pressed.connect(_on_ornament_pressed)

	_bar.set_anchors_preset(PRESET_FULL_RECT)
	_bar.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_bar)
	var gap := Control.new()
	gap.size_flags_horizontal = SIZE_EXPAND_FILL
	gap.mouse_filter = MOUSE_FILTER_IGNORE
	var buttons := UI.row([
		_round_button("LOGBOOK", "book", func() -> void: open(Logbook.new())),
		gap,
		_round_button("MANAGE", "pen", open_management),
		_round_button("SETTINGS", "sliders", func() -> void: open(SettingsSheet.new())),
	])
	buttons.mouse_filter = MOUSE_FILTER_IGNORE
	buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
	_bar.add_child(buttons)

	_note.theme_type_variation = "Note"
	_note.custom_minimum_size.x = 540
	var centre := CenterContainer.new()
	centre.set_anchors_preset(PRESET_FULL_RECT)
	centre.mouse_filter = MOUSE_FILTER_IGNORE
	centre.add_child(_note)
	add_child(centre)

	overlays.set_anchors_preset(PRESET_FULL_RECT)
	overlays.mouse_filter = MOUSE_FILTER_IGNORE
	overlays.child_order_changed.connect(_on_overlays_changed)
	add_child(overlays)
	Store.save_failed.connect(func() -> void: open(Message.new("SAVE", "SAVE_FAILED")))

	resized.connect(_layout)
	_layout()
	refresh(false)
	if Store.blocked:
		_note.hide()
		var reason := "BLOCKED" if Passwords.available() else "INCOMPLETE"
		var message := Message.new(reason + "_TITLE", reason, [["QUIT", "", Callable()]])
		message.closed.connect(get_tree().quit)
		open(message)
	_look_for_update()


func _look_for_update() -> void:
	if not await Updater.check_daily():
		return
	# Do not interrupt anything.
	while _busy or overlays.get_child_count() > 0:
		await get_tree().create_timer(1).timeout
	if Updater.status == Updater.Status.AVAILABLE:
		open(UpdateDialog.new())
	elif Updater.status == Updater.Status.BAD_TOKEN:
		open(Message.new("UPDATES", "UPDATE_BAD_TOKEN"))


## The window should fit on small laptop screens as well.
func _fit_window() -> void:
	if OS.has_feature("mobile") or get_window().mode != Window.MODE_WINDOWED:
		return
	var screen := DisplayServer.screen_get_usable_rect(get_window().current_screen)
	var height := int(clampf(screen.size.y * 0.88, 480, 1152))
	get_window().size = Vector2i(roundi(height * 0.75), height)
	get_window().position = screen.position + (screen.size - get_window().size) / 2
	get_window().min_size = Vector2i(300, 400)


func _add_shadow(side: int) -> void:
	# Soft shadow around the picture where the window is larger than it.
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.gradient.set_color(1, Color(0, 0, 0, 0.6))
	gradient.fill_from = [Vector2(0, 0), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1)][side]
	gradient.fill_to = [Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(0, 0)][side]
	var shadow := TextureRect.new()
	shadow.texture = gradient
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.mouse_filter = MOUSE_FILTER_IGNORE
	_shadows.append(shadow)
	add_child(shadow)


func _round_button(hint: String, icon: String, action: Callable) -> Button:
	var button := UI.button("", func() -> void:
		if not _busy:
			action.call(), "RoundButton", icon)
	button.tooltip_text = hint
	button.focus_mode = FOCUS_NONE
	return button


func _layout() -> void:
	room.position = ((size - Room.SIZE) / 2).round()
	var picture := Rect2(room.position, Room.SIZE)
	var width := 70.0
	var places := [Rect2(picture.position.x - width, picture.position.y, width, picture.size.y),
		Rect2(picture.end.x, picture.position.y, width, picture.size.y),
		Rect2(picture.position.x, picture.position.y - width, picture.size.x, width),
		Rect2(picture.position.x, picture.end.y, picture.size.x, width)]
	for i in 4:
		_shadows[i].position = places[i].position
		_shadows[i].size = places[i].size
	var safe := UI.safe_margins(self)
	_bar.add_theme_constant_override("margin_left", int(safe.x) + 20)
	_bar.add_theme_constant_override("margin_top", int(safe.y) + 20)
	_bar.add_theme_constant_override("margin_right", int(safe.z) + 20)


## Shows the current state of the model.
func refresh(animate := true) -> void:
	if room.show_tree(Store.model.tree, animate):
		Sound.play("appear")
	_note.visible = Store.model.tree.is_empty()
	UI.clear(_note)
	if Store.model.entries.is_empty():
		_note.add_child(UI.column([_centred("WELCOME"),
			UI.row([UI.button("WELCOME_BUTTON", open_management, "GreenButton")], true)]))
	elif _note.visible:
		_note.add_child(UI.column([_centred("FINISHED"),
			UI.row([UI.button("LOGBOOK", func() -> void: open(Logbook.new()), "GreenButton")], true)]))


func _centred(text: String) -> Label:
	var label := UI.label(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


# --- Dialogs -------------------------------------------------------------

func open(overlay: Overlay) -> void:
	overlays.add_child(overlay)


func open_management() -> void:
	if Store.has_pin():
		var dialog := PinDialog.verify()
		dialog.accepted.connect(_show_management)
		open(dialog)
	elif Store.obfuscate:
		# Obfuscated texts need a PIN, so none can be written before it is set.
		open(Message.new("PROTECT_TITLE", "PROTECT", [
			["PIN_SET", "GreenButton", _create_pin],
			["IMPORT", "GreenButton", func() -> void: Importer.start(overlays, on_imported)],
			["PROTECT_NOT", "QuietButton", func() -> void:
				Store.set_obfuscate(false)
				_show_management()],
			["CANCEL", "QuietButton", Callable()]]))
	else:
		_show_management()


func _create_pin() -> void:
	var dialog := PinDialog.create()
	dialog.accepted.connect(_show_management)
	open(dialog)


func on_imported(locked: bool) -> void:
	refresh()
	if not locked:
		_show_management()


func _show_management() -> void:
	open(_management())


func _management() -> Management:
	var sheet := Management.new()
	sheet.closed.connect(refresh)
	return sheet


func _on_overlays_changed() -> void:
	room.enabled = not _busy and overlays.get_child_count() == 0


func _input(event: InputEvent) -> void:
	# Early, because text fields would otherwise swallow the Escape key.
	if event.is_action_pressed("ui_cancel") and _go_back():
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		var full := get_window().mode == Window.MODE_FULLSCREEN
		get_window().mode = Window.MODE_WINDOWED if full else Window.MODE_FULLSCREEN


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _go_back():
		get_tree().quit()


## Closes the topmost dialog. Returns false if there was none.
func _go_back() -> bool:
	for i in range(overlays.get_child_count() - 1, -1, -1):
		var overlay := overlays.get_child(i) as Overlay
		if not overlay.is_queued_for_deletion():
			overlay.request_close()
			return true
	return false


# --- The game ------------------------------------------------------------

func _on_ornament_pressed(slot: int) -> void:
	if Store.model.drew_on(Store.now()):
		open(Message.new("TODAY_TITLE", "TODAY_TEXT", [
			["TODAY_WAIT", "GreenButton", Callable()], ["TODAY_TAKE", "", _take.bind(slot)]]))
	else:
		_take(slot)


func _take(slot: int) -> void:
	var record: Dictionary = Store.model.draw(slot, Store.now())
	if record.is_empty():
		return
	# Saved before the animation, so nothing is lost if the game is closed now.
	Store.save()
	_busy = true
	room.enabled = false
	Sound.play("pick")
	await room.pick(slot)
	_busy = false
	var card := TextCard.new(record)
	card.closed.connect(refresh)
	open(card)

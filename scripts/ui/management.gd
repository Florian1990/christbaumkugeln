class_name Management
extends Overlay
## Everything about the texts: write them, order them, pass them on.

var _list := UI.column([], 12)
var _rules := UI.column([], 16)


func _init() -> void:
	super("MANAGE", true)
	tall = true
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	var texts := UI.column([Control.new(), UI.scroll(_list),
		UI.button("TEXT_ADD", _edit.bind(0), "GreenButton", "plus")], 10)
	tabs.add_child(texts)
	tabs.add_child(UI.column([Control.new(), UI.scroll(_rules)], 10))
	tabs.set_tab_title(0, "TAB_TEXTS")
	tabs.set_tab_title(1, "TAB_RULES")
	body.add_child(tabs)
	_refresh()


func _refresh() -> void:
	_fill_list()
	_fill_rules()


func _open(sheet: Overlay) -> void:
	get_parent().add_child(sheet)


# --- Texts ---------------------------------------------------------------

func _fill_list() -> void:
	UI.clear(_list)
	var model: CalendarModel = Store.model
	if model.entries.is_empty():
		_list.add_child(UI.label("TEXTS_EMPTY", true))
	for i in model.entries.size():
		var entry := model.entries[i]
		var id: int = entry.id
		var number := UI.title(str(i + 1), 34)
		number.size_flags_horizontal = SIZE_FILL
		number.autowrap_mode = TextServer.AUTOWRAP_OFF
		number.custom_minimum_size.x = 48

		var preview := UI.user_text(entry.text)
		preview.max_lines_visible = 2
		preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var details := UI.column([preview], 4)
		var badges := _badges(entry)
		if badges:
			details.add_child(UI.label(badges, true))

		var up := UI.button("", _move.bind(id, -1), "IconButton", "up")
		var down := UI.button("", _move.bind(id, 1), "IconButton", "down")
		up.disabled = i == 0
		down.disabled = i == model.entries.size() - 1
		var buttons := UI.row([up, down, UI.button("", _edit.bind(id), "IconButton", "pen"),
			UI.button("", _delete.bind(id), "IconButton", "trash")])
		buttons.add_theme_constant_override("separation", 6)
		buttons.size_flags_vertical = SIZE_SHRINK_CENTER
		_list.add_child(UI.panel_row(UI.row([number, details, buttons])))


func _badges(entry: Dictionary) -> String:
	var model: CalendarModel = Store.model
	var badges: PackedStringArray = []
	if model.was_drawn(entry.id):
		badges.append(tr("BADGE_DRAWN"))
	if entry.returns:
		badges.append(tr("BADGE_RETURNS"))
	if model.mode == CalendarModel.DEPENDENCIES and entry.requires:
		var numbers: Array = entry.requires.map(func(id: int) -> int: return model.index_of(id) + 1)
		numbers.sort()
		badges.append(tr("BADGE_REQUIRES").format({"n": ", ".join(numbers.map(str))}))
	return " · ".join(badges)


func _edit(id: int) -> void:
	var editor := EntryEditor.new(id)
	editor.closed.connect(_refresh)
	_open(editor)


func _move(id: int, offset: int) -> void:
	Store.model.move_entry(id, offset)
	Store.save()
	_fill_list()


func _delete(id: int) -> void:
	_open(Message.new("DELETE", tr("TEXT_DELETE").format({"n": Store.model.index_of(id) + 1}), [
		["DELETE", "", func() -> void:
			Store.model.remove_entry(id)
			Store.save()
			_refresh()],
		["CANCEL", "QuietButton", Callable()]]))


# --- Rules and files -----------------------------------------------------

func _fill_rules() -> void:
	UI.clear(_rules)

	var group := ButtonGroup.new()
	var order := UI.column([UI.title("ORDER", 30)], 2)
	for mode in CalendarModel.MODES:
		var option := CheckBox.new()
		option.text = "ORDER_" + mode.to_upper()
		option.button_group = group
		option.button_pressed = Store.model.mode == mode
		option.pressed.connect(func() -> void:
			Store.model.mode = mode
			Store.save()
			_fill_list())
		order.add_child(option)
		order.add_child(UI.label("ORDER_%s_HINT" % mode.to_upper(), true))
	_rules.add_child(UI.panel_row(order))

	var pin_buttons := UI.row([UI.button("PIN_CHANGE" if Store.has_pin() else "PIN_SET", _set_pin, "GreenButton")])
	if Store.has_pin():
		pin_buttons.add_child(UI.button("PIN_REMOVE", func() -> void:
			Store.set_pin("")
			Store.save()
			_fill_rules(), "QuietButton"))
	_rules.add_child(_section("PIN", "PIN_HINT", pin_buttons))

	var obfuscate := CheckBox.new()
	obfuscate.text = "OBFUSCATE_OPTION"
	obfuscate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obfuscate.button_pressed = Store.settings.obfuscate
	obfuscate.toggled.connect(Store.set_obfuscate)
	_rules.add_child(_section("OBFUSCATE", "OBFUSCATE_HINT", obfuscate))

	var export_button := UI.button("EXPORT", _export, "GreenButton")
	export_button.disabled = Store.model.entries.is_empty()
	_rules.add_child(_section("FILES", "FILES_HINT",
		UI.row([export_button, UI.button("IMPORT", _import, "GreenButton")])))

	_rules.add_child(_section("RESET", "RESET_HINT", UI.row([UI.button("RESET", _reset)])))


func _section(heading: String, hint: String, content: Control) -> Control:
	return UI.panel_row(UI.column([UI.title(heading, 30), UI.label(hint, true), content], 10))


func _set_pin() -> void:
	var dialog := PinDialog.new(true)
	dialog.accepted.connect(_fill_rules)
	_open(dialog)


func _reset() -> void:
	_open(Message.new("RESET", "RESET_ASK", [
		["RESET", "", func() -> void:
			Store.model.reset_progress()
			Store.save()
			_refresh()],
		["CANCEL", "QuietButton", Callable()]]))


func _choose_file(mode: FileDialog.FileMode, action: Callable) -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = ["*.json;%s;application/json" % tr("FILE_FILTER")]
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if mode == FileDialog.FILE_MODE_SAVE_FILE:
		dialog.current_file = tr("FILE_NAME")
	dialog.file_selected.connect(func(file: String) -> void:
		action.call(file)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered_ratio(0.9)


func _export() -> void:
	_choose_file(FileDialog.FILE_MODE_SAVE_FILE, export_to)


func export_to(file: String) -> void:
	_open(Message.new("EXPORT", "EXPORT_DONE" if Store.export_file(file) else "EXPORT_FAILED"))


func _import() -> void:
	_choose_file(FileDialog.FILE_MODE_OPEN_FILE, import_from)


func import_from(file: String) -> void:
	var read: Array = Store.read_export(file)
	var data: Variant = read[1]
	if read[0] == Migrations.Result.NEWER:
		_open(Message.new("IMPORT", "IMPORT_NEWER"))
	elif read[0] != Migrations.Result.OK:
		_open(Message.new("IMPORT", "IMPORT_FAILED"))
	elif Store.model.entries.is_empty():
		_finish_import(data, true)
	else:
		_open(Message.new("IMPORT", tr("IMPORT_ASK").format({"n": data.texts.size()}), [
			["IMPORT_REPLACE", "", _finish_import.bind(data, true)],
			["IMPORT_APPEND", "GreenButton", _finish_import.bind(data, false)],
			["CANCEL", "QuietButton", Callable()]]))


func _finish_import(data: Dictionary, replace: bool) -> void:
	var locked: bool = Store.import_data(data, replace)
	_open(Message.new("IMPORT", tr("IMPORT_LOCKED" if locked else "IMPORT_DONE").format({"n": data.texts.size()})))
	if locked:
		close()  # The person importing may be the player: do not show the list.
	else:
		_refresh()

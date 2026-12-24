class_name BoxEditor
extends Overlay
## Everything about one box: its name, its texts and their order.

var _box: CalendarModel
var _name := LineEdit.new()
var _list := UI.column([], 12)
var _rules := UI.column([], 16)


func _init(box: CalendarModel) -> void:
	super("BOX_EDIT", true)
	tall = true
	_box = box
	_name.text = Management.title_of(box)
	_name.max_length = 60
	_name.placeholder_text = "BOX_NAME_LABEL"
	_name.text_submitted.connect(func(_text: String) -> void: _name.release_focus())
	_name.focus_exited.connect(_rename)
	body.add_child(UI.column([_name, UI.label("BOX_NAME_HINT", true)], 4))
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


func _rename() -> void:
	var wanted := _name.text.strip_edges()
	if wanted and wanted != Management.title_of(_box):
		Store.shelf.rename(_box, wanted)
		Store.save()
	_name.text = Management.title_of(_box)


func close() -> void:
	_rename()
	super()


func _open(sheet: Overlay) -> void:
	get_parent().add_child(sheet)


# --- Texts ---------------------------------------------------------------

func _fill_list() -> void:
	UI.clear(_list)
	if _box.entries.is_empty():
		_list.add_child(UI.label("TEXTS_EMPTY", true))
	for i in _box.entries.size():
		var entry := _box.entries[i]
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
		down.disabled = i == _box.entries.size() - 1
		var buttons := UI.row([up, down, UI.button("", _edit.bind(id), "IconButton", "pen"),
			UI.button("", _delete.bind(id), "IconButton", "trash")])
		buttons.add_theme_constant_override("separation", 6)
		buttons.size_flags_vertical = SIZE_SHRINK_CENTER
		_list.add_child(UI.panel_row(UI.row([number, details, buttons])))


func _badges(entry: Dictionary) -> String:
	var badges: PackedStringArray = []
	if _box.was_drawn(entry.id):
		badges.append(tr("BADGE_DRAWN"))
	if entry.returns:
		badges.append(tr("BADGE_RETURNS"))
	if _box.mode == CalendarModel.DEPENDENCIES and entry.requires:
		var numbers: Array = entry.requires.map(func(id: int) -> int: return _box.index_of(id) + 1)
		numbers.sort()
		badges.append(tr("BADGE_REQUIRES").format({"n": ", ".join(numbers.map(str))}))
	return " · ".join(badges)


func _edit(id: int) -> void:
	var editor := EntryEditor.new(_box, id)
	editor.closed.connect(_refresh)
	_open(editor)


func _move(id: int, offset: int) -> void:
	_box.move_entry(id, offset)
	Store.save()
	_fill_list()


func _delete(id: int) -> void:
	_open(Message.new("DELETE", tr("TEXT_DELETE").format({"n": _box.index_of(id) + 1}), [
		["DELETE", "", func() -> void:
			_box.remove_entry(id)
			Store.save()
			_refresh()],
		["CANCEL", "QuietButton", Callable()]]))


# --- Rules ---------------------------------------------------------------

func _fill_rules() -> void:
	UI.clear(_rules)

	var group := ButtonGroup.new()
	var order := UI.column([UI.title("ORDER", 30)], 2)
	for mode in CalendarModel.MODES:
		var option := CheckBox.new()
		option.text = "ORDER_" + mode.to_upper()
		option.button_group = group
		option.button_pressed = _box.mode == mode
		option.pressed.connect(func() -> void:
			_box.mode = mode
			Store.save()
			_fill_list())
		order.add_child(option)
		order.add_child(UI.label("ORDER_%s_HINT" % mode.to_upper(), true))
	_rules.add_child(UI.panel_row(order))

	_rules.add_child(UI.section("RESET", "RESET_HINT", UI.row([UI.button("RESET", _reset)])))


func _reset() -> void:
	var clear := CheckBox.new()
	clear.text = "RESET_LOGBOOK"
	clear.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var question := Message.new("RESET", "RESET_ASK", [
		["RESET", "", func() -> void:
			Store.shelf.reset(_box.id, clear.button_pressed)
			Store.save()
			_refresh()],
		["CANCEL", "QuietButton", Callable()]])
	question.body.add_child(clear)
	question.body.move_child(clear, -2)  # above the buttons
	_open(question)

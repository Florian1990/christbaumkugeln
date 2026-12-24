class_name EntryEditor
extends Overlay
## Create or change one text. id 0 = new text.

var _box: CalendarModel
var _id: int
var _text := TextEdit.new()
var _returns := CheckBox.new()
var _requires := {}  # id -> CheckBox
var _before: Array


func _init(box: CalendarModel, id := 0) -> void:
	var entry := box.get_entry(id)
	super("TEXT_NEW" if id == 0 else I18n.tr("TEXT_EDIT").format({"n": box.index_of(id) + 1}), true)
	tall = true
	_box = box
	_id = id

	_text.text = entry.get("text", "")
	_text.placeholder_text = "TEXT_PLACEHOLDER"
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.size_flags_vertical = SIZE_EXPAND_FILL
	_text.custom_minimum_size.y = 170
	body.add_child(_text)

	_returns.text = "RETURNS"
	_returns.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_returns.button_pressed = entry.get("returns", false)
	body.add_child(_returns)

	if box.mode == CalendarModel.DEPENDENCIES:
		body.add_child(UI.label("REQUIRES"))
		var list := UI.column([], 2)
		for i in box.entries.size():
			var other := box.entries[i]
			if other.id == id:
				continue
			var option := CheckBox.new()
			option.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
			option.text = "%d · %s" % [i + 1, other.text.replace("\n", " ")]
			option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			option.button_pressed = entry.get("requires", []).has(other.id)
			option.disabled = id != 0 and box.would_cycle(id, other.id)
			_requires[other.id] = option
			list.add_child(option)
		if _requires.is_empty():
			list.add_child(UI.label("REQUIRES_NONE", true))
		var scroll := UI.scroll(list)
		scroll.custom_minimum_size.y = 200
		body.add_child(scroll)
	else:
		body.add_child(UI.label("REQUIRES_OFF", true))

	body.add_child(UI.row([UI.button("CANCEL", request_close, "QuietButton"),
		UI.button("SAVE", _save, "GreenButton")], true))
	_before = _state()


func _ready() -> void:
	super()
	_text.grab_focus()


func _state() -> Array:
	return [_text.text, _returns.button_pressed, _chosen()]


func _chosen() -> Array:
	if _box.mode != CalendarModel.DEPENDENCIES:
		return _box.get_entry(_id).get("requires", []).duplicate()
	return _requires.keys().filter(func(id: int) -> bool: return _requires[id].button_pressed)


func _save() -> void:
	var text := _text.text.strip_edges()
	if text.is_empty():
		_text.grab_focus()
		return
	if _id == 0:
		_box.add_entry(text, _returns.button_pressed, _chosen())
	else:
		_box.update_entry(_id, text, _returns.button_pressed, _chosen())
	Store.save()
	close()


func request_close() -> void:
	if _state() == _before:
		close()
	else:
		get_parent().add_child(Message.new("", "TEXT_DISCARD", [
			["DISCARD", "", close], ["CANCEL", "QuietButton", Callable()]]))

class_name Management
extends Overlay
## The boxes of this device: make them, choose the one for the tree, pass them on.
## This is the only place that tells which box is which.

var _list := UI.column([], 12)
var _more := UI.column([], 16)


func _init() -> void:
	super("MANAGE", true)
	tall = true
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	tabs.add_child(UI.column([Control.new(), UI.scroll(_list),
		UI.button("BOX_NEW", _create, "GreenButton", "plus")], 10))
	tabs.add_child(UI.column([Control.new(), UI.scroll(_more)], 10))
	tabs.set_tab_title(0, "TAB_BOXES")
	tabs.set_tab_title(1, "TAB_FILES")
	body.add_child(tabs)
	_refresh()


func _refresh() -> void:
	_fill_list()
	_fill_more()


func _open(sheet: Overlay) -> void:
	get_parent().add_child(sheet)


# --- Boxes ---------------------------------------------------------------

static func title_of(box: CalendarModel) -> String:
	return box.name if box.name else I18n.tr("BOX_NAME").format({"n": box.id})


func _fill_list() -> void:
	UI.clear(_list)
	if Store.shelf.boxes.is_empty():
		_list.add_child(UI.label("BOXES_EMPTY", true))
	for box in Store.shelf.boxes:
		var heading := UI.title(title_of(box), 32)
		heading.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		var active := box.id == Store.shelf.active_id
		var badges: PackedStringArray = [
			tr("BADGE_PROGRESS").format({"n": box.drawn_count(), "all": box.entries.size()})]
		if active:
			badges.append(tr("BADGE_ACTIVE"))
		if box.pin:
			badges.append(tr("BADGE_LOCKED"))
		var hang := UI.button("HANG", _hang.bind(box.id), "GreenButton")
		hang.disabled = active
		var gap := Control.new()
		gap.size_flags_horizontal = SIZE_EXPAND_FILL
		_list.add_child(UI.panel_row(UI.column([heading, UI.label(" · ".join(badges), true),
			UI.row([hang, gap, UI.button("", _edit.bind(box), "IconButton", "pen"),
				UI.button("", _delete.bind(box), "IconButton", "trash")])], 8)))


func _create() -> void:
	PinDialog.offer(get_parent(), func() -> void:
		var box := CalendarModel.new()
		Store.shelf.add(box)
		Store.shelf.rename(box, tr("BOX_NAME").format({"n": box.id}))
		Store.save()
		_edit(box))


func _hang(id: int) -> void:
	Store.shelf.select(id)
	Store.save()
	_fill_list()


## Boxes from somebody else need the PIN of that person.
func _edit(box: CalendarModel) -> void:
	if box.pin.is_empty():
		_show_editor(box)
		return
	var dialog := PinDialog.verify("PIN_BOX_ADOPT" if Store.has_pin() else "PIN_BOX", Store.unlock.bind(box))
	dialog.accepted.connect(_show_editor.bind(box))
	_open(dialog)


func _show_editor(box: CalendarModel) -> void:
	var editor := BoxEditor.new(box)
	editor.closed.connect(_refresh)
	_open(editor)
	_refresh()


func _delete(box: CalendarModel) -> void:
	_open(Message.new("BOX_DELETE", tr("BOX_DELETE_ASK").format({"name": title_of(box)}), [
		["DELETE", "", func() -> void:
			Store.shelf.remove(box.id)
			Store.save()
			_refresh()],
		["CANCEL", "QuietButton", Callable()]]))


# --- Protection and files ------------------------------------------------

func _fill_more() -> void:
	UI.clear(_more)
	var pin_buttons := UI.row([UI.button("PIN_CHANGE" if Store.has_pin() else "PIN_SET", _set_pin, "GreenButton")])
	if Store.has_pin():
		pin_buttons.add_child(UI.button("PIN_REMOVE", _with_pin.bind(func() -> void:
			Store.remove_pin()
			_refresh()), "QuietButton"))
	_more.add_child(UI.section("PIN", "PIN_HINT", pin_buttons))

	var export_button := UI.button("EXPORT", _export, "GreenButton")
	export_button.disabled = ExportSheet.choices().is_empty()
	_more.add_child(UI.section("FILES", "FILES_HINT",
		UI.row([export_button, UI.button("IMPORT", _import, "GreenButton")])))


## Runs action once the PIN has been entered.
## Asked for again although the management is open: someone may have left it open.
func _with_pin(action: Callable) -> void:
	var dialog := PinDialog.verify()
	dialog.accepted.connect(action)
	_open(dialog)


func _set_pin() -> void:
	if Store.has_pin():
		_with_pin(_create_pin)
	else:
		_create_pin()


func _create_pin() -> void:
	var dialog := PinDialog.create()
	dialog.accepted.connect(_refresh)
	_open(dialog)


func _export() -> void:
	var choices := ExportSheet.choices()
	if choices.size() == 1:
		_choose_target(choices)
	else:
		_open(ExportSheet.new(_choose_target))


func _choose_target(boxes: Array) -> void:
	if not Web.active():
		Importer.choose_file(get_parent(), FileDialog.FILE_MODE_SAVE_FILE, export_to.bind(boxes))
		return
	var written := Web.save_file(tr("FILE_NAME"), Store.export_file.bind(boxes), func(kept: bool) -> void:
		if kept and is_inside_tree():
			_show_exported(true, boxes))
	if not written:
		_show_exported(false, boxes)


func export_to(file: String, boxes: Array) -> void:
	_show_exported(Store.export_file(file, boxes), boxes)


func _show_exported(ok: bool, boxes: Array) -> void:
	var text := "EXPORT_FAILED"
	if ok:
		var open := boxes.any(func(b: CalendarModel) -> bool: return b.pin.is_empty() and not Store.has_pin())
		text = "EXPORT_OPEN" if open else "EXPORT_DONE"
	_open(Message.new("EXPORT", text))


func _import() -> void:
	Importer.start(get_parent(), _refresh)

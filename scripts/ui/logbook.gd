class_name Logbook
extends Overlay
## All ornaments taken so far, newest first.


func _init() -> void:
	super("LOGBOOK", true)
	var records := Store.model.logbook
	if records.is_empty():
		body.add_child(UI.label("LOGBOOK_EMPTY"))
		return
	tall = true
	var list := UI.column([])
	for i in range(records.size() - 1, -1, -1):
		var record := records[i]
		var picture := TextureRect.new()
		picture.texture = Ornament.texture_of(record.ornament)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.custom_minimum_size = Vector2(96, 96)
		picture.size_flags_vertical = SIZE_SHRINK_BEGIN
		list.add_child(UI.panel_row(UI.row([picture,
			UI.column([UI.label(I18n.date(record.date), true), UI.user_text(record.text)], 4)])))
	body.add_child(UI.scroll(list))

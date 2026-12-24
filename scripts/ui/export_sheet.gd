class_name ExportSheet
extends Overlay
## Which boxes should go into the file? done gets them as an Array.

var _boxes := {}  # CalendarModel -> CheckBox


## Empty boxes are of no use to anybody.
static func choices() -> Array:
	return Store.shelf.boxes.filter(func(b: CalendarModel) -> bool: return not b.entries.is_empty())


func _init(done: Callable) -> void:
	super("EXPORT", true)
	body.add_child(UI.label("EXPORT_CHOOSE"))
	var list := UI.column([], 2)
	var button := UI.button("EXPORT", func() -> void:
		close()
		done.call(_chosen()), "GreenButton")
	button.disabled = true
	for box: CalendarModel in choices():
		var option := CheckBox.new()
		option.auto_translate_mode = AUTO_TRANSLATE_MODE_DISABLED
		option.text = Management.title_of(box)
		option.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		option.toggled.connect(func(_on: bool) -> void: button.disabled = _chosen().is_empty())
		_boxes[box] = option
		list.add_child(option)
	var scroll := UI.scroll(list)
	scroll.custom_minimum_size.y = minf(60 * _boxes.size(), 480)
	body.add_child(scroll)
	body.add_child(UI.row([UI.button("CANCEL", request_close, "QuietButton"), button], true))


func _chosen() -> Array:
	return _boxes.keys().filter(func(b: CalendarModel) -> bool: return _boxes[b].button_pressed)

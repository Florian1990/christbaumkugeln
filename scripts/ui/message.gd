class_name Message
extends Overlay
## A short message or question. buttons: [[text, theme variation, Callable], ...]


func _init(heading: String, text: String, buttons: Array = [["OK", "", Callable()]]) -> void:
	super(heading)
	body.add_child(UI.label(text))
	# Stacked, so that long captions fit on narrow phones, too.
	var column := UI.column([], 12)
	for item: Array in buttons:
		column.add_child(UI.button(item[0], _choose.bind(item[2]), item[1]))
	body.add_child(column)


func _choose(action: Callable) -> void:
	close()
	if action.is_valid():
		action.call()

class_name Shelf
extends RefCounted
## All boxes of a device, which of them hangs on the tree, and the logbook. That one is
## shared, because one per box would tell the player whether the box is a new one.

var boxes: Array[CalendarModel] = []
var active_id := 0
## Oldest first:
## {date: "YYYY-MM-DDTHH:MM:SS", box: int, entry: int, ornament: int, text: String}
var logbook: Array[Dictionary] = []

var _next_id := 1
var _none := CalendarModel.new()


## The box on the tree. If there is none, an empty one that is not part of the shelf.
func active() -> CalendarModel:
	var box := get_box(active_id)
	return box if box else _none


func get_box(id: int) -> CalendarModel:
	for box in boxes:
		if box.id == id:
			return box
	return null


## The first box goes on the tree at once, others wait until they are chosen.
func add(box: CalendarModel) -> void:
	box.id = _next_id
	_next_id += 1
	rename(box, box.name)
	boxes.append(box)
	if get_box(active_id) == null:
		active_id = box.id


## What was read stays in the logbook.
func remove(id: int) -> void:
	boxes = boxes.filter(func(b: CalendarModel) -> bool: return b.id != id)
	if active_id == id:
		active_id = boxes[0].id if boxes else 0


func select(id: int) -> void:
	if get_box(id):
		active_id = id


## Names are unique, so that boxes can be told apart: "Name", "Name (2)", ...
func rename(box: CalendarModel, wanted: String) -> void:
	var taken := boxes.filter(func(b: CalendarModel) -> bool: return b != box) \
		.map(func(b: CalendarModel) -> String: return b.name)
	var number := 1
	box.name = wanted
	while wanted and taken.has(box.name):
		number += 1
		box.name = "%s (%d)" % [wanted, number]


# --- Playing -------------------------------------------------------------

## Takes an ornament off the tree. Returns the new logbook record ({} if there is none).
func draw(slot: int, date: String) -> Dictionary:
	var record := active().draw(slot, date)
	if record:
		record.box = active_id
		logbook.append(record)
	return record


func drew_on(date: String) -> bool:
	return logbook.any(func(r: Dictionary) -> bool: return r.date.left(10) == date.left(10))


## Hangs all ornaments of a box back on the tree.
func reset(id: int, clear_logbook: bool) -> void:
	get_box(id).reset_progress()
	if clear_logbook:
		logbook = logbook.filter(func(r: Dictionary) -> bool: return r.box != id)


# --- Saving --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"boxes": boxes.map(func(b: CalendarModel) -> Dictionary: return b.to_dict()),
		"active": active_id, "next_id": _next_id, "logbook": logbook}


## Accepts what to_dict() returned after a trip through JSON; skips broken parts.
func from_dict(data: Dictionary) -> void:
	boxes.clear()
	logbook.clear()
	_next_id = maxi(1, CalendarModel._int(data.get("next_id")))
	for item: Variant in CalendarModel._array(data.get("boxes")):
		if item is Dictionary:
			var box := CalendarModel.new()
			box.from_dict(item)
			if box.id > 0 and get_box(box.id) == null:
				boxes.append(box)
				_next_id = maxi(_next_id, box.id + 1)
	active_id = CalendarModel._int(data.get("active"))
	if get_box(active_id) == null:
		active_id = boxes[0].id if boxes else 0
	for item: Variant in CalendarModel._array(data.get("logbook")):
		if item is Dictionary and item.get("text") is String and item.get("date") is String:
			logbook.append({"date": item.date, "text": item.text, "box": CalendarModel._int(item.get("box")),
				"entry": CalendarModel._int(item.get("entry")),
				"ornament": clampi(CalendarModel._int(item.get("ornament")), 0, CalendarModel.ORNAMENTS - 1)})

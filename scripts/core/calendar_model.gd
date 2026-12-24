class_name CalendarModel
extends RefCounted
## One box of ornaments and the rules of the game, free of any UI: which texts exist,
## which one is drawn next and which ornaments hang on the tree. See Shelf for the rest.

const ORNAMENTS := 46

const RANDOM := "random"
const FIXED := "fixed"
const DEPENDENCIES := "dependencies"
const MODES: Array[String] = [RANDOM, FIXED, DEPENDENCIES]

var id := 0
var name := ""
## Password of the person who gave this box away, see Passwords. {} = made on this device,
## then only the PIN of the device protects it.
var pin := {}
## Texts in list order: {id: int, text: String, returns: bool, requires: Array[int]}
var entries: Array[Dictionary] = []
var mode := RANDOM
## Slot on the tree (int) -> ornament design (int).
var tree := {}
## Text id -> how often / as which draw (running number) it was last drawn.
var draw_count := {}
var last_drawn := {}
var slot_count: int
var rng := RandomNumberGenerator.new()

var _next_id := 1
var _draw_no := 0


func _init(slots := 26) -> void:
	slot_count = slots
	rng.randomize()


# --- Texts ---------------------------------------------------------------

func add_entry(text: String, returns := false, requires: Array = []) -> int:
	var entry_id := _next_id
	_next_id += 1
	entries.append({"id": entry_id, "text": text, "returns": returns, "requires": [] as Array[int]})
	set_requires(entry_id, requires)
	sync_tree()
	return entry_id


func update_entry(entry_id: int, text: String, returns: bool, requires: Array) -> void:
	var entry := get_entry(entry_id)
	if entry.is_empty():
		return
	entry.text = text
	entry.returns = returns
	set_requires(entry_id, requires)
	sync_tree()


func remove_entry(entry_id: int) -> void:
	entries = entries.filter(func(e: Dictionary) -> bool: return e.id != entry_id)
	for entry in entries:
		entry.requires.erase(entry_id)
	draw_count.erase(entry_id)
	last_drawn.erase(entry_id)
	sync_tree()


func move_entry(entry_id: int, offset: int) -> void:
	var from := index_of(entry_id)
	var to := clampi(from + offset, 0, entries.size() - 1)
	if from >= 0 and from != to:
		var entry := entries[from]
		entries.remove_at(from)
		entries.insert(to, entry)


func get_entry(entry_id: int) -> Dictionary:
	var index := index_of(entry_id)
	return entries[index] if index >= 0 else {}


func index_of(entry_id: int) -> int:
	for i in entries.size():
		if entries[i].id == entry_id:
			return i
	return -1


## Stores the prerequisites of a text, leaving out unknown ids and cycles.
func set_requires(entry_id: int, requires: Array) -> void:
	var entry := get_entry(entry_id)
	entry.requires = [] as Array[int]
	for other: int in requires:
		if index_of(other) >= 0 and not entry.requires.has(other) and not would_cycle(entry_id, other):
			entry.requires.append(other)


## True if "id needs other" would make a text wait for itself.
func would_cycle(entry_id: int, other: int) -> bool:
	var open: Array = [other]
	var seen := {}
	while not open.is_empty():
		var current: int = open.pop_back()
		if current == entry_id:
			return true
		if not seen.has(current):
			seen[current] = true
			open.append_array(get_entry(current).get("requires", []))
	return false


# --- Drawing -------------------------------------------------------------

func was_drawn(entry_id: int) -> bool:
	return draw_count.get(entry_id, 0) > 0


## Texts that still belong to an ornament on (or waiting for) the tree.
func remaining() -> Array[Dictionary]:
	return entries.filter(func(e: Dictionary) -> bool: return e.returns or not was_drawn(e.id))


## Texts that may be drawn right now.
func candidates() -> Array[Dictionary]:
	var pool := remaining()
	if mode == FIXED:
		# Unread texts in list order; after that the returning ones take turns.
		var best: Dictionary = {}
		for entry in pool:
			if best.is_empty() or last_drawn.get(entry.id, 0) < last_drawn.get(best.id, 0):
				best = entry
		return [best] as Array[Dictionary] if not best.is_empty() else pool
	if mode == DEPENDENCIES:
		pool = pool.filter(func(e: Dictionary) -> bool: return e.requires.all(was_drawn))
	# Do not repeat a returning text immediately if there is something else.
	if pool.size() > 1:
		pool = pool.filter(func(e: Dictionary) -> bool:
			return _draw_no == 0 or last_drawn.get(e.id, 0) != _draw_no)
	return pool


## Takes the ornament off the slot. Returns the record for the logbook ({} if there is none).
func draw(slot: int, date: String) -> Dictionary:
	var pool := candidates()
	if pool.is_empty() or not tree.has(slot):
		return {}
	var entry := pool[rng.randi_range(0, pool.size() - 1)]
	var ornament: int = tree[slot]
	_draw_no += 1
	draw_count[entry.id] = draw_count.get(entry.id, 0) + 1
	last_drawn[entry.id] = _draw_no
	var record := {"date": date, "entry": entry.id, "ornament": ornament, "text": entry.text}

	tree.erase(slot)
	var left := remaining().size()
	if left > tree.size():
		# Either others are waiting for a place, or this very ornament comes back.
		var others_waiting: bool = left - (1 if entry.returns else 0) > tree.size()
		tree[slot] = _new_ornament(ornament) if others_waiting else ornament
	return record


## Hangs all ornaments back on the tree.
func reset_progress() -> void:
	draw_count.clear()
	last_drawn.clear()
	tree.clear()
	_draw_no = 0
	sync_tree()


func drawn_count() -> int:
	return entries.reduce(func(sum: int, e: Dictionary) -> int: return sum + int(was_drawn(e.id)), 0)


# --- Tree ----------------------------------------------------------------

## Makes the number of hanging ornaments match the texts. Slots with a low number
## are filled first; ornaments that already hang keep their place.
func sync_tree() -> void:
	var wanted := mini(slot_count, remaining().size())
	for slot in range(slot_count - 1, -1, -1):
		if tree.size() > wanted:
			tree.erase(slot)
	for slot in slot_count:
		if tree.size() < wanted and not tree.has(slot):
			tree[slot] = _new_ornament()


func _new_ornament(avoid := -1) -> int:
	var free: Array = range(ORNAMENTS).filter(
		func(o: int) -> bool: return o != avoid and not tree.values().has(o))
	return free[rng.randi_range(0, free.size() - 1)]


# --- Import and export ---------------------------------------------------

## The box as it was before the first draw, for passing on. Prerequisites are list positions, starting at 1.
func export_texts() -> Dictionary:
	var texts: Array = []
	for entry in entries:
		texts.append({
			"text": entry.text,
			"returns": entry.returns,
			"requires": entry.requires.map(func(id: int) -> int: return index_of(id) + 1),
		})
	return {"name": name, "mode": mode, "texts": texts}


## True if data looks like something export_texts() has written.
static func is_export(data: Variant) -> bool:
	return data is Dictionary and data.get("texts") is Array \
		and data.texts.all(func(t: Variant) -> bool: return t is Dictionary and t.get("text") is String)


## Returns a new box with the content of data, or null if the data is unusable.
static func from_export(data: Variant) -> CalendarModel:
	if not is_export(data):
		return null
	var box := CalendarModel.new()
	box._import(data)
	return box


func _import(data: Dictionary) -> void:
	name = _string(data.get("name"))
	mode = data.mode if MODES.has(data.get("mode")) else RANDOM
	var ids: Array[int] = []
	for item: Dictionary in data.texts:
		ids.append(add_entry(item.text, _bool(item.get("returns"))))
	for i in ids.size():
		var requires: Array[int] = []
		for position in _ints(data.texts[i].get("requires")):
			if position >= 1 and position <= ids.size():
				requires.append(ids[position - 1])
		set_requires(ids[i], requires)


# --- Saving --------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "pin": pin,
		"entries": entries, "mode": mode, "next_id": _next_id, "draw_no": _draw_no,
		"draw_count": draw_count, "last_drawn": last_drawn, "tree": tree,
	}


## Accepts what to_dict() returned after a trip through JSON; skips broken parts.
func from_dict(data: Dictionary) -> void:
	id = _int(data.get("id"))
	name = _string(data.get("name"))
	pin = Passwords.checked(data.get("pin"))
	entries.clear()
	var requires := {}
	_next_id = 1
	for item: Variant in _array(data.get("entries")):
		if item is Dictionary and item.get("text") is String and item.get("id") is float \
				and index_of(int(item.id)) < 0:
			var entry_id := int(item.id)
			entries.append({"id": entry_id, "text": item.text, "returns": _bool(item.get("returns")),
				"requires": [] as Array[int]})
			requires[entry_id] = _ints(item.get("requires"))
			_next_id = maxi(_next_id, entry_id + 1)
	for entry_id: int in requires:
		set_requires(entry_id, requires[entry_id])
	mode = data.mode if MODES.has(data.get("mode")) else RANDOM
	_next_id = maxi(_next_id, _int(data.get("next_id")))
	_draw_no = _int(data.get("draw_no"))
	draw_count = _int_map(data.get("draw_count"))
	last_drawn = _int_map(data.get("last_drawn"))
	tree = _int_map(data.get("tree"))
	for slot: int in tree.keys():
		if slot < 0 or slot >= slot_count or tree[slot] < 0 or tree[slot] >= ORNAMENTS:
			tree.erase(slot)
	sync_tree()


static func _array(value: Variant) -> Array:
	return value if value is Array else []


static func _string(value: Variant) -> String:
	return value if value is String else ""


static func _bool(value: Variant) -> bool:
	return value if value is bool else false


static func _int(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


static func _ints(value: Variant) -> Array[int]:
	var result: Array[int] = []
	for item: Variant in _array(value):
		if item is float or item is int:
			result.append(int(item))
	return result


static func _int_map(value: Variant) -> Dictionary:
	var result := {}
	if value is Dictionary:
		for key: Variant in value:
			if str(key).is_valid_int():
				result[int(str(key))] = _int(value[key])
	return result

extends Node
## Autoload: holds the game state and keeps it on disk.

signal save_failed

const PATH := "user://christbaum.json"

var shelf := Shelf.new()
## PIN of this device, see Passwords. {} = none.
var pin := {}
## language "" = follow the system.
var settings := {"language": "", "music": 0.5, "sound": 0.8}
var path := PATH
## True if the save on disk belongs to a newer version, could not be backed up, or the
## password library is missing.
## Then nothing is ever written, so that it survives until the game is updated.
var blocked := false


func _ready() -> void:
	if Passwords.available():
		load_all()
	else:
		blocked = true


## Local time as "YYYY-MM-DDTHH:MM:SS".
func now() -> String:
	return Time.get_datetime_string_from_system()


# --- PIN -----------------------------------------------------------------
# Keeps curious players out of the management. There is one for the device, and boxes that
# were given away bring that of their sender along.

func has_pin() -> bool:
	return not pin.is_empty()


func set_pin(code: String) -> void:
	pin = Passwords.create(code)


func remove_pin() -> void:
	pin = {}
	save_twice()


func check_pin(code: String) -> bool:
	if not Passwords.verify(pin, code):
		return false
	if pin.has("sha256_salt"):
		# Now that the PIN is known, the detour via the old hash can go.
		set_pin(code)
		save_twice()
	return true


## Checks the PIN of a box from somebody else. If this device has a PIN of its own, that
## one protects the box from now on.
func unlock(code: String, box: CalendarModel) -> bool:
	if not Passwords.verify(box.pin, code):
		return false
	if has_pin():
		box.pin = {}
		save()
	elif box.pin.has("sha256_salt"):
		box.pin = Passwords.create(code)
		save_twice()
	return true


## Files are sealed as soon as a PIN protects anything in them, see Obfuscation.
func is_sealed() -> bool:
	return has_pin() or shelf.boxes.any(func(b: CalendarModel) -> bool: return not b.pin.is_empty())


## True if the next box would be the first one without protection.
func should_offer_pin() -> bool:
	return not has_pin() and not shelf.boxes.any(func(b: CalendarModel) -> bool: return b.pin.is_empty())


# --- Import and export ---------------------------------------------------

## Every box takes its PIN along: that of its sender, or that of this device.
func export_file(target: String, boxes: Array) -> bool:
	var data := _header(Migrations.TEXTS)
	data.boxes = boxes.map(func(box: CalendarModel) -> Dictionary:
		var item := box.export_texts()
		item.pin = box.pin if box.pin else pin
		return item)
	return _write(target, _finish(data, data.boxes.any(func(b: Dictionary) -> bool: return not b.pin.is_empty())))


## Returns [Migrations.Result, boxes]; they are ready for add_boxes() if the result is OK.
func read_export(source: String) -> Array:
	var data: Variant = _read(source)
	var result := Migrations.migrate(data, Migrations.TEXTS)
	var boxes: Array[CalendarModel] = []
	if result != Migrations.Result.OK:
		return [result, boxes]
	for item: Variant in (data.boxes if data.get("boxes") is Array else []):
		var box := CalendarModel.from_export(item)
		if box == null:
			return [Migrations.Result.INVALID, []]
		box.pin = Passwords.checked(item.get("pin"))
		if box.pin.is_empty() and item.get("pin"):
			return [Migrations.Result.INVALID, []]  # never drop a protection silently
		if box.name.is_empty():
			box.name = source.get_file().get_basename()
		boxes.append(box)
	return [result if boxes else Migrations.Result.INVALID, boxes]


func add_boxes(boxes: Array) -> void:
	for box: CalendarModel in boxes:
		if box.pin == pin:
			box.pin = {}  # exported on this device
		shelf.add(box)
	save()


# --- Disk ----------------------------------------------------------------

static func _header(kind: String) -> Dictionary:
	return {"game": "christbaumkugeln", "kind": kind, "version": Migrations.current_version()}


static func _finish(data: Dictionary, sealed: bool) -> Dictionary:
	return Obfuscation.seal_file(data) if sealed else data


## The second time replaces the .bak file, which would still hold the old secrets.
func save_twice() -> void:
	if save():
		save()


func save() -> bool:
	if blocked:
		return false
	var data := _header(Migrations.SAVE)
	data.merge({"shelf": shelf.to_dict(), "pin": pin, "settings": settings})
	# Write to the side first, so that a crash never leaves a half-written save.
	var ok := _write(path + ".tmp", _finish(data, is_sealed()))
	if ok:
		if FileAccess.file_exists(path):
			DirAccess.copy_absolute(path, path + ".bak")
		ok = DirAccess.rename_absolute(path + ".tmp", path) == OK
	if not ok:
		push_error("Could not write " + path)
		save_failed.emit()
	return ok


func load_all() -> void:
	for source: String in [path, path + ".bak"]:
		var data: Variant = _read(source)
		var written_by: String = data.version if data is Dictionary and data.get("version") is String else ""
		var original := FileAccess.get_file_as_bytes(source) if written_by else PackedByteArray()
		var result := Migrations.migrate(data, Migrations.SAVE)
		if result == Migrations.Result.NEWER:
			blocked = true
			return
		if result == Migrations.Result.OK and data.get("shelf") is Dictionary:
			if written_by != Migrations.current_version() and not _archive(original, written_by):
				# Without a copy of the original, an update must not touch it.
				blocked = true
			_apply(data)
			if Migrations.major(written_by) < Migrations.major(Migrations.current_version()):
				save_twice()
			return
		if source == path and FileAccess.file_exists(path):
			# Keep the damaged file for rescue attempts instead of overwriting it.
			DirAccess.rename_absolute(path, path + ".damaged")


## Keeps the save as the other version left it: christbaum.v1.2.0.json
## Only weak PIN hashes from before 3.0.0 are left out, they must not stay on the disk.
func _archive(content: PackedByteArray, version: String) -> bool:
	if Migrations.major(version) < 3:
		var data: Dictionary = JSON.parse_string(content.get_string_from_utf8())
		data.pin = {}
		return _write(archive_path(version), data)
	var file := FileAccess.open(archive_path(version), FileAccess.WRITE)
	return file != null and file.store_buffer(content)


func archive_path(version: String) -> String:
	return "%s.v%s.json" % [path.get_basename(), version]


func _apply(data: Dictionary) -> void:
	shelf.from_dict(data.shelf)
	pin = Passwords.checked(data.get("pin"))
	var stored: Variant = data.get("settings")
	if stored is Dictionary:
		if stored.get("language") in ["", "de", "en"]:
			settings.language = stored.language
		for key: String in ["music", "sound"]:
			if stored.get(key) is float:
				settings[key] = clampf(stored[key], 0, 1)


static func _write(target: String, data: Dictionary) -> bool:
	var file := FileAccess.open(target, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(JSON.stringify(data, "  ", false))
	file.close()
	return ok


static func _read(source: String) -> Variant:
	if not FileAccess.file_exists(source):
		return null
	var json := JSON.new()
	return json.data if json.parse(FileAccess.get_file_as_string(source)) == OK else null

extends Node
## Autoload: holds the game state and keeps it on disk.

signal save_failed

const PATH := "user://christbaum.json"

var model := CalendarModel.new()
## {} or {salt, hash}
var pin := {}
## language "" = follow the system.
var settings := {"language": "", "music": 0.5, "sound": 0.8, "obfuscate": true}
var path := PATH
## True if the save on disk belongs to a newer version (or could not be backed up).
## Then nothing is ever written, so that it survives until the game is updated.
var blocked := false


func _ready() -> void:
	load_all()


## Local time as "YYYY-MM-DDTHH:MM:SS".
func now() -> String:
	return Time.get_datetime_string_from_system()


# --- PIN -----------------------------------------------------------------
# Keeps curious players out of the texts. It is not encryption: the save file is readable.

func has_pin() -> bool:
	return not pin.is_empty()


func set_pin(code: String) -> void:
	if code.is_empty():
		pin = {}
	else:
		var salt := Crypto.new().generate_random_bytes(16).hex_encode()
		pin = {"salt": salt, "hash": (salt + code).sha256_text()}


func check_pin(code: String) -> bool:
	return not has_pin() or (pin.salt + code).sha256_text() == pin.hash


static func _valid_pin(value: Variant) -> Dictionary:
	if value is Dictionary and value.get("salt") is String and value.get("hash") is String:
		return {"salt": value.salt, "hash": value.hash}
	return {}


# --- Import and export ---------------------------------------------------

func export_file(target: String) -> bool:
	var data := _header(Migrations.TEXTS)
	data.merge(model.export_texts())
	if has_pin():
		data.pin = pin
	return _write(target, _finish(data))


## Returns [Migrations.Result, data]; data is ready for import_data() if the result is OK.
func read_export(source: String) -> Array:
	var data: Variant = _read(source)
	var result := Migrations.migrate(data, Migrations.TEXTS)
	if result == Migrations.Result.OK and not CalendarModel.is_export(data):
		result = Migrations.Result.INVALID
	return [result, data]


## A PIN in the file protects its texts here as well. Returns true if it was taken over.
func import_data(data: Dictionary, replace: bool) -> bool:
	model.import_texts(data, replace)
	var file_pin := _valid_pin(data.get("pin"))
	var adopt := not file_pin.is_empty() and (replace or not has_pin())
	if adopt:
		pin = file_pin
	save()
	return adopt


# --- Disk ----------------------------------------------------------------

static func _header(kind: String) -> Dictionary:
	return {"game": "christbaumkugeln", "kind": kind, "version": Migrations.current_version()}


func _finish(data: Dictionary) -> Dictionary:
	return Obfuscation.seal(data) if settings.obfuscate else data


func set_obfuscate(on: bool) -> void:
	settings.obfuscate = on
	# The second time replaces the .bak file, which would still be in the old style.
	if save():
		save()


func save() -> bool:
	if blocked:
		return false
	var data := _header(Migrations.SAVE)
	data.merge({"calendar": model.to_dict(), "pin": pin, "settings": settings})
	# Write to the side first, so that a crash never leaves a half-written save.
	var ok := _write(path + ".tmp", _finish(data))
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
		if result == Migrations.Result.OK and data.get("calendar") is Dictionary:
			if written_by != Migrations.current_version() and not _archive(original, written_by):
				# Without a copy of the original, an update must not touch it.
				blocked = true
			_apply(data)
			return
		if source == path and FileAccess.file_exists(path):
			# Keep the damaged file for rescue attempts instead of overwriting it.
			DirAccess.rename_absolute(path, path + ".damaged")


## Keeps the save as the other version left it: christbaum.v1.2.0.json
func _archive(content: PackedByteArray, version: String) -> bool:
	var file := FileAccess.open(archive_path(version), FileAccess.WRITE)
	return file != null and file.store_buffer(content)


func archive_path(version: String) -> String:
	return "%s.v%s.json" % [path.get_basename(), version]


func _apply(data: Dictionary) -> void:
	model.from_dict(data.calendar)
	pin = _valid_pin(data.get("pin"))
	var stored: Variant = data.get("settings")
	if stored is Dictionary:
		if stored.get("language") in ["", "de", "en"]:
			settings.language = stored.language
		for key: String in ["music", "sound"]:
			if stored.get(key) is float:
				settings[key] = clampf(stored[key], 0, 1)
		if stored.get("obfuscate") is bool:
			settings.obfuscate = stored.obfuscate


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

extends Node
## Autoload: holds the game state and keeps it on disk.

signal save_failed

const PATH := "user://christbaum.json"

var model := CalendarModel.new()
## See Passwords. {} = none.
var pin := {}
## Whether files are sealed (see Obfuscation). Texts are then only accessible with a PIN.
var obfuscate := true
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
# Keeps curious players out of the texts.

func has_pin() -> bool:
	return not pin.is_empty()


func set_pin(code: String) -> void:
	pin = Passwords.create(code)


## Only possible for files that are not obfuscated.
func remove_pin() -> void:
	if not obfuscate:
		pin = {}
		_save_twice()


func check_pin(code: String) -> bool:
	if not Passwords.verify(pin, code):
		return false
	if pin.has("sha256_salt"):
		# Now that the PIN is known, the detour via the old hash can go.
		set_pin(code)
		_save_twice()
	return true


# --- Import and export ---------------------------------------------------

func export_file(target: String) -> bool:
	if obfuscate and not has_pin():
		return false
	var data := _header(Migrations.TEXTS)
	data.merge(model.export_texts())
	data.pin = pin
	return _write(target, _finish(data))


## Returns [Migrations.Result, data]; data is ready for import_data() if the result is OK.
func read_export(source: String) -> Array:
	var data: Variant = _read(source)
	var result := Migrations.migrate(data, Migrations.TEXTS)
	if result == Migrations.Result.OK and not CalendarModel.is_export(data):
		result = Migrations.Result.INVALID
	if result == Migrations.Result.OK:
		data.pin = Passwords.checked(data.get("pin"))
	return [result, data]


## A PIN in the file protects its texts here as well. Returns true if it was taken over.
func import_data(data: Dictionary, replace: bool) -> bool:
	model.import_texts(data, replace)
	var adopt: bool = not data.pin.is_empty() and (replace or not has_pin())
	if adopt:
		pin = data.pin
	# What was obfuscated must not end up readable on this disk.
	obfuscate = obfuscate or data.was_sealed
	save()
	return adopt


# --- Disk ----------------------------------------------------------------

static func _header(kind: String) -> Dictionary:
	return {"game": "christbaumkugeln", "kind": kind, "version": Migrations.current_version()}


func _finish(data: Dictionary) -> Dictionary:
	return Obfuscation.seal_file(data) if obfuscate else data


func set_obfuscate(on: bool) -> void:
	obfuscate = on
	_save_twice()


## The second time replaces the .bak file, which would still hold the old secrets.
func _save_twice() -> void:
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
			if Migrations.major(written_by) < Migrations.major(Migrations.current_version()):
				_save_twice()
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
	model.from_dict(data.calendar)
	pin = Passwords.checked(data.get("pin"))
	obfuscate = data.was_sealed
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

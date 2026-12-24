class_name Migrations
extends RefCounted
## Brings files written by older versions of the game up to date.
##
## The version of the game (project.godot, SemVer) is also the version of its file
## formats: they are its "public API". A change that needs a migration is a new MAJOR
## version. See docs/VERSIONING.md before touching what is stored.

const SAVE := "save"
const TEXTS := "texts"

enum Result { OK, NEWER, INVALID }

## Major version -> function that lifts a file from the major version before it.
## It gets the whole file as Dictionary (as parsed from JSON) and its kind, SAVE or
## TEXTS, and changes it in place. Never edit a released step; add a new one.
static var steps: Dictionary = {
	2: _to_2,
	3: _to_3,
	4: _to_4,
}


## Texts, prerequisites and the PIN may be sealed (see Obfuscation), and are by default.
static func _to_2(data: Dictionary, kind: String) -> void:
	if kind == SAVE and data.get("settings") is Dictionary:
		data.settings.obfuscate = true


## PINs are kept as Argon2id instead of SHA-256. Sealed files are recognised by their
## contents, the setting "obfuscate" is gone.
static func _to_3(data: Dictionary, kind: String) -> void:
	data.pin = Passwords.from_sha256(data.get("pin"))
	if kind == SAVE and data.get("settings") is Dictionary:
		data.was_sealed = data.was_sealed or data.settings.get("obfuscate") == true
		data.settings.erase("obfuscate")


## Texts are kept in boxes. Those there are become the first box; its name stays empty.
static func _to_4(data: Dictionary, kind: String) -> void:
	var box := {"name": "", "pin": {}}
	if kind == TEXTS:
		for key: String in ["mode", "texts", "pin"]:
			if data.has(key):
				box[key] = data[key]
				data.erase(key)
		data.boxes = [box]
	elif data.get("calendar") is Dictionary:
		# The PIN stays that of the device: it kept the management closed, and still does.
		box.merge(data.calendar)
		box.id = 1.0
		var logbook: Variant = box.get("logbook")
		box.erase("logbook")
		if logbook is Array:
			for record: Variant in logbook:
				if record is Dictionary:
					record.box = 1.0
		var empty: bool = not box.get("entries") is Array or box.entries.is_empty()
		data.shelf = {"boxes": [] if empty else [box], "active": 1.0, "next_id": 2.0, "logbook": logbook}
		data.erase("calendar")


static func current_version() -> String:
	return ProjectSettings.get_setting("application/config/version")


## Changes data to the format of version target. Files of the same major version are
## compatible in both directions, those of a newer one cannot be understood.
static func migrate(data: Variant, kind: String, target := current_version()) -> Result:
	if not data is Dictionary or not data.get("version") is String or data.get("kind") != kind:
		return Result.INVALID
	var from := major(data.version)
	var to := major(target)
	if from < 0:
		return Result.INVALID
	if from > to:
		return Result.NEWER
	# Only now: a newer version may seal its values differently.
	if not Obfuscation.open_file(data, from):
		return Result.INVALID
	for step in range(from + 1, to + 1):
		if not steps.has(step):
			push_error("No migration to version %d" % step)
			return Result.INVALID
		steps[step].call(data, kind)
	data.version = target
	return Result.OK


## Major part of a version, or -1 if it is not valid SemVer 2.0.0.
static func major(version: String) -> int:
	var parts := SemVer.parse(version)
	return parts[0] if parts else -1

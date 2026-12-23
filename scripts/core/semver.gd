class_name SemVer
extends RefCounted
## Reads version numbers according to SemVer 2.0.0.


## Returns [major, minor, patch, is it a pre-release], or [] if version is not valid.
static func parse(version: String) -> Array:
	var format := RegEx.create_from_string(
		"^(0|[1-9]\\d*)\\.(0|[1-9]\\d*)\\.(0|[1-9]\\d*)" +
		"(-(?:0|[1-9]\\d*|\\d*[a-zA-Z-][0-9a-zA-Z-]*)(?:\\.(?:0|[1-9]\\d*|\\d*[a-zA-Z-][0-9a-zA-Z-]*))*)?" +
		"(?:\\+[0-9a-zA-Z-]+(?:\\.[0-9a-zA-Z-]+)*)?$")
	var found := format.search(version)
	if found == null:
		return []
	return [found.get_string(1).to_int(), found.get_string(2).to_int(), found.get_string(3).to_int(),
		not found.get_string(4).is_empty()]


## True if version is a finished release that comes after current.
static func is_update(version: String, current: String) -> bool:
	var new := parse(version)
	var old := parse(current)
	if new.is_empty() or old.is_empty() or new[3]:
		return false
	for i in 3:
		if new[i] != old[i]:
			return new[i] > old[i]
	return old[3]

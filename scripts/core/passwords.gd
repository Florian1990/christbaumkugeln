class_name Passwords
extends RefCounted
## Stores PINs and passwords the way passwords should be stored: only as salted
## Argon2id hash. People may use the same one elsewhere, so it must not be recoverable
## from a file, whether that file is obfuscated or not.
##
## A record is {} (no password) or {"hash": "$argon2id$..."}. Records from versions before
## 3.0.0 also have "sha256_salt": there the hash was made from the old, weaker hash.

const MIN_LENGTH := 4
const MAX_LENGTH := 64
## About 0.2 s and 64 MiB per guess. Can be raised at any time: hashes name their own cost.
const MEMORY_KIB := 65536
const PASSES := 3
## Upper limits for hashes from files, so that a crafted file cannot freeze the game.
const MAX_MEMORY_KIB := 262144
const MAX_PASSES := 10


## False if the library next to the program is missing. In the browser web/argon2.js does the
## same work; the page does not start the game without it.
static func available() -> bool:
	return Web.active() or ClassDB.class_exists("Argon2")


static func create(password: String) -> Dictionary:
	return {"hash": _hash(password)}


static func verify(record: Dictionary, password: String) -> bool:
	if record.is_empty() or not available():
		return false
	var secret := password
	if record.has("sha256_salt"):
		secret = (record.sha256_salt + password).sha256_text()
	if Web.active():
		return Web.js().verify(secret, record.hash)
	return ClassDB.class_call_static("Argon2", "verify", secret, record.hash)


## Protects a record of version 1 or 2 ({salt, hash: SHA-256}) without knowing the password.
static func from_sha256(old: Variant) -> Dictionary:
	if old is Dictionary and old.get("salt") is String and old.get("hash") is String:
		return {"hash": _hash(old.hash), "sha256_salt": old.salt}
	return {}


## Returns value if it is a sound record, otherwise {}.
static func checked(value: Variant) -> Dictionary:
	if not value is Dictionary or not value.get("hash") is String:
		return {}
	var format := RegEx.create_from_string("^\\$argon2id\\$v=19\\$m=(\\d{1,7}),t=(\\d{1,3}),p=1\\$[A-Za-z0-9+/]+\\$[A-Za-z0-9+/]+$")
	var found := format.search(value.hash)
	if found == null or found.get_string(1).to_int() > MAX_MEMORY_KIB or found.get_string(2).to_int() > MAX_PASSES:
		return {}
	var record := {"hash": value.hash}
	if value.get("sha256_salt") is String:
		record.sha256_salt = value.sha256_salt
	return record


static func _hash(secret: String) -> String:
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	if Web.active():
		return Web.js().hash(secret, salt, MEMORY_KIB, PASSES)
	return ClassDB.class_call_static("Argon2", "hash", secret, salt, MEMORY_KIB, PASSES)

class_name Obfuscation
extends RefCounted
## Makes texts, prerequisites and the PIN in files unreadable for the casual eye.
##
## This is no protection against people who want to know: the key is part of the game.
## A sealed value looks like {"sealed": "<base64>"}; everything else stays readable.
## Contents: 16 bytes IV, then AES-256-CBC of (SHA-256 of the value's JSON + this JSON).

## Changing key, layout or FIELDS makes files unreadable for older versions: MAJOR.
const KEY := "Christbaumkugeln: O Tannenbaum, wie treu sind deine Blätter"
const FIELDS: Array[String] = ["text", "requires", "pin"]
const SEAL := "sealed"

static var _crypto := Crypto.new()


## Returns a copy of data in which all FIELDS, at any depth, are sealed.
static func seal(data: Variant) -> Variant:
	if data is Array:
		return data.map(seal)
	if not data is Dictionary:
		return data
	var result := {}
	for key: Variant in data:
		result[key] = {SEAL: _encrypt(data[key])} if key in FIELDS else seal(data[key])
	return result


## Opens all sealed values in place. Returns false if one is damaged.
static func unseal(data: Variant) -> bool:
	if not data is Dictionary and not data is Array:
		return true
	for key: Variant in (data.keys() if data is Dictionary else range(data.size())):
		var value: Variant = data[key]
		if value is Dictionary and value.has(SEAL):
			var opened := _decrypt(value[SEAL])
			if opened.is_empty():
				return false
			data[key] = opened[0]
		elif not unseal(value):
			return false
	return true


static func _encrypt(value: Variant) -> String:
	var plain := JSON.stringify(value).to_utf8_buffer()
	var content := _digest(plain) + plain
	var padding := 16 - content.size() % 16
	for i in padding:
		content.append(padding)
	var iv := _crypto.generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, KEY.sha256_buffer(), iv)
	var secret := aes.update(content)
	aes.finish()
	return Marshalls.raw_to_base64(iv + secret)


## Returns [value], or [] if the text is damaged.
static func _decrypt(sealed: Variant) -> Array:
	if not sealed is String or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(sealed) == null \
			or sealed.length() % 4 != 0:
		return []
	var bytes := Marshalls.base64_to_raw(sealed)
	if bytes.size() < 64 or bytes.size() % 16 != 0:
		return []
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, KEY.sha256_buffer(), bytes.slice(0, 16))
	var content := aes.update(bytes.slice(16))
	aes.finish()
	var padding := content[-1]
	if padding < 1 or padding > 16:
		return []
	var plain := content.slice(32, content.size() - padding)
	if content.slice(0, 32) != _digest(plain):
		return []
	var json := JSON.new()
	return [json.data] if json.parse(plain.get_string_from_utf8()) == OK else []


static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	if not bytes.is_empty():
		hash.update(bytes)
	return hash.finish()

class_name Obfuscation
extends RefCounted
## Makes names, texts, prerequisites and PINs in files unreadable for the casual eye.
##
## This is no protection against people who want to know: the key is part of the game.
## A sealed value looks like {"sealed": "<base64>"}; everything else stays readable.
## Contents: 16 bytes IV, then AES-256-CBC of (SHA-256 of the value's JSON + this JSON).
##
## A signature over all sealed values, since version 4 also over their places, notices if
## one was moved, exchanged or taken out, for example a PIN. It has a key of its own, so
## that a file cannot pass for an older one that had no signature yet.

## Changing key, layout or FIELDS makes files unreadable for older versions: MAJOR.
const KEY := "Christbaumkugeln 3: Du grünst nicht nur zur Sommerzeit"
const KEY_OF_VERSION_2 := "Christbaumkugeln: O Tannenbaum, wie treu sind deine Blätter"
const SIGNATURE := "signature"
const FIELDS: Array[String] = ["name", "text", "requires", "pin"]
const SEAL := "sealed"

static var _crypto := Crypto.new()


## Returns a sealed and signed copy of a whole file.
static func seal_file(data: Dictionary) -> Dictionary:
	var result: Dictionary = seal(data)
	result[SIGNATURE] = _sign(result, true)
	return result


## Opens a file in place and notes in data.was_sealed what it found. Returns false if it
## is damaged or was tampered with.
static func open_file(data: Dictionary, major: int) -> bool:
	var sealed := not _sealed_values(data).is_empty()
	var signature: Variant = data.get(SIGNATURE)
	data.erase(SIGNATURE)
	data.was_sealed = sealed
	if major >= 3 and (sealed or signature != null) and not (signature is String and signature == _sign(data, major >= 4)):
		return false
	return unseal(data, KEY if major >= 3 else KEY_OF_VERSION_2)


static func _sign(data: Dictionary, places: bool) -> String:
	var message := "%s\n%s" % [data.get("kind"), "\n".join(_sealed_values(data, "/" if places else ""))]
	return _crypto.hmac_digest(HashingContext.HASH_SHA256, KEY.to_utf8_buffer(), message.to_utf8_buffer()).hex_encode()


## place "" leaves out where the values were found.
static func _sealed_values(data: Variant, place := "") -> PackedStringArray:
	var result: PackedStringArray = []
	if data is Dictionary and data.has(SEAL):
		result.append(place + str(data[SEAL]))
	elif data is Dictionary:
		var keys: Array = data.keys().map(str)
		keys.sort()  # a file with its keys in another order is still the same
		for key: String in keys:
			result.append_array(_sealed_values(data.get(key), place + key.uri_encode() + "/" if place else ""))
	elif data is Array:
		for i: int in data.size():
			result.append_array(_sealed_values(data[i], place + str(i) + "/" if place else ""))
	return result


## Returns a copy of data in which all FIELDS, at any depth, are sealed.
static func seal(data: Variant) -> Variant:
	if data is Array:
		return data.map(seal)
	if not data is Dictionary:
		return data
	var result := {}
	for key: Variant in data:
		result[key] = {SEAL: _encrypt(data[key])} if str(key) in FIELDS else seal(data[key])
	return result


## Opens all sealed values in place. Returns false if one is damaged.
static func unseal(data: Variant, key_text := KEY) -> bool:
	if not data is Dictionary and not data is Array:
		return true
	for key: Variant in (data.keys() if data is Dictionary else range(data.size())):
		var value: Variant = data[key]
		if value is Dictionary and value.has(SEAL):
			var opened := _decrypt(value[SEAL], key_text)
			if opened.is_empty():
				return false
			data[key] = opened[0]
		elif not unseal(value, key_text):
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
static func _decrypt(sealed: Variant, key_text: String) -> Array:
	if not sealed is String or RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(sealed) == null \
			or sealed.length() % 4 != 0:
		return []
	var bytes := Marshalls.base64_to_raw(sealed)
	if bytes.size() < 64 or bytes.size() % 16 != 0:
		return []
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, key_text.sha256_buffer(), bytes.slice(0, 16))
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

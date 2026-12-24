extends SceneTree
## Run with: godot --headless --path . -s res://tests/run_tests.gd

const StoreScript := preload("res://scripts/store.gd")
const FIXTURES := "res://tests/fixtures/"
## What the texts*.json of every version contain.
const EXPORTED := {"mode": "dependencies", "texts": [
	{"text": "Eins\nmit zweiter Zeile", "returns": false, "requires": [4]},
	{"text": "Zwei „Grüße“", "returns": true, "requires": []},
	{"text": "Vier 🎄", "returns": false, "requires": []},
	{"text": "Drei", "returns": false, "requires": []},
]}
const DAY := "2026-12-01T08:00:00"

var _failed := 0
var _checks := 0


func _init() -> void:
	for method in get_method_list():
		if method.name.begins_with("test_"):
			print(method.name)
			call(method.name)
	print("%d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("  FAILED: ", what)


func make(count: int, mode := CalendarModel.RANDOM, slots := 26) -> CalendarModel:
	var model := CalendarModel.new(slots)
	model.rng.seed = 7
	model.mode = mode
	for i in count:
		model.add_entry("T%d" % (i + 1))
	return model


func draw_any(model: CalendarModel) -> String:
	return model.draw(model.tree.keys()[0], DAY).get("text", "")


func test_as_many_ornaments_as_texts() -> void:
	var model := make(5)
	check(model.tree.size() == 5, "5 texts, 5 ornaments")
	var seen := {}
	for left in [4, 3, 2, 1, 0]:
		seen[draw_any(model)] = true
		check(model.tree.size() == left, "one ornament less")
	check(seen.size() == 5, "every text exactly once")
	check(model.candidates().is_empty(), "nothing left")
	check(model.draw(0, DAY).is_empty(), "drawing from an empty tree is harmless")
	check(model.logbook.size() == 5, "logbook complete")


func test_more_texts_than_places() -> void:
	var model := make(60)
	check(model.tree.size() == 26, "tree is full, not overfull")
	var slot := 3
	for i in 34:
		var before: int = model.tree[slot]
		model.draw(slot, DAY)
		check(model.tree.has(slot) and model.tree[slot] != before, "another ornament takes the place")
		var designs := {}
		for o: int in model.tree.values():
			designs[o] = true
		check(designs.size() == 26, "no design twice")
	model.draw(slot, DAY)
	check(not model.tree.has(slot) and model.tree.size() == 25, "place stays empty once none waits")


func test_fixed_order() -> void:
	var model := make(4, CalendarModel.FIXED)
	model.move_entry(model.entries[3].id, -3)
	var order: Array = []
	for i in 4:
		order.append(draw_any(model))
	check(order == ["T4", "T1", "T2", "T3"], "list order: %s" % [order])


func test_fixed_order_with_returning() -> void:
	var model := make(3, CalendarModel.FIXED)
	for i: int in [0, 1]:
		model.entries[i].returns = true
	var order: Array = []
	for i in 6:
		order.append(draw_any(model))
	check(order == ["T1", "T2", "T3", "T1", "T2", "T1"], "returning texts take turns: %s" % [order])


func test_returning_ornament() -> void:
	var model := make(2)
	model.update_entry(model.entries[0].id, "again", true, [])
	model.remove_entry(model.entries[1].id)
	var slot: int = model.tree.keys()[0]
	var ornament: int = model.tree[slot]
	for i in 3:
		check(model.draw(slot, DAY).text == "again", "can be drawn again")
		check(model.tree == {slot: ornament}, "same ornament returns to its place")


func test_returning_is_not_repeated_at_once() -> void:
	var model := make(3)
	for entry in model.entries:
		entry.returns = true
	var last := ""
	for i in 50:
		var text := draw_any(model)
		check(text != last, "no immediate repetition")
		last = text


func test_dependencies() -> void:
	for run in 40:
		var model := make(7, CalendarModel.DEPENDENCIES)
		model.rng.seed = run
		var ids := model.entries.map(func(e: Dictionary) -> int: return e.id)
		model.set_requires(ids[2], [ids[6]])
		model.set_requires(ids[0], [ids[2], ids[4]])
		var order: Array = []
		for i in 7:
			order.append(draw_any(model))
		check(not order.has(""), "never stuck")
		check(order.find("T7") < order.find("T3"), "T3 after T7")
		check(order.find("T3") < order.find("T1") and order.find("T5") < order.find("T1"), "T1 after both")


func test_dependency_cycles_are_refused() -> void:
	var model := make(3, CalendarModel.DEPENDENCIES)
	model.set_requires(1, [2])
	model.set_requires(2, [3])
	check(model.would_cycle(3, 1), "indirect cycle found")
	model.set_requires(3, [1, 3, 99])
	check(model.get_entry(3).requires.is_empty(), "cycle, self and unknown left out")
	model.remove_entry(2)
	check(model.get_entry(1).requires.is_empty(), "deleting a text frees those waiting for it")


func test_editing_during_the_season() -> void:
	var model := make(5)
	draw_any(model)
	var before := model.tree.duplicate()
	model.add_entry("new")
	check(model.tree.size() == 5, "new text, new ornament")
	for slot: int in before:
		check(model.tree[slot] == before[slot], "others keep their place")
	model.reset_progress()
	check(model.tree.size() == 6 and model.logbook.size() == 1, "reset keeps the logbook")
	model.reset_progress(true)
	check(model.tree.size() == 6 and model.logbook.is_empty(), "unless it is to be emptied")


func test_daily_hint() -> void:
	var model := make(3)
	check(not model.drew_on(DAY), "nothing drawn yet")
	draw_any(model)
	check(model.drew_on("2026-12-01T23:59:59"), "same day")
	check(not model.drew_on("2026-12-02T00:00:01"), "next day")


func test_export_and_import() -> void:
	var model := make(3, CalendarModel.DEPENDENCIES)
	model.entries[1].returns = true
	model.entries[0].text = "Zeile 1\n„Grüße“ \"&\" 🎄"
	model.set_requires(1, [3])
	var data: Variant = JSON.parse_string(JSON.stringify(model.export_texts()))
	var other := make(2)
	draw_any(other)
	check(other.import_texts(data, false) == 3 and other.entries.size() == 5, "appended")
	check(other.mode == CalendarModel.RANDOM, "appending keeps the mode")
	check(other.entries[2].requires == [other.entries[4].id], "prerequisites follow the new ids")
	check(other.import_texts(data, true) == 3 and other.entries.size() == 3, "replaced")
	check(other.export_texts() == model.export_texts(), "identical content")
	check(other.tree.size() == 3 and other.logbook.size() == 1, "fresh tree, old logbook")
	for junk: Variant in [null, [], {}, {"texts": 1}, {"texts": [1]}, {"texts": [{"text": 1}]}]:
		check(other.import_texts(junk, true) == -1 and other.entries.size() == 3, "junk refused")


func test_persistence() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_save.json"
	_clean(store.path)
	for i in 30:
		store.model.add_entry("T%d" % i, i == 4, [1])
	store.model.mode = CalendarModel.DEPENDENCIES
	store.model.draw(2, DAY)
	store.set_pin("0815")
	store.settings.music = 0.25
	check(store.save(), "saved")

	var again: Node = StoreScript.new()
	again.path = store.path
	again.load_all()
	check(again.model.to_dict() == store.model.to_dict(), "identical after loading")
	check(again.settings == store.settings, "settings kept")
	check(again.check_pin("0815") and not again.check_pin("1234") and not again.check_pin(""), "PIN kept")
	check(not FileAccess.get_file_as_string(store.path).contains("0815"), "PIN not in clear text")

	store.save()
	FileAccess.open(store.path, FileAccess.WRITE).store_string("{ broken")
	var rescued: Node = StoreScript.new()
	rescued.path = store.path
	rescued.load_all()
	check(rescued.model.entries.size() == 30, "backup used when the file is damaged")
	check(FileAccess.file_exists(store.path + ".damaged"), "damaged file kept")

	var file := "user://test_export.json"
	check(store.export_file(file), "exported")
	var fresh: Node = StoreScript.new()
	fresh.path = store.path
	check(fresh.import_data(fresh.read_export(file)[1], true), "PIN travels with the texts")
	check(fresh.has_pin() and fresh.check_pin("0815"), "and protects them")
	check(fresh.read_export(store.path)[0] == Migrations.Result.INVALID, "a save is not an export")
	_clean(store.path)
	DirAccess.remove_absolute(file)
	for node: Node in [store, again, rescued, fresh]:
		node.free()


## Real files of every released major version must stay readable for ever.
func test_files_of_all_versions() -> void:
	var covered := {}
	for version in DirAccess.get_directories_at(FIXTURES):
		covered[Migrations.major(version)] = true
		var store: Node = StoreScript.new()
		store.path = "user://test_fixture.json"
		_clean(store.path)
		DirAccess.copy_absolute(FIXTURES + version + "/save.json", store.path)
		store.load_all()
		var model: CalendarModel = store.model
		check(not store.blocked and model.entries.size() == 4, version + ": save loads")
		check(model.mode == CalendarModel.DEPENDENCIES and model.entries[0].requires == [3], version + ": rules")
		check(model.logbook.size() == 2 and model.logbook[1].text == "Zwei „Grüße“", version + ": logbook")
		check(model.entries[1].returns and model.was_drawn(2) and model.tree.size() == 3, version + ": tree")
		check(store.check_pin("4711") and not store.check_pin("1"), version + ": PIN")
		check(store.settings == {"language": "de", "music": 0.25, "sound": 0.75}, version + ": settings")
		check(store.obfuscate, version + ": obfuscated from now on")

		for file in DirAccess.get_files_at(FIXTURES + version):
			if not file.begins_with("texts"):
				continue
			var name := "%s/%s" % [version, file]
			var read: Array = store.read_export(FIXTURES + name)
			check(read[0] == Migrations.Result.OK, name + ": loads")
			if read[0] != Migrations.Result.OK:
				continue
			check(Passwords.verify(read[1].pin, "4711"), name + ": PIN")
			store.import_data(read[1], true)
			check(store.model.export_texts() == EXPORTED, "%s: content: %s" % [name, store.model.export_texts()])
		_clean(store.path)
		DirAccess.remove_absolute(store.archive_path(version))
		store.free()
	for number in range(1, Migrations.major(Migrations.current_version()) + 1):
		check(covered.has(number), "example files for version %d in %s" % [number, FIXTURES])
		check(number == 1 or Migrations.steps.has(number), "migration to version %d" % number)


## Exports in circulation must stay importable, so every format needs example files.
func test_export_format_has_example_files() -> void:
	var newest := "0.0.0"
	for version in DirAccess.get_directories_at(FIXTURES):
		if SemVer.is_update(version, newest):
			newest = version
	var store: Node = StoreScript.new()
	store.model.add_entry("Eins")
	store.model.add_entry("Zwei", true, [1])
	store.pin = Passwords.create("4711")
	var file := "user://test_format.json"
	for example: String in ["texts.json", "texts-plain.json"]:
		store.obfuscate = example == "texts.json"
		check(store.export_file(file), "exported")
		var now := _shape(JSON.parse_string(FileAccess.get_file_as_string(file)))
		var then := _shape(JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + newest + "/" + example)))
		check(now == then, "exports differ from %s/%s, see docs/VERSIONING.md: %s" % [newest, example, now])
	DirAccess.remove_absolute(file)
	store.free()


## Names and types of all fields, without their values.
func _shape(value: Variant) -> String:
	var parts := {}
	if value is Dictionary:
		for key: String in value:
			parts["%s: %s" % [key, _shape(value[key])]] = true
	elif value is Array:
		for item: Variant in value:
			if not (item is Array and item.is_empty()):
				parts[_shape(item)] = true
	else:
		return type_string(typeof(value))
	var sorted := parts.keys()
	sorted.sort()
	return ("{%s}" if value is Dictionary else "[%s]") % ", ".join(sorted)


func test_files_made_by_hand() -> void:
	var store: Node = StoreScript.new()
	var read: Array = store.read_export("res://examples/christbaum-texte.json")
	check(read[0] == Migrations.Result.OK and store.model.import_texts(read[1], true) == 12, "example")

	# The skill for agents, see .claude/skills/christbaum-export. Needs python3.
	var script := ProjectSettings.globalize_path("res://.claude/skills/christbaum-export/scripts/make_export.py")
	var draft := ProjectSettings.globalize_path("user://test_draft.json")
	var file := ProjectSettings.globalize_path("user://test_skill.json")
	var run := func(content: Variant) -> int:
		FileAccess.open(draft, FileAccess.WRITE).store_string(JSON.stringify(content))
		return OS.execute("python3", [script, "--force", draft, file])
	check(run.call(EXPORTED) == 0, "skill writes a file")
	read = store.read_export(file)
	check(read[0] == Migrations.Result.OK and store.model.import_texts(read[1], true) == 4, "which can be imported")
	check(store.model.export_texts() == EXPORTED, "with the same content")
	check(run.call({"texts": [{"text": "a"}]}) == 0 and store.read_export(file)[0] == Migrations.Result.OK, "defaults")
	DirAccess.remove_absolute(file)
	for bad: Variant in [[], {"texts": []}, {"texts": [{"text": " "}]}, {"texts": [{"text": "a"}], "mode": "x"},
			{"texts": [{"text": "a", "requires": [2]}]}, {"texts": [{"text": "a", "requires": [0]}]},
			{"texts": [{"text": "a", "require": []}]}, {"texts": [{"text": {"sealed": "x"}}]},
			{"texts": [{"text": "a", "requires": [2]}, {"text": "b", "requires": [1]}]}]:
		check(run.call(bad) != 0 and not FileAccess.file_exists(file), "skill refuses: %s" % [bad])
	DirAccess.remove_absolute(draft)
	store.free()


func test_obfuscation() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_sealed.json"
	var file := "user://test_sealed_export.json"
	_clean(store.path)
	store.model.add_entry("Geheim „Grüße“ 🎄\nZeile 2")
	store.model.add_entry("Geheim 2", false, [1])
	store.model.add_entry('{"sealed": "Geheim, sieht nur so aus"}')
	store.set_pin("0815")
	store.model.draw(0, DAY)
	var before: Dictionary = store.model.to_dict().duplicate(true)
	check(store.obfuscate, "on by default")
	for sealed: bool in [true, false, true]:
		store.set_obfuscate(sealed)
		check(store.export_file(file), "exported")
		check(store.model.to_dict() == before, "saving leaves the game alone")
		for path: String in [store.path, store.path + ".bak", file]:
			var content := FileAccess.get_file_as_string(path)
			check(content.contains("Geheim") != sealed, "%s sealed: %s" % [path, sealed])
			var raw: Dictionary = JSON.parse_string(content)
			var second: Dictionary = raw.texts[1] if raw.kind == "texts" else raw.calendar.entries[1]
			check((second.requires is Dictionary) == sealed, "prerequisites sealed: %s" % sealed)
			check(raw.pin.has("hash") != sealed and raw.pin.has("sealed") == sealed, "PIN sealed: %s" % sealed)
			check(raw.version == Migrations.current_version(), "version stays readable")
		var again: Node = StoreScript.new()
		again.path = store.path
		again.load_all()
		check(again.model.to_dict() == before and again.obfuscate == sealed, "loads again")
		check(again.check_pin("0815") and not again.check_pin("1"), "PIN still works")
		check(again.read_export(file)[0] == Migrations.Result.OK, "export readable")
		again.free()

	check(Obfuscation.seal({"text": "a"}) != Obfuscation.seal({"text": "a"}), "equal texts look different")
	var good: String = Obfuscation.seal({"text": "abc"}).text.sealed
	for bad: Variant in ["", "?", "AAAA", 5, null, good.left(-4), ("B" if good[0] == "A" else "A") + good.substr(1),
			good.left(40) + ("B" if good[40] == "A" else "A") + good.substr(41)]:
		check(not Obfuscation.unseal([{"text": {"sealed": bad}}]), "damage noticed: %s" % [bad])
	DirAccess.remove_absolute(file)
	_clean(store.path)
	store.free()


func test_passwords() -> void:
	# Official test vector of the Argon2 reference implementation.
	check(Argon2.verify("password", "$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc"), "test vector")
	var record := Passwords.create("Pässwort 🎄")
	check(record.hash.begins_with("$argon2id$v=19$m=65536,t=3,p=1$"), "Argon2id: " + record.hash)
	check(Passwords.verify(record, "Pässwort 🎄") and not Passwords.verify(record, "Passwort"), "verify")
	check(not Passwords.verify({}, ""), "no password is not an empty password")
	check(Passwords.create("same").hash != Passwords.create("same").hash, "salted")
	check(Passwords.checked(record) == record, "sound record")
	for bad: Variant in [null, 1, {}, {"hash": 1}, {"hash": "x"}, {"hash": record.hash.replace("m=65536", "m=9999999")},
			{"hash": record.hash.replace("t=3", "t=999")}]:
		check(Passwords.checked(bad).is_empty(), "refused: %s" % [bad])

	# A PIN of version 1 or 2 keeps working and becomes a plain Argon2id hash when used.
	var store: Node = StoreScript.new()
	store.path = "user://test_pin.json"
	_clean(store.path)
	store.pin = Passwords.from_sha256({"salt": "ab", "hash": "ab4711".sha256_text()})
	check(store.pin.has("sha256_salt") and not store.check_pin("0000") and store.pin.has("sha256_salt"), "old PIN, wrong")
	check(store.check_pin("4711") and not store.pin.has("sha256_salt") and store.check_pin("4711"), "old PIN, renewed")
	store.remove_pin()
	check(store.has_pin(), "PIN stays while files are obfuscated")
	store.set_obfuscate(false)
	store.remove_pin()
	check(not store.has_pin(), "PIN removed")
	store.obfuscate = true
	check(not store.export_file("user://never.json"), "no obfuscated export without PIN")
	_clean(store.path)
	store.free()


func test_no_weak_hash_survives_an_update() -> void:
	for version: String in ["1.0.0", "2.0.0"]:
		var store: Node = StoreScript.new()
		store.path = "user://test_update.json"
		_clean(store.path)
		DirAccess.copy_absolute(FIXTURES + version + "/save.json", store.path)
		store.load_all()
		for path: String in [store.path, store.path + ".bak", store.archive_path(version)]:
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			Obfuscation.unseal(data, Obfuscation.KEY_OF_VERSION_2 if data.version == "2.0.0" else Obfuscation.KEY)
			check(not data.pin.has("salt") and (data.pin.is_empty() or data.pin.hash.begins_with("$argon2id$")), version + ": " + path)
		DirAccess.remove_absolute(store.archive_path(version))
		_clean(store.path)
		store.free()


func test_tampering() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_tamper.json"
	_clean(store.path)
	store.set_pin("4711")
	store.model.add_entry("Geheim")
	store.model.add_entry("Zwei", false, [1])
	store.save()
	var original := FileAccess.get_file_as_string(store.path)
	var foreign: Dictionary = Obfuscation.seal({"pin": Passwords.create("0000")})
	var attacks := {
		"nothing": func(_d: Dictionary) -> void: pass,
		"PIN emptied": func(d: Dictionary) -> void: d.pin = {},
		"PIN deleted": func(d: Dictionary) -> void: d.erase("pin"),
		"PIN of another game": func(d: Dictionary) -> void: d.pin = foreign.pin,
		"PIN in clear": func(d: Dictionary) -> void: d.pin = Passwords.create("0000"),
		"signature deleted": func(d: Dictionary) -> void: d.erase("signature"),
		"disguised as version 2": func(d: Dictionary) -> void:
			d.version = "2.0.0"
			d.pin = {}
			d.settings.obfuscate = false
			d.erase("signature"),
	}
	for attack: String in attacks:
		var data: Dictionary = JSON.parse_string(original)
		attacks[attack].call(data)
		_clean(store.path)
		FileAccess.open(store.path, FileAccess.WRITE).store_string(JSON.stringify(data))
		var victim: Node = StoreScript.new()
		victim.path = store.path
		victim.load_all()
		if attack == "nothing":
			check(victim.model.entries.size() == 2 and victim.check_pin("4711"), "untouched file loads")
		else:
			check(victim.model.entries.is_empty() and FileAccess.file_exists(store.path + ".damaged"), "refused: " + attack)
			# With the usual backup nothing is lost, and the PIN is back.
			_clean(store.path)
			FileAccess.open(store.path, FileAccess.WRITE).store_string(JSON.stringify(data))
			FileAccess.open(store.path + ".bak", FileAccess.WRITE).store_string(original)
			victim.load_all()
			check(victim.model.entries.size() == 2 and victim.check_pin("4711"), "backup used: " + attack)
		victim.free()

	# A protected export stays obfuscated in a game that does not obfuscate.
	var file := "user://test_tamper_export.json"
	store.export_file(file)
	var other: Node = StoreScript.new()
	other.path = store.path
	other.obfuscate = false
	other.import_data(other.read_export(file)[1], true)
	check(other.obfuscate and other.check_pin("4711"), "import keeps the protection")
	check(not FileAccess.get_file_as_string(store.path).contains("Geheim"), "nothing readable on the disk")
	DirAccess.remove_absolute(file)
	_clean(store.path)
	store.free()
	other.free()


func test_semver() -> void:
	check(Migrations.major(Migrations.current_version()) > 0, "own version is valid")
	for good: Array in [["1.0.0", 1], ["12.3.4", 12], ["2.0.0-rc.1", 2], ["1.0.0-x-y-z.--", 1], ["3.1.0+21AF26D3", 3]]:
		check(Migrations.major(good[0]) == good[1], good[0])
	for bad: String in ["", "1", "1.0", "v1.0.0", "01.0.0", "1.0.0-", "1.0.0-01", "1.0.0+", "1.0.0.0"]:
		check(Migrations.major(bad) == -1, "invalid: " + bad)


func test_which_version_is_an_update() -> void:
	for pair: Array in [["1.0.1", "1.0.0"], ["1.10.0", "1.9.9"], ["2.0.0", "1.99.99"], ["1.0.0", "1.0.0-rc.1"]]:
		check(SemVer.is_update(pair[0], pair[1]), "%s after %s" % pair)
		check(not SemVer.is_update(pair[1], pair[0]), "%s not after %s" % [pair[1], pair[0]])
	for other: String in ["1.0.0", "1.0.0+build", "1.1.0-beta", "nonsense", ""]:
		check(not SemVer.is_update(other, "1.0.0"), "no update: " + other)


func test_migration_steps() -> void:
	var real := Migrations.steps
	Migrations.steps = {
		2: func(data: Dictionary, kind: String) -> void: data.trail = [kind + "2"],
		3: func(data: Dictionary, kind: String) -> void: data.trail.append(kind + "3"),
	}
	var old := {"kind": "save", "version": "1.4.2"}
	check(Migrations.migrate(old, "save", "3.1.0") == Migrations.Result.OK, "migrated")
	check(old.trail == ["save2", "save3"] and old.version == "3.1.0", "one major version after the other")
	var same := {"kind": "save", "version": "3.9.0"}
	check(Migrations.migrate(same, "save", "3.1.0") == Migrations.Result.OK and not same.has("trail"),
		"newer minor version is compatible")
	check(Migrations.migrate({"kind": "save", "version": "4.0.0"}, "save", "3.1.0") == Migrations.Result.NEWER,
		"newer major version")
	check(Migrations.migrate({"kind": "save", "version": "3.0.0"}, "save", "4.0.0") == Migrations.Result.INVALID,
		"missing step")
	for bad: Variant in [null, 1, {}, {"kind": "texts", "version": "1.0.0"}, {"kind": "save", "version": 1.0},
			{"kind": "save", "version": "x"}]:
		check(Migrations.migrate(bad, "save", "3.1.0") == Migrations.Result.INVALID, "invalid: %s" % [bad])
	Migrations.steps = real


func test_saves_of_other_versions_are_protected() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_versions.json"
	_clean(store.path)
	var original := FileAccess.get_file_as_string(FIXTURES + "1.0.0/save.json")

	var newer := original.replace('"version": "1.0.0"', '"version": "999.0.0"')
	check(newer != original, "version replaced")
	FileAccess.open(store.path, FileAccess.WRITE).store_string(newer)
	store.load_all()
	check(store.blocked and not store.save(), "newer save blocks saving")
	check(FileAccess.get_file_as_string(store.path) == newer, "newer save untouched")

	var other := original.replace('"version": "1.0.0"', '"version": "1.0.0-beta.1"')
	FileAccess.open(store.path, FileAccess.WRITE).store_string(other)
	store.blocked = false
	store.load_all()
	check(store.save(), "saved in the current version")
	var archived: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(store.archive_path("1.0.0-beta.1")))
	var expected: Dictionary = JSON.parse_string(other)
	expected.pin = {}
	check(archived == expected, "original archived, without its weak PIN hash")
	check(FileAccess.get_file_as_string(store.path).contains('"version": "%s"' % Migrations.current_version()), "new version")
	DirAccess.remove_absolute(store.archive_path("1.0.0-beta.1"))
	_clean(store.path)
	store.free()


func _clean(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp", ".damaged"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)

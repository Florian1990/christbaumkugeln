extends SceneTree
## Run with: godot --headless --path . -s res://tests/run_tests.gd

const StoreScript := preload("res://scripts/store.gd")
const FIXTURES := "res://tests/fixtures/"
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
	check(model.tree.size() == 6 and model.logbook.is_empty(), "reset")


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
		check(store.settings == {"language": "de", "music": 0.25, "sound": 0.75, "obfuscate": true}, version + ": settings")

		var read: Array = store.read_export(FIXTURES + version + "/texts.json")
		check(read[0] == Migrations.Result.OK, version + ": texts load")
		store.import_data(read[1], true)
		check(store.model.entries.size() == 4 and store.model.entries[1].returns, version + ": texts")
		_clean(store.path)
		store.free()
	for number in range(1, Migrations.major(Migrations.current_version()) + 1):
		check(covered.has(number), "example files for version %d in %s" % [number, FIXTURES])
		check(number == 1 or Migrations.steps.has(number), "migration to version %d" % number)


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
	check(store.settings.obfuscate, "on by default")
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
		check(again.model.to_dict() == before and again.settings.obfuscate == sealed, "loads again")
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


func test_semver() -> void:
	check(Migrations.major(Migrations.current_version()) > 0, "own version is valid")
	for good: Array in [["1.0.0", 1], ["12.3.4", 12], ["2.0.0-rc.1", 2], ["1.0.0-x-y-z.--", 1], ["3.1.0+21AF26D3", 3]]:
		check(Migrations.major(good[0]) == good[1], good[0])
	for bad: String in ["", "1", "1.0", "v1.0.0", "01.0.0", "1.0.0-", "1.0.0-01", "1.0.0+", "1.0.0.0"]:
		check(Migrations.major(bad) == -1, "invalid: " + bad)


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
	check(FileAccess.get_file_as_string(store.archive_path("1.0.0-beta.1")) == other, "original archived")
	check(FileAccess.get_file_as_string(store.path).contains('"version": "%s"' % Migrations.current_version()), "new version")
	DirAccess.remove_absolute(store.archive_path("1.0.0-beta.1"))
	_clean(store.path)
	store.free()


func _clean(path: String) -> void:
	for suffix: String in ["", ".bak", ".tmp", ".damaged"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)

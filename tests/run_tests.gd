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


func _initialize() -> void:
	for method in get_method_list():
		if method.name.begins_with("test_"):
			print(method.name)
			await process_frame  # lets the browser show it and breathe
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
	check(model.drawn_count() == 5, "all counted")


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
	check(model.tree.size() == 6 and model.drawn_count() == 0, "reset")


func test_shelf() -> void:
	var shelf := Shelf.new()
	check(shelf.active().tree.is_empty() and shelf.draw(0, DAY).is_empty(), "no boxes, nothing to draw")
	var one := make(3)
	var two := make(4)
	one.name = "Rätsel"
	two.name = "Rätsel"
	shelf.add(one)
	shelf.add(two)
	check(one.id == 1 and two.id == 2 and two.name == "Rätsel (2)", "boxes can be told apart")
	shelf.rename(two, "Rätsel")
	check(two.name == "Rätsel (2)", "also after renaming")
	shelf.rename(two, "Neu")
	check(shelf.active() == one, "the first box is on the tree")
	check(not shelf.drew_on(DAY), "nothing drawn yet")
	shelf.draw(one.tree.keys()[0], DAY)
	check(shelf.drew_on("2026-12-01T23:59:59") and not shelf.drew_on("2026-12-02T00:00:01"), "drawn today")
	shelf.select(99)
	check(shelf.active() == one, "unknown box")
	shelf.select(2)
	check(shelf.active() == two and shelf.drew_on(DAY), "the daily hint does not depend on the box")
	shelf.draw(two.tree.keys()[0], DAY)
	check(one.drawn_count() == 1 and two.drawn_count() == 1, "every box has its own progress")
	check(shelf.logbook.map(func(r: Dictionary) -> int: return r.box) == [1, 2], "one logbook for all")

	var copy := Shelf.new()
	copy.from_dict(JSON.parse_string(JSON.stringify(shelf.to_dict())))
	check(copy.to_dict() == shelf.to_dict() and copy.active().name == "Neu", "survives saving")
	copy.from_dict({"boxes": [1, {}, {"id": 5.0}, {"id": 5.0, "name": "x"}], "active": 9.0, "logbook": [1, {}]})
	check(copy.boxes.size() == 1 and copy.active_id == 5 and copy.logbook.is_empty(), "broken parts skipped")

	shelf.reset(1, false)
	check(one.drawn_count() == 0 and one.tree.size() == 3 and shelf.logbook.size() == 2, "reset keeps the logbook")
	shelf.reset(1, true)
	check(shelf.logbook.size() == 1 and shelf.logbook[0].box == 2, "or empties it for this box only")
	shelf.remove(2)
	check(shelf.active() == one and shelf.logbook.size() == 1, "deleting keeps the logbook")
	shelf.remove(1)
	shelf.add(make(1))
	check(shelf.boxes[0].id == 3 and shelf.active_id == 3, "ids are not used again")


func test_export_and_import() -> void:
	var model := make(3, CalendarModel.DEPENDENCIES)
	model.name = "Kiste"
	model.entries[1].returns = true
	model.entries[0].text = "Zeile 1\n„Grüße“ \"&\" 🎄"
	model.set_requires(1, [3])
	model.draw(0, DAY)
	var data: Variant = JSON.parse_string(JSON.stringify(model.export_texts()))
	var other := CalendarModel.from_export(data)
	check(other.export_texts() == model.export_texts(), "identical content")
	check(other.tree.size() == 3 and other.drawn_count() == 0, "without the progress")
	for junk: Variant in [null, [], {}, {"texts": 1}, {"texts": [1]}, {"texts": [{"text": 1}]}]:
		check(CalendarModel.from_export(junk) == null, "junk refused")


func test_persistence() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_save.json"
	_clean(store.path)
	var box := make(0, CalendarModel.DEPENDENCIES)
	for i in 30:
		box.add_entry("T%d" % i, i == 4, [1])
	store.shelf.add(box)
	store.shelf.draw(2, DAY)
	store.set_pin("0815")
	store.settings.music = 0.25
	check(store.save(), "saved")

	var again: Node = StoreScript.new()
	again.path = store.path
	again.load_all()
	check(again.shelf.to_dict() == store.shelf.to_dict(), "identical after loading")
	check(again.settings == store.settings, "settings kept")
	check(again.check_pin("0815") and not again.check_pin("1234") and not again.check_pin(""), "PIN kept")
	check(not FileAccess.get_file_as_string(store.path).contains("0815"), "PIN not in clear text")

	store.save()
	FileAccess.open(store.path, FileAccess.WRITE).store_string("{ broken")
	var rescued: Node = StoreScript.new()
	rescued.path = store.path
	rescued.load_all()
	check(rescued.shelf.active().entries.size() == 30, "backup used when the file is damaged")
	check(FileAccess.file_exists(store.path + ".damaged"), "damaged file kept")

	var file := "user://test_export.json"
	check(store.export_file(file, store.shelf.boxes), "exported")
	check(store.read_export(store.path)[0] == Migrations.Result.INVALID, "a save is not an export")
	store.add_boxes(store.read_export(file)[1])
	check(store.shelf.boxes.size() == 2 and store.shelf.active_id == 1, "import makes a new box")
	check(store.shelf.boxes[1].pin.is_empty() and store.shelf.boxes[1].name == "test_export", "which is our own")
	_clean(store.path)
	DirAccess.remove_absolute(file)
	for node: Node in [store, again, rescued]:
		node.free()


## Boxes from somebody else stay locked without a PIN for the device.
func test_gifts() -> void:
	var file := "user://test_gift.json"
	var giver: Node = StoreScript.new()
	giver.path = "user://test_giver.json"
	giver.set_pin("4711")
	for title: String in ["A", "B"]:
		var box := make(3)
		box.name = title
		giver.shelf.add(box)
	giver.export_file(file, giver.shelf.boxes)
	check(not FileAccess.get_file_as_string(file).contains("4711"), "PIN not in clear text")

	var friend: Node = StoreScript.new()
	friend.path = "user://test_friend.json"
	_clean(friend.path)
	check(friend.should_offer_pin(), "first box")
	friend.add_boxes(friend.read_export(file)[1])
	var gift: CalendarModel = friend.shelf.boxes[0]
	check(friend.shelf.boxes.size() == 2 and gift.name == "A" and gift.pin == giver.pin, "locked by the giver")
	check(not friend.has_pin() and friend.is_sealed() and friend.should_offer_pin(), "own device stays open")
	check(friend.shelf.draw(0, DAY).has("text"), "but can be played")
	# With quotes, because sealed values may contain T1 by chance.
	var saved := FileAccess.get_file_as_string(friend.path)
	check(not saved.contains('"T1"') and not saved.contains('"A"'), "texts and names sealed")
	check(not friend.unlock("0815", gift) and friend.unlock("4711", gift), "opens with the PIN of the giver")
	check(gift.pin == giver.pin, "and stays locked")

	friend.set_pin("0815")
	check(not friend.unlock("0815", gift) and friend.unlock("4711", gift) and gift.pin.is_empty(), "own PIN takes over")
	check(friend.export_file(file, friend.shelf.boxes), "passed on")
	var read: Array = giver.read_export(file)[1]
	check(read[0].pin == friend.pin and read[1].pin == giver.pin, "every box with its own PIN")
	friend.remove_pin()
	check(friend.is_sealed(), "the other box is still locked")
	friend.shelf.remove(2)
	friend.save_twice()
	for path: String in [friend.path, friend.path + ".bak"]:
		check(FileAccess.get_file_as_string(path).contains('"T1"'), "nothing locked, nothing sealed")
	friend.set_pin("0815")
	friend.save_twice()
	for path: String in [friend.path, friend.path + ".bak"]:
		check(not FileAccess.get_file_as_string(path).contains('"T1"'), "sealed with a PIN: " + path)

	friend.pin = {}
	friend.export_file(file, friend.shelf.boxes)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file))
	for bad: Variant in [{"hash": "x"}, "x", 5]:
		data.boxes[0].pin = bad
		FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(data))
		check(friend.read_export(file)[0] == Migrations.Result.INVALID, "protection is never dropped: %s" % [bad])
	DirAccess.remove_absolute(file)
	_clean(friend.path)
	giver.free()
	friend.free()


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
		var model: CalendarModel = store.shelf.active()
		check(not store.blocked and model.entries.size() == 4, version + ": save loads")
		check(model.mode == CalendarModel.DEPENDENCIES and model.entries[0].requires == [3], version + ": rules")
		check(store.shelf.logbook.size() == 2 and store.shelf.logbook[1].box == 1 and store.shelf.logbook[1].text == "Zwei „Grüße“", version + ": logbook")
		check(model.entries[1].returns and model.was_drawn(2) and model.tree.size() == 3, version + ": tree")
		check(store.check_pin("4711") and not store.check_pin("1"), version + ": PIN")
		check(store.settings == {"language": "de", "music": 0.25, "sound": 0.75}, version + ": settings")
		var with_boxes := Migrations.major(version) >= 4
		check(store.shelf.boxes.size() == (2 if with_boxes else 1) and model.pin.is_empty(), version + ": boxes")
		if with_boxes:
			var gift: CalendarModel = store.shelf.boxes[1]
			check(model.name == "Rätsel für Anna" and gift.name == "Von Oma", version + ": names")
			check(Passwords.verify(gift.pin, "0815") and gift.entries[0].text == "Hallo", version + ": gift")

		for file in DirAccess.get_files_at(FIXTURES + version):
			if not file.begins_with("texts"):
				continue
			var name := "%s/%s" % [version, file]
			var read: Array = store.read_export(FIXTURES + name)
			check(read[0] == Migrations.Result.OK, name + ": loads")
			if read[0] != Migrations.Result.OK:
				continue
			var box: CalendarModel = read[1][0]
			var title: String = "Rätsel für Anna" if with_boxes else file.get_basename()
			var open := with_boxes and file == "texts-plain.json"
			check(box.pin.is_empty() if open else Passwords.verify(box.pin, "4711"), name + ": PIN")
			var expected := EXPORTED.merged({"name": title})
			check(box.export_texts() == expected, "%s: content: %s" % [name, box.export_texts()])
			check(read[1].size() == (2 if with_boxes and not open else 1), name + ": boxes")
		_clean(store.path)
		if FileAccess.file_exists(store.archive_path(version)):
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
	var box := make(1)
	box.add_entry("Zwei", true, [1])
	var file := "user://test_format.json"
	for example: String in ["texts.json", "texts-plain.json"]:
		store.pin = Passwords.create("4711") if example == "texts.json" else {}
		check(store.export_file(file, [box]), "exported")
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
	if Web.active():
		return  # about files of the repository and a Python script
	var store: Node = StoreScript.new()
	var read: Array = store.read_export("res://examples/christbaum-texte.json")
	check(read[0] == Migrations.Result.OK and read[1][0].entries.size() == 12, "example")
	check(read[1][0].name == "christbaum-texte", "named after the file")

	# The skill for agents, see .claude/skills/christbaum-export. Needs python3.
	var script := ProjectSettings.globalize_path("res://.claude/skills/christbaum-export/scripts/make_export.py")
	var draft := ProjectSettings.globalize_path("user://test_draft.json")
	var file := ProjectSettings.globalize_path("user://test_skill.json")
	var run := func(content: Variant) -> int:
		FileAccess.open(draft, FileAccess.WRITE).store_string(JSON.stringify(content))
		return OS.execute("python3", [script, "--force", draft, file])
	check(run.call(EXPORTED) == 0, "skill writes a file")
	read = store.read_export(file)
	check(read[0] == Migrations.Result.OK, "which can be imported")
	check(read[1][0].export_texts() == EXPORTED.merged({"name": "test_skill"}), "with the same content")
	check(store.export_file(draft, read[1]), "exported by the game")
	check(OS.execute("python3", [script, "--force", draft, file]) == 0, "which is a draft again")
	check(store.read_export(file)[1][0].export_texts() == EXPORTED.merged({"name": "test_skill"}), "with the same content")
	var boxes := [EXPORTED.merged({"name": "Anna"}), {"name": "Ben", "mode": "fixed", "texts": [EXPORTED.texts[1]]}]
	check(run.call({"boxes": boxes}) == 0, "skill writes several boxes")
	read = store.read_export(file)
	check(read[1].map(func(b: CalendarModel) -> Dictionary: return b.export_texts()) == boxes, "with names and content")
	check(JSON.parse_string(FileAccess.get_file_as_string(file)).version == "4.0.0", "in the format of version 4")
	for example: String in ["res://examples/christbaum-texte.json", FIXTURES + "4.0.0/texts-plain.json"]:
		check(OS.execute("python3", [script, "--force", ProjectSettings.globalize_path(example), file]) == 0, "draft: " + example)
		check(store.read_export(file)[1][0].export_texts().texts == store.read_export(example)[1][0].export_texts().texts,
			"same texts: " + example)
	DirAccess.remove_absolute(file)
	for example: String in ["3.2.1/texts-plain.json", "4.0.0/texts.json"]:
		check(OS.execute("python3", [script, ProjectSettings.globalize_path(FIXTURES + example), file]) != 0
			and not FileAccess.file_exists(file), "skill refuses a PIN: " + example)
	check(run.call({"texts": [{"text": "a"}]}) == 0 and store.read_export(file)[0] == Migrations.Result.OK, "defaults")
	DirAccess.remove_absolute(file)
	for bad: Variant in [[], {"texts": []}, {"texts": [{"text": " "}]}, {"texts": [{"text": "a"}], "mode": "x"},
			{"texts": [{"text": "a", "requires": [2]}]}, {"texts": [{"text": "a", "requires": [0]}]},
			{"texts": [{"text": "a", "require": []}]}, {"texts": [{"text": {"sealed": "x"}}]},
			{"boxes": []}, {"boxes": [EXPORTED, {"texts": []}]}, {"boxes": [EXPORTED, 1]},
			{"boxes": [EXPORTED], "mode": "fixed"}, {"boxes": [EXPORTED.merged({"name": "a\nb"})]},
			{"boxes": [EXPORTED, EXPORTED.merged({"pin": {"hash": "x"}})]}, EXPORTED.merged({"pin": {"hash": "x"}}),
			{"texts": [{"text": "a", "requires": [2]}, {"text": "b", "requires": [1]}]}]:
		check(run.call(bad) != 0 and not FileAccess.file_exists(file), "skill refuses: %s" % [bad])
	DirAccess.remove_absolute(draft)
	store.free()


func test_obfuscation() -> void:
	var store: Node = StoreScript.new()
	store.path = "user://test_sealed.json"
	var file := "user://test_sealed_export.json"
	_clean(store.path)
	var box := make(0)
	box.name = "Geheimer Name"
	box.add_entry("Geheim „Grüße“ 🎄\nZeile 2")
	box.add_entry("Geheim 2", false, [1])
	box.add_entry('{"sealed": "Geheim, sieht nur so aus"}')
	store.shelf.add(box)
	store.shelf.draw(0, DAY)
	var before: Dictionary = store.shelf.to_dict().duplicate(true)
	for sealed: bool in [true, false, true]:
		if sealed:
			store.set_pin("0815")
			store.save_twice()
		else:
			store.remove_pin()
		check(store.export_file(file, [box]), "exported")
		check(store.shelf.to_dict() == before, "saving leaves the game alone")
		for path: String in [store.path, store.path + ".bak", file]:
			var content := FileAccess.get_file_as_string(path)
			check(content.contains("Geheim") != sealed, "%s sealed: %s" % [path, sealed])
			var raw: Dictionary = JSON.parse_string(content)
			var item: Dictionary = raw.boxes[0] if raw.kind == "texts" else raw.shelf.boxes[0]
			var second: Dictionary = item.texts[1] if raw.kind == "texts" else item.entries[1]
			check((second.requires is Dictionary) == sealed, "prerequisites sealed: %s" % sealed)
			check(item.pin.has("sealed") == sealed and item.pin.has("hash") == false, "PIN sealed: %s" % sealed)
			check(raw.version == Migrations.current_version(), "version stays readable")
		var again: Node = StoreScript.new()
		again.path = store.path
		again.load_all()
		check(again.shelf.to_dict() == before and again.is_sealed() == sealed, "loads again")
		check(again.check_pin("0815") == sealed and not again.check_pin("1"), "PIN still works")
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
	check(Passwords.verify({"hash": "$argon2id$v=19$m=65536,t=2,p=1$c29tZXNhbHQ$CTFhFdXPJO1aFaMaO6Mm5c8y7cJHAph8ArZWb2GRPPc"},
		"password"), "test vector")
	# Made on Linux: the browser has its own implementation, but has to open the same files.
	check(Passwords.verify({"hash": "$argon2id$v=19$m=65536,t=3,p=1$MjRkOThmMWQ2MjFlZjBlODhlNWRjZDQzYjQ2Nzg1ZjI$wBHSbYl/inyhmo6+YIW4IT6Cm/QII034s+AbJDw3sCQ"},
		"Pässwort 🎄"), "made on another platform")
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
	check(not store.has_pin(), "PIN removed")
	var gift := CalendarModel.new()
	gift.pin = Passwords.from_sha256({"salt": "ab", "hash": "ab4711".sha256_text()})
	check(store.unlock("4711", gift) and gift.pin and not gift.pin.has("sha256_salt"), "old PIN of a box, renewed")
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
	var box := make(0)
	box.add_entry("Geheim")
	box.add_entry("Zwei", false, [1])
	store.shelf.add(box)
	var gift := make(1)
	gift.pin = Passwords.create("1234")
	store.shelf.add(gift)
	store.save()
	var original := FileAccess.get_file_as_string(store.path)
	var foreign: Dictionary = Obfuscation.seal({"pin": Passwords.create("0000")})
	var attacks := {
		"nothing": func(_d: Dictionary) -> void: pass,
		"PIN emptied": func(d: Dictionary) -> void: d.pin = {},
		"PIN deleted": func(d: Dictionary) -> void: d.erase("pin"),
		"PIN of another game": func(d: Dictionary) -> void: d.pin = foreign.pin,
		"PIN in clear": func(d: Dictionary) -> void: d.pin = Passwords.create("0000"),
		"PIN renamed": func(d: Dictionary) -> void:
			d.pinx = d.pin
			d.erase("pin"),
		"PIN of a box deleted": func(d: Dictionary) -> void: d.shelf.boxes[1].erase("pin"),
		"PIN of a box emptied": func(d: Dictionary) -> void: d.shelf.boxes[1].pin = d.shelf.boxes[0].pin,
		"boxes swapped": func(d: Dictionary) -> void: d.shelf.boxes.reverse(),
		"disguised as version 3": func(d: Dictionary) -> void: d.version = "3.3.0",
		"signature deleted": func(d: Dictionary) -> void: d.erase("signature"),
		"disguised as version 2": func(d: Dictionary) -> void:
			d.version = "2.0.0"
			d.pin = {}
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
			check(victim.shelf.active().entries.size() == 2 and victim.check_pin("4711"), "untouched file loads")
		else:
			check(victim.shelf.boxes.is_empty() and FileAccess.file_exists(store.path + ".damaged"), "refused: " + attack)
			# With the usual backup nothing is lost, and the PIN is back.
			_clean(store.path)
			FileAccess.open(store.path, FileAccess.WRITE).store_string(JSON.stringify(data))
			FileAccess.open(store.path + ".bak", FileAccess.WRITE).store_string(original)
			victim.load_all()
			check(victim.shelf.active().entries.size() == 2 and victim.check_pin("4711"), "backup used: " + attack)
		victim.free()

	_clean(store.path)
	store.free()


func test_all_captions_exist() -> void:
	if Web.active():
		return  # about the source code, which is not part of an export
	var texts: Dictionary = load("res://scripts/i18n.gd").TEXTS
	var pattern := RegEx.create_from_string('"([A-Z]{2,}(?:_[A-Z]+)*)"')
	for folder: String in ["res://scripts/", "res://scripts/ui/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd") and not file in ["i18n.gd", "updater.gd"]:
				for found in pattern.search_all(FileAccess.get_file_as_string(folder + file)):
					check(texts.has(found.get_string(1)), "%s: %s" % [file, found.get_string(1)])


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


func test_empty_save_of_version_3() -> void:
	var data: Variant = JSON.parse_string('''{"kind": "save", "version": "3.3.0", "pin": {}, "settings": {},
		"calendar": {"entries": [], "logbook": [{"date": "2026-12-01T08:00:00", "text": "alt"}]}}''')
	check(Migrations.migrate(data, "save") == Migrations.Result.OK, "migrated")
	var shelf := Shelf.new()
	shelf.from_dict(data.shelf)
	check(shelf.boxes.is_empty() and shelf.logbook.size() == 1, "no box without texts, but the logbook")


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

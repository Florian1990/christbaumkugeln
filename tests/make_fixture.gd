extends SceneTree
## Writes example files of the current version to tests/fixtures/<version>/.
## Run once before the release of every version that changes the files; never overwrites.
## godot --headless --path . -s res://tests/make_fixture.gd

func _init() -> void:
	var folder := "res://tests/fixtures/%s/" % Migrations.current_version()
	if FileAccess.file_exists(folder + "save.json"):
		printerr(folder, " exists already")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var store: Node = load("res://scripts/store.gd").new()
	store.path = folder + "save.json"
	store.settings = {"language": "de", "music": 0.25, "sound": 0.75}
	store.set_pin("4711")
	var model: CalendarModel = store.model
	model.mode = CalendarModel.FIXED
	for text: String in ["Eins\nmit zweiter Zeile", "Zwei „Grüße“", "Drei", "Vier 🎄"]:
		model.add_entry(text, text.begins_with("Zwei"))
	model.move_entry(4, -3)
	model.move_entry(1, 3)
	model.draw(0, "2026-12-01T08:00:00")
	model.draw(1, "2026-12-02T09:30:00")
	model.mode = CalendarModel.DEPENDENCIES
	model.move_entry(1, -3)
	model.move_entry(2, -1)
	model.set_requires(1, [3])
	store.save()
	store.export_file(folder + "texts.json")
	store.obfuscate = false
	store.export_file(folder + "texts-plain.json")
	store.free()
	quit()

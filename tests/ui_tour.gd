extends Node
## Plays the game with real mouse clicks and saves a screenshot of every step.
## Run with: tools/ui_tour.sh [folder]  (uses a throwaway save file)

const Main := preload("res://scenes/main.tscn")

var main: Control
var folder := "user://"
var failed := 0


func _ready() -> void:
	folder = OS.get_environment("SHOTS")
	Store.path = "user://tour.json"
	Store.model = CalendarModel.new()
	Store.pin = {}
	Store.settings = {"language": "de", "music": 0.0, "sound": 0.5}
	Store.obfuscate = true
	main = Main.instantiate()
	add_child(main)
	await get_tree().process_frame
	get_window().size = Vector2i(864, 1152)
	await run()
	print("UI tour finished, %d failed" % failed)
	get_tree().quit(1 if failed else 0)


func check(ok: bool, what: String) -> void:
	if not ok:
		failed += 1
		printerr("FAILED: ", what)


func wait(seconds := 0.45) -> void:
	await get_tree().create_timer(seconds).timeout


func shot(title: String) -> void:
	await wait()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(folder.path_join(title + ".png"))


func click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = get_viewport().get_screen_transform() * at
		event.global_position = event.position
		Input.parse_input_event(event)
		await get_tree().process_frame
		await get_tree().process_frame


func click_slot(slot: int) -> void:
	await click(main.room.position + Vector2(Room.SLOTS[slot].x, Room.SLOTS[slot].y))


## Clicks the last visible button with this caption or icon.
func press(what: String) -> void:
	await wait(0.3)
	var found: BaseButton = null
	for node in main.find_children("*", "BaseButton", true, false):
		if node.is_visible_in_tree() and (node.text == what \
				or (node.icon and node.icon.resource_path.get_file() == what + ".svg")):
			found = node
	check(found != null, "button " + what)
	if found:
		var parent: Node = found
		while parent and not parent is ScrollContainer:
			parent = parent.get_parent()
		if parent:
			parent.ensure_control_visible(found)
			await wait(0.1)
		await click(found.get_global_rect().get_center())
		await wait(0.1)


func write(text: String) -> void:
	for letter in text:
		for pressed: bool in [true, false]:
			var event := InputEventKey.new()
			event.unicode = letter.unicode_at(0)
			event.keycode = OS.find_keycode_from_string(letter.to_upper())
			event.pressed = pressed
			Input.parse_input_event(event)
	await wait(0.1)


func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
	await wait(0.1)


func run() -> void:
	var model: CalendarModel = Store.model
	await shot("01_empty")

	await press("WELCOME_BUTTON")
	await shot("01b_protect")
	await press("PIN_SET")
	await write("4711")
	await key(KEY_TAB)
	await write("4711")
	await shot("11_pin")
	await press("OK")
	check(Store.has_pin(), "PIN set")
	await press("TEXT_ADD")
	await write("Hallo Welt")
	await shot("02_new_text")
	await press("SAVE")
	check(model.entries.size() == 1 and model.entries[0].text == "Hallo Welt", "text added")

	var sample: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SAMPLE")))
	model.import_texts(sample, false)
	await press("close")
	await wait(1)
	check(model.tree.size() == model.entries.size(), "an ornament for every text")
	await shot("03_tree")

	await click_slot(0)
	check(model.logbook.size() == 1, "click takes the ornament")
	await wait(0.35)
	await shot("04_flying")
	await wait(1)
	await shot("05_card")
	await press("CLOSE")

	await click_slot(1)
	check(model.logbook.size() == 1, "second one on the same day asks first")
	await shot("06_today")
	await press("TODAY_WAIT")
	check(model.logbook.size() == 1, "waiting takes nothing")
	await click_slot(1)
	await press("TODAY_TAKE")
	await wait(1.4)
	check(model.logbook.size() == 2, "taken anyway")
	await key(KEY_ESCAPE)
	await wait()
	check(main.overlays.get_child_count() == 0, "Escape closes the card")

	await press("book")
	await shot("07_logbook")
	await press("close")

	await press("sliders")
	await shot("08_settings")
	await press("English")
	await shot("09_settings_en")
	await press("Deutsch")
	await press("close")

	await press("pen")
	await write("1111")
	await key(KEY_ENTER)
	check(main.find_children("*", "TabContainer", true, false).is_empty(), "wrong PIN refused")
	await shot("14_pin_wrong")
	await write("4711")
	await key(KEY_ENTER)
	await wait()
	var tabs: TabContainer = main.find_children("*", "TabContainer", true, false)[0]
	await click(tabs.get_tab_bar().global_position + tabs.get_tab_bar().get_tab_rect(1).get_center())
	await press("ORDER_DEPENDENCIES")
	check(model.mode == CalendarModel.DEPENDENCIES, "mode chosen")
	await shot("10_rules")
	await press("OBFUSCATE_OPTION")
	check(Store.obfuscate, "removing the encryption asks for the PIN")
	await key(KEY_ESCAPE)
	check(Store.obfuscate, "still encrypted after cancelling")
	await press("OBFUSCATE_OPTION")
	await write("4711")
	await key(KEY_ENTER)
	check(not Store.obfuscate and FileAccess.get_file_as_string(Store.path).contains("Hallo Welt"), "plain save")
	await shot("10b_obfuscate")
	await press("OBFUSCATE_OPTION")
	await write("4711")
	await key(KEY_ENTER)
	check(Store.obfuscate and not FileAccess.get_file_as_string(Store.path).contains("Hallo Welt"), "sealed save")
	await click(tabs.get_tab_bar().global_position + tabs.get_tab_bar().get_tab_rect(0).get_center())
	await shot("12_texts")
	await press("pen")
	await shot("13_dependencies")
	await key(KEY_ESCAPE)
	await press("close")

	await press("pen")
	await write("4711")
	await key(KEY_ENTER)
	await wait()

	var sheet: Management = main.overlays.get_child(0)
	tabs = main.find_children("*", "TabContainer", true, false)[0]
	await click(tabs.get_tab_bar().global_position + tabs.get_tab_bar().get_tab_rect(1).get_center())
	await press("RESET")
	await shot("14b_reset")
	await press("RESET")
	check(model.logbook.size() == 2 and model.tree.size() == 13, "ornaments are back, logbook kept")

	# Files, without the native file dialog.
	var file := "user://tour_export.json"
	sheet.export_to(file)
	await press("OK")
	Importer.import_from(main.overlays, file, sheet.on_imported)
	await shot("15_import")
	await press("IMPORT_APPEND")
	await write("1111")
	await key(KEY_ENTER)
	check(model.entries.size() == 13, "adding needs the PIN of the file")
	await write("4711")
	await key(KEY_ENTER)
	await press("OK")
	check(model.entries.size() == 26, "added")
	Importer.import_from(main.overlays, file, sheet.on_imported)
	await press("IMPORT_REPLACE")
	await press("OK")
	await wait()
	check(main.overlays.get_child_count() == 0, "protected import closes the management")
	check(model.logbook.size() == 2 and not model.was_drawn(model.entries[0].id), "fresh start")

	# 60 texts: the tree is full and gets refilled.
	while model.entries.size() < 60:
		model.add_entry(("Ein ziemlich langer Text. " as String).repeat(70))
	model.mode = CalendarModel.FIXED
	main.refresh()
	await wait(1)
	await shot("16_full_tree")

	var card := TextCard.new({"ornament": 5, "text": "Ein ziemlich langer Text. ".repeat(70)})
	main.open(card)
	await wait()
	await shot("17_long_card")
	card.close()

	get_window().size = Vector2i(1280, 720)
	await shot("18_landscape")
	await press("book")
	await shot("19_landscape_logbook")
	await press("close")
	get_window().size = Vector2i(460, 1000)
	await shot("20_phone")
	await press("sliders")
	await shot("21_phone_settings")
	await press("close")

	for entry in model.entries.duplicate():
		if not model.was_drawn(entry.id):
			model.draw_count[entry.id] = 1
	model.sync_tree()
	main.refresh()
	await shot("22_finished")

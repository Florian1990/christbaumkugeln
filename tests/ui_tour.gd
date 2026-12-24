extends Node
## Plays the game with real mouse clicks and saves a screenshot of every step.
## Run with: tools/ui_tour.sh [folder]  (uses a throwaway save file)
## The environment variable PART chooses what to play: "leader" or "friend".

const Main := preload("res://scenes/main.tscn")

var main: Control
var folder := "user://"
var part := ""
var failed := 0


func _ready() -> void:
	folder = OS.get_environment("SHOTS")
	part = OS.get_environment("PART")
	Store.path = "user://tour_%s.json" % part
	Store.shelf = Shelf.new()
	Store.pin = {}
	Store.settings = {"language": "de", "music": 0.0, "sound": 0.5}
	main = Main.instantiate()
	add_child(main)
	await get_tree().process_frame
	get_window().size = Vector2i(864, 1152)
	await call(part)
	print("UI tour %s finished, %d failed" % [part, failed])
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


## The visible tabs, those of the topmost sheet.
func open_tab(index: int) -> void:
	await wait(0.3)
	var bar: TabBar = main.find_children("*", "TabContainer", true, false)[-1].get_tab_bar()
	await click(bar.global_position + bar.get_tab_rect(index).get_center())


func sample(title: String) -> CalendarModel:
	var box := CalendarModel.from_export(JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SAMPLE"))))
	box.name = title
	return box


func shows(text: String) -> bool:
	return main.find_children("*", "Label", true, false).any(
		func(l: Label) -> bool: return l.is_visible_in_tree() and l.text.contains(text))


func enter(code: String) -> void:
	await wait(0.3)
	await write(code)
	await key(KEY_ENTER)
	await wait(0.6)


## Somebody prepares boxes for a player who uses the same device.
func leader() -> void:
	await shot("01_empty")
	await press("WELCOME_BUTTON")
	await shot("02_no_boxes")
	await press("BOX_NEW")
	await shot("03_protect")
	await press("PIN_SET")
	await write("4711")
	await key(KEY_TAB)
	await write("4711")
	await shot("04_pin")
	await press("OK")
	check(Store.has_pin() and Store.shelf.boxes.size() == 1, "PIN set, box made")
	var model := Store.shelf.active()
	await press("TEXT_ADD")
	await write("Hallo Welt")
	await shot("05_new_text")
	await press("SAVE")
	check(model.entries.size() == 1 and model.entries[0].text == "Hallo Welt", "text added")
	var field: LineEdit = main.find_children("*", "LineEdit", true, false)[-1]
	await click(field.get_global_rect().get_center())
	await key(KEY_END)
	await write(" fuer Anna")
	await key(KEY_ENTER)
	check(model.name == "Kiste 1 fuer Anna", "renamed: " + model.name)
	await open_tab(1)
	await press("ORDER_DEPENDENCIES")
	check(model.mode == CalendarModel.DEPENDENCIES, "mode chosen")
	await shot("06_rules")
	await press("close")

	Store.shelf.add(sample("Rätsel im Advent"))
	model = Store.shelf.boxes[1]
	await open_tab(1)
	await shot("07_protection")
	await open_tab(0)
	await key(KEY_ESCAPE)
	await press("pen")
	await enter("1111")
	check(main.find_children("*", "TabContainer", true, false).is_empty(), "wrong PIN refused")
	await shot("08_pin_wrong")
	await enter("4711")
	await press("HANG")
	check(Store.shelf.active() == model, "other box on the tree")
	await shot("09_boxes")
	await press("pen")
	await shot("10_texts")
	await press("pen")
	await shot("11_dependencies")
	await key(KEY_ESCAPE)
	await press("close")
	await press("close")
	await wait(1)
	check(model.tree.size() == 12 and not shows("Rätsel"), "an ornament for every text, but no name")
	await shot("12_tree")

	await click_slot(0)
	check(Store.shelf.logbook.size() == 1, "click takes the ornament")
	await wait(0.35)
	await shot("13_flying")
	await wait(1)
	await shot("14_card")
	await press("CLOSE")

	await click_slot(1)
	check(Store.shelf.logbook.size() == 1, "second one on the same day asks first")
	await shot("15_today")
	await press("TODAY_WAIT")
	check(Store.shelf.logbook.size() == 1, "waiting takes nothing")
	await click_slot(1)
	await press("TODAY_TAKE")
	await wait(1.4)
	check(Store.shelf.logbook.size() == 2, "taken anyway")
	await key(KEY_ESCAPE)
	await wait()
	check(main.overlays.get_child_count() == 0, "Escape closes the card")

	await press("book")
	await shot("16_logbook")
	await press("close")

	await press("sliders")
	await shot("17_settings")
	await press("English")
	await shot("18_settings_en")
	await press("Deutsch")
	await press("close")

	await press("pen")
	await enter("4711")
	await press("pen")
	await open_tab(1)
	await press("RESET")
	await shot("20_reset")
	await press("RESET")
	check(Store.shelf.logbook.size() == 2 and model.drawn_count() == 0, "ornaments are back, logbook kept")
	await press("RESET")
	await press("RESET_LOGBOOK")
	await press("RESET")
	check(Store.shelf.logbook.is_empty(), "logbook emptied")
	await press("close")

	# Files, without the native file dialog.
	await open_tab(1)
	await press("EXPORT")
	await shot("21_export")
	await press("CANCEL")
	var sheet: Management = main.overlays.get_child(0)
	var file := "user://tour_export.json"
	sheet.export_to(file, Store.shelf.boxes)
	await press("OK")
	Importer.import_from(main.overlays, file, sheet._refresh)
	await shot("22_import")
	await press("OK")
	check(Store.shelf.boxes.size() == 4 and Store.shelf.boxes[2].name == "Kiste 1 fuer Anna (2)", "two more boxes")
	await open_tab(0)
	await press("trash")
	await shot("23_delete")
	await press("DELETE")
	check(Store.shelf.boxes.size() == 3, "deleted")
	await open_tab(1)
	await press("PIN_REMOVE")
	check(Store.has_pin(), "asks for the PIN")
	await enter("4711")
	check(not Store.has_pin() and FileAccess.get_file_as_string(Store.path).contains("Hallo Welt"), "plain save")
	await press("close")


## Somebody gets two boxes as a present and has no PIN.
func friend() -> void:
	var file := "user://tour_gift.json"
	Store.set_pin("0815")
	Store.export_file(file, [sample("Von Oma"), sample("Für Anna, eine Kiste mit einem ziemlich langen Namen drauf")])
	Store.pin = {}
	await press("WELCOME_BUTTON")
	var sheet: Management = main.overlays.get_child(0)
	Importer.import_from(main.overlays, file, sheet._refresh)
	await shot("30_gift")
	await press("OK")
	await shot("31_gift_boxes")
	await press("close")
	await wait(1)
	await click_slot(0)
	await wait(1.4)
	await press("CLOSE")
	check(Store.shelf.logbook.size() == 1, "can be played")
	await press("pen")
	await press("pen")
	await shot("32_locked")
	await enter("1111")
	check(main.find_children("*", "TabContainer", true, false).size() == 1, "texts stay hidden")
	await enter("0815")
	check(main.find_children("*", "TabContainer", true, false).size() == 2, "opens with the PIN of the sender")
	await press("close")
	await press("BOX_NEW")
	await press("PROTECT_NOT")
	check(Store.shelf.boxes.size() == 3 and not Store.has_pin(), "own box without protection")
	await press("close")
	await press("close")

	var model := CalendarModel.new()
	Store.shelf.add(model)
	Store.shelf.select(model.id)
	# 60 texts: the tree is full and gets refilled.
	while model.entries.size() < 60:
		model.add_entry(("Ein ziemlich langer Text. " as String).repeat(70))
	model.mode = CalendarModel.FIXED
	main.refresh()
	await wait(1)
	await shot("40_full_tree")

	# Texts of every length in the list.
	model.entries[0].text = "Kurz."
	model.entries[1].text = "Ein Text, der nicht in zwei Zeilen passt. ".repeat(3)
	await press("pen")
	await press("pen")
	await wait()
	var texts := main.find_children("*", "Label", true, false).filter(
		func(l: Label) -> bool: return l.text in [model.entries[0].text, model.entries[1].text, model.entries[2].text])
	var areas := texts.slice(0, 3).map(func(l: Label) -> ScrollContainer: return l.get_parent().get_parent())
	check(areas[0].size.y < areas[1].size.y and areas[1].size.y < areas[2].size.y, "boxes grow with the text")
	check(areas[1].size.y >= texts[1].size.y and areas[2].size.y < 400, "but not without limit")
	for pressed: bool in [true, false]:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = pressed
		wheel.position = get_viewport().get_screen_transform() * areas[2].get_global_rect().get_center()
		wheel.global_position = wheel.position
		Input.parse_input_event(wheel)
	await wait()
	check(areas[2].scroll_vertical > 0, "long texts can be scrolled")
	await shot("40b_text_lengths")
	await press("close")
	await press("close")

	var card := TextCard.new({"ornament": 5, "text": "Ein ziemlich langer Text. ".repeat(70)})
	main.open(card)
	await wait()
	await shot("41_long_card")
	card.close()

	get_window().size = Vector2i(1280, 720)
	await shot("42_landscape")
	await press("book")
	await shot("43_landscape_logbook")
	await press("close")
	get_window().size = Vector2i(460, 1000)
	await shot("44_phone")
	await press("sliders")
	await shot("45_phone_settings")
	await press("close")
	await press("pen")
	await shot("46_phone_boxes")
	await press("close")

	for entry in model.entries.duplicate():
		if not model.was_drawn(entry.id):
			model.draw_count[entry.id] = 1
	model.sync_tree()
	main.refresh()
	await shot("47_finished")

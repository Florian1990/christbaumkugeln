class_name Importer
extends RefCounted
## The way of a file with boxes into the game, with all questions on that way.
## host is the node that shows the dialogs; done is called once the boxes are there.


static func choose_file(host: Node, mode: FileDialog.FileMode, action: Callable) -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = mode
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.filters = ["*.json;%s;application/json" % I18n.tr("FILE_FILTER")]
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if mode == FileDialog.FILE_MODE_SAVE_FILE:
		dialog.current_file = I18n.tr("FILE_NAME")
	dialog.file_selected.connect(func(file: String) -> void:
		action.call(file)
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	host.get_parent().add_child(dialog)
	dialog.popup_centered_ratio(0.9)


static func start(host: Node, done: Callable) -> void:
	var action := func(file: String) -> void:
		if is_instance_valid(host):
			import_from(host, file, done)
	if Web.active():
		Web.choose_file(action)
	else:
		choose_file(host, FileDialog.FILE_MODE_OPEN_FILE, action)


static func import_from(host: Node, file: String, done: Callable) -> void:
	var read: Array = Store.read_export(file)
	if read[0] == Migrations.Result.NEWER:
		host.add_child(Message.new("IMPORT", "IMPORT_NEWER"))
	elif read[0] != Migrations.Result.OK:
		host.add_child(Message.new("IMPORT", "IMPORT_FAILED"))
	elif read[1].any(func(b: CalendarModel) -> bool: return b.pin.is_empty()):
		PinDialog.offer(host, _finish.bind(host, read[1], done))
	else:
		_finish(host, read[1], done)


static func _finish(host: Node, boxes: Array, done: Callable) -> void:
	Store.add_boxes(boxes)
	var names := ", ".join(boxes.map(Management.title_of))
	var text := I18n.tr("IMPORT_DONE").format({"names": names})
	if boxes.any(func(b: CalendarModel) -> bool: return not b.pin.is_empty()):
		text += "\n\n" + I18n.tr("IMPORT_LOCKED")
	host.add_child(Message.new("IMPORT", text))
	done.call()

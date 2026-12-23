class_name Importer
extends RefCounted
## The way of a text file into the game, with all questions on that way.
## host is the node that shows the dialogs; done gets true if the texts are now
## protected by a password the person importing may not know.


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
	choose_file(host, FileDialog.FILE_MODE_OPEN_FILE,
		func(file: String) -> void: import_from(host, file, done))


static func import_from(host: Node, file: String, done: Callable) -> void:
	var read: Array = Store.read_export(file)
	if read[0] == Migrations.Result.NEWER:
		host.add_child(Message.new("IMPORT", "IMPORT_NEWER"))
	elif read[0] != Migrations.Result.OK:
		host.add_child(Message.new("IMPORT", "IMPORT_FAILED"))
	elif Store.model.entries.is_empty():
		_check_password(host, read[1], true, done)
	else:
		host.add_child(Message.new("IMPORT", I18n.tr("IMPORT_ASK").format({"n": read[1].texts.size()}), [
			["IMPORT_REPLACE", "", _check_password.bind(host, read[1], true, done)],
			["IMPORT_APPEND", "GreenButton", _check_password.bind(host, read[1], false, done)],
			["CANCEL", "QuietButton", Callable()]]))


static func _check_password(host: Node, data: Dictionary, replace: bool, done: Callable) -> void:
	var dialog: PinDialog
	if not replace and not data.pin.is_empty() and Store.has_pin():
		# Added texts would be readable with the local password: ask for that of the file.
		dialog = PinDialog.verify("PIN_FILE", func(code: String) -> bool: return Passwords.verify(data.pin, code))
	elif data.pin.is_empty() and not Store.has_pin() and (Store.obfuscate or data.was_sealed):
		dialog = PinDialog.create()
	if dialog:
		dialog.accepted.connect(_finish.bind(host, data, replace, done))
		host.add_child(dialog)
	else:
		_finish(host, data, replace, done)


static func _finish(host: Node, data: Dictionary, replace: bool, done: Callable) -> void:
	var locked: bool = Store.import_data(data, replace)
	host.add_child(Message.new("IMPORT",
		I18n.tr("IMPORT_LOCKED" if locked else "IMPORT_DONE").format({"n": data.texts.size()})))
	done.call(locked)

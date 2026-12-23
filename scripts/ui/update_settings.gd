class_name UpdateSettings
extends VBoxContainer
## Part of the settings: looking for updates.

var _status := UI.label("", true)
var _button := UI.button("", _on_pressed, "GreenButton")


func _init() -> void:
	add_theme_constant_override("separation", 6)
	add_child(UI.title("UPDATES", 30))
	var automatic := CheckBox.new()
	automatic.text = "UPDATE_AUTOMATIC"
	automatic.button_pressed = Updater.automatic
	automatic.toggled.connect(Updater.set_automatic)
	add_child(automatic)
	add_child(_status)
	add_child(UI.row([_button]))
	Updater.status_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	_status.visible = Updater.status != Updater.Status.UNKNOWN
	_status.text = I18n.tr("UPDATE_" + Updater.Status.find_key(Updater.status)).format({"new": Updater.release.get("version", "")})
	_button.text = "UPDATE_START" if Updater.status == Updater.Status.AVAILABLE else "UPDATE_CHECK"
	_button.disabled = Updater.status == Updater.Status.CHECKING


func _on_pressed() -> void:
	if Updater.status != Updater.Status.AVAILABLE:
		Updater.check()
		return
	var sheet: Node = self
	while not sheet is Overlay:
		sheet = sheet.get_parent()
	sheet.get_parent().add_child(UpdateDialog.new())

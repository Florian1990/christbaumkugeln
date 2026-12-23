class_name UpdateSettings
extends VBoxContainer
## Part of the settings: access token and state of the updates.

var _status := UI.label("", true)
var _content := UI.column([], 10)


func _init() -> void:
	add_theme_constant_override("separation", 6)
	add_child(UI.title("UPDATES", 30))
	add_child(_status)
	add_child(_content)
	Updater.status_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var state: String = Updater.Status.find_key(Updater.status)
	_status.text = "UPDATE_HINT" if state == "NO_TOKEN" else I18n.tr("UPDATE_" + state).format(Updater.release.merged({"new": Updater.release.get("version", "")}))
	UI.clear(_content)
	if not Updater.has_token():
		var field := LineEdit.new()
		field.secret = true
		field.placeholder_text = "UPDATE_TOKEN"
		var save := func(_text := "") -> void:
			if field.text.strip_edges():
				Updater.set_token(field.text)
				Updater.check()
		field.text_submitted.connect(save)
		_content.add_child(field)
		_content.add_child(UI.row([UI.button("SAVE", save, "GreenButton")]))
		return
	var buttons := UI.row([])
	if Updater.status == Updater.Status.AVAILABLE:
		buttons.add_child(UI.button("UPDATE_START", _offer, "GreenButton"))
	else:
		var again := UI.button("UPDATE_CHECK", Updater.check, "GreenButton")
		again.disabled = Updater.status == Updater.Status.CHECKING
		buttons.add_child(again)
	buttons.add_child(UI.button("UPDATE_TOKEN_REMOVE", Updater.set_token.bind(""), "QuietButton"))
	_content.add_child(buttons)


func _offer() -> void:
	owner_overlay().get_parent().add_child(UpdateDialog.new())


func owner_overlay() -> Overlay:
	var node: Node = self
	while not node is Overlay:
		node = node.get_parent()
	return node

class_name UpdateDialog
extends Overlay
## Offers a new version, shows the download and hands over to the installer.

var _text: Label
var _bar := ProgressBar.new()
var _start: Button
var _later: Button
var _loading := false


func _init() -> void:
	super("UPDATE_TITLE")
	var version: String = Updater.release.version
	_text = UI.label(I18n.tr("UPDATE_TEXT").format({"new": version, "old": Migrations.current_version()}))
	body.add_child(_text)
	if Migrations.major(version) > Migrations.major(Migrations.current_version()):
		body.add_child(UI.label("UPDATE_MAJOR", true))
	_bar.max_value = 1
	_bar.step = 0.001
	_bar.visible = false
	body.add_child(_bar)
	_start = UI.button("UPDATE_START", _on_start, "GreenButton")
	_later = UI.button("UPDATE_LATER", request_close, "QuietButton")
	body.add_child(UI.column([_start, _later], 12))
	Updater.progressed.connect(func(part: float) -> void: _bar.value = part)
	Updater.download_finished.connect(_on_finished)


func _on_start() -> void:
	_loading = true
	_text.text = "UPDATE_LOADING"
	_bar.value = 0
	_bar.show()
	_start.hide()
	_later.text = "CANCEL"
	Updater.download()


func _on_finished(ok: bool) -> void:
	if not _loading:
		return
	_loading = false
	if ok and Updater.install():
		get_tree().quit()
		return
	_text.text = "UPDATE_FAILED"
	_bar.hide()
	_start.show()
	_later.text = "UPDATE_LATER"


func request_close() -> void:
	if _loading:
		_loading = false
		Updater.cancel_download()
	close()

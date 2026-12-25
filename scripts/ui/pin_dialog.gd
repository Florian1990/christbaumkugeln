class_name PinDialog
extends Overlay
## Asks for a PIN or password, or for a new one (twice).

signal accepted

var _check: Callable  # invalid = create a new one
var _fields: Array[LineEdit] = []
var _error := UI.label(" ", true)
var _busy := false


static func create() -> PinDialog:
	return PinDialog.new(["PIN_NEW", "PIN_REPEAT"], Callable())


## check gets what was entered and says whether it is right.
static func verify(caption := "PIN_ENTER", check: Callable = Store.check_pin) -> PinDialog:
	return PinDialog.new([caption], check)


## Runs action, but first asks whether the texts should be protected if nothing is yet.
static func offer(host: Node, action: Callable) -> void:
	if not Store.should_offer_pin():
		action.call()
		return
	host.add_child(Message.new("PROTECT_TITLE", "PROTECT", [
		["PIN_SET", "GreenButton", func() -> void:
			var dialog := PinDialog.create()
			dialog.accepted.connect(action)
			host.add_child(dialog)],
		["PROTECT_NOT", "QuietButton", action],
		["CANCEL", "QuietButton", Callable()]]))


func _init(captions: Array, check: Callable) -> void:
	super("PIN_TITLE", true)
	_check = check
	for caption: String in captions:
		body.add_child(UI.label(caption))
		var field := LineEdit.new()
		field.secret = true
		field.keep_editing_on_text_submit = true  # so a second try can be typed at once
		field.max_length = Passwords.MAX_LENGTH
		field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.add_theme_font_size_override("font_size", 40)
		field.text_submitted.connect(func(_text: String) -> void: _submit())
		_fields.append(field)
		body.add_child(field)
	if not check.is_valid():
		body.add_child(UI.label("PIN_ADVICE", true))
	_error.add_theme_color_override("font_color", UI.RED)
	body.add_child(_error)
	body.add_child(UI.row([UI.button("OK", _submit)], true))


func _ready() -> void:
	super()
	_fields[0].grab_focus()


func _submit() -> void:
	if _busy:
		return
	var code := _fields[0].text
	if _check.is_valid():
		await _show_waiting()
	if _check.is_valid():
		if not _check.call(code):
			_error.text = "PIN_WRONG"
			_fields[0].clear()
			_fields[0].grab_focus()
			return
	else:
		if code.length() < Passwords.MIN_LENGTH:
			_error.text = "PIN_FORMAT"
			return
		if code != _fields[1].text:
			_error.text = "PIN_MISMATCH"
			return
		await _show_waiting()
		Store.set_pin(code)
		Store.save_twice()
	close()
	accepted.emit()


## In the browser a phone needs a few seconds for Argon2id, during which nothing moves.
func _show_waiting() -> void:
	if not Web.active():
		return
	_busy = true
	_error.text = "PIN_CHECKING"
	for i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_busy = false


func request_close() -> void:
	if not _busy:
		super()

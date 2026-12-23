class_name PinDialog
extends Overlay
## Asks for the PIN, or for a new one (twice).

signal accepted

var _create: bool
var _fields: Array[LineEdit] = []
var _error := UI.label(" ", true)


func _init(create: bool) -> void:
	super("PIN_TITLE", true)
	_create = create
	for caption: String in (["PIN_NEW", "PIN_REPEAT"] if create else ["PIN_ENTER"]):
		body.add_child(UI.label(caption))
		var field := LineEdit.new()
		field.secret = true
		field.keep_editing_on_text_submit = true  # so a second try can be typed at once
		field.max_length = 8
		field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		field.alignment = HORIZONTAL_ALIGNMENT_CENTER
		field.add_theme_font_size_override("font_size", 40)
		field.text_submitted.connect(func(_text: String) -> void: _submit())
		_fields.append(field)
		body.add_child(field)
	_error.add_theme_color_override("font_color", UI.RED)
	body.add_child(_error)
	body.add_child(UI.row([UI.button("OK", _submit)], true))


func _ready() -> void:
	super()
	_fields[0].grab_focus()


func _submit() -> void:
	var code := _fields[0].text
	if _create:
		var digits := RegEx.create_from_string("^[0-9]{4,8}$")
		if digits.search(code) == null:
			_error.text = "PIN_FORMAT"
			return
		if code != _fields[1].text:
			_error.text = "PIN_MISMATCH"
			return
		Store.set_pin(code)
		Store.save()
	elif not Store.check_pin(code):
		_error.text = "PIN_WRONG"
		_fields[0].clear()
		_fields[0].grab_focus()
		return
	close()
	accepted.emit()

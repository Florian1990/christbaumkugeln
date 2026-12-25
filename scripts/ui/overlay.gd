class_name Overlay
extends Control
## A sheet of paper above the darkened room. Base of all dialogs.

signal closed

const MAX_WIDTH := 780.0

## Tall sheets use the whole height, others only what they need.
var tall := false
var body: VBoxContainer

var _panel := PanelContainer.new()
var _centre := CenterContainer.new()


func _init(heading := "", with_close := false) -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.02, 0.01, 0.62)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)
	_centre.set_anchors_preset(PRESET_FULL_RECT)
	_centre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_centre)
	_centre.add_child(_panel)
	body = UI.column([], 20)
	_panel.add_child(body)
	if heading:
		var head := UI.row([UI.title(heading)])
		if with_close:
			head.add_child(UI.button("", request_close, "IconButton", "close"))
		body.add_child(head)


func _ready() -> void:
	resized.connect(_fit)
	_fit()
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.18)


func _process(_delta: float) -> void:
	# Keep the sheet above the on-screen keyboard.
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var part := Web.keyboard() if Web.active() \
			else DisplayServer.virtual_keyboard_get_height() / maxf(1, get_window().size.y)
		var keyboard := part * size.y
		if not is_equal_approx(_centre.offset_bottom, -keyboard):
			_centre.offset_bottom = -keyboard
			_fit()


func available() -> Vector2:
	var safe := UI.safe_margins(self)
	return Vector2(minf(MAX_WIDTH, size.x - safe.x - safe.z - 32),
		size.y + _centre.offset_bottom - safe.y - safe.w - 48)


func _fit() -> void:
	var space := available()
	_panel.custom_minimum_size = Vector2(space.x, minf(space.y, 1300) if tall else 0.0)


## Back button, Escape and the X. Override to ask before closing.
func request_close() -> void:
	close()


func close() -> void:
	# A text field that disappears together with its sheet leaves the keyboard open.
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()
	closed.emit()
	queue_free()

class_name TextCard
extends Overlay
## Shows the text of an ornament that has just been taken.

var _text: Label
var _scroll: ScrollContainer


func _init(record: Dictionary) -> void:
	super()
	var picture := TextureRect.new()
	picture.texture = Ornament.texture_of(record.ornament)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size.y = 230
	body.add_child(picture)
	_text = UI.user_text(record.text)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", 33)
	_scroll = UI.scroll(_text)
	body.add_child(_scroll)
	body.add_child(UI.row([UI.button("CLOSE", close)], true))


func _ready() -> void:
	super()
	Sound.play("paper")
	_text.minimum_size_changed.connect(_fit)


func _fit() -> void:
	super()
	# As high as the text, but the button must stay on the screen.
	_scroll.custom_minimum_size.y = minf(_text.get_combined_minimum_size().y, available().y - 420)

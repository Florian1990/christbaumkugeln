class_name SettingsSheet
extends Overlay
## Language and volume: open to every player.


func _init() -> void:
	super("SETTINGS", true)
	var group := ButtonGroup.new()
	var languages := UI.column([UI.title("LANGUAGE", 30)], 2)
	for item: Array in [["", "LANGUAGE_SYSTEM"], ["de", "Deutsch"], ["en", "English"]]:
		var option := CheckBox.new()
		option.text = item[1]
		option.button_group = group
		option.button_pressed = Store.settings.language == item[0]
		option.pressed.connect(_set_language.bind(item[0]))
		languages.add_child(option)
	body.add_child(languages)
	body.add_child(_volume("MUSIC", "music"))
	body.add_child(_volume("SOUND", "sound"))
	if Updater.supported():
		body.add_child(UpdateSettings.new())
	if InstallSheet.possible():
		body.add_child(UI.row([UI.button("INSTALL", func() -> void:
			get_parent().add_child(InstallSheet.new()), "GreenButton")]))
	body.add_child(UI.label("Version " + Migrations.current_version(), true))
	closed.connect(Store.save)


func _set_language(language: String) -> void:
	Store.settings.language = language
	I18n.apply(language)


func _volume(caption: String, key: String) -> Control:
	var slider := HSlider.new()
	slider.max_value = 1
	slider.step = 0.05
	slider.value = Store.settings[key]
	slider.custom_minimum_size.y = 44
	slider.value_changed.connect(func(value: float) -> void:
		Store.settings[key] = value
		Sound.apply_volume())
	if key == "sound":
		slider.drag_ended.connect(func(_changed: bool) -> void: Sound.play("appear"))
	return UI.column([UI.title(caption, 30), slider], 6)

extends SceneTree
## Writes the licenses of Godot and the software inside it, which have to accompany the game:
## godot --headless --path . -s res://tools/godot_license.gd -- FILE

func _init() -> void:
	var text := "This game uses Godot Engine, available under the following license:\n\n%s\n\n" % Engine.get_license_text()
	text += "Godot contains software of others:\n"
	for component: Dictionary in Engine.get_copyright_info():
		text += "\n- %s\n" % component.name
		for part: Dictionary in component.parts:
			for holder: String in part.copyright:
				text += "    (c) %s\n" % holder
			text += "    License: %s\n" % part.license
	var licenses := Engine.get_license_info()
	for title: String in licenses:
		text += "\n\n%s\n%s\n\n%s\n" % [title, "-".repeat(title.length()), licenses[title]]
	var file := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	quit(0 if file and file.store_string(text) else 1)

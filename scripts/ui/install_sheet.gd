class_name InstallSheet
extends Overlay
## In the browser: how the game gets onto the home screen.


static func possible() -> bool:
	return Web.active() and Web.js().installable() != ""


func _init() -> void:
	super("INSTALL", true)
	var way: String = Web.js().installable()
	body.add_child(UI.label("INSTALL_WHY"))
	if way == "prompt":
		body.add_child(UI.row([UI.button("INSTALL", func() -> void:
			Web.js().install()
			close(), "GreenButton")], true))
	else:
		body.add_child(UI.label("INSTALL_IOS" if way == "ios" else "INSTALL_MENU"))
		body.add_child(UI.row([UI.button("OK", request_close)], true))

class_name Web
extends RefCounted
## The version for browsers and phones: the way to web/bridge.js. Nothing in here works
## elsewhere, so ask active() first.

static var _bridge: JavaScriptObject
static var _callbacks := {}  # name -> JavaScriptObject; the browser does not keep them alive


static func active() -> bool:
	return OS.has_feature("web")


static func js() -> JavaScriptObject:
	if _bridge == null:
		_bridge = JavaScriptBridge.get_interface("Christbaum")
	return _bridge


## Lets the browser call action. A new one of the same name replaces the last.
static func _callback(name: String, action: Callable) -> JavaScriptObject:
	_callbacks[name] = JavaScriptBridge.create_callback(func(args: Array) -> void: action.callv(args))
	return _callbacks[name]


# --- Files ---------------------------------------------------------------
# The browser only shows its dialogs right after a tap: no await before these.

## action gets the path of a copy that exists only during the call.
static func choose_file(action: Callable) -> void:
	js().chooseFile(_callback("choose", func(name: String, text: String) -> void:
		var path := _temporary(name)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file:
			file.store_string(text)
			file.close()
		action.call(path)
		DirAccess.remove_absolute(path)))


## write gets a path and returns whether it worked; done gets whether the player kept the file.
static func save_file(name: String, write: Callable, done: Callable) -> bool:
	var path := _temporary(name)
	var ok: bool = write.call(path)
	if ok:
		js().saveFile(name, FileAccess.get_file_as_string(path), _callback("save", done))
	DirAccess.remove_absolute(path)
	return ok


## In memory only, never next to the saved game.
static func _temporary(name: String) -> String:
	return "/tmp".path_join(name.get_file().validate_filename())


# --- Screen --------------------------------------------------------------

## Height of the on-screen keyboard as part of the window.
static func keyboard() -> float:
	return js().keyboard()


## Space for notches: left, top, right, bottom as part of the window.
static func insets() -> Vector4:
	var parts: PackedFloat64Array = str(js().insets()).split_floats(",")
	return Vector4(parts[0], parts[1], parts[2], parts[3])


# --- Events --------------------------------------------------------------

## The back button of Android. action may call js().leave() to leave the page.
static func on_back(action: Callable) -> void:
	js().onBack(_callback("back", action))


## action gets true when the page goes to the background.
static func on_hidden(action: Callable) -> void:
	js().onHidden(_callback("hidden", action))

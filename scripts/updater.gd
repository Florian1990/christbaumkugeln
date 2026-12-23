extends Node
## Autoload: finds new versions on GitHub, downloads the installer and starts it.
## Windows only: elsewhere the package manager does this (Flatpak).

enum Status { UNKNOWN, CHECKING, CURRENT, AVAILABLE, OFFLINE }

signal status_changed
signal progressed(part: float)
signal download_finished(ok: bool)

const API := "https://api.github.com"
const REPOSITORY := "Florian1990/christbaumkugeln"
const PATH := "user://updates.json"
const FOLDER := "user://updates/"

var status := Status.UNKNOWN
## {version, url, sha256, size} of the newest release, once status is AVAILABLE.
var release := {}
## Whether to look for a new version once a day.
var automatic := true

var api := API
var path := PATH
var _checked_on := ""
var _download: HTTPRequest


func _ready() -> void:
	# For trying out the whole way with a local server; never in released builds.
	if OS.is_debug_build() and OS.has_environment("CHRISTBAUM_UPDATE_API"):
		api = OS.get_environment("CHRISTBAUM_UPDATE_API")
	load_settings()
	_remove_downloads()


static func supported() -> bool:
	return OS.has_feature("windows")


func set_automatic(value: bool) -> void:
	automatic = value
	_save_settings()


func load_settings() -> void:
	var data: Variant = null
	if FileAccess.file_exists(path):
		data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		return
	automatic = data.get("automatic") != false
	if data.get("checked_on") is String:
		_checked_on = data.checked_on
	if data.has("token"):
		# Version 3.1.0 needed an access token. Nobody does any more, so forget it.
		_save_settings()


func _save_settings() -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"automatic": automatic, "checked_on": _checked_on}, "  "))


# --- Looking for a new version -------------------------------------------

## At most once a day. Returns true if a check was made.
func check_daily() -> bool:
	var today := Store.now().left(10)
	if not supported() or not automatic or _checked_on == today:
		return false
	await check()
	if status != Status.OFFLINE:
		_checked_on = today
		_save_settings()
	return true


func check() -> void:
	if status == Status.CHECKING:
		return
	_set_status(Status.CHECKING)
	var request := HTTPRequest.new()
	request.timeout = 20
	add_child(request)
	var code := 0
	var body := PackedByteArray()
	if request.request(api + "/repos/%s/releases/latest" % REPOSITORY, ["Accept: application/vnd.github+json",
			"X-GitHub-Api-Version: 2022-11-28", "User-Agent: Christbaumkugeln"]) == OK:
		var result: Array = await request.request_completed
		if result[0] == HTTPRequest.RESULT_SUCCESS:
			code = result[1]
			body = result[3]
	request.queue_free()
	release = read_release(JSON.parse_string(body.get_string_from_utf8())) if code == 200 else {}
	if code != 200 and code != 404:  # 404: nothing released yet
		_set_status(Status.OFFLINE)
	elif not release.is_empty() and SemVer.is_update(release.version, Migrations.current_version()):
		_set_status(Status.AVAILABLE)
	else:
		_set_status(Status.CURRENT)


## Picks what is needed from GitHub's description of a release; {} if there is no
## installer with a checksum.
static func read_release(data: Variant) -> Dictionary:
	if not data is Dictionary or not data.get("tag_name") is String or not data.get("assets") is Array:
		return {}
	var version: String = data.tag_name.trim_prefix("v")
	if SemVer.parse(version).is_empty():
		return {}
	for asset: Variant in data.assets:
		if asset is Dictionary and asset.get("name") is String and asset.name.ends_with(".msi") \
				and asset.get("browser_download_url") is String and asset.get("size") is float \
				and asset.get("digest") is String and asset.digest.begins_with("sha256:"):
			return {"version": version, "url": asset.browser_download_url, "size": int(asset.size),
				"sha256": asset.digest.trim_prefix("sha256:").to_lower()}
	return {}


func _set_status(value: Status) -> void:
	status = value
	status_changed.emit()


# --- Download and installation -------------------------------------------

## Downloads the installer; the answer comes as download_finished.
func download() -> void:
	_remove_downloads()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_download = HTTPRequest.new()
	_download.download_file = installer_path()
	add_child(_download)
	var ok := _download.request(release.url, ["User-Agent: Christbaumkugeln"]) == OK
	if ok:
		var result: Array = await _download.request_completed
		ok = result[0] == HTTPRequest.RESULT_SUCCESS and result[1] == 200
	if _download:
		_download.queue_free()
		_download = null
	ok = ok and FileAccess.get_sha256(installer_path()) == release.sha256
	if not ok:
		_remove_downloads()
	download_finished.emit(ok)


func cancel_download() -> void:
	if _download:
		_download.cancel_request()
		_download.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED, 0, PackedStringArray(), PackedByteArray())


func _process(_delta: float) -> void:
	if _download:
		progressed.emit(clampf(float(_download.get_downloaded_bytes()) / maxf(1, release.size), 0, 1))


func installer_path() -> String:
	return FOLDER + "Christbaumkugeln-%s.msi" % release.version


## Starts the installer, which opens the new version when it is done. The game has to
## quit right afterwards, because its files are replaced.
func install() -> bool:
	var file := ProjectSettings.globalize_path(installer_path()).replace("/", "\\")
	var msiexec := OS.get_environment("SystemRoot") + "\\System32\\msiexec.exe"
	# No PROPERTY=value here: Godot would put it in quotes, which msiexec does not understand.
	return OS.create_process(msiexec, ["/i", file, "/passive"]) > 0


func _remove_downloads() -> void:
	for file in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		DirAccess.remove_absolute(FOLDER + file)

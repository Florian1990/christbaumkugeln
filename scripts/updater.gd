extends Node
## Autoload: finds new versions in the (private) GitHub repository, downloads the installer
## and starts it. Windows only; the player enters an access token in the settings.
##
## The token is kept outside the saved game, encrypted for the Windows account, and is
## sent to the GitHub API only.

enum Status { NO_TOKEN, UNKNOWN, CHECKING, CURRENT, AVAILABLE, BAD_TOKEN, NO_ACCESS, OFFLINE }

signal status_changed
signal progressed(part: float)
signal download_finished(ok: bool)

const API := "https://api.github.com"
const REPOSITORY := "Florian1990/christbumkugeln"
const PATH := "user://updates.json"
const FOLDER := "user://updates/"

var status := Status.UNKNOWN
## {version, url, sha256, size} of the newest release, once status is AVAILABLE.
var release := {}

var api := API
var path := PATH
var _checked_on := ""
var _token := ""
var _download: HTTPRequest


func _ready() -> void:
	# For trying out the whole way with a local server; never in released builds.
	if OS.is_debug_build() and OS.has_environment("CHRISTBAUM_UPDATE_API"):
		api = OS.get_environment("CHRISTBAUM_UPDATE_API")
	load_settings()
	_remove_downloads()


static func supported() -> bool:
	return OS.has_feature("windows") and ClassDB.class_exists("UserSecret")


# --- Token ---------------------------------------------------------------

func has_token() -> bool:
	return not _token.is_empty()


## "" removes the token and with it all requests to the network.
func set_token(token: String) -> void:
	_token = token.strip_edges()
	_checked_on = ""
	release = {}
	_save_settings()
	_set_status(Status.UNKNOWN if has_token() else Status.NO_TOKEN)


func load_settings() -> void:
	var data: Variant = null
	if FileAccess.file_exists(path):
		data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		if data.get("token") is String and supported():
			_token = ClassDB.class_call_static("UserSecret", "unprotect", data.token)
		if data.get("checked_on") is String:
			_checked_on = data.checked_on
	status = Status.UNKNOWN if has_token() else Status.NO_TOKEN


func _save_settings() -> void:
	var data := {"checked_on": _checked_on}
	if has_token() and supported():
		data.token = ClassDB.class_call_static("UserSecret", "protect", _token)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "  "))


# --- Looking for a new version -------------------------------------------

## At most once a day. Returns true if a check was made.
func check_daily() -> bool:
	var today := Store.now().left(10)
	if not has_token() or _checked_on == today:
		return false
	await check()
	if status != Status.OFFLINE:
		_checked_on = today
		_save_settings()
	return true


func check() -> void:
	if not has_token() or status == Status.CHECKING:
		return
	_set_status(Status.CHECKING)
	var answer := await _ask(api + "/repos/%s/releases/latest" % REPOSITORY, "application/vnd.github+json")
	release = {}
	match answer.code:
		200:
			release = read_release(JSON.parse_string(answer.body.get_string_from_utf8()))
			var newer := not release.is_empty() and SemVer.is_update(release.version, Migrations.current_version())
			_set_status(Status.AVAILABLE if newer else Status.CURRENT)
		401:
			_set_status(Status.BAD_TOKEN)
		403, 404:
			# GitHub says "not found" for private repositories the token does not cover.
			_set_status(Status.NO_ACCESS)
		_:
			_set_status(Status.OFFLINE)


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
				and asset.get("url") is String and asset.get("size") is float \
				and asset.get("digest") is String and asset.digest.begins_with("sha256:"):
			return {"version": version, "url": asset.url, "size": int(asset.size),
				"sha256": asset.digest.trim_prefix("sha256:").to_lower()}
	return {}


func _set_status(value: Status) -> void:
	status = value
	status_changed.emit()


# --- Download and installation -------------------------------------------

## Downloads the installer; the answer comes as download_finished.
func download() -> void:
	# GitHub answers with the address of its file storage. The token must not go there,
	# so the redirect is followed by hand.
	var answer := {"code": 0}
	if release.url.begins_with(api + "/"):
		answer = await _ask(release.url, "application/octet-stream")
	if answer.code != 302 or not answer.location.begins_with(api.get_slice("//", 0) + "//"):
		download_finished.emit(false)
		return
	_remove_downloads()
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_download = HTTPRequest.new()
	_download.download_file = installer_path()
	add_child(_download)
	var ok := _download.request(answer.location, ["User-Agent: Christbaumkugeln"]) == OK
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


## Request with the token. Returns {code, body, location}; code 0 = no connection.
func _ask(url: String, accept: String) -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 20
	request.max_redirects = 0
	add_child(request)
	var answer := {"code": 0, "body": PackedByteArray(), "location": ""}
	if request.request(url, ["Authorization: Bearer " + _token, "Accept: " + accept,
			"X-GitHub-Api-Version: 2022-11-28", "User-Agent: Christbaumkugeln"]) == OK:
		var result: Array = await request.request_completed
		if result[0] == HTTPRequest.RESULT_SUCCESS or result[0] == HTTPRequest.RESULT_REDIRECT_LIMIT_REACHED:
			answer.code = result[1]
			answer.body = result[3]
			for header: String in result[2]:
				if header.to_lower().begins_with("location:"):
					answer.location = header.substr(9).strip_edges()
	request.queue_free()
	return answer

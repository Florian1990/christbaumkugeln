extends Node
## Tests the updater against tools/fake_github.py. Run with: tools/test_updater.sh

var _failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("  FAILED: ", what)


func check_with(mode: String) -> int:
	Updater.api = OS.get_environment("FAKE_GITHUB") + "/" + mode
	await Updater.check()
	return Updater.status


func download() -> bool:
	Updater.download.call_deferred()
	return await Updater.download_finished


func _ready() -> void:
	Updater.path = "user://test_updates.json"
	check(await check_with("empty") == Updater.Status.CURRENT, "nothing released yet")
	check(await check_with("limited") == Updater.Status.OFFLINE, "too many requests")
	check(await check_with("good") == Updater.Status.AVAILABLE and Updater.release.version == "99.0.0", "update found")
	check(await download(), "download")
	check(FileAccess.get_file_as_string(Updater.installer_path()) == "installer", "right content")

	check(await check_with("tampered") == Updater.Status.AVAILABLE, "update found")
	check(not await download() and not FileAccess.file_exists(Updater.installer_path()), "wrong checksum refused, file deleted")

	Updater.api = "http://127.0.0.1:9"
	await Updater.check()
	check(Updater.status == Updater.Status.OFFLINE, "offline")
	check(not Updater.supported() and not await Updater.check_daily(), "no request by itself except on Windows")

	FileAccess.open(Updater.path, FileAccess.WRITE).store_string('{"checked_on": "2026-12-01", "token": "old"}')
	Updater.load_settings()
	check(Updater.automatic and not FileAccess.get_file_as_string(Updater.path).contains("token"), "token of 3.1.0 forgotten")
	Updater.set_automatic(false)
	Updater.automatic = true
	Updater.load_settings()
	check(not Updater.automatic, "choice is kept")
	DirAccess.remove_absolute(Updater.path)

	for bad: Variant in [null, [], {}, {"tag_name": "x", "assets": []}, {"tag_name": "v2.0.0", "assets": [1, {"name": "a.msi"}]},
			{"tag_name": "v2.0.0", "assets": [{"name": "a.msi", "browser_download_url": "u", "size": 1.0}]}]:
		check(Updater.read_release(bad).is_empty(), "useless release: %s" % [bad])
	Updater._remove_downloads()
	print("Updater test finished, %d failed" % _failed)
	get_tree().quit(1 if _failed else 0)

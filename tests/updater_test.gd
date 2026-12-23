extends Node
## Tests the updater against tools/fake_github.py. Run with: tools/test_updater.sh

var _failed := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("  FAILED: ", what)


func check_with(token: String) -> int:
	Updater.set_token(token)
	await Updater.check()
	return Updater.status


func download() -> bool:
	Updater.download.call_deferred()
	return await Updater.download_finished


func _ready() -> void:
	var server := OS.get_environment("FAKE_GITHUB")
	Updater.path = "user://test_updates.json"
	Updater.api = server
	check(await check_with("wrong") == Updater.Status.BAD_TOKEN, "invalid token")
	check(await check_with("blind") == Updater.Status.NO_ACCESS, "token without access")
	check(await check_with("good") == Updater.Status.AVAILABLE and Updater.release.version == "99.0.0", "update found")
	check(await download(), "download")
	check(FileAccess.get_file_as_string(Updater.installer_path()) == "installer", "right content")

	check(await check_with("tampered") == Updater.Status.AVAILABLE, "update found")
	check(not await download() and not FileAccess.file_exists(Updater.installer_path()), "wrong checksum refused, file deleted")

	await check_with("good")
	Updater.release.url = "https://example.com/file"
	check(not await download(), "token is never sent to another address")

	Updater.set_token("good")
	check(await Updater.check_daily() and not await Updater.check_daily(), "once a day")
	Updater.set_token("")
	check(not await Updater.check_daily() and Updater.status == Updater.Status.NO_TOKEN, "no request without token")
	Updater.api = "http://127.0.0.1:9"
	check(await check_with("good") == Updater.Status.OFFLINE, "offline")
	check(await Updater.check_daily() and await Updater.check_daily(), "offline: tries again")
	check(not FileAccess.get_file_as_string(Updater.path).contains("good"), "token never in clear text on the disk")

	for bad: Variant in [null, [], {}, {"tag_name": "x", "assets": []}, {"tag_name": "v2.0.0", "assets": [1, {"name": "a.msi"}]},
			{"tag_name": "v2.0.0", "assets": [{"name": "a.msi", "url": "u", "size": 1.0}]}]:
		check(Updater.read_release(bad).is_empty(), "useless release: %s" % [bad])
	DirAccess.remove_absolute(Updater.path)
	Updater._remove_downloads()
	print("Updater test finished, %d failed" % _failed)
	get_tree().quit(1 if _failed else 0)

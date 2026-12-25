extends Node
## Autoload: music and sound effects.

var _streams := {}
var _music := AudioStreamPlayer.new()
var _effects := AudioStreamPlayer.new()


func _ready() -> void:
	for player: AudioStreamPlayer in [_music, _effects]:
		add_child(player)
	for effect: String in ["pick", "appear", "click", "paper"]:
		_streams[effect] = load("res://assets/audio/%s.ogg" % effect)
	var melody: AudioStreamOggVorbis = load("res://assets/audio/music.ogg")
	melody.loop = true
	_music.stream = melody
	var poly := AudioStreamPolyphonic.new()
	poly.polyphony = 8
	_effects.stream = poly
	_effects.play()
	apply_volume()
	if Web.active():
		Web.on_hidden(func(hidden: bool) -> void: _music.stream_paused = hidden)


func apply_volume() -> void:
	var music: float = Store.settings.music
	_music.volume_db = linear_to_db(maxf(music * 0.6, 0.0001))
	_effects.volume_db = linear_to_db(maxf(Store.settings.sound, 0.0001))
	if music > 0 and not _music.playing:
		_music.play()
	elif music <= 0:
		_music.stop()


func play(effect: String) -> void:
	if Store.settings.sound > 0:
		var playback: AudioStreamPlaybackPolyphonic = _effects.get_stream_playback()
		playback.play_stream(_streams[effect])


func _notification(what: int) -> void:
	# On phones the music must not go on in the background.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_music.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_music.stream_paused = false

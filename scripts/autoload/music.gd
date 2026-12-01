extends Node

const PEACEFUL := preload("res://assets/audio/music/project_tqg_peaceful.mp3")
const FIRE := preload("res://assets/audio/music/project_tqg.mp3")
const SILENCE_DB := -60.0
const PEACEFUL_DB := -9.0
const FIRE_DB := -7.5
const FADE_TIME := 0.9

var _peaceful := AudioStreamPlayer.new()
var _fire := AudioStreamPlayer.new()
var _current: AudioStreamPlayer
var _fade: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_set_up(_peaceful, PEACEFUL)
	_set_up(_fire, FIRE)

func set_burned_route(burned: bool) -> void:
	var next := _fire if burned else _peaceful
	if _current == next:
		return
	var previous := _current
	_current = next
	if _fade:
		_fade.kill()
	if not next.playing:
		next.volume_db = SILENCE_DB
		next.play()
	_fade = create_tween().set_parallel()
	var fade_in := _fade.tween_property(next, "volume_db", FIRE_DB if burned else PEACEFUL_DB, FADE_TIME)
	fade_in.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if previous:
		var fade_out := _fade.tween_property(previous, "volume_db", SILENCE_DB, FADE_TIME)
		fade_out.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_fade.chain().tween_callback(previous.stop)

func _set_up(player: AudioStreamPlayer, stream: AudioStreamMP3) -> void:
	stream.loop = true
	player.bus = Settings.MUSIC_BUS
	player.stream = stream
	add_child(player)

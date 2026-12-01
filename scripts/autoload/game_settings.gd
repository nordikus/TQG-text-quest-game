extends Node

const SETTINGS_PATH := "user://settings.cfg"
const SOUNDS_BUS := &"Sounds"
const MUSIC_BUS := &"Music"
const AUDIO_KEYS := {SOUNDS_BUS: "sounds", MUSIC_BUS: "music"}

var _config := ConfigFile.new()
var _save_timer := Timer.new()
var _dirty := false

func _ready() -> void:
	if _config.load(SETTINGS_PATH) != OK:
		_config.clear()
	if _config.has_section_key("display", "fullscreen"):
		var fullscreen: Variant = _config.get_value("display", "fullscreen")
		if fullscreen is bool:
			_apply_fullscreen(fullscreen)
	for bus: StringName in AUDIO_KEYS:
		_apply_volume(bus, volume_percent(bus))
	_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.25
	_save_timer.timeout.connect(_save)
	add_child(_save_timer)

func _exit_tree() -> void:
	_save()

func language() -> String:
	return "ru" if _config.get_value("display", "language", "en") == "ru" else "en"

func set_language(locale: String) -> void:
	var selected := "ru" if locale == "ru" else "en"
	TranslationServer.set_locale(selected)
	_config.set_value("display", "language", selected)
	_queue_save()

func is_fullscreen() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]

func set_fullscreen(enabled: bool) -> void:
	_apply_fullscreen(enabled)
	_config.set_value("display", "fullscreen", enabled)
	_queue_save()

func _apply_fullscreen(enabled: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if enabled else Window.MODE_WINDOWED

func volume_percent(bus: StringName) -> int:
	var value: Variant = _config.get_value("audio", AUDIO_KEYS[bus], 100)
	if (value is int or value is float) and is_finite(float(value)):
		return roundi(clampf(float(value), 0.0, 100.0))
	return 100

func set_volume_percent(bus: StringName, percent: int) -> void:
	percent = clampi(percent, 0, 100)
	_apply_volume(bus, percent)
	_config.set_value("audio", AUDIO_KEYS[bus], percent)
	_queue_save()

func _apply_volume(bus: StringName, percent: int) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_error("Missing settings audio bus: %s" % bus)
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxi(1, percent) / 100.0))
	AudioServer.set_bus_mute(index, percent == 0)

func _queue_save() -> void:
	_dirty = true
	_save_timer.start()

func _save() -> void:
	if not _dirty:
		return
	if _config.save(SETTINGS_PATH) == OK:
		_dirty = false
	else:
		push_warning("Could not save game settings.")

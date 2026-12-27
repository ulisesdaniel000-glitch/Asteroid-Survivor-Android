extends Node

## Centralized graphics settings with local persistence.
signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_PROFILE := "High"

const DEFAULTS := {
	"background_stars": 110,
	"detailed_asteroids": true,
	"nebula_glow": true,
	"fps_limit": 60
}

const PROFILES := {
	"Low": {
		"background_stars": 35,
		"detailed_asteroids": false,
		"nebula_glow": false,
		"fps_limit": 30
	},
	"Medium": {
		"background_stars": 65,
		"detailed_asteroids": true,
		"nebula_glow": false,
		"fps_limit": 60
	},
	"High": {
		"background_stars": 110,
		"detailed_asteroids": true,
		"nebula_glow": true,
		"fps_limit": 60
	},
	"Ultra": {
		"background_stars": 160,
		"detailed_asteroids": true,
		"nebula_glow": true,
		"fps_limit": 60
	}
}

var current_profile := DEFAULT_PROFILE
var settings: Dictionary = DEFAULTS.duplicate(true)

func _ready() -> void:
	load_settings()

func get_setting(key: String, fallback: Variant = null) -> Variant:
	return settings.get(key, fallback)

func set_profile(profile_name: String) -> void:
	if not PROFILES.has(profile_name):
		return
	current_profile = profile_name
	settings = PROFILES[profile_name].duplicate(true)
	_apply_runtime_settings()
	save_settings()
	settings_changed.emit()

func set_setting(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	settings[key] = value
	current_profile = "Custom"
	_apply_runtime_settings()
	save_settings()
	settings_changed.emit()

func load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error == OK:
		var saved_profile: String = str(config.get_value("graphics", "profile", DEFAULT_PROFILE))
		current_profile = saved_profile if saved_profile == "Custom" or PROFILES.has(saved_profile) else DEFAULT_PROFILE
		var loaded := DEFAULTS.duplicate(true)
		for key in DEFAULTS.keys():
			loaded[key] = config.get_value("graphics", key, DEFAULTS[key])
		settings = loaded
	else:
		current_profile = DEFAULT_PROFILE
		settings = PROFILES[DEFAULT_PROFILE].duplicate(true)
	_apply_runtime_settings()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "profile", current_profile)
	for key in settings.keys():
		config.set_value("graphics", key, settings[key])
	config.save(SETTINGS_PATH)

func _apply_runtime_settings() -> void:
	Engine.max_fps = int(settings.get("fps_limit", 60))

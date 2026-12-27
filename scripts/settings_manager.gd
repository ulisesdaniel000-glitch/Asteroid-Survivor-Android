extends Node

## Centralized graphics settings with local persistence.
signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const DEFAULT_PROFILE := "High"

const DEFAULTS := {
	"background_stars": 110,
	"detailed_asteroids": true,
	"nebula_glow": true,
	"explosion_effects": true,
	"fps_limit": 60
}

const PROFILES := {
	"Low": {
		"background_stars": 35,
		"detailed_asteroids": false,
		"nebula_glow": false,
		"explosion_effects": false,
		"fps_limit": 30
	},
	"Medium": {
		"background_stars": 65,
		"detailed_asteroids": true,
		"nebula_glow": false,
		"explosion_effects": true,
		"fps_limit": 60
	},
	"High": {
		"background_stars": 110,
		"detailed_asteroids": true,
		"nebula_glow": true,
		"explosion_effects": true,
		"fps_limit": 60
	},
	"Ultra": {
		"background_stars": 160,
		"detailed_asteroids": true,
		"nebula_glow": true,
		"explosion_effects": true,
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

func set_custom_profile() -> void:
	# Keep the current values and only mark them as user-customized.
	current_profile = "Custom"
	_apply_runtime_settings()
	save_settings()
	settings_changed.emit()

func set_setting(key: String, value: Variant) -> void:
	if not DEFAULTS.has(key):
		return
	var safe_value: Variant = _sanitize_setting(key, value)
	if settings.get(key) == safe_value:
		return
	settings[key] = safe_value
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
			loaded[key] = _sanitize_setting(key, config.get_value("graphics", key, DEFAULTS[key]))
		settings = loaded
	else:
		current_profile = DEFAULT_PROFILE
		settings = PROFILES[DEFAULT_PROFILE].duplicate(true)
	_apply_runtime_settings()

func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "profile", current_profile)
	for key in DEFAULTS.keys():
		config.set_value("graphics", key, _sanitize_setting(key, settings.get(key, DEFAULTS[key])))
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save graphics settings. Error code: %s" % error)

func _sanitize_setting(key: String, value: Variant) -> Variant:
	match key:
		"background_stars":
			if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
				return clampi(int(value), 20, 180)
			return DEFAULTS[key]
		"detailed_asteroids", "nebula_glow", "explosion_effects":
			return value if typeof(value) == TYPE_BOOL else DEFAULTS[key]
		"fps_limit":
			if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
				var requested_fps := int(value)
				return 30 if requested_fps <= 30 else 60
			return DEFAULTS[key]
	return DEFAULTS.get(key, value)

func _apply_runtime_settings() -> void:
	Engine.max_fps = int(_sanitize_setting("fps_limit", settings.get("fps_limit", 60)))

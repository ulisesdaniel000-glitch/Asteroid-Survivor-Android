extends SceneTree

## Headless smoke test for project loading, scene wiring and settings safety.

func _initialize() -> void:
	call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if not _expect(packed_scene != null, "Main scene must load."):
		quit(1)
		return

	var game_root := packed_scene.instantiate()
	get_root().add_child(game_root)
	await process_frame

	if not _expect(game_root.has_method("_reset_game"), "Main scene must expose the game controller."):
		quit(1)
		return
	if not _expect(game_root.get_node_or_null("SettingsMenu") != null, "Settings menu node must exist."):
		quit(1)
		return
	if not _expect(SettingsManager != null, "SettingsManager autoload must exist."):
		quit(1)
		return

	var original_profile: String = SettingsManager.current_profile
	var original_settings: Dictionary = SettingsManager.settings.duplicate(true)

	SettingsManager.set_profile("Low")
	if not _expect(int(SettingsManager.get_setting("background_stars")) == 35, "Low profile must set 35 stars."):
		_restore_settings(original_profile, original_settings)
		quit(1)
		return

	SettingsManager.set_setting("background_stars", 999)
	if not _expect(int(SettingsManager.get_setting("background_stars")) == 180, "Star count must clamp to 180."):
		_restore_settings(original_profile, original_settings)
		quit(1)
		return

	SettingsManager.set_setting("fps_limit", 10)
	if not _expect(int(SettingsManager.get_setting("fps_limit")) == 30, "FPS limit must normalize to 30."):
		_restore_settings(original_profile, original_settings)
		quit(1)
		return

	SettingsManager.set_setting("nebula_glow", "invalid")
	if not _expect(typeof(SettingsManager.get_setting("nebula_glow")) == TYPE_BOOL, "Boolean settings must reject invalid types."):
		_restore_settings(original_profile, original_settings)
		quit(1)
		return

	_restore_settings(original_profile, original_settings)
	game_root.queue_free()
	await process_frame
	print("ASTEROID_SURVIVOR_SMOKE_TEST: PASS")
	quit(0)

func _restore_settings(profile: String, values: Dictionary) -> void:
	SettingsManager.current_profile = profile
	SettingsManager.settings = values.duplicate(true)
	SettingsManager._apply_runtime_settings()
	SettingsManager.save_settings()
	SettingsManager.settings_changed.emit()

func _expect(condition: bool, message: String) -> bool:
	if not condition:
		push_error("SMOKE TEST FAILED: " + message)
		return false
	return true

extends Node

## Headless smoke test for project loading, scene wiring and settings safety.

func _ready() -> void:
	call_deferred("_run_smoke_test")

func _run_smoke_test() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if not _expect(packed_scene != null, "Main scene must load."):
		get_tree().quit(1)
		return

	var game_root := packed_scene.instantiate()
	get_tree().root.add_child(game_root)
	await get_tree().process_frame

	if not _expect(not game_root.game_started, "Game must open on the title screen."):
		get_tree().quit(1)
		return
	var start_touch := InputEventScreenTouch.new()
	start_touch.pressed = true
	start_touch.position = Vector2(640, 360)
	game_root._unhandled_input(start_touch)
	if not _expect(game_root.game_started, "Touch input must start the game from the title screen."):
		get_tree().quit(1)
		return
	var escape_key := InputEventKey.new()
	escape_key.pressed = true
	escape_key.keycode = KEY_ESCAPE
	game_root._unhandled_input(escape_key)
	if not _expect(game_root.settings_menu_open, "Escape must open the settings menu."):
		get_tree().quit(1)
		return
	game_root._unhandled_input(escape_key)
	if not _expect(not game_root.settings_menu_open, "Escape must close the settings menu."):
		get_tree().quit(1)
		return
	if not _expect(game_root.has_method("_reset_game"), "Main scene must expose the game controller."):
		get_tree().quit(1)
		return
	if not _expect(game_root.get_node_or_null("SettingsMenu") != null, "Settings menu node must exist."):
		get_tree().quit(1)
		return
	if not _expect(SettingsManager != null, "SettingsManager autoload must exist."):
		get_tree().quit(1)
		return

	var player_texture := load("res://assets/sprites/player_ship.svg") as Texture2D
	var asteroid_texture := load("res://assets/sprites/asteroid_01.svg") as Texture2D
	var asteroid_texture_2 := load("res://assets/sprites/asteroid_02.svg") as Texture2D
	var asteroid_texture_3 := load("res://assets/sprites/asteroid_03.svg") as Texture2D
	var projectile_texture := load("res://assets/sprites/projectile_blue.svg") as Texture2D
	var explosion_texture := load("res://assets/sprites/explosion_strip.svg") as Texture2D
	if not _expect(player_texture != null and player_texture.get_width() == 64 and player_texture.get_height() == 64, "Player sprite must import at 64×64."):
		get_tree().quit(1)
		return
	if not _expect(asteroid_texture != null and asteroid_texture.get_width() == 64, "Asteroid sprite 1 must import at 64 pixels wide."):
		get_tree().quit(1)
		return
	if not _expect(asteroid_texture_2 != null and asteroid_texture_2.get_width() == 64, "Asteroid sprite 2 must import at 64 pixels wide."):
		get_tree().quit(1)
		return
	if not _expect(asteroid_texture_3 != null and asteroid_texture_3.get_width() == 64, "Asteroid sprite 3 must import at 64 pixels wide."):
		get_tree().quit(1)
		return
	if not _expect(game_root.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Pixel-art textures must use nearest-neighbor filtering."):
		get_tree().quit(1)
		return
	if not _expect(projectile_texture != null and projectile_texture.get_width() == 12, "Projectile sprite must import at 12 pixels wide."):
		get_tree().quit(1)
		return
	if not _expect(explosion_texture != null and explosion_texture.get_width() == 128 and explosion_texture.get_height() == 32, "Explosion strip must import at 128×32."):
		get_tree().quit(1)
		return

	game_root._spawn_asteroid()
	if not _expect(game_root.asteroids.size() == 1 and game_root.asteroids[0].texture is Texture2D, "Asteroid spawner must assign a sprite texture."):
		get_tree().quit(1)
		return
	game_root._spawn_explosion(Vector2(100, 100))
	if not _expect(game_root.explosions.size() == 1, "Explosion effect must be created."):
		get_tree().quit(1)
		return
	game_root._update_explosions(1.0)
	if not _expect(game_root.explosions.is_empty(), "Expired explosion effects must be removed."):
		get_tree().quit(1)
		return
	game_root._reset_game()

	var original_best_score: int = game_root.best_score
	game_root.best_score = 0
	game_root.score = 123
	game_root._record_best_score(false)
	if not _expect(game_root.best_score == 123, "New best score must be recorded in memory."):
		get_tree().quit(1)
		return
	game_root._reset_game()
	if not _expect(game_root.best_score == 123, "Best score must survive a gameplay reset."):
		get_tree().quit(1)
		return
	game_root.best_score = original_best_score

	var original_profile: String = SettingsManager.current_profile
	var original_settings: Dictionary = SettingsManager.settings.duplicate(true)

	SettingsManager.set_profile("Low")
	if not _expect(int(SettingsManager.get_setting("background_stars")) == 35, "Low profile must set 35 stars."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	if not _expect(not bool(SettingsManager.get_setting("explosion_effects")), "Low profile must disable animated explosions."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	var low_profile_stars := int(SettingsManager.get_setting("background_stars"))
	SettingsManager.set_custom_profile()
	if not _expect(SettingsManager.current_profile == "Custom", "Custom profile must be selectable."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return
	if not _expect(int(SettingsManager.get_setting("background_stars")) == low_profile_stars, "Selecting Custom must preserve the current graphics values."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	SettingsManager.set_setting("background_stars", 999)
	if not _expect(int(SettingsManager.get_setting("background_stars")) == 180, "Star count must clamp to 180."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	SettingsManager.set_setting("fps_limit", 10)
	if not _expect(int(SettingsManager.get_setting("fps_limit")) == 30, "FPS limit must normalize to 30."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	SettingsManager.set_setting("nebula_glow", "invalid")
	if not _expect(typeof(SettingsManager.get_setting("nebula_glow")) == TYPE_BOOL, "Boolean settings must reject invalid types."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	_restore_settings(original_profile, original_settings)
	game_root.queue_free()
	await get_tree().process_frame
	print("ASTEROID_SURVIVOR_SMOKE_TEST: PASS")
	get_tree().quit(0)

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

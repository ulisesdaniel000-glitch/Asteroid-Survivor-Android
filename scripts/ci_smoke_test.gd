extends Node

## Regression tests for the asteroid-led gameplay foundation and settings.

func _ready() -> void:
	var watchdog := get_tree().create_timer(60.0)
	watchdog.timeout.connect(_on_watchdog_timeout)
	call_deferred("_run_smoke_test")

func _on_watchdog_timeout() -> void:
	push_error("SMOKE TEST TIMEOUT: test did not finish within 60 seconds.")
	get_tree().quit(1)

func _run_smoke_test() -> void:
	print("SMOKE: loading main scene")
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	if not _expect(packed_scene != null, "Main scene must load."):
		get_tree().quit(1)
		return

	var game_root := packed_scene.instantiate()
	game_root.process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().root.add_child(game_root)
	await get_tree().process_frame
	print("SMOKE: main scene ready")

	if not _expect(not game_root.game_started, "Game must open on the title screen."):
		get_tree().quit(1)
		return
	if not _expect(game_root.get_node_or_null("SettingsMenu") != null, "Settings menu node must exist."):
		get_tree().quit(1)
		return
	var hud_canvas := game_root.get_node_or_null("GameHUD") as CanvasLayer
	var hud_control := game_root.get_node_or_null("GameHUD/ScreenUI") as Control
	if not _expect(hud_canvas != null and hud_control != null, "HUD must be a Control inside its own CanvasLayer."):
		get_tree().quit(1)
		return
	if not _expect(hud_canvas.layer == 1, "HUD CanvasLayer must be independent from the world canvas."):
		get_tree().quit(1)
		return
	var settings_canvas := game_root.get_node("SettingsMenu") as CanvasLayer
	if not _expect(settings_canvas.layer > hud_canvas.layer, "Settings menu must render above the HUD."):
		get_tree().quit(1)
		return
	if not _expect(hud_control.menu_panel != null and hud_control.new_expedition_button != null and hud_control.settings_button != null, "Main menu must expose dedicated New Expedition and Settings buttons."):
		get_tree().quit(1)
		return
	if not _expect(hud_control.menu_panel.visible, "Main menu panel must be visible before an expedition starts."):
		get_tree().quit(1)
		return
	var emblem := hud_control.menu_panel.find_child("AsteroidEmblem", true, false) as TextureRect
	if not _expect(emblem != null and emblem.texture != null, "The original vector emblem must load in the main menu."):
		get_tree().quit(1)
		return
	if not _expect(game_root.camera is Camera2D, "World camera must be present."):
		get_tree().quit(1)
		return
	if not _expect(game_root.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "Pixel-art filtering must remain nearest-neighbor."):
		get_tree().quit(1)
		return

	var start_touch := InputEventScreenTouch.new()
	start_touch.pressed = true
	start_touch.position = Vector2(640, 360)
	hud_control.call("_handle_screen_touch", start_touch)
	if not _expect(not game_root.game_started, "Tapping the decorative menu background must not start an expedition."):
		get_tree().quit(1)
		return
	hud_control.new_expedition_button.pressed.emit()
	if not _expect(game_root.game_started, "The dedicated New Expedition button must start an expedition."):
		get_tree().quit(1)
		return
	if not _expect(not hud_control.menu_panel.visible, "The main menu must hide after starting an expedition."):
		get_tree().quit(1)
		return
	if not _expect(game_root.fragments.size() >= 14, "Starting an expedition must populate nearby matter."):
		get_tree().quit(1)
		return
	if not _expect(hud_control.pause_button.visible, "The in-run pause control must appear after starting."):
		get_tree().quit(1)
		return
	hud_control.pause_button.pressed.emit()
	if not _expect(game_root.settings_menu_open, "The pause control must open the settings/pause overlay."):
		get_tree().quit(1)
		return
	game_root.get_node("SettingsMenu").call("_close_menu")
	if not _expect(not game_root.settings_menu_open, "Closing the pause overlay must resume the expedition."):
		get_tree().quit(1)
		return
	if not _expect(is_equal_approx(game_root.player_mass, 1.0), "Player must start at base mass."):
		get_tree().quit(1)
		return

	print("SMOKE: title and input checks passed")
	var hud_position_before: Vector2 = hud_control.global_position
	game_root.camera.global_position += Vector2(900.0, -600.0)
	await get_tree().process_frame
	if not _expect(hud_control.global_position.is_equal_approx(hud_position_before), "HUD screen position must not change when the world camera moves."):
		get_tree().quit(1)
		return

	var joystick_press := InputEventScreenTouch.new()
	joystick_press.pressed = true
	joystick_press.index = 11
	joystick_press.position = Vector2(100.0, 600.0)
	hud_control.call("_handle_screen_touch", joystick_press)
	hud_control.call("_update_joystick", joystick_press.position + Vector2(40.0, 0.0))
	if not _expect(game_root.joystick_direction.x > 0.0, "Dragging the joystick finger must produce a movement vector."):
		get_tree().quit(1)
		return
	var brake_press := InputEventScreenTouch.new()
	brake_press.pressed = true
	brake_press.index = 22
	brake_press.position = Vector2(1180.0, 600.0)
	hud_control.call("_handle_screen_touch", brake_press)
	var joystick_release := InputEventScreenTouch.new()
	joystick_release.pressed = false
	joystick_release.index = 11
	joystick_release.position = joystick_press.position
	hud_control.call("_handle_screen_touch", joystick_release)
	if not _expect(game_root.brake_active and game_root.joystick_direction == Vector2.ZERO, "Releasing the joystick finger must not cancel the independent brake finger."):
		get_tree().quit(1)
		return
	var brake_release := InputEventScreenTouch.new()
	brake_release.pressed = false
	brake_release.index = 22
	brake_release.position = brake_press.position
	hud_control.call("_handle_screen_touch", brake_release)
	if not _expect(not game_root.brake_active, "Brake must deactivate only when its own touch is released."):
		get_tree().quit(1)
		return

	var original_position: Vector2 = game_root.player_position
	game_root.joystick_direction = Vector2.RIGHT
	game_root._update_player_movement(0.5)
	if not _expect(game_root.player_velocity.x > 0.0 and game_root.player_position.x > original_position.x, "Inertial movement must accelerate the asteroid."):
		get_tree().quit(1)
		return
	if not _expect(game_root.player_velocity.length() <= game_root.BASE_MAX_SPEED + 0.01, "Player speed must respect the configured cap."):
		get_tree().quit(1)
		return

	var original_mass: float = game_root.player_mass
	game_root._spawn_fragment(game_root.player_position + Vector2(5.0, 0.0), 7.0, 0.2, "silicate")
	var fragment_index := game_root.fragments.size() - 1
	if not _expect(game_root._can_absorb_fragment(7.0), "Clearly smaller fragments must be absorbable."):
		get_tree().quit(1)
		return
	if not _expect(not game_root._can_absorb_fragment(30.0), "Larger bodies must not be absorbed by a small asteroid."):
		get_tree().quit(1)
		return
	game_root._absorb_fragment(fragment_index)
	if not _expect(game_root.player_mass > original_mass and game_root.collected_count == 1, "Absorption must increase mass and collection count."):
		get_tree().quit(1)
		return
	if not _expect(game_root.player_radius > 20.0, "Absorption must increase the player's physical radius."):
		get_tree().quit(1)
		return

	game_root._complete_objective()
	if not _expect(game_root.awaiting_upgrade and hud_control.upgrade_panel.visible, "Completing an objective must pause the expedition and open the upgrade selection."):
		get_tree().quit(1)
		return
	if not _expect(hud_control.upgrade_buttons_container.get_child_count() == 3, "An objective reward must present three upgrade choices."):
		get_tree().quit(1)
		return
	hud_control.upgrade_selected.emit("magnet")
	if not _expect(not game_root.awaiting_upgrade and game_root.magnet_strength > 0.0, "Selecting the magnetic core must resume play and activate fragment attraction."):
		get_tree().quit(1)
		return
	if not _expect(game_root.objective_type == "survive" and game_root.objective_target >= 45.0, "The next expedition objective must rotate to a survival challenge."):
		get_tree().quit(1)
		return

	var integrity_before: float = game_root.player_integrity
	game_root._apply_collision_damage({"position": game_root.player_position + Vector2(40.0, 0.0), "radius": 35.0})
	if not _expect(game_root.player_integrity < integrity_before, "A larger collision must damage structural integrity."):
		get_tree().quit(1)
		return
	if not _expect(game_root.damage_timer > 0.0, "Collision damage must start a cooldown."):
		get_tree().quit(1)
		return

	game_root._reset_game(false)
	if not _expect(is_equal_approx(game_root.player_mass, 1.0) and is_equal_approx(game_root.player_integrity, 100.0), "Restart must restore initial mass and integrity."):
		get_tree().quit(1)
		return
	if not _expect(game_root.fragments.is_empty(), "Title/reset state must clear the previous expedition entities."):
		get_tree().quit(1)
		return

	var original_best_score: int = game_root.best_score
	game_root.best_score = 0
	game_root.score = 123
	game_root._record_best_score(false)
	if not _expect(game_root.best_score == 123, "Growth record must update in memory."):
		get_tree().quit(1)
		return
	game_root._reset_game(false)
	if not _expect(game_root.best_score == 123, "Best growth record must survive gameplay reset."):
		get_tree().quit(1)
		return
	game_root.best_score = original_best_score

	game_root._reset_game(false)
	var previous_protoplanets: int = game_root.total_protoplanets
	game_root.player_mass = 29.9
	game_root._refresh_player_shape()
	game_root._spawn_fragment(Vector2(5.0, 0.0), 5.0, 0.2, "crystal")
	game_root._absorb_fragment(game_root.fragments.size() - 1)
	if not _expect(game_root.game_over and game_root.expedition_victory, "Reaching protoplanet mass must complete the expedition successfully."):
		get_tree().quit(1)
		return
	game_root._finish_expedition()
	game_root._sync_hud()
	if not _expect(game_root.total_protoplanets == previous_protoplanets + 1 and hud_control.expedition_victory, "A successful protoplanet run must persist a lifetime milestone and show the victory screen."):
		get_tree().quit(1)
		return

	print("SMOKE: movement, absorption, upgrades, victory and damage checks passed")
	var original_profile: String = SettingsManager.current_profile
	var original_settings: Dictionary = SettingsManager.settings.duplicate(true)
	SettingsManager.set_profile("Low")
	if not _expect(int(SettingsManager.get_setting("background_stars")) == 35, "Low profile must set 35 stars."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return
	if not _expect(not bool(SettingsManager.get_setting("explosion_effects")), "Low profile must disable optional effects."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return

	var low_profile_stars := int(SettingsManager.get_setting("background_stars"))
	SettingsManager.set_custom_profile()
	if not _expect(SettingsManager.current_profile == "Custom", "Custom profile must be selectable."):
		_restore_settings(original_profile, original_settings)
		get_tree().quit(1)
		return
	if not _expect(int(SettingsManager.get_setting("background_stars")) == low_profile_stars, "Selecting Custom must preserve current values."):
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
	print("SMOKE: settings checks passed")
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

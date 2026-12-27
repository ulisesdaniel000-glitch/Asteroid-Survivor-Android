extends Node2D

## Sprite-backed first playable foundation for Asteroid Survivor.
## Designed around a landscape 1280x720 canvas and mobile-friendly input.

const WORLD_SIZE := Vector2(1280.0, 720.0)
const PLAYER_SPEED := 430.0
const SHOT_INTERVAL := 0.34
const PLAYER_HIT_INVULNERABILITY := 1.0
const EXPLOSION_DURATION := 0.36
const MAX_ACTIVE_EXPLOSIONS := 12
const PLAYER_TEXTURE: Texture2D = preload("res://assets/sprites/player_ship.svg")
const ASTEROID_TEXTURES: Array[Texture2D] = [
	preload("res://assets/sprites/asteroid_01.svg"),
	preload("res://assets/sprites/asteroid_02.svg"),
	preload("res://assets/sprites/asteroid_03.svg")
]
const PROJECTILE_TEXTURE: Texture2D = preload("res://assets/sprites/projectile_blue.svg")
const EXPLOSION_TEXTURE: Texture2D = preload("res://assets/sprites/explosion_strip.svg")
const ASTEROID_MIN_SPEED := 75.0
const ASTEROID_MAX_SPEED := 155.0

var player_position := Vector2(640.0, 570.0)
var target_position := Vector2(640.0, 570.0)
var asteroids: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var explosions: Array[Dictionary] = []
var stars: Array[Vector3] = []
var score := 0
var best_score := 0
var lives := 3
var elapsed := 0.0
var shot_timer := 0.0
var spawn_timer := 0.0
var invulnerability_timer := 0.0
var game_over := false
var game_started := false
var touch_active := false
var settings_menu_open := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_viewport().size_changed.connect(_on_viewport_resized)
	get_node("SettingsMenu").menu_visibility_changed.connect(_on_settings_menu_visibility_changed)
	SettingsManager.settings_changed.connect(_on_graphics_settings_changed)
	_sync_graphics_settings()
	_load_best_score()
	_reset_game(false)

func _reset_game(start_immediately: bool = true) -> void:
	game_started = start_immediately
	player_position = Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y * 0.78)
	target_position = player_position
	asteroids.clear()
	shots.clear()
	explosions.clear()
	score = 0
	lives = 3
	elapsed = 0.0
	shot_timer = 0.0
	spawn_timer = 0.7
	invulnerability_timer = 0.0
	touch_active = false
	game_over = false
	queue_redraw()

func _process(delta: float) -> void:
	if game_over or settings_menu_open:
		return

	if not game_started:
		elapsed += delta
		_update_stars(delta)
		queue_redraw()
		return

	elapsed += delta
	invulnerability_timer = maxf(0.0, invulnerability_timer - delta)
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		direction.y += 1.0

	if direction.length_squared() > 0.0:
		player_position += direction.normalized() * PLAYER_SPEED * delta
	elif touch_active:
		player_position = player_position.move_toward(target_position, PLAYER_SPEED * delta)

	player_position.x = clampf(player_position.x, 34.0, WORLD_SIZE.x - 34.0)
	player_position.y = clampf(player_position.y, 80.0, WORLD_SIZE.y - 38.0)

	shot_timer -= delta
	if shot_timer <= 0.0:
		shots.append({"position": player_position + Vector2(0, -28), "speed": 720.0})
		shot_timer = SHOT_INTERVAL

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_asteroid()
		spawn_timer = maxf(0.38, 1.05 - elapsed * 0.008)

	_update_shots(delta)
	_update_asteroids(delta)
	_update_explosions(delta)
	_update_stars(delta)
	queue_redraw()

func _spawn_asteroid() -> void:
	var radius := randf_range(18.0, 42.0)
	var speed := randf_range(ASTEROID_MIN_SPEED, ASTEROID_MAX_SPEED) + minf(elapsed * 1.1, 100.0)
	var vertex_count := randi_range(8, 11)
	var asteroid_shape := PackedVector2Array()
	var asteroid_outline := PackedVector2Array()
	for i in range(vertex_count):
		var angle := TAU * float(i) / float(vertex_count)
		var point_radius := radius * randf_range(0.78, 1.12)
		asteroid_shape.append(Vector2.RIGHT.rotated(angle) * point_radius)
	asteroid_outline = asteroid_shape.duplicate()
	asteroid_outline.append(asteroid_shape[0])
	asteroids.append({
		"position": Vector2(randf_range(45.0, WORLD_SIZE.x - 45.0), -radius - 8.0),
		"velocity": Vector2(randf_range(-48.0, 48.0), speed),
		"radius": radius,
		"texture": ASTEROID_TEXTURES[randi_range(0, ASTEROID_TEXTURES.size() - 1)],
		"shape": asteroid_shape,
		"outline": asteroid_outline,
		"rotation": randf_range(0.0, TAU),
		"spin": randf_range(-1.0, 1.0)
	})

func _update_shots(delta: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		shot.position.y -= shot.speed * delta
		var destroyed := false
		if shot.position.y < -20.0:
			destroyed = true
		else:
			for j in range(asteroids.size() - 1, -1, -1):
				var rock: Dictionary = asteroids[j]
				var hit_radius: float = rock.radius + 5.0
				if shot.position.distance_squared_to(rock.position) < hit_radius * hit_radius:
					score += int(100.0 + rock.radius)
					_spawn_explosion(rock.position)
					asteroids.remove_at(j)
					destroyed = true
					break
		if destroyed:
			shots.remove_at(i)
		else:
			shots[i] = shot

func _spawn_explosion(position: Vector2) -> void:
	if not SettingsManager.get_setting("explosion_effects", true):
		return
	if explosions.size() >= MAX_ACTIVE_EXPLOSIONS:
		explosions.pop_front()
	explosions.append({"position": position, "age": 0.0})

func _update_explosions(delta: float) -> void:
	for i in range(explosions.size() - 1, -1, -1):
		var effect: Dictionary = explosions[i]
		effect.age += delta
		if effect.age >= EXPLOSION_DURATION:
			explosions.remove_at(i)
		else:
			explosions[i] = effect

func _update_asteroids(delta: float) -> void:
	for i in range(asteroids.size() - 1, -1, -1):
		var rock: Dictionary = asteroids[i]
		rock.position += rock.velocity * delta
		rock.rotation += rock.spin * delta
		if rock.position.y > WORLD_SIZE.y + rock.radius:
			asteroids.remove_at(i)
			continue
		var player_hit_radius: float = rock.radius + 20.0
		if invulnerability_timer <= 0.0 and rock.position.distance_squared_to(player_position) < player_hit_radius * player_hit_radius:
			_spawn_explosion(rock.position)
			asteroids.remove_at(i)
			lives -= 1
			invulnerability_timer = PLAYER_HIT_INVULNERABILITY
			if lives <= 0:
				game_over = true
				_record_best_score()
			if game_over:
				break
		else:
			asteroids[i] = rock

func _update_stars(delta: float) -> void:
	for i in range(stars.size()):
		var star: Vector3 = stars[i]
		star.y += (18.0 + star.z * 22.0) * delta
		if star.y > WORLD_SIZE.y:
			star.y = 0.0
			star.x = randf_range(0.0, WORLD_SIZE.x)
		stars[i] = star

func _draw() -> void:
	_draw_background()
	if not game_started:
		_draw_title_screen()
		return
	_draw_asteroids()
	_draw_explosions()
	_draw_shots()
	if not game_over:
		_draw_player()
	_draw_hud()
	if game_over:
		_draw_game_over()

func _draw_title_screen() -> void:
	var idle_position := player_position
	player_position = Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y * 0.64)
	_draw_player()
	player_position = idle_position
	draw_string(ThemeDB.fallback_font, Vector2(0, 190), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 48, Color(0.78, 0.93, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 232), "DEEP SPACE DEFENSE", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 18, Color(0.34, 0.72, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(0, 330), "SURVIVE THE ASTEROID FIELD", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 20, Color(0.8, 0.88, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 370), "MOVE: TOUCH & DRAG  •  AUTO FIRE", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 16, Color(0.52, 0.67, 0.84))
	draw_string(ThemeDB.fallback_font, Vector2(0, 565), "TAP TO START", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 26, Color(0.35, 0.88, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 610), "BEST SCORE  %06d" % best_score, HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 18, Color(0.66, 0.78, 0.94))

func _draw_background() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.012, 0.018, 0.045))
	for star_data in stars:
		var p := Vector2(star_data.x, star_data.y)
		draw_circle(p, star_data.z, Color(0.55, 0.72, 1.0, 0.25 + star_data.z * 0.18))
	# Optional glow is disabled entirely on the Low preset.
	if SettingsManager.get_setting("nebula_glow", true):
		draw_circle(Vector2(640, 760), 420, Color(0.08, 0.12, 0.34, 0.12))

func _draw_player() -> void:
	# Brief blinking feedback while the ship is protected after a hit.
	if invulnerability_timer > 0.0 and fposmod(elapsed * 12.0, 2.0) < 1.0:
		return
	# Animate the engine flame from game time so redraws stay deterministic.
	var flame_length := 39.0 + 4.0 * sin(elapsed * 18.0)
	draw_colored_polygon(PackedVector2Array([
		player_position + Vector2(-7, 19),
		player_position + Vector2(0, flame_length),
		player_position + Vector2(7, 19)
	]), Color(1.0, 0.48, 0.16, 0.8))
	draw_texture_rect(PLAYER_TEXTURE, Rect2(player_position - Vector2(32, 32), Vector2(64, 64)), false)

func _draw_asteroids() -> void:
	for rock in asteroids:
		draw_set_transform(rock.position, rock.rotation, Vector2.ONE)
		var radius: float = rock.radius
		draw_texture_rect(rock.texture, Rect2(Vector2(-radius, -radius), Vector2(radius * 2.0, radius * 2.0)), false)
		if SettingsManager.get_setting("detailed_asteroids", true):
			draw_polyline(rock.outline, Color(0.72, 0.83, 0.95, 0.65), 1.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_explosions() -> void:
	if not SettingsManager.get_setting("explosion_effects", true):
		return
	for effect in explosions:
		var frame := clampi(int(floor(effect.age / EXPLOSION_DURATION * 4.0)), 0, 3)
		var destination := Rect2(effect.position - Vector2(16, 16), Vector2(32, 32))
		var source := Rect2(Vector2(frame * 32, 0), Vector2(32, 32))
		draw_texture_rect_region(EXPLOSION_TEXTURE, destination, source)

func _draw_shots() -> void:
	for shot in shots:
		draw_texture_rect(PROJECTILE_TEXTURE, Rect2(shot.position - Vector2(6, 12), Vector2(12, 24)), false)

func _draw_hud() -> void:
	draw_string(ThemeDB.fallback_font, Vector2(38, 52), "ASTEROID SURVIVOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.72, 0.86, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(38, 88), "SCORE  %06d" % score, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.95, 0.98, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(38, 116), "BEST    %06d" % best_score, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.45, 0.68, 0.9))
	draw_string(ThemeDB.fallback_font, Vector2(WORLD_SIZE.x - 155, 52), "HULL  " + "◆ ".repeat(lives), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.35, 0.85, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(38, WORLD_SIZE.y - 22), "DRAG TO PILOT  •  AUTO FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.42, 0.56, 0.75, 0.8))

func _draw_game_over() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.01, 0.015, 0.04, 0.78))
	draw_string(ThemeDB.fallback_font, Vector2(0, 300), "SHIP DESTROYED", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 42, Color(0.85, 0.94, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 355), "FINAL SCORE  %06d" % score, HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 23, Color(0.35, 0.82, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(0, 395), "BEST SCORE   %06d" % best_score, HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 19, Color(0.65, 0.78, 0.95))
	draw_string(ThemeDB.fallback_font, Vector2(0, 465), "TAP TO RESTART", HORIZONTAL_ALIGNMENT_CENTER, WORLD_SIZE.x, 20, Color(1.0, 1.0, 1.0))

func _load_best_score() -> void:
	var config := ConfigFile.new()
	if config.load("user://progression.cfg") == OK:
		best_score = maxi(0, int(config.get_value("progression", "best_score", 0)))

func _record_best_score(persist: bool = true) -> void:
	if score <= best_score:
		return
	best_score = score
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progression", "best_score", best_score)
	var error := config.save("user://progression.cfg")
	if error != OK:
		push_warning("Could not save best score. Error code: %s" % error)

func _unhandled_input(event: InputEvent) -> void:
	if settings_menu_open and not (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				touch_active = false
				queue_redraw()
			else:
				touch_active = true
				target_position = _screen_to_world(event.position)
		else:
			touch_active = false
	elif event is InputEventScreenDrag:
		if game_started and not game_over:
			touch_active = true
			target_position = _screen_to_world(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				touch_active = false
				queue_redraw()
			else:
				touch_active = true
				target_position = _screen_to_world(event.position)
		else:
			touch_active = false
	elif event is InputEventMouseMotion and game_started and not game_over and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		target_position = _screen_to_world(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var settings_menu: Node = get_node("SettingsMenu")
			if settings_menu_open:
				settings_menu.call("_close_menu")
			else:
				settings_menu.call("_open_menu")
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if game_over:
				_reset_game()
			elif not game_started:
				game_started = true
				queue_redraw()

func _screen_to_world(screen_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_position

func _on_viewport_resized() -> void:
	queue_redraw()

func _sync_graphics_settings() -> void:
	var desired_star_count := int(SettingsManager.get_setting("background_stars", 110))
	while stars.size() < desired_star_count:
		stars.append(Vector3(randf_range(0.0, WORLD_SIZE.x), randf_range(0.0, WORLD_SIZE.y), randf_range(0.5, 2.2)))
	while stars.size() > desired_star_count:
		stars.pop_back()
	queue_redraw()

func _on_graphics_settings_changed() -> void:
	_sync_graphics_settings()

func _on_settings_menu_visibility_changed(is_open: bool) -> void:
	settings_menu_open = is_open
	touch_active = false

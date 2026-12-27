extends Node2D

## Asteroid-led survival prototype: inertial movement, collectible matter and growth.
## Godot 4.3 / Compatibility renderer / landscape mobile.

const WORLD_SIZE := Vector2(1280.0, 720.0)
const BASE_ACCELERATION := 300.0
const BASE_MAX_SPEED := 350.0
const SPACE_DRAG := 13.0
const MAX_FRAGMENTS := 42
const FRAGMENT_DESPAWN_DISTANCE := 1750.0
const DAMAGE_COOLDOWN := 1.15
const ABSORPTION_EFFECT_DURATION := 0.42

var player_position := Vector2.ZERO
var player_velocity := Vector2.ZERO
var player_mass := 1.0
var player_radius := 20.0
var player_integrity := 100.0
var player_shape := PackedVector2Array()
var player_outline := PackedVector2Array()
var fragments: Array[Dictionary] = []
var absorption_effects: Array[Dictionary] = []
var stars: Array[Vector3] = []

# First playable sector encounters: a dangerous planetoid and one alien scout.
var planet_position := Vector2.ZERO
var planet_radius := 190.0
var planet_active := false
var planet_warning := false
var alien_scout: Dictionary = {}
var alien_spawn_timer := 22.0
var alien_encounters := 0

# Expedition objectives and selectable mid-run upgrades.
var awaiting_upgrade := false
var objective_type := "harvest"
var objective_progress := 0.0
var objective_target := 6.0
var objectives_completed := 0
var acceleration_multiplier := 1.0
var absorption_multiplier := 1.0
var magnet_strength := 0.0
var damage_reduction := 0.0
var run_finished := false
var total_expeditions := 0
var total_protoplanets := 0
var lifetime_absorbed := 0
var expedition_victory := false
var upgrade_history: Array[String] = []

var score := 0
var best_score := 0
var collected_count := 0
var elapsed := 0.0
var spawn_timer := 0.0
var damage_timer := 0.0
var game_started := false
var game_over := false
var settings_menu_open := false
var joystick_active := false
var joystick_direction := Vector2.ZERO
var joystick_start_screen := Vector2.ZERO
var brake_active := false
var camera: Camera2D
var hud: Control

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	randomize()
	camera = Camera2D.new()
	camera.name = "WorldCamera"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 5.0
	add_child(camera)
	camera.make_current()
	hud = get_node("GameHUD/ScreenUI") as Control
	hud.connect("joystick_changed", Callable(self, "_on_hud_joystick_changed"))
	hud.connect("brake_changed", Callable(self, "_on_hud_brake_changed"))
	hud.connect("start_requested", Callable(self, "_on_hud_start_requested"))
	hud.connect("restart_requested", Callable(self, "_on_hud_restart_requested"))
	hud.connect("settings_requested", Callable(self, "_on_hud_settings_requested"))
	hud.connect("upgrade_selected", Callable(self, "_on_upgrade_selected"))
	hud.connect("pause_requested", Callable(self, "_on_hud_pause_requested"))
	get_viewport().size_changed.connect(_on_viewport_resized)
	get_node("SettingsMenu").menu_visibility_changed.connect(_on_settings_menu_visibility_changed)
	SettingsManager.settings_changed.connect(_on_graphics_settings_changed)
	_sync_graphics_settings()
	_load_best_score()
	_reset_game(false)

func _reset_game(start_immediately: bool = true) -> void:
	game_started = start_immediately
	game_over = false
	expedition_victory = false
	player_position = Vector2.ZERO
	player_velocity = Vector2.ZERO
	player_mass = 1.0
	player_integrity = 100.0
	awaiting_upgrade = false
	objective_type = "harvest"
	objective_progress = 0.0
	objective_target = 6.0
	objectives_completed = 0
	acceleration_multiplier = 1.0
	absorption_multiplier = 1.0
	magnet_strength = 0.0
	damage_reduction = 0.0
	run_finished = false
	upgrade_history.clear()
	_refresh_player_shape()
	fragments.clear()
	absorption_effects.clear()
	score = 0
	collected_count = 0
	elapsed = 0.0
	spawn_timer = 0.45
	damage_timer = 0.0
	joystick_active = false
	joystick_direction = Vector2.ZERO
	brake_active = false
	planet_position = player_position + Vector2(1450.0, -520.0)
	planet_radius = 190.0
	planet_active = true
	planet_warning = false
	alien_scout.clear()
	alien_spawn_timer = 22.0
	alien_encounters = 0
	if is_instance_valid(camera):
		camera.global_position = player_position
		camera.reset_smoothing()
	if start_immediately:
		for i in range(14):
			_spawn_fragment(_random_spawn_position(230.0, 760.0))
	queue_redraw()
	_sync_hud()

func _process(delta: float) -> void:
	if settings_menu_open or game_over or awaiting_upgrade:
		_sync_hud()
		return
	elapsed += delta
	if not game_started:
		_update_stars(delta)
		queue_redraw()
		_sync_hud()
		return

	damage_timer = maxf(0.0, damage_timer - delta)
	_update_planetary_encounter(delta)
	_update_player_movement(delta)
	_update_alien_encounter(delta)
	if is_instance_valid(camera):
		camera.global_position = player_position
	_update_fragment_spawning(delta)
	_update_fragments(delta)
	_update_absorption_effects(delta)
	_update_objective(delta)
	_update_stars(delta)
	if game_over:
		_finish_expedition()
	queue_redraw()
	_sync_hud()

func _update_player_movement(delta: float) -> void:
	var direction := joystick_direction
	_apply_planet_gravity(delta)
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		direction.y += 1.0
	if direction.length_squared() > 1.0:
		direction = direction.normalized()

	var mass_factor := pow(maxf(player_mass, 1.0), 0.12)
	var acceleration := BASE_ACCELERATION * acceleration_multiplier / mass_factor
	var maximum_speed := BASE_MAX_SPEED * (1.0 + (acceleration_multiplier - 1.0) * 0.35) / pow(maxf(player_mass, 1.0), 0.07)
	if direction.length_squared() > 0.001:
		player_velocity += direction * acceleration * delta
	else:
		player_velocity = player_velocity.move_toward(Vector2.ZERO, SPACE_DRAG * delta)

	if brake_active or Input.is_key_pressed(KEY_SHIFT) or Input.is_key_pressed(KEY_SPACE):
		player_velocity = player_velocity.move_toward(Vector2.ZERO, 260.0 * delta)
	player_velocity = player_velocity.limit_length(maximum_speed)
	player_position += player_velocity * delta

func _update_fragment_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0 or fragments.size() >= MAX_FRAGMENTS:
		return
	_spawn_fragment(_random_spawn_position(520.0, 900.0))
	spawn_timer = maxf(0.58, 1.12 - elapsed * 0.008)

func _random_spawn_position(min_distance: float, max_distance: float) -> Vector2:
	var angle := randf_range(0.0, TAU)
	var distance := randf_range(min_distance, max_distance)
	return player_position + Vector2.RIGHT.rotated(angle) * distance

func _spawn_fragment(position: Vector2, forced_radius: float = -1.0, forced_mass: float = -1.0, forced_material: String = "") -> void:
	if fragments.size() >= MAX_FRAGMENTS:
		return
	var radius := forced_radius if forced_radius > 0.0 else randf_range(5.0, 11.0)
	var material := forced_material if not forced_material.is_empty() else _random_material()
	var fragment_mass := forced_mass if forced_mass > 0.0 else radius * (0.026 if radius < 13.0 else 0.034)
	var shape := _build_rock_shape(radius, randi_range(7, 10))
	var outline := shape.duplicate()
	outline.append(shape[0])
	fragments.append({
		"position": position,
		"velocity": Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, 24.0)),
		"radius": radius,
		"mass": fragment_mass,
		"material": material,
		"shape": shape,
		"outline": outline,
		"rotation": randf_range(0.0, TAU),
		"spin": randf_range(-0.55, 0.55)
	})

func _random_material() -> String:
	var roll := randf()
	if roll < 0.62:
		return "silicate"
	if roll < 0.84:
		return "metal"
	if roll < 0.96:
		return "ice"
	return "crystal"

func _update_fragments(delta: float) -> void:
	for i in range(fragments.size() - 1, -1, -1):
		var fragment: Dictionary = fragments[i]
		var to_player: Vector2 = player_position - Vector2(fragment.position)
		var magnet_distance: float = to_player.length()
		if magnet_strength > 0.0 and magnet_distance > 1.0 and magnet_distance < 290.0:
			var pull: float = magnet_strength * (1.0 - magnet_distance / 290.0)
			fragment.velocity += to_player / magnet_distance * pull * delta
		fragment.position += fragment.velocity * delta
		fragment.rotation += fragment.spin * delta
		var fragment_position: Vector2 = fragment.position
		var distance_squared: float = fragment_position.distance_squared_to(player_position)
		if distance_squared > FRAGMENT_DESPAWN_DISTANCE * FRAGMENT_DESPAWN_DISTANCE:
			fragments.remove_at(i)
			continue
		var contact_distance := player_radius + float(fragment.radius)
		if distance_squared <= contact_distance * contact_distance:
			if _can_absorb_fragment(float(fragment.radius)):
				_absorb_fragment(i)
				if awaiting_upgrade:
					return
				continue
			elif damage_timer <= 0.0:
				_apply_collision_damage(fragment)
				fragment = fragments[i]
		fragments[i] = fragment

func _can_absorb_fragment(fragment_radius: float) -> bool:
	return fragment_radius < player_radius * 0.78

func _absorb_fragment(index: int) -> void:
	if index < 0 or index >= fragments.size():
		return
	var fragment: Dictionary = fragments[index]
	player_mass += float(fragment.mass) * absorption_multiplier
	collected_count += 1
	lifetime_absorbed += 1
	score += int(round(float(fragment.mass) * absorption_multiplier * 100.0))
	if objective_type == "harvest":
		objective_progress += 1.0
		if objective_progress >= objective_target:
			_complete_objective()
	_spawn_absorption_effect(fragment.position, str(fragment.material))
	fragments.remove_at(index)
	_refresh_player_shape()
	if player_mass >= 30.0 and not game_over:
		expedition_victory = true
		game_over = true
		awaiting_upgrade = false
		if is_instance_valid(hud):
			hud.call("hide_upgrade_offer")
	if score > best_score:
		best_score = score
	queue_redraw()

func _apply_collision_damage(fragment: Dictionary) -> void:
	var fragment_position: Vector2 = fragment.position
	var fragment_radius := float(fragment.radius)
	var severity := clampf(fragment_radius / maxf(player_radius, 1.0), 0.7, 1.8)
	var damage := 12.0 * severity * (1.0 - damage_reduction)
	player_integrity = maxf(0.0, player_integrity - damage)
	damage_timer = DAMAGE_COOLDOWN
	var impact_direction := (player_position - fragment_position).normalized()
	if impact_direction == Vector2.ZERO:
		impact_direction = Vector2.UP
	player_velocity += impact_direction * (75.0 + 35.0 * severity)
	if player_integrity <= 0.0:
		game_over = true
		_record_best_score()

func _refresh_player_shape() -> void:
	player_radius = clampf(20.0 * pow(maxf(player_mass, 1.0), 0.32), 20.0, 84.0)
	player_shape = _build_rock_shape(player_radius, 13)
	player_outline = player_shape.duplicate()
	player_outline.append(player_shape[0])

func _build_rock_shape(radius: float, vertex_count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	var angle_offset := randf_range(0.0, TAU)
	for i in range(vertex_count):
		var angle := angle_offset + TAU * float(i) / float(vertex_count)
		var irregularity := randf_range(0.78, 1.12)
		points.append(Vector2.RIGHT.rotated(angle) * radius * irregularity)
	return points

func _spawn_absorption_effect(position: Vector2, material: String) -> void:
	if not bool(SettingsManager.get_setting("explosion_effects", true)):
		return
	if absorption_effects.size() >= 12:
		absorption_effects.pop_front()
	absorption_effects.append({"position": position, "age": 0.0, "material": material})

func _update_absorption_effects(delta: float) -> void:
	for i in range(absorption_effects.size() - 1, -1, -1):
		var effect: Dictionary = absorption_effects[i]
		effect.age = float(effect.age) + delta
		if float(effect.age) >= ABSORPTION_EFFECT_DURATION:
			absorption_effects.remove_at(i)
		else:
			absorption_effects[i] = effect

func _update_stars(_delta: float) -> void:
	for i in range(stars.size()):
		var star: Vector3 = stars[i]
		var star_position := Vector2(star.x, star.y)
		if star_position.distance_squared_to(player_position) > 1850.0 * 1850.0:
			star.x = player_position.x + randf_range(-1500.0, 1500.0)
			star.y = player_position.y + randf_range(-1000.0, 1000.0)
		stars[i] = star


func _apply_planet_gravity(delta: float) -> void:
	if not planet_active:
		return
	var offset := planet_position - player_position
	var distance := offset.length()
	if distance < planet_radius + player_radius + 8.0:
		return
	if distance > 760.0 or distance < 1.0:
		return
	var strength := clampf(52000.0 / maxf(distance * distance, 1.0), 0.0, 105.0)
	player_velocity += offset / distance * strength * delta

func _update_planetary_encounter(_delta: float) -> void:
	if not planet_active:
		planet_warning = false
		return
	var distance := player_position.distance_to(planet_position)
	planet_warning = distance < planet_radius + player_radius + 190.0
	if distance <= planet_radius + player_radius:
		var impact_direction := (player_position - planet_position).normalized()
		if impact_direction == Vector2.ZERO:
			impact_direction = Vector2.UP
		player_position = planet_position + impact_direction * (planet_radius + player_radius + 5.0)
		player_velocity = impact_direction * maxf(player_velocity.length(), 170.0)
		player_integrity = maxf(0.0, player_integrity - 58.0 * (1.0 - damage_reduction))
		player_mass = maxf(1.0, player_mass * 0.78)
		_refresh_player_shape()
		damage_timer = DAMAGE_COOLDOWN
		_spawn_absorption_effect(player_position, "crystal")
		if player_integrity <= 0.0:
			game_over = true
			_record_best_score()

func _update_alien_encounter(delta: float) -> void:
	if game_over:
		return
	if alien_scout.is_empty():
		alien_spawn_timer -= delta
		if alien_spawn_timer <= 0.0 and alien_encounters < 3:
			_spawn_alien_scout()
		return

	var scout_position: Vector2 = alien_scout.get("position", player_position + Vector2.RIGHT * 700.0)
	var scout_velocity: Vector2 = alien_scout.get("velocity", Vector2.ZERO)
	var state := str(alien_scout.get("state", "stalk"))
	var timer := float(alien_scout.get("timer", 0.0)) - delta
	match state:
		"stalk":
			var away := scout_position - player_position
			var target := player_position + (away.normalized() * 235.0 if away.length_squared() > 1.0 else Vector2.RIGHT * 235.0)
			scout_velocity = scout_velocity.move_toward((target - scout_position).normalized() * 115.0, 95.0 * delta)
			scout_position += scout_velocity * delta
			if timer <= 0.0:
				state = "telegraph"
				timer = 1.35
				scout_velocity = Vector2.ZERO
		"telegraph":
			if timer <= 0.0:
				state = "dash"
				timer = 0.52
				var attack_direction := (player_position - scout_position).normalized()
				scout_velocity = attack_direction * 470.0
		"dash":
			scout_position += scout_velocity * delta
			if scout_position.distance_to(player_position) < player_radius + 27.0 and damage_timer <= 0.0:
				player_integrity = maxf(0.0, player_integrity - 17.0 * (1.0 - damage_reduction))
				player_velocity += (player_position - scout_position).normalized() * 115.0
				damage_timer = DAMAGE_COOLDOWN
				state = "recover"
				timer = 2.1
			elif timer <= 0.0:
				state = "recover"
				timer = 2.1
		"recover":
			scout_velocity = scout_velocity.move_toward(Vector2.ZERO, 180.0 * delta)
			scout_position += scout_velocity * delta
			if timer <= 0.0:
				alien_scout.clear()
				alien_spawn_timer = randf_range(28.0, 38.0)
				return
	alien_scout["position"] = scout_position
	alien_scout["velocity"] = scout_velocity
	alien_scout["state"] = state
	alien_scout["timer"] = timer
	if player_integrity <= 0.0:
		game_over = true
		_record_best_score()

func _spawn_alien_scout() -> void:
	var direction := Vector2.RIGHT.rotated(randf_range(0.0, TAU))
	alien_scout = {
		"position": player_position + direction * 760.0,
		"velocity": Vector2.ZERO,
		"state": "stalk",
		"timer": 4.0,
		"rotation": 0.0
	}
	alien_encounters += 1

func _draw_planetary_encounter() -> void:
	if not planet_active:
		return
	var distance := player_position.distance_to(planet_position)
	if distance > 1500.0:
		return
	var proximity := 1.0 - clampf((distance - planet_radius) / 1300.0, 0.0, 1.0)
	draw_circle(planet_position, planet_radius + 20.0, Color(0.24, 0.49, 0.88, 0.10 + proximity * 0.12))
	draw_circle(planet_position, planet_radius, Color(0.075, 0.16, 0.29, 1.0))
	draw_circle(planet_position + Vector2(-planet_radius * 0.28, -planet_radius * 0.24), planet_radius * 0.76, Color(0.17, 0.34, 0.48, 0.86))
	draw_circle(planet_position + Vector2(planet_radius * 0.42, planet_radius * 0.22), planet_radius * 0.58, Color(0.012, 0.035, 0.075, 0.72))
	for i in range(7):
		var crater_angle := float(i) * TAU / 7.0 + 0.3
		var crater_distance := planet_radius * (0.25 + float((i * 17) % 48) / 100.0)
		var crater_radius := 7.0 + float((i * 11) % 12)
		var crater_pos := planet_position + Vector2.RIGHT.rotated(crater_angle) * crater_distance
		draw_arc(crater_pos, crater_radius, 0.0, TAU, 18, Color(0.025, 0.055, 0.09, 0.52), 2.0)
	draw_arc(planet_position, planet_radius + 8.0, -2.4, 1.5, 90, Color(0.35, 0.72, 1.0, 0.65), 3.0)
	if planet_warning:
		draw_arc(planet_position, planet_radius + player_radius + 55.0, 0.0, TAU, 64, Color(1.0, 0.47, 0.20, 0.7), 2.5)

func _draw_alien_encounter() -> void:
	if alien_scout.is_empty():
		return
	var position: Vector2 = alien_scout.get("position", Vector2.ZERO)
	var state := str(alien_scout.get("state", "stalk"))
	var angle := (player_position - position).angle()
	draw_set_transform(position, angle, Vector2.ONE)
	var body := PackedVector2Array([Vector2(24, 0), Vector2(4, -15), Vector2(-18, -11), Vector2(-10, 0), Vector2(-18, 11), Vector2(4, 15)])
	draw_colored_polygon(body, Color(0.12, 0.72, 0.68, 0.98))
	draw_polyline(PackedVector2Array([Vector2(24, 0), Vector2(4, -15), Vector2(-18, -11), Vector2(-10, 0), Vector2(-18, 11), Vector2(4, 15), Vector2(24, 0)]), Color(0.66, 1.0, 0.94, 0.95), 2.0, true)
	draw_circle(Vector2(5, 0), 4.0, Color(0.92, 0.30, 0.18, 1.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == "telegraph":
		var warning_radius := 42.0 + 9.0 * (1.35 - float(alien_scout.get("timer", 0.0)))
		draw_arc(position, warning_radius, 0.0, TAU, 36, Color(1.0, 0.36, 0.18, 0.82), 3.0)
		draw_line(position, player_position, Color(1.0, 0.42, 0.22, 0.42), 2.0)

func _draw() -> void:
	_draw_background()
	if not game_started:
		var title_rock_position := player_position + Vector2(390.0, 105.0)
		_draw_rock(title_rock_position, player_radius * 1.75, elapsed * 0.12, "silicate", player_shape, player_outline, true)
		draw_string(ThemeDB.fallback_font, player_position + Vector2(310.0, 260.0), "UNEXPLORED FRONTIER  /  SECTOR 01", HORIZONTAL_ALIGNMENT_LEFT, 360.0, 13, Color(0.46, 0.76, 0.94, 0.72))
		return
	_draw_planetary_encounter()
	_draw_alien_encounter()
	_draw_fragments()
	_draw_absorption_effects()
	if not game_over:
		_draw_player()

func _draw_background() -> void:
	# Deep-space base and three independent parallax depths.
	draw_rect(Rect2(player_position - Vector2(2600.0, 1700.0), Vector2(5200.0, 3400.0)), Color(0.004, 0.009, 0.025))
	if bool(SettingsManager.get_setting("nebula_glow", true)):
		var far_offset := player_position * 0.12
		var mid_offset := player_position * 0.28
		_draw_nebula_cloud(far_offset + Vector2(560.0, -330.0), 700.0, Color(0.10, 0.19, 0.48, 0.052))
		_draw_nebula_cloud(far_offset + Vector2(-650.0, 390.0), 570.0, Color(0.30, 0.075, 0.38, 0.047))
		_draw_nebula_cloud(far_offset + Vector2(1120.0, 680.0), 520.0, Color(0.025, 0.28, 0.39, 0.038))
		_draw_nebula_cloud(far_offset + Vector2(-1240.0, -720.0), 480.0, Color(0.20, 0.12, 0.42, 0.042))
		_draw_nebula_cloud(mid_offset + Vector2(60.0, 560.0), 430.0, Color(0.025, 0.28, 0.39, 0.040))
		_draw_nebula_cloud(mid_offset + Vector2(-720.0, -510.0), 380.0, Color(0.20, 0.12, 0.42, 0.040))
		_draw_nebula_filaments(far_offset)
	for star in stars:
		var size := float(star.z)
		var twinkle := 0.72 + 0.28 * sin(elapsed * (1.1 + size) + star.x * 0.013 + star.y * 0.009)
		var hue_roll := fposmod(absf(star.x * 0.0017 + star.y * 0.0009), 1.0)
		var star_color := Color(0.58, 0.76, 1.0) if hue_roll < 0.72 else (Color(1.0, 0.73, 0.52) if hue_roll < 0.88 else Color(0.73, 0.62, 1.0))
		draw_circle(Vector2(star.x, star.y), size, Color(star_color.r, star_color.g, star_color.b, (0.22 + size * 0.16) * twinkle))
		if size > 1.7 and bool(SettingsManager.get_setting("nebula_glow", true)):
			draw_circle(Vector2(star.x, star.y), size * 3.2, Color(star_color.r, star_color.g, star_color.b, 0.07 * twinkle))
			draw_line(Vector2(star.x - size * 2.4, star.y), Vector2(star.x + size * 2.4, star.y), Color(star_color.r, star_color.g, star_color.b, 0.24 * twinkle), 1.0)
			draw_line(Vector2(star.x, star.y - size * 2.4), Vector2(star.x, star.y + size * 2.4), Color(star_color.r, star_color.g, star_color.b, 0.24 * twinkle), 1.0)
	_draw_distant_asteroid_cluster(player_position * 0.22 + Vector2(920.0, 260.0), 0.75)
	_draw_distant_asteroid_cluster(player_position * 0.18 + Vector2(-1080.0, -180.0), 0.58)
	_draw_distant_planet(player_position * 0.13 + Vector2(500.0, -285.0), 178.0, elapsed * 0.012)
	_draw_distant_moon(player_position * 0.34 + Vector2(-610.0, 355.0), 62.0)

func _draw_nebula_filaments(offset: Vector2) -> void:
	for i in range(3):
		var lane_offset := float(i) * 190.0
		var points := PackedVector2Array()
		for j in range(13):
			var t := float(j) / 12.0
			var x := lerpf(-1500.0, 1500.0, t)
			var y := sin(t * PI * 1.6 + float(i) * 0.72) * 180.0 + lane_offset - 190.0
			points.append(offset + Vector2(x, y))
		draw_polyline(points, Color(0.22, 0.48, 0.88, 0.026), 24.0, true)
		draw_polyline(points, Color(0.40, 0.68, 1.0, 0.035), 2.0, true)

func _draw_distant_asteroid_cluster(center: Vector2, scale_factor: float) -> void:
	for i in range(11):
		var angle := float(i) * 2.399963
		var distance := 28.0 + float((i * 37) % 115)
		var radius := (2.0 + float((i * 13) % 8)) * scale_factor
		var point := center + Vector2.RIGHT.rotated(angle) * distance * scale_factor
		draw_circle(point, radius + 2.0 * scale_factor, Color(0.20, 0.34, 0.48, 0.08))
		draw_circle(point, radius, Color(0.20, 0.28, 0.39, 0.30))
		draw_arc(point, radius, 0.2, 2.7, 9, Color(0.65, 0.75, 0.88, 0.22), 0.8)

func _draw_nebula_cloud(center: Vector2, radius: float, tint: Color) -> void:
	# Overlapping translucent lobes avoid a costly full-screen shader.
	draw_circle(center, radius, tint)
	draw_circle(center + Vector2(radius * 0.30, -radius * 0.18), radius * 0.68, Color(tint.r * 0.85, tint.g * 0.92, tint.b * 1.08, tint.a * 0.82))
	draw_circle(center + Vector2(-radius * 0.34, radius * 0.22), radius * 0.54, Color(tint.r * 1.1, tint.g * 0.82, tint.b * 1.12, tint.a * 0.72))

func _draw_distant_planet(center: Vector2, radius: float, rotation: float) -> void:
	# Backlit atmospheric limb and a soft ring are drawn in world space.
	draw_set_transform(center, rotation * 0.25, Vector2(1.55, 0.42))
	draw_arc(Vector2.ZERO, radius * 1.48, 0.0, TAU, 100, Color(0.30, 0.66, 0.94, 0.24), 5.0)
	draw_arc(Vector2.ZERO, radius * 1.62, 0.08, PI - 0.08, 80, Color(0.56, 0.43, 0.92, 0.28), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(center, radius + 9.0, Color(0.16, 0.47, 0.82, 0.12))
	draw_circle(center, radius, Color(0.075, 0.20, 0.34, 1.0))
	var surface := PackedVector2Array([
		center + Vector2(-radius * 0.78, -radius * 0.08),
		center + Vector2(-radius * 0.48, -radius * 0.52),
		center + Vector2(-radius * 0.08, -radius * 0.43),
		center + Vector2(radius * 0.08, -radius * 0.12),
		center + Vector2(-radius * 0.20, radius * 0.20),
		center + Vector2(-radius * 0.58, radius * 0.28)
	])
	draw_colored_polygon(surface, Color(0.13, 0.36, 0.48, 0.72))
	draw_circle(center + Vector2(-radius * 0.32, -radius * 0.30), radius * 0.12, Color(0.035, 0.10, 0.19, 0.58))
	draw_circle(center + Vector2(radius * 0.20, radius * 0.30), radius * 0.19, Color(0.025, 0.09, 0.17, 0.56))
	draw_arc(center, radius, -2.35, 1.45, 72, Color(0.53, 0.78, 1.0, 0.46), 2.4)
	draw_circle(center + Vector2(radius * 0.48, -radius * 0.22), radius * 0.78, Color(0.002, 0.012, 0.032, 0.48))

func _draw_distant_moon(center: Vector2, radius: float) -> void:
	draw_circle(center, radius + 5.0, Color(0.25, 0.50, 0.72, 0.12))
	draw_circle(center, radius, Color(0.24, 0.30, 0.39, 0.92))
	draw_circle(center + Vector2(-radius * 0.28, -radius * 0.24), radius * 0.19, Color(0.08, 0.13, 0.20, 0.7))
	draw_circle(center + Vector2(radius * 0.32, radius * 0.20), radius * 0.12, Color(0.08, 0.13, 0.20, 0.62))
	draw_arc(center, radius, 3.5, 5.7, 40, Color(0.75, 0.83, 0.94, 0.28), 1.5)

func _draw_rock(position: Vector2, radius: float, rotation: float, material: String, shape: PackedVector2Array, outline: PackedVector2Array, is_player: bool) -> void:
	draw_set_transform(position, rotation, Vector2.ONE)
	var base_color := _material_color(material)
	draw_colored_polygon(shape, base_color)
	var facet_color := base_color.lightened(0.16)
	var shadow_color := base_color.darkened(0.32)
	for i in range(0, shape.size(), 3):
		var next_index := (i + 2) % shape.size()
		var facet := PackedVector2Array([Vector2.ZERO, shape[i] * 0.82, shape[next_index] * 0.58])
		draw_colored_polygon(facet, facet_color if i % 2 == 0 else shadow_color)
	if bool(SettingsManager.get_setting("detailed_asteroids", true)):
		draw_polyline(outline, Color(0.76, 0.84, 0.92, 0.82), 1.7 if is_player else 1.0, true)
	draw_circle(Vector2(-radius * 0.24, -radius * 0.18), radius * 0.13, Color(0.035, 0.045, 0.065, 0.42))
	draw_arc(Vector2(radius * 0.25, radius * 0.18), radius * 0.2, 0.2, 2.8, 16, Color(0.9, 0.92, 1.0, 0.16), 1.2)
	if is_player and player_mass >= 5.0:
		draw_circle(Vector2(radius * 0.48, -radius * 0.36), radius * 0.075, Color(0.36, 0.82, 1.0, 0.9))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fragments() -> void:
	for fragment in fragments:
		var shape: PackedVector2Array = fragment.shape
		var outline: PackedVector2Array = fragment.outline
		_draw_rock(fragment.position, float(fragment.radius), float(fragment.rotation), str(fragment.material), shape, outline, false)
		if _can_absorb_fragment(float(fragment.radius)):
			draw_arc(fragment.position, float(fragment.radius) + 3.0, 0.0, TAU, 18, Color(0.34, 0.88, 1.0, 0.35), 1.0)

func _draw_player() -> void:
	if damage_timer > 0.0 and fposmod(elapsed * 15.0, 2.0) < 1.0:
		return
	_draw_rock(player_position, player_radius, elapsed * 0.08, "silicate", player_shape, player_outline, true)
	if player_mass >= 3.0:
		for i in range(mini(4, int(player_mass / 3.0))):
			var orbit_angle := elapsed * 0.7 + TAU * float(i) / 4.0
			var orbit_position := player_position + Vector2.RIGHT.rotated(orbit_angle) * (player_radius + 10.0)
			draw_circle(orbit_position, 3.0 + minf(player_mass * 0.08, 3.0), Color(0.55, 0.78, 0.96, 0.8))

func _draw_absorption_effects() -> void:
	for effect in absorption_effects:
		var progress := clampf(float(effect.age) / ABSORPTION_EFFECT_DURATION, 0.0, 1.0)
		var radius := lerpf(5.0, 34.0, progress)
		var color := _material_color(str(effect.material))
		draw_arc(effect.position, radius, 0.0, TAU, 24, Color(color.r, color.g, color.b, 1.0 - progress), 2.0)

func _objective_title() -> String:
	match objective_type:
		"survive":
			return "SOBREVIVE EN EL CINTURON"
		"orbit":
			return "SONDEA EL PLANETA"
		_:
			return "RECOLECTA MATERIA"

func _update_objective(delta: float) -> void:
	if awaiting_upgrade or game_over:
		return
	if objective_type == "survive":
		objective_progress = minf(objective_target, objective_progress + delta)
		if objective_progress >= objective_target:
			_complete_objective()
	elif objective_type == "orbit" and planet_active:
		var distance := player_position.distance_to(planet_position)
		if distance < planet_radius + player_radius + 240.0 and distance > planet_radius + player_radius + 35.0:
			objective_progress = minf(objective_target, objective_progress + delta)
			if objective_progress >= objective_target:
				_complete_objective()

func _complete_objective() -> void:
	if awaiting_upgrade or game_over:
		return
	objectives_completed += 1
	score += 250 + objectives_completed * 75
	awaiting_upgrade = true
	_record_best_score()
	if is_instance_valid(hud):
		hud.call("show_upgrade_offer", _build_upgrade_choices())
	_sync_hud()

func _build_upgrade_choices() -> Array[Dictionary]:
	var pool: Array[Dictionary] = [
		{"id": "magnet", "name": "NUCLEO MAGNETICO", "description": "Atrae fragmentos cercanos hacia tu orbita."},
		{"id": "thrusters", "name": "PROPULSION IONICA", "description": "Aumenta aceleracion y velocidad maxima."},
		{"id": "harvester", "name": "COSECHADORA", "description": "Cada fragmento aporta un 25% mas de masa."},
		{"id": "hull", "name": "BLINDAJE REFORZADO", "description": "Reduce daño recibido y repara 25 puntos."},
		{"id": "reactor", "name": "REACTOR DE FUSION", "description": "Repara 45 puntos de integridad."}
	]
	pool.shuffle()
	var result: Array[Dictionary] = []
	for i in range(3):
		result.append(pool[i])
	return result

func _apply_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"magnet":
			magnet_strength += 105.0
		"thrusters":
			acceleration_multiplier += 0.18
		"harvester":
			absorption_multiplier += 0.25
		"hull":
			damage_reduction = minf(0.48, damage_reduction + 0.12)
			player_integrity = minf(100.0, player_integrity + 25.0)
		"reactor":
			player_integrity = minf(100.0, player_integrity + 45.0)
	upgrade_history.append(upgrade_id)
	objective_type = ["harvest", "survive", "orbit"][objectives_completed % 3]
	objective_progress = 0.0
	match objective_type:
		"survive":
			objective_target = 45.0 + float(floori(float(objectives_completed) / 3.0)) * 8.0
		"orbit":
			objective_target = 12.0 + float(floori(float(objectives_completed) / 3.0)) * 2.0
		_:
			objective_target = 6.0 + float(mini(floori(float(objectives_completed) / 3.0), 5)) * 2.0
	awaiting_upgrade = false
	_sync_hud()
	queue_redraw()

func _on_upgrade_selected(upgrade_id: String) -> void:
	if not awaiting_upgrade:
		return
	_apply_upgrade(upgrade_id)

func _finish_expedition() -> void:
	if run_finished:
		return
	run_finished = true
	total_expeditions += 1
	if expedition_victory:
		total_protoplanets += 1
	_record_best_score()
	if is_instance_valid(hud):
		hud.call("set_lifetime_stats", total_expeditions, lifetime_absorbed, total_protoplanets)

func _evolution_stage() -> String:
	if player_mass < 2.5:
		return "STAGE 01  •  FRAGMENT"
	if player_mass < 6.0:
		return "STAGE 02  •  YOUNG ASTEROID"
	if player_mass < 14.0:
		return "STAGE 03  •  MATURE ASTEROID"
	if player_mass < 30.0:
		return "STAGE 04  •  GIANT ASTEROID"
	return "STAGE 05  •  PROTOPLANET"

func _material_color(material: String) -> Color:
	match material:
		"metal":
			return Color(0.42, 0.55, 0.66)
		"ice":
			return Color(0.38, 0.72, 0.88)
		"crystal":
			return Color(0.63, 0.48, 0.9)
		_:
			return Color(0.43, 0.39, 0.36)

func _load_best_score() -> void:
	var config := ConfigFile.new()
	if config.load("user://progression.cfg") == OK:
		best_score = maxi(0, int(config.get_value("progression", "best_score", 0)))
		total_expeditions = maxi(0, int(config.get_value("progression", "total_expeditions", 0)))
		total_protoplanets = maxi(0, int(config.get_value("progression", "total_protoplanets", 0)))
		lifetime_absorbed = maxi(0, int(config.get_value("progression", "lifetime_absorbed", 0)))

func _record_best_score(persist: bool = true) -> void:
	if score > best_score:
		best_score = score
	if not persist:
		return
	var config := ConfigFile.new()
	config.set_value("progression", "best_score", best_score)
	config.set_value("progression", "total_expeditions", total_expeditions)
	config.set_value("progression", "total_protoplanets", total_protoplanets)
	config.set_value("progression", "lifetime_absorbed", lifetime_absorbed)
	var error := config.save("user://progression.cfg")
	if error != OK:
		push_warning("Could not save best growth score. Error code: %s" % error)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var settings_menu: Node = get_node("SettingsMenu")
			if settings_menu_open:
				settings_menu.call("_close_menu")
			else:
				settings_menu.call("_open_menu")
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			if game_over:
				_reset_game()
			elif not game_started:
				_on_hud_start_requested()

func _on_hud_joystick_changed(direction: Vector2) -> void:
	joystick_direction = direction
	joystick_active = direction.length_squared() > 0.0001

func _on_hud_brake_changed(active: bool) -> void:
	brake_active = active

func _on_hud_start_requested() -> void:
	if game_started or game_over:
		return
	game_started = true
	for i in range(14):
		_spawn_fragment(_random_spawn_position(230.0, 760.0))
	queue_redraw()
	_sync_hud()

func _on_hud_restart_requested() -> void:
	if game_over:
		_reset_game()

func _on_hud_settings_requested() -> void:
	if not game_started and not game_over:
		get_node("SettingsMenu").call("_open_menu")

func _on_hud_pause_requested() -> void:
	if game_started and not game_over:
		get_node("SettingsMenu").call("_open_menu")

func _sync_hud() -> void:
	if not is_instance_valid(hud):
		return
	hud.call("set_game_state", game_started, game_over, player_mass, _evolution_stage(), collected_count, player_integrity, score, best_score, _objective_title(), objective_progress, objective_target, expedition_victory)
	hud.call("set_lifetime_stats", total_expeditions, lifetime_absorbed, total_protoplanets)

func _on_viewport_resized() -> void:
	queue_redraw()

func _sync_graphics_settings() -> void:
	var desired_star_count := int(SettingsManager.get_setting("background_stars", 110))
	while stars.size() < desired_star_count:
		stars.append(Vector3(player_position.x + randf_range(-1500.0, 1500.0), player_position.y + randf_range(-1000.0, 1000.0), randf_range(0.5, 2.2)))
	while stars.size() > desired_star_count:
		stars.pop_back()
	queue_redraw()

func _on_graphics_settings_changed() -> void:
	_sync_graphics_settings()

func _on_settings_menu_visibility_changed(is_open: bool) -> void:
	settings_menu_open = is_open
	joystick_active = false
	joystick_direction = Vector2.ZERO
	brake_active = false
	if is_instance_valid(hud):
		hud.call("cancel_controls")
	_sync_hud()

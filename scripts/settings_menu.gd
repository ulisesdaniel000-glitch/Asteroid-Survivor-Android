extends CanvasLayer

signal menu_visibility_changed(is_open: bool)

var overlay: ColorRect
var profile_option: OptionButton
var stars_slider: HSlider
var stars_value_label: Label
var asteroid_check: CheckBox
var nebula_check: CheckBox
var explosion_check: CheckBox
var fps_option: OptionButton

func _ready() -> void:
	_build_menu()
	SettingsManager.settings_changed.connect(_refresh_controls)
	_refresh_controls()

func _build_menu() -> void:
	var open_button := Button.new()
	open_button.text = "⚙"
	open_button.tooltip_text = "Graphics settings"
	open_button.custom_minimum_size = Vector2(58, 48)
	open_button.anchor_left = 1.0
	open_button.anchor_right = 1.0
	open_button.offset_left = -78.0
	open_button.offset_right = -20.0
	open_button.offset_top = 18.0
	open_button.offset_bottom = 66.0
	open_button.add_theme_font_size_override("font_size", 25)
	open_button.pressed.connect(_open_menu)
	add_child(open_button)

	overlay = ColorRect.new()
	overlay.color = Color(0.008, 0.014, 0.035, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -330.0
	panel.offset_top = -285.0
	panel.offset_right = 330.0
	panel.offset_bottom = 285.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.065, 0.12, 0.98)
	panel_style.border_color = Color(0.18, 0.62, 0.9, 0.9)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 26.0
	panel_style.content_margin_right = 26.0
	panel_style.content_margin_top = 22.0
	panel_style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var heading := Label.new()
	heading.text = "GRAPHICS CONFIGURATION"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color(0.55, 0.86, 1.0))
	layout.add_child(heading)

	var subtitle := Label.new()
	subtitle.text = "Choose a performance profile or fine-tune each option."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
	layout.add_child(subtitle)

	_add_separator(layout)
	_add_label(layout, "QUALITY PROFILE")
	profile_option = OptionButton.new()
	for profile_name in ["Low", "Medium", "High", "Ultra", "Custom"]:
		profile_option.add_item(profile_name)
	profile_option.item_selected.connect(_on_profile_selected)
	layout.add_child(profile_option)

	_add_separator(layout)
	_add_label(layout, "BACKGROUND DETAIL")
	var stars_row := HBoxContainer.new()
	var stars_label := Label.new()
	stars_label.text = "Star field density"
	stars_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stars_row.add_child(stars_label)
	stars_value_label = Label.new()
	stars_value_label.custom_minimum_size.x = 55
	stars_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stars_row.add_child(stars_value_label)
	layout.add_child(stars_row)
	stars_slider = HSlider.new()
	stars_slider.min_value = 20
	stars_slider.max_value = 180
	stars_slider.step = 5
	stars_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stars_slider.value_changed.connect(_on_stars_changed)
	layout.add_child(stars_slider)

	asteroid_check = CheckBox.new()
	asteroid_check.text = "Asteroid surface detail"
	asteroid_check.toggled.connect(func(value: bool): SettingsManager.set_setting("detailed_asteroids", value))
	layout.add_child(asteroid_check)

	nebula_check = CheckBox.new()
	nebula_check.text = "Nebula background glow"
	nebula_check.toggled.connect(func(value: bool): SettingsManager.set_setting("nebula_glow", value))
	layout.add_child(nebula_check)

	explosion_check = CheckBox.new()
	explosion_check.text = "Absorption and evolution effects"
	explosion_check.toggled.connect(func(value: bool): SettingsManager.set_setting("explosion_effects", value))
	layout.add_child(explosion_check)

	_add_separator(layout)
	_add_label(layout, "FRAME RATE LIMIT")
	fps_option = OptionButton.new()
	fps_option.add_item("30 FPS")
	fps_option.add_item("60 FPS")
	fps_option.item_selected.connect(_on_fps_selected)
	layout.add_child(fps_option)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	var close_button := Button.new()
	close_button.text = "APPLY AND CLOSE"
	close_button.custom_minimum_size = Vector2(190, 44)
	close_button.pressed.connect(_close_menu)
	footer.add_child(close_button)
	layout.add_child(footer)

func _add_label(parent: VBoxContainer, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.35, 0.76, 1.0))
	parent.add_child(label)

func _add_separator(parent: VBoxContainer) -> void:
	var line := HSeparator.new()
	parent.add_child(line)

func _open_menu() -> void:
	overlay.visible = true
	_refresh_controls()
	menu_visibility_changed.emit(true)

func _close_menu() -> void:
	overlay.visible = false
	menu_visibility_changed.emit(false)

func _on_profile_selected(index: int) -> void:
	var names := ["Low", "Medium", "High", "Ultra", "Custom"]
	if index < 4:
		SettingsManager.set_profile(names[index])
	elif index == 4:
		SettingsManager.set_custom_profile()
	_refresh_controls()

func _on_stars_changed(value: float) -> void:
	SettingsManager.set_setting("background_stars", int(value))
	stars_value_label.text = str(int(value))

func _on_fps_selected(index: int) -> void:
	SettingsManager.set_setting("fps_limit", 30 if index == 0 else 60)

func _refresh_controls() -> void:
	if not is_instance_valid(profile_option):
		return
	var profile_names := ["Low", "Medium", "High", "Ultra", "Custom"]
	var selected := profile_names.find(SettingsManager.current_profile)
	profile_option.select(maxi(0, selected))
	stars_slider.set_value_no_signal(float(SettingsManager.get_setting("background_stars", 110)))
	stars_value_label.text = str(int(SettingsManager.get_setting("background_stars", 110)))
	asteroid_check.set_pressed_no_signal(bool(SettingsManager.get_setting("detailed_asteroids", true)))
	nebula_check.set_pressed_no_signal(bool(SettingsManager.get_setting("nebula_glow", true)))
	explosion_check.set_pressed_no_signal(bool(SettingsManager.get_setting("explosion_effects", true)))
	fps_option.select(0 if int(SettingsManager.get_setting("fps_limit", 60)) == 30 else 1)

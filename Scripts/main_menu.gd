extends Control

@export var game_title: String = "SHIFT"
@export var menu_font: Font
@export var accent_color: Color = Color(0.2, 0.9, 1.0)
@export var background_color: Color = Color(0.07, 0.07, 0.1)
@export var title_font_size: int = 32
@export var button_font_size: int = 12
@export var hint_font_size: int = 8
@export var menu_button_size: Vector2 = Vector2(120.0, 24.0)
@export var level_button_size: Vector2 = Vector2(36.0, 26.0)
@export var level_columns: int = 7
@export var max_grid_height: float = 120.0
@export var controls_hint: String = "Left Shift: use power   Right Shift: switch power   Esc: menu"

var main_panel: Control
var level_panel: Control
var play_button: Button
var first_level_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if menu_font != null:
		var menu_theme := Theme.new()
		menu_theme.default_font = menu_font
		theme = menu_theme
	build_background()
	build_main_panel()
	build_level_panel()
	show_main()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and level_panel.visible:
		show_main()
		get_viewport().set_input_as_handled()


func build_background() -> void:
	var rect := ColorRect.new()
	rect.color = background_color
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func build_main_panel() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_panel = center
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)
	var title := Label.new()
	title.text = game_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", title_font_size)
	title.add_theme_color_override("font_color", accent_color)
	box.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 8.0)
	box.add_child(spacer)
	play_button = add_menu_button(box, "Play", on_play_pressed)
	add_menu_button(box, "Level Select", show_levels)
	if not OS.has_feature("web"):
		add_menu_button(box, "Quit", on_quit_pressed)
	var hint := Label.new()
	hint.text = controls_hint
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", hint_font_size)
	hint.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.5))
	box.add_child(hint)


func build_level_panel() -> void:
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	level_panel = center
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	var heading := Label.new()
	heading.text = "Select Level" if not LevelManager.level_paths.is_empty() else "No levels found"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", button_font_size + 6)
	heading.add_theme_color_override("font_color", accent_color)
	box.add_child(heading)
	var count := LevelManager.level_paths.size()
	var rows := ceili(float(count) / float(level_columns))
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(level_columns * (level_button_size.x + 4.0), minf(rows * (level_button_size.y + 4.0), max_grid_height))
	box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = level_columns
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for i in count:
		var button := Button.new()
		button.text = str(LevelManager.level_number(LevelManager.level_paths[i]))
		button.custom_minimum_size = level_button_size
		style_button(button)
		button.pressed.connect(on_level_pressed.bind(i))
		grid.add_child(button)
		if i == 0:
			first_level_button = button
	var back := add_menu_button(box, "Back", show_main)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func add_menu_button(parent: Control, label: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = menu_button_size
	style_button(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


func make_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_content_margin_all(4.0)
	return style


func style_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", button_font_size)
	button.add_theme_stylebox_override("normal", make_style(Color(0.12, 0.12, 0.18), Color(0.3, 0.3, 0.4)))
	button.add_theme_stylebox_override("hover", make_style(Color(0.16, 0.2, 0.28), accent_color))
	button.add_theme_stylebox_override("pressed", make_style(accent_color.darkened(0.5), accent_color))
	button.add_theme_stylebox_override("focus", make_style(Color(0.16, 0.2, 0.28), accent_color))


func show_main() -> void:
	main_panel.visible = true
	level_panel.visible = false
	play_button.grab_focus()


func show_levels() -> void:
	main_panel.visible = false
	level_panel.visible = true
	if first_level_button != null:
		first_level_button.grab_focus()


func on_play_pressed() -> void:
	LevelManager.start_game(0)


func on_level_pressed(index: int) -> void:
	LevelManager.start_game(index)


func on_quit_pressed() -> void:
	get_tree().quit()

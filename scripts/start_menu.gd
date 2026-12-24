extends CanvasLayer

const MENU_BACKGROUND := preload("res://Assets 1/b3c29f9f-5bac-4ce5-9a92-825182c4ec96.png")
const LOADING_PLANE := preload("res://assets/ui/loading_plane.tres")

var controller: Control
var manager: Node
var menu: VBoxContainer
var settings_screen: CenterContainer
var loading_screen: ColorRect
var loading_plane: AnimatedSprite2D
var generation_error: Label
var bar: ProgressBar
var stage: Label
var seed_input: SpinBox
var busy:=false
func setup(owner_node: Control,simulation: Node) -> void:
	controller=owner_node; manager=simulation; layer=80
	var backdrop := TextureRect.new()
	backdrop.texture = MENU_BACKGROUND
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var title := Label.new()
	title.text = ProjectSettings.get_setting("application/config/name")
	title.position = Vector2(48, 36)
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("outline_size", 5)
	backdrop.add_child(title)

	var margin := MarginContainer.new()
	backdrop.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 48)

	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 320
	stack.size_flags_horizontal = Control.SIZE_SHRINK_END
	stack.size_flags_vertical = Control.SIZE_SHRINK_END
	stack.add_theme_constant_override("separation", 18)
	margin.add_child(stack)

	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 6)
	stack.add_child(menu)
	button("Start Game", _open_settings)
	button("Resume city",func():
		if not manager.agents.is_empty(): hide(); manager.start())
	button("Scenario settings", _open_settings)
	button("Quit",func(): get_tree().quit())
	generation_error = Label.new()
	generation_error.custom_minimum_size.x = 320
	generation_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	generation_error.add_theme_color_override("font_outline_color", Color.BLACK)
	generation_error.add_theme_constant_override("outline_size", 5)
	stack.add_child(generation_error)
	generation_error.hide()
	_build_loading_screen()
	_build_settings_screen(backdrop)
	settings_screen.visibility_changed.connect(func(): title.visible = not settings_screen.visible)
	manager.world.progress_changed.connect(func(value: int,name: String):
		if busy: report(value*.70,"Map generation: "+name.capitalize()))

func _build_loading_screen() -> void:
	loading_screen = ColorRect.new()
	loading_screen.color = Color.BLACK
	add_child(loading_screen)
	loading_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	loading_screen.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	center.add_child(content)

	var animation_space := Control.new()
	animation_space.custom_minimum_size = Vector2(480, 276)
	content.add_child(animation_space)
	loading_plane = AnimatedSprite2D.new()
	loading_plane.sprite_frames = LOADING_PLANE
	loading_plane.scale = Vector2.ONE * 1.35
	animation_space.add_child(loading_plane)
	loading_plane.position = animation_space.size / 2.0
	animation_space.resized.connect(func(): loading_plane.position = animation_space.size / 2.0)

	stage = Label.new()
	stage.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(stage)
	bar = ProgressBar.new()
	bar.custom_minimum_size.y = 28
	content.add_child(bar)
	loading_screen.hide()

func _build_settings_screen(backdrop: TextureRect) -> void:
	settings_screen = CenterContainer.new()
	backdrop.add_child(settings_screen)
	settings_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 360)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.65)
	background.set_border_width_all(1)
	background.border_color = Color(1, 1, 1, 0.25)
	background.content_margin_left = 28
	background.content_margin_right = 28
	background.content_margin_top = 24
	background.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", background)
	settings_screen.add_child(panel)
	var fields := VBoxContainer.new()
	fields.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fields.add_theme_constant_override("separation", 12)
	panel.add_child(fields)

	var heading := Label.new()
	heading.text = "Settings"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 30)
	fields.add_child(heading)
	var label := Label.new()
	label.text = "World seed"
	fields.add_child(label)
	seed_input = SpinBox.new()
	seed_input.min_value = 0
	seed_input.max_value = 2147483646
	seed_input.value = 42
	fields.add_child(seed_input)

	var start := Button.new()
	start.text = "Start Game"
	start.pressed.connect(func():
		seed_input.apply()
		manager.world.current.clear()
		controller._start_map_view())
	fields.add_child(start)
	var advanced := Button.new()
	advanced.text = "Advanced scenario settings"
	advanced.pressed.connect(func():
		seed_input.apply()
		hide()
		controller._show_drawer("settings"))
	fields.add_child(advanced)
	var back := Button.new()
	back.text = "Back to main menu"
	back.pressed.connect(close_settings)
	fields.add_child(back)
	settings_screen.hide()

func _open_settings() -> void:
	menu.hide()
	generation_error.hide()
	settings_screen.show()
	seed_input.get_line_edit().grab_focus()

func close_settings() -> void:
	seed_input.apply()
	settings_screen.hide()
	menu.show()

func restore_settings() -> void:
	if settings_screen.visible:
		show()
		seed_input.get_line_edit().grab_focus()

func button(text: String,callback: Callable) -> void:
	var node := Button.new()
	node.text = text
	node.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	node.custom_minimum_size.y = 42
	node.add_theme_font_size_override("font_size", 24)
	node.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	node.add_theme_constant_override("outline_size", 5)
	var opacity_by_state := {"normal": 0.55, "hover": 0.7, "pressed": 0.8, "hover_pressed": 0.8, "disabled": 0.45}
	for state in opacity_by_state:
		var background := StyleBoxFlat.new()
		background.bg_color = Color(0, 0, 0, opacity_by_state[state])
		background.content_margin_left = 16
		background.content_margin_right = 16
		node.add_theme_stylebox_override(state, background)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(color, Color.WHITE)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.pressed.connect(callback)
	menu.add_child(node)
func begin() -> void:
	settings_screen.hide()
	generation_error.hide()
	busy = true
	show()
	menu.hide()
	bar.value = 0
	stage.text = "Preparing world generation"
	loading_plane.play("loading")
	loading_screen.show()
func report(value: float,text: String) -> void:
	bar.value=maxf(bar.value,value); stage.text=text
func fail(message: String) -> void:
	busy = false
	loading_screen.hide()
	loading_plane.stop()
	generation_error.text = message
	generation_error.show()
	menu.show()
func finish() -> void:
	report(100, "Ready")
	await get_tree().process_frame
	busy = false
	hide()
	loading_screen.hide()
	loading_plane.stop()
	menu.show()
func open() -> void:
	if busy: return
	manager.pause(); show(); menu.show(); generation_error.hide()

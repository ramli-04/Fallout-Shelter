extends PanelContainer
## Days include both construction and deployment. No defenses are applied here.
const OPTIONS := [
	["Wooden wall", 3], ["Reinforced wall", 5], ["Minefield", 3], ["Trenches", 3],
	["Barricades", 1], ["Watchtower", 4], ["Reinforced gate", 2], ["Alarm bells", 1]
]
const WIDTH := 360
const GOLD := Color("#e9bd74")
const PAPER := Color("#fff0ce")
const MUTED := Color("#b8b7a8")
var rows: Array[Button] = []
var total: Label
var count_label: Label
var days := 0

func _box(fill: Color, border: Color, thickness: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(thickness)
	box.set_corner_radius_all(radius)
	return box

func _text(parent: Control, value: String, size: int, color: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.6
		label.add_theme_font_override("font",font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _rule(parent: Control) -> void:
	var line := ColorRect.new()
	line.color = Color("#65563f")
	line.custom_minimum_size.y = 1
	parent.add_child(line)

func _ready() -> void:
	custom_minimum_size.x = WIDTH
	var panel := _box(Color("#191f1dfc"),Color("#94774b"),2,7)
	panel.shadow_color = Color("#00000088")
	panel.shadow_size = 14
	panel.shadow_offset = Vector2(0,6)
	panel.content_margin_left = 20
	panel.content_margin_right = 20
	panel.content_margin_top = 20
	panel.content_margin_bottom = 18
	add_theme_stylebox_override("panel",panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",7)
	add_child(list)
	_text(list,"V I L L A G E   C O U N C I L",13,GOLD,true)
	_text(list,"Defense plans",28,PAPER,true)
	_text(list,"Time to build and deploy",15,MUTED)
	_rule(list)
	for option in OPTIONS:
		var row := Button.new()
		row.toggle_mode = true
		row.custom_minimum_size.y = 45
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.accessibility_name = "%s, %d days" % option
		for state in ["normal","hover","pressed","hover_pressed","focus"]:
			var fill := Color.TRANSPARENT
			if "pressed" in state: fill = Color("#364736")
			elif state=="hover": fill = Color("#343934")
			row.add_theme_stylebox_override(state,_box(fill,GOLD,1 if state=="focus" else 0,4))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,Control.PRESET_MODE_MINSIZE,7)
		line.add_theme_constant_override("separation",11)
		var check := Panel.new()
		check.custom_minimum_size = Vector2(17,17)
		check.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		check.mouse_filter = Control.MOUSE_FILTER_IGNORE
		check.focus_mode = Control.FOCUS_NONE
		var normal := _box(Color("#242d29"),Color("#afa68b"),2,3)
		var checked := _box(GOLD,GOLD,1,3)
		check.add_theme_stylebox_override("panel",normal)
		check.draw.connect(func():
			if row.button_pressed:
				check.draw_polyline(PackedVector2Array([Vector2(3,8),Vector2(7,12),Vector2(14,5)]),Color("#19231d"),2.5,true)
		)
		line.add_child(check)
		var caption := _text(line,option[0],17,PAPER)
		caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_text(line,_days(option[1]),16,GOLD,true)
		list.add_child(row)
		rows.append(row)
		row.toggled.connect(func(on):
			check.add_theme_stylebox_override("panel",checked if on else normal)
			check.queue_redraw()
			_refresh()
		)
	_rule(list)
	var footer := HBoxContainer.new()
	footer.custom_minimum_size.y = 42
	list.add_child(footer)
	count_label = _text(footer,"",16,MUTED)
	count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total = _text(footer,"",21,GOLD,true)
	_text(list,"Total assumes one project at a time.",14,MUTED)
	_refresh()

func _days(n: int) -> String:
	return "%d day" % n if n==1 else "%d days" % n

func _refresh() -> void:
	days = 0
	var count := 0
	for i in rows.size():
		if rows[i].button_pressed:
			days += OPTIONS[i][1]
			count += 1
	total.text = _days(days)
	count_label.text = "%d of %d selected" % [count,rows.size()]

extends Node2D

var caption := ""
var hint := ""
var size := Vector2.ZERO
var accent := Color.WHITE
var hit_target: TouchScreenButton

func configure(label: String, input_action: StringName, center: Vector2, button_size: Vector2, tint: Color) -> void:
	caption = label
	position = center
	size = button_size
	accent = tint
	hit_target = TouchScreenButton.new()
	var hit_area := RectangleShape2D.new()
	hit_area.size = size
	hit_target.shape = hit_area
	hit_target.shape_centered = false
	hit_target.shape_visible = false
	hit_target.action = input_action
	hit_target.pressed.connect(queue_redraw)
	hit_target.released.connect(queue_redraw)
	add_child(hit_target)

func set_caption(label: String) -> void:
	if caption != label:
		caption = label
		queue_redraw()

func set_interactive(interactive: bool) -> void:
	if hit_target.visible != interactive:
		hit_target.visible = interactive
		queue_redraw()

func _draw() -> void:
	var interactive := hit_target.visible
	var pressed := hit_target.is_pressed()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(accent.darkened(0.65), 0.96) if pressed else Color("#191529df")
	box.border_color = accent if pressed else Color(accent, 0.72 if interactive else 0.38)
	box.set_border_width_all(2)
	box.set_corner_radius_all(13)
	box.anti_aliasing = true
	draw_style_box(box, Rect2(-size * 0.5, size))
	var tint := Color("#fff5ee") if interactive else Color("#bfb0c8")
	if hint.is_empty():
		_label(caption, 0.0, 24 if caption.length() == 1 else 15, tint)
	else:
		_label(caption, -7.0, 22, tint)
		_label(hint, 13.0, 10, tint)

func _label(value: String, center_y: float, font_size: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var baseline := center_y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(-size.x * 0.5, baseline), value, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, tint)

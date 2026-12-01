extends TouchScreenButton

var caption := ""
var size := Vector2.ZERO
var accent := Color.WHITE

func configure(label: String, input_action: StringName, center: Vector2, button_size: Vector2, tint: Color) -> void:
	caption = label
	action = input_action
	position = center
	size = button_size
	accent = tint
	var hit_area := RectangleShape2D.new()
	hit_area.size = size
	shape = hit_area
	shape_centered = false
	shape_visible = false
	pressed.connect(queue_redraw)
	released.connect(queue_redraw)

func set_caption(label: String) -> void:
	if caption != label:
		caption = label
		queue_redraw()

func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(accent.darkened(0.65), 0.96) if is_pressed() else Color("#191529df")
	box.border_color = accent if is_pressed() else Color(accent, 0.72)
	box.set_border_width_all(2)
	box.set_corner_radius_all(13)
	box.anti_aliasing = true
	draw_style_box(box, Rect2(-size * 0.5, size))
	var font := ThemeDB.fallback_font
	var font_size := 24 if caption.length() == 1 else 15
	var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(-size.x * 0.5, baseline), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color("#fff5ee"))

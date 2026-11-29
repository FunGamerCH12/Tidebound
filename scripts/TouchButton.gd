extends Control
class_name TouchButton

signal pressed

var text := ""
var held := false
var toggled := false
var enabled := true
var bg := Color(0.04, 0.2, 0.27, 0.88)
var fg := Color.WHITE
var font_size := 20
var align_left := false

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_to_group("tb")

func set_text(t: String) -> void:
    if t != text:
        text = t
        queue_redraw()

func set_held(v: bool) -> void:
    held = v
    queue_redraw()

func _draw() -> void:
    var style := StyleBoxFlat.new()
    var c := bg
    if toggled:
        c = Color(0.1, 0.5, 0.55, 0.95)
    if not enabled:
        c = Color(0.12, 0.14, 0.16, 0.8)
    if held:
        c = c.lightened(0.35)
    style.bg_color = c
    style.set_corner_radius_all(14)
    style.set_border_width_all(2)
    style.border_color = Color(0.55, 0.88, 0.91, 0.75) if enabled else Color(0.4, 0.45, 0.5, 0.6)
    draw_style_box(style, Rect2(Vector2.ZERO, size))
    var font := ThemeDB.fallback_font
    var lines := text.split("\n")
    var lh := font.get_height(font_size)
    var y := (size.y - lh * lines.size()) * 0.5 + font.get_ascent(font_size)
    var col := fg if enabled else Color(0.6, 0.65, 0.7)
    for line in lines:
        if align_left:
            draw_string(font, Vector2(14, y), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, font_size, col)
        else:
            draw_string(font, Vector2(0, y), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, col)
        y += lh

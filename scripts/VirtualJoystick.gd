extends Control
class_name VirtualJoystick

var output: Vector2 = Vector2.ZERO
var touch_index: int = -1
var knob: Vector2 = Vector2.ZERO
var radius: float = 78.0

func _init() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func begin(index: int, pos: Vector2) -> void:
    touch_index = index
    move(index, pos)

func move(index: int, pos: Vector2) -> void:
    if index != touch_index:
        return
    var d := pos - (global_position + size * 0.5)
    if d.length() > radius:
        d = d.normalized() * radius
    knob = d
    output = Vector2(d.x / radius, -d.y / radius)
    queue_redraw()

func end(index: int) -> void:
    if index != touch_index:
        return
    touch_index = -1
    output = Vector2.ZERO
    knob = Vector2.ZERO
    queue_redraw()

func _draw() -> void:
    var c := size * 0.5
    draw_circle(c, radius, Color(0.03, 0.12, 0.17, 0.38))
    draw_arc(c, radius, 0.0, TAU, 64, Color(0.75, 0.95, 1.0, 0.55), 3.0)
    draw_circle(c + knob, 34.0, Color(0.75, 0.93, 0.95, 0.78))

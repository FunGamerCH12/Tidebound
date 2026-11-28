extends Control
class_name VirtualJoystick

var output: Vector2 = Vector2.ZERO
var touch_index: int = -1
var knob: Vector2 = Vector2.ZERO
var radius: float = 70.0

func _ready() -> void:
    custom_minimum_size = Vector2(180, 180)
    mouse_filter = Control.MOUSE_FILTER_STOP

func _gui_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed and touch_index == -1:
            touch_index = event.index
            _update_knob(event.position)
        elif not event.pressed and event.index == touch_index:
            touch_index = -1
            output = Vector2.ZERO
            knob = Vector2.ZERO
            queue_redraw()
    elif event is InputEventScreenDrag and event.index == touch_index:
        _update_knob(event.position)

func _update_knob(pos: Vector2) -> void:
    var delta := pos - size * 0.5
    if delta.length() > radius:
        delta = delta.normalized() * radius
    knob = delta
    output = Vector2(delta.x / radius, -delta.y / radius)
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, radius, Color(0.03, 0.12, 0.17, 0.38))
    draw_arc(center, radius, 0.0, TAU, 64, Color(0.75, 0.95, 1.0, 0.55), 3.0)
    draw_circle(center + knob, 32.0, Color(0.75, 0.93, 0.95, 0.78))

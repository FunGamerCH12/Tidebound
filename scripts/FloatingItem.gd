extends Area3D
class_name FloatingItem

var item_name: String = "Kayu"
var amount: int = 1
var phase: float = 0.0
var base_y: float = -0.12
var collected: bool = false

func _ready() -> void:
    add_to_group("floating_items")
    phase = randf() * TAU
    base_y = position.y

func _process(delta: float) -> void:
    if collected:
        return
    phase += delta
    position.y = base_y + sin(phase * 1.3) * 0.10
    rotate_y(delta * 0.25)

func collect() -> void:
    if collected:
        return
    collected = true
    GameState.add_item(item_name, amount)
    queue_free()

extends Node

signal inventory_changed

var inventory: Dictionary = {"Kayu": 0, "Plastik": 0, "Jerami": 0, "Benih": 0}
var stats: Dictionary = {"nyawa": 100.0, "lapar": 100.0, "haus": 100.0, "oksigen": 100.0}

func add_item(item_name: String, amount: int = 1) -> void:
    inventory[item_name] = int(inventory.get(item_name, 0)) + amount
    inventory_changed.emit()

func get_inventory_text() -> String:
    var lines: PackedStringArray = []
    for key in inventory.keys():
        lines.append("%s: %d" % [key, inventory[key]])
    return "\n".join(lines)

func save_game() -> void:
    var file := FileAccess.open("user://tidebound_save.json", FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify({"inventory": inventory, "stats": stats}))

func load_game() -> void:
    if not FileAccess.file_exists("user://tidebound_save.json"):
        return
    var file := FileAccess.open("user://tidebound_save.json", FileAccess.READ)
    if not file:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary:
        inventory = parsed.get("inventory", inventory)
        stats = parsed.get("stats", stats)
        inventory_changed.emit()

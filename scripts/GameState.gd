extends Node

signal inventory_changed
signal stats_changed
signal notice(text: String)

const SAVE_PATH := "user://tidebound_save.json"
const SLOTS := 20
const HOTBAR := 5
const DAY_LENGTH := 420.0

const ITEMS := {
    "kayu": {"n": "Kayu", "c": Color(0.55, 0.32, 0.14), "t": "res"},
    "plastik": {"n": "Plastik", "c": Color(0.95, 0.72, 0.18), "t": "res"},
    "jerami": {"n": "Jerami", "c": Color(0.85, 0.75, 0.36), "t": "res"},
    "daun": {"n": "Daun", "c": Color(0.2, 0.62, 0.28), "t": "res"},
    "batu": {"n": "Batu", "c": Color(0.55, 0.56, 0.58), "t": "res"},
    "besi": {"n": "Besi", "c": Color(0.62, 0.66, 0.72), "t": "res"},
    "tali": {"n": "Tali", "c": Color(0.78, 0.66, 0.42), "t": "res"},
    "pasir": {"n": "Pasir", "c": Color(0.9, 0.82, 0.55), "t": "res"},
    "liat": {"n": "Tanah Liat", "c": Color(0.62, 0.45, 0.36), "t": "res"},
    "rumput_laut": {"n": "Rumput Laut", "c": Color(0.15, 0.5, 0.3), "t": "res"},
    "kerang": {"n": "Kerang", "c": Color(0.95, 0.85, 0.85), "t": "res"},
    "bibit": {"n": "Bibit Kentang", "c": Color(0.45, 0.75, 0.3), "t": "res"},
    "kentang": {"n": "Kentang", "c": Color(0.8, 0.65, 0.35), "t": "food", "f": 8.0, "raw": true},
    "ikan_mentah": {"n": "Ikan Mentah", "c": Color(0.6, 0.75, 0.85), "t": "food", "f": 10.0, "h": -3.0, "raw": true},
    "kentang_panggang": {"n": "Kentang Panggang", "c": Color(0.85, 0.55, 0.2), "t": "food", "f": 28.0},
    "ikan_panggang": {"n": "Ikan Panggang", "c": Color(0.85, 0.5, 0.3), "t": "food", "f": 32.0},
    "gelas": {"n": "Gelas Kosong", "c": Color(0.8, 0.9, 0.95), "t": "cup"},
    "air_asin": {"n": "Air Asin", "c": Color(0.3, 0.55, 0.75), "t": "drink", "d": 6.0, "h": -12.0},
    "air_tawar": {"n": "Air Tawar", "c": Color(0.5, 0.85, 1.0), "t": "drink", "d": 40.0},
    "palu": {"n": "Palu", "c": Color(0.7, 0.7, 0.75), "t": "tool"},
    "kapak": {"n": "Kapak", "c": Color(0.75, 0.55, 0.3), "t": "tool"},
    "tombak": {"n": "Tombak", "c": Color(0.85, 0.85, 0.7), "t": "tool"},
    "pancing": {"n": "Pancing", "c": Color(0.5, 0.8, 0.6), "t": "tool"},
    "dayung": {"n": "Dayung", "c": Color(0.7, 0.45, 0.25), "t": "tool"},
}

const RECIPES := {
    "kapak": {"cost": {"kayu": 3, "plastik": 2}},
    "tali": {"cost": {"jerami": 3}},
    "gelas": {"cost": {"plastik": 2}},
    "tombak": {"cost": {"kayu": 3, "plastik": 1, "besi": 1}},
    "pancing": {"cost": {"kayu": 2, "tali": 2, "plastik": 1}},
    "dayung": {"cost": {"kayu": 4, "tali": 1}},
}

const PARTS := {
    "fondasi": {"n": "Fondasi", "cost": {"kayu": 2, "plastik": 1}, "hp": 100.0},
    "dinding": {"n": "Dinding", "cost": {"kayu": 2}, "hp": 60.0},
    "atap": {"n": "Atap", "cost": {"kayu": 2, "jerami": 2}, "hp": 50.0},
    "meja_riset": {"n": "Meja Riset", "cost": {"kayu": 5, "plastik": 3, "tali": 1}, "hp": 60.0},
    "layar": {"n": "Layar", "cost": {"kayu": 4, "jerami": 6}, "hp": 60.0},
    "jaring": {"n": "Jaring Penangkap", "cost": {"kayu": 2, "tali": 3}, "hp": 40.0},
    "penyuling": {"n": "Penyuling Air", "cost": {"kayu": 6, "plastik": 6, "besi": 2}, "hp": 60.0},
    "panggangan": {"n": "Panggangan", "cost": {"kayu": 4, "besi": 1, "batu": 2}, "hp": 60.0},
    "petak": {"n": "Petak Tanam", "cost": {"kayu": 4, "jerami": 2}, "hp": 40.0},
    "peti": {"n": "Peti", "cost": {"kayu": 6}, "hp": 60.0},
}

const RESEARCH := {
    "tombak": {"plastik": 3}, "pancing": {"plastik": 3}, "dayung": {"plastik": 2},
    "layar": {"plastik": 4}, "jaring": {"plastik": 3}, "penyuling": {"plastik": 6},
    "panggangan": {"plastik": 4}, "petak": {"plastik": 3}, "peti": {"plastik": 2},
}

var slots: Array = []
var stats := {"nyawa": 100.0, "lapar": 100.0, "haus": 100.0, "oksigen": 100.0}
var unlocked := {}
var equipped := 0
var play_time := 0.0

func _ready() -> void:
    reset_new_game()

func reset_new_game() -> void:
    slots = []
    for i in SLOTS:
        slots.append(null)
    stats = {"nyawa": 100.0, "lapar": 100.0, "haus": 100.0, "oksigen": 100.0}
    unlocked = {"kapak": true, "tali": true, "gelas": true, "fondasi": true, "dinding": true, "atap": true, "meja_riset": true}
    equipped = 0
    play_time = 0.0
    add_item("palu", 1)
    add_item("kayu", 8)
    add_item("plastik", 5)
    add_item("jerami", 6)
    inventory_changed.emit()

func item_name(id: String) -> String:
    return str(ITEMS[id]["n"]) if ITEMS.has(id) else id

func item_type(id: String) -> String:
    return str(ITEMS[id]["t"]) if ITEMS.has(id) else "res"

func stack_max(id: String) -> int:
    return 1 if item_type(id) == "tool" else 30

func add_item(id: String, amount: int = 1) -> int:
    if not ITEMS.has(id):
        return amount
    var left := amount
    var cap := stack_max(id)
    if cap > 1:
        for s in slots:
            if s != null and s["id"] == id and int(s["n"]) < cap:
                var t := mini(cap - int(s["n"]), left)
                s["n"] = int(s["n"]) + t
                left -= t
                if left <= 0:
                    break
    while left > 0:
        var idx := slots.find(null)
        if idx == -1:
            break
        var t2 := mini(cap, left)
        slots[idx] = {"id": id, "n": t2}
        left -= t2
    inventory_changed.emit()
    return left

func count(id: String) -> int:
    var total := 0
    for s in slots:
        if s != null and s["id"] == id:
            total += int(s["n"])
    return total

func remove_item(id: String, amount: int = 1) -> bool:
    if count(id) < amount:
        return false
    var left := amount
    for i in range(slots.size() - 1, -1, -1):
        var s = slots[i]
        if s != null and s["id"] == id:
            var t := mini(int(s["n"]), left)
            s["n"] = int(s["n"]) - t
            left -= t
            if int(s["n"]) <= 0:
                slots[i] = null
            if left <= 0:
                break
    inventory_changed.emit()
    return true

func has_items(cost: Dictionary) -> bool:
    for id in cost.keys():
        if count(str(id)) < int(cost[id]):
            return false
    return true

func spend(cost: Dictionary) -> bool:
    if not has_items(cost):
        return false
    for id in cost.keys():
        remove_item(str(id), int(cost[id]))
    return true

func cost_text(cost: Dictionary) -> String:
    var parts: PackedStringArray = []
    for id in cost.keys():
        parts.append("%s %d" % [item_name(str(id)), int(cost[id])])
    return ", ".join(parts)

func swap_slots(a: int, b: int) -> void:
    var tmp = slots[a]
    slots[a] = slots[b]
    slots[b] = tmp
    inventory_changed.emit()

func equipped_id() -> String:
    var s = slots[equipped] if equipped < slots.size() else null
    return str(s["id"]) if s != null else ""

func change_stat(key: String, amount: float) -> void:
    stats[key] = clampf(float(stats[key]) + amount, 0.0, 100.0)

func use_slot(i: int) -> String:
    var s = slots[i]
    if s == null:
        return ""
    var id: String = s["id"]
    var d: Dictionary = ITEMS[id]
    var t: String = d["t"]
    if t == "tool":
        if i < HOTBAR:
            equipped = i
            inventory_changed.emit()
            return "%s dipegang" % d["n"]
        return "Pindahkan ke slot hotbar (baris atas)"
    if t == "food" or t == "drink":
        remove_item(id, 1)
        change_stat("lapar", float(d.get("f", 0.0)))
        change_stat("haus", float(d.get("d", 0.0)))
        change_stat("nyawa", float(d.get("h", 0.0)))
        if t == "drink":
            add_item("gelas", 1)
        Audio.play("drink" if t == "drink" else "eat")
        stats_changed.emit()
        return "%s dipakai" % d["n"]
    if t == "cup":
        if i < HOTBAR:
            equipped = i
            inventory_changed.emit()
        return "Gelas dipegang: bidik laut lalu tekan AKSI"
    return ""

func save_game(extra: Dictionary) -> void:
    var data := {"v": 1, "slots": slots, "stats": stats, "unlocked": unlocked, "equipped": equipped, "time": play_time, "extra": extra}
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify(data))

func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)

func delete_save() -> void:
    if has_save():
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func load_game() -> Dictionary:
    if not has_save():
        return {}
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return {}
    var data = JSON.parse_string(f.get_as_text())
    if not (data is Dictionary) or not data.has("slots"):
        return {}
    slots = []
    for s in data["slots"]:
        if s is Dictionary and ITEMS.has(str(s.get("id", ""))):
            slots.append({"id": str(s["id"]), "n": int(s["n"])})
        else:
            slots.append(null)
    while slots.size() < SLOTS:
        slots.append(null)
    for k in stats.keys():
        stats[k] = float(data.get("stats", {}).get(k, 100.0))
    unlocked = {}
    for k in data.get("unlocked", {}).keys():
        unlocked[str(k)] = true
    equipped = clampi(int(data.get("equipped", 0)), 0, HOTBAR - 1)
    play_time = float(data.get("time", 0.0))
    inventory_changed.emit()
    stats_changed.emit()
    var extra = data.get("extra", {})
    return extra if extra is Dictionary else {}

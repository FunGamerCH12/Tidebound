extends Node3D
class_name Raft

signal destroyed

const CELL := 2.0
const GROW_TIME := 100.0
const EDGE := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]

var parts := {}
var mats := {}
var ghost: Node3D = null
var ghost_sig := ""
var ghost_ok: StandardMaterial3D
var ghost_bad: StandardMaterial3D

func _ready() -> void:
    ghost_ok = _ghost_mat(Color(0.25, 1.0, 0.45, 0.45))
    ghost_bad = _ghost_mat(Color(1.0, 0.25, 0.2, 0.45))

func _ghost_mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    return m

func _mat(c: Color) -> StandardMaterial3D:
    var k := c.to_html()
    if not mats.has(k):
        var m := StandardMaterial3D.new()
        m.albedo_color = c
        m.roughness = 0.9
        mats[k] = m
    return mats[k]

func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = _mat(color)
    mi.position = pos
    mi.rotation_degrees = rot
    parent.add_child(mi)
    return mi

func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, color: Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var cm := CylinderMesh.new()
    cm.top_radius = r
    cm.bottom_radius = r
    cm.height = h
    cm.radial_segments = 10
    mi.mesh = cm
    mi.material_override = _mat(color)
    mi.position = pos
    parent.add_child(mi)
    return mi

static func key_of(type: String, x: int, z: int, e: int) -> String:
    return "%s:%d:%d:%d" % [type, x, z, e]

static func edge_from_offset(dx: float, dz: float) -> int:
    if absf(dx) > absf(dz):
        return 1 if dx > 0.0 else 3
    return 0 if dz > 0.0 else 2

func _visual(type: String, e: int) -> Node3D:
    var n := Node3D.new()
    var wood := Color(0.55, 0.32, 0.14)
    match type:
        "fondasi":
            _box(n, Vector3(CELL - 0.06, 0.4, CELL - 0.06), Vector3(0, 0.05, 0), wood)
            for i in 3:
                _box(n, Vector3(CELL - 0.1, 0.03, 0.07), Vector3(0, 0.26, -0.6 + i * 0.6), Color(0.38, 0.2, 0.08))
        "dinding":
            var off: Vector3 = EDGE[e] * (CELL * 0.5 - 0.07)
            var ry := 0.0 if e % 2 == 0 else 90.0
            _box(n, Vector3(CELL, 2.0, 0.14), off + Vector3(0, 1.25, 0), Color(0.62, 0.4, 0.2), Vector3(0, ry, 0))
        "atap":
            _box(n, Vector3(CELL, 0.12, CELL), Vector3(0, 2.35, 0), Color(0.82, 0.7, 0.33))
            for sx in [-1.0, 1.0]:
                for sz in [-1.0, 1.0]:
                    _box(n, Vector3(0.1, 2.1, 0.1), Vector3(sx * (CELL * 0.5 - 0.08), 1.3, sz * (CELL * 0.5 - 0.08)), Color(0.45, 0.28, 0.12))
        "meja_riset":
            _box(n, Vector3(1.3, 0.1, 0.8), Vector3(0, 0.95, 0), Color(0.7, 0.5, 0.3))
            for dx in [-0.55, 0.55]:
                for dz in [-0.3, 0.3]:
                    _box(n, Vector3(0.1, 0.7, 0.1), Vector3(dx, 0.6, dz), Color(0.4, 0.25, 0.12))
            _box(n, Vector3(0.4, 0.06, 0.3), Vector3(0.2, 1.03, 0), Color(0.2, 0.4, 0.8))
        "layar":
            _cyl(n, 0.07, 3.8, Vector3(0, 2.15, 0), Color(0.4, 0.26, 0.12))
            _box(n, Vector3(1.7, 2.2, 0.05), Vector3(0.9, 2.5, 0), Color(0.95, 0.95, 0.9))
        "jaring":
            _box(n, Vector3(CELL - 0.3, 0.02, CELL - 0.3), Vector3(0, 0.3, 0), Color(0.85, 0.9, 0.8))
            for s in [-1.0, 1.0]:
                _box(n, Vector3(CELL - 0.3, 0.1, 0.06), Vector3(0, 0.33, s * (CELL * 0.5 - 0.15)), Color(0.4, 0.26, 0.12))
                _box(n, Vector3(0.06, 0.1, CELL - 0.3), Vector3(s * (CELL * 0.5 - 0.15), 0.33, 0), Color(0.4, 0.26, 0.12))
        "penyuling":
            _box(n, Vector3(0.8, 0.9, 0.8), Vector3(0, 0.7, 0), Color(0.6, 0.64, 0.7))
            _cyl(n, 0.3, 0.5, Vector3(0, 1.4, 0), Color(0.3, 0.6, 0.85))
        "panggangan":
            _box(n, Vector3(1.0, 0.55, 0.7), Vector3(0, 0.52, 0), Color(0.25, 0.25, 0.28))
            _box(n, Vector3(1.1, 0.06, 0.8), Vector3(0, 0.82, 0), Color(0.5, 0.5, 0.55))
            _box(n, Vector3(0.5, 0.05, 0.3), Vector3(0, 0.76, 0), Color(0.95, 0.35, 0.1))
        "petak":
            _box(n, Vector3(CELL - 0.5, 0.3, CELL - 0.5), Vector3(0, 0.4, 0), Color(0.35, 0.22, 0.12))
            var plant := Node3D.new()
            plant.name = "plant"
            plant.position = Vector3(0, 0.55, 0)
            plant.visible = false
            for i in 3:
                var mi := MeshInstance3D.new()
                var sm := SphereMesh.new()
                sm.radius = 0.2
                sm.height = 0.4
                mi.mesh = sm
                mi.material_override = _mat(Color(0.3, 0.7, 0.25))
                mi.position = Vector3(-0.4 + i * 0.4, 0.1, 0)
                plant.add_child(mi)
            n.add_child(plant)
        "peti":
            _box(n, Vector3(0.95, 0.6, 0.65), Vector3(0, 0.55, 0), Color(0.5, 0.3, 0.12))
            _box(n, Vector3(1.0, 0.1, 0.7), Vector3(0, 0.88, 0), Color(0.85, 0.7, 0.2))
    return n

func _collision(type: String, e: int) -> CollisionShape3D:
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    match type:
        "fondasi":
            bs.size = Vector3(CELL, 0.4, CELL)
            cs.position = Vector3(0, 0.05, 0)
        "dinding":
            bs.size = Vector3(CELL, 2.2, 0.16)
            var off: Vector3 = EDGE[e] * (CELL * 0.5 - 0.07)
            cs.position = off + Vector3(0, 1.2, 0)
            cs.rotation_degrees.y = 0.0 if e % 2 == 0 else 90.0
        "atap":
            bs.size = Vector3(CELL, 0.12, CELL)
            cs.position = Vector3(0, 2.35, 0)
        "meja_riset":
            bs.size = Vector3(1.3, 1.0, 0.8)
            cs.position = Vector3(0, 0.75, 0)
        "layar":
            bs.size = Vector3(0.5, 3.6, 0.5)
            cs.position = Vector3(0, 2.0, 0)
        "penyuling":
            bs.size = Vector3(0.8, 1.0, 0.8)
            cs.position = Vector3(0, 0.75, 0)
        "panggangan":
            bs.size = Vector3(1.0, 0.6, 0.7)
            cs.position = Vector3(0, 0.55, 0)
        "peti":
            bs.size = Vector3(0.95, 0.6, 0.65)
            cs.position = Vector3(0, 0.55, 0)
        _:
            cs.free()
            return null
    cs.shape = bs
    return cs

func has_foundation(c: Vector2i) -> bool:
    return parts.has(key_of("fondasi", c.x, c.y, -1))

func foundation_keys() -> Array:
    var out: Array = []
    for k in parts.keys():
        if parts[k]["type"] == "fondasi":
            out.append(k)
    return out

func has_part(key: String) -> bool:
    return parts.has(key)

func part_global_pos(key: String) -> Vector3:
    return (parts[key]["node"] as Node3D).global_position

func center_global() -> Vector3:
    var keys := foundation_keys()
    if keys.is_empty():
        return global_position
    var sum := Vector3.ZERO
    for k in keys:
        sum += (parts[k]["node"] as Node3D).global_position
    return sum / float(keys.size())

func part_type(key: String) -> String:
    return str(parts[key]["type"]) if parts.has(key) else ""

func part_cell(key: String) -> Vector2i:
    return Vector2i(int(parts[key]["x"]), int(parts[key]["z"]))

func hp_text(key: String) -> String:
    if not parts.has(key):
        return ""
    var p: Dictionary = parts[key]
    return "%s %d%%" % [GameState.PARTS[p["type"]]["n"], int(100.0 * float(p["hp"]) / float(p["max"]))]

func sail_count() -> int:
    var n := 0
    for k in parts.keys():
        if parts[k]["type"] == "layar":
            n += 1
    return n

func nearest_foundation_cell(local_pos: Vector3) -> Vector2i:
    return Vector2i(roundi(local_pos.x / CELL), roundi(local_pos.z / CELL))

func placement_check(type: String, c: Vector2i, e: int) -> String:
    if not GameState.PARTS.has(type):
        return "Pilih bagian dulu"
    if not GameState.unlocked.has(type):
        return "Belum diriset"
    if not GameState.has_items(GameState.PARTS[type]["cost"]):
        return "Bahan kurang"
    if type == "fondasi":
        if has_foundation(c):
            return "Sudah ada fondasi"
        var adj := foundation_keys().is_empty()
        for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
            if has_foundation(c + d):
                adj = true
        return "" if adj else "Harus menempel rakit"
    if not has_foundation(c):
        return "Butuh fondasi di bawahnya"
    if type == "dinding" or type == "atap":
        return "Sudah ada" if parts.has(key_of(type, c.x, c.y, e if type == "dinding" else -1)) else ""
    for k in parts.keys():
        var p: Dictionary = parts[k]
        if int(p["x"]) == c.x and int(p["z"]) == c.y and not (p["type"] in ["fondasi", "dinding", "atap"]):
            return "Petak sudah terisi"
    return ""

func place(type: String, c: Vector2i, e: int) -> String:
    var why := placement_check(type, c, e)
    if why != "":
        return why
    GameState.spend(GameState.PARTS[type]["cost"])
    _add_part(type, c, e if type == "dinding" else -1, float(GameState.PARTS[type]["hp"]), {})
    Audio.play("build")
    return ""

func _add_part(type: String, c: Vector2i, e: int, hp: float, data: Dictionary) -> void:
    var key := key_of(type, c.x, c.y, e)
    if parts.has(key):
        return
    var node := StaticBody3D.new()
    node.collision_layer = 5
    node.collision_mask = 0
    node.position = Vector3(c.x * CELL, 0, c.y * CELL)
    node.add_child(_visual(type, e))
    var cs := _collision(type, e)
    if cs != null:
        node.add_child(cs)
    node.set_meta("key", key)
    add_child(node)
    var p := {"type": type, "x": c.x, "z": c.y, "e": e, "hp": hp, "max": float(GameState.PARTS[type]["hp"]), "node": node, "d": data}
    parts[key] = p
    if type == "petak":
        _update_crop(p)

func damage_part(key: String, amount: float) -> void:
    if not parts.has(key):
        return
    parts[key]["hp"] = float(parts[key]["hp"]) - amount
    if float(parts[key]["hp"]) <= 0.0:
        GameState.notice.emit("%s hancur digigit hiu!" % GameState.PARTS[parts[key]["type"]]["n"])
        remove_part(key, false)
    else:
        GameState.notice.emit("Hiu menggigit! %s" % hp_text(key))

func repair(key: String) -> String:
    if not parts.has(key):
        return "Tidak ada bagian di bidikan"
    var p: Dictionary = parts[key]
    if float(p["hp"]) >= float(p["max"]):
        return "Sudah utuh"
    if not GameState.remove_item("kayu", 1):
        return "Butuh 1 kayu"
    p["hp"] = p["max"]
    Audio.play("build")
    return "%s diperbaiki" % GameState.PARTS[p["type"]]["n"]

func remove_part(key: String, refund: bool) -> void:
    if not parts.has(key):
        return
    var p: Dictionary = parts[key]
    if p["type"] == "fondasi":
        for k in parts.keys():
            if k != key and int(parts[k]["x"]) == int(p["x"]) and int(parts[k]["z"]) == int(p["z"]):
                _erase(k, refund)
    _erase(key, refund)
    if foundation_keys().is_empty():
        destroyed.emit()

func _erase(key: String, refund: bool) -> void:
    var p: Dictionary = parts[key]
    if refund:
        var cost: Dictionary = GameState.PARTS[p["type"]]["cost"]
        for id in cost.keys():
            var n := floori(float(cost[id]) * 0.5)
            if n > 0:
                GameState.add_item(str(id), n)
    (p["node"] as Node3D).queue_free()
    parts.erase(key)

func set_ghost(type: String, c: Vector2i, e: int, ok: bool) -> void:
    var sig := "%s:%d" % [type, e]
    if ghost == null or sig != ghost_sig:
        clear_ghost()
        ghost = _visual(type, e)
        add_child(ghost)
        ghost_sig = sig
    ghost.position = Vector3(c.x * CELL, 0, c.y * CELL)
    ghost.visible = true
    _apply_ghost(ghost, ok)

func _apply_ghost(n: Node, ok: bool) -> void:
    for ch in n.get_children():
        if ch is MeshInstance3D:
            ch.material_override = ghost_ok if ok else ghost_bad
        _apply_ghost(ch, ok)

func clear_ghost() -> void:
    if ghost != null:
        ghost.queue_free()
        ghost = null
        ghost_sig = ""

func _update_crop(p: Dictionary) -> void:
    var plant := (p["node"] as Node3D).get_node_or_null("plant") as Node3D
    if plant == null:
        return
    var d: Dictionary = p["d"]
    var s := int(d.get("s", 0))
    plant.visible = s > 0
    if s == 1:
        plant.scale = Vector3.ONE * (0.3 + 0.7 * clampf(float(d.get("t", 0.0)) / GROW_TIME, 0.0, 1.0))
    elif s == 2:
        plant.scale = Vector3.ONE * 1.25

func _process(delta: float) -> void:
    for key in parts.keys():
        var p: Dictionary = parts[key]
        var d: Dictionary = p["d"]
        match p["type"]:
            "jaring":
                for it in get_tree().get_nodes_in_group("floating_items"):
                    var fi := it as FloatingItem
                    if fi != null and fi.puller == null and fi.global_position.distance_to((p["node"] as Node3D).global_position) < 3.4:
                        fi.pull_to(p["node"])
            "panggangan", "penyuling":
                if float(d.get("t", 0.0)) > 0.0:
                    d["t"] = float(d["t"]) - delta
                    if float(d["t"]) <= 0.0:
                        d["t"] = 0.0
                        for id in d.get("out", []):
                            GameState.add_item(str(id), 1)
                        d["out"] = []
                        GameState.notice.emit("Hasil %s masuk ke tas" % GameState.PARTS[p["type"]]["n"])
                        Audio.play("pick")
            "petak":
                if int(d.get("s", 0)) == 1:
                    d["t"] = float(d.get("t", 0.0)) + delta
                    if float(d["t"]) >= GROW_TIME:
                        d["s"] = 2
                        GameState.notice.emit("Kentang siap dipanen!")
                    _update_crop(p)

func interact(key: String) -> Dictionary:
    if not parts.has(key):
        return {"msg": ""}
    var p: Dictionary = parts[key]
    var d: Dictionary = p["d"]
    match p["type"]:
        "meja_riset":
            return {"msg": "", "open": "riset"}
        "peti":
            return {"msg": "", "open": "peti", "key": key}
        "panggangan":
            if float(d.get("t", 0.0)) > 0.0:
                return {"msg": "Sedang memanggang..."}
            var raws: Array = []
            for id in ["kentang", "ikan_mentah"]:
                var n := mini(GameState.count(id), 3 - raws.size())
                for i in n:
                    raws.append(id)
            if raws.is_empty():
                return {"msg": "Butuh kentang atau ikan mentah"}
            if not GameState.remove_item("kayu", 1):
                return {"msg": "Butuh 1 kayu sebagai bahan bakar"}
            var outs: Array = []
            for id in raws:
                GameState.remove_item(id, 1)
                outs.append("kentang_panggang" if id == "kentang" else "ikan_panggang")
            d["t"] = 6.0
            d["out"] = outs
            return {"msg": "Memanggang %d makanan..." % outs.size()}
        "penyuling":
            if float(d.get("t", 0.0)) > 0.0:
                return {"msg": "Sedang menyuling..."}
            var n2 := mini(GameState.count("air_asin"), 3)
            if n2 <= 0:
                return {"msg": "Butuh Air Asin (isi gelas di laut)"}
            if not GameState.remove_item("kayu", 1):
                return {"msg": "Butuh 1 kayu sebagai bahan bakar"}
            GameState.remove_item("air_asin", n2)
            var outs2: Array = []
            for i in n2:
                outs2.append("air_tawar")
            d["t"] = 8.0
            d["out"] = outs2
            return {"msg": "Menyuling %d air..." % n2}
        "petak":
            var s := int(d.get("s", 0))
            if s == 0:
                if not GameState.remove_item("bibit", 1):
                    return {"msg": "Butuh Bibit Kentang"}
                d["s"] = 1
                d["t"] = 0.0
                _update_crop(p)
                return {"msg": "Bibit ditanam"}
            if s == 1:
                return {"msg": "Tumbuh... %d detik lagi" % int(GROW_TIME - float(d.get("t", 0.0)))}
            GameState.add_item("kentang", randi_range(2, 3))
            GameState.add_item("bibit", 1)
            d["s"] = 0
            d["t"] = 0.0
            _update_crop(p)
            return {"msg": "Panen kentang! (+bibit)"}
    return {"msg": ""}

func interactable_near(world_pos: Vector3, radius: float) -> String:
    var best := ""
    var bd := radius
    for k in parts.keys():
        var t: String = parts[k]["type"]
        if t in ["meja_riset", "peti", "panggangan", "penyuling", "petak"]:
            var d := (parts[k]["node"] as Node3D).global_position.distance_to(Vector3(world_pos.x, 0.0, world_pos.z))
            if d < bd:
                bd = d
                best = k
    return best

func serialize() -> Array:
    var out: Array = []
    for k in parts.keys():
        var p: Dictionary = parts[k]
        out.append({"type": p["type"], "x": p["x"], "z": p["z"], "e": p["e"], "hp": p["hp"], "d": p["d"]})
    return out

func deserialize(arr: Array) -> void:
    for k in parts.keys():
        (parts[k]["node"] as Node3D).queue_free()
    parts.clear()
    for r in arr:
        if r is Dictionary and GameState.PARTS.has(str(r.get("type", ""))):
            var d = r.get("d", {})
            _add_part(str(r["type"]), Vector2i(int(r["x"]), int(r["z"])), int(r["e"]), float(r["hp"]), d if d is Dictionary else {})
    if foundation_keys().is_empty():
        new_game_layout()

func new_game_layout() -> void:
    for k in parts.keys():
        (parts[k]["node"] as Node3D).queue_free()
    parts.clear()
    for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
        _add_part("fondasi", c, -1, 100.0, {})

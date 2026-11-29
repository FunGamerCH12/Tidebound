extends Node3D
class_name Harvestable

var kind := "palm"
var hp := 4.0

const LOOT := [["kayu", 2, 4], ["plastik", 2, 3], ["besi", 1, 2], ["jerami", 2, 3], ["bibit", 1, 2], ["tali", 1, 2]]

func setup(k: String) -> void:
    kind = k
    add_to_group("harvestables")
    if k in ["pasir", "liat", "rumput", "kerang"]:
        add_to_group("seabed")
    hp = 4.0 if (k == "palm" or k == "rock") else 1.0
    _build()

func title() -> String:
    match kind:
        "palm": return "Pohon Palem"
        "rock": return "Batu"
        "bush": return "Semak"
        "plant": return "Kentang Liar"
        "chest": return "Peti Harta"
        "pasir": return "Pasir"
        "liat": return "Tanah Liat"
        "rumput": return "Rumput Laut"
        "kerang": return "Kerang"
    return kind

static func _mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.9
    return m

func _add_mesh(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = _mat(color)
    mi.position = pos
    mi.rotation_degrees = rot
    add_child(mi)
    return mi

func _box(size: Vector3) -> BoxMesh:
    var b := BoxMesh.new()
    b.size = size
    return b

func _sphere(r: float, squash: float = 1.0) -> SphereMesh:
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2.0 * squash
    return s

func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
    var c := CylinderMesh.new()
    c.top_radius = rt
    c.bottom_radius = rb
    c.height = h
    c.radial_segments = 8
    return c

func _build() -> void:
    match kind:
        "palm":
            _add_mesh(_cyl(0.14, 0.22, 3.2), Color(0.45, 0.3, 0.16), Vector3(0, 1.6, 0), Vector3(0, 0, randf_range(-6, 6)))
            for i in 6:
                var leaf := _add_mesh(_box(Vector3(2.0, 0.05, 0.55)), Color(0.16, 0.55, 0.22), Vector3(0, 3.2, 0))
                leaf.rotation_degrees = Vector3(0, i * 60.0, -18)
                leaf.translate_object_local(Vector3(0.9, 0, 0))
        "rock":
            var s := randf_range(0.7, 1.2)
            _add_mesh(_sphere(0.7 * s, 0.8), Color(0.5, 0.52, 0.55), Vector3(0, 0.3 * s, 0))
        "bush":
            _add_mesh(_sphere(0.55, 0.9), Color(0.18, 0.5, 0.22), Vector3(0, 0.4, 0))
        "plant":
            for i in 3:
                _add_mesh(_sphere(0.25, 0.8), Color(0.3, 0.65, 0.25), Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)))
            _add_mesh(_sphere(0.1), Color(0.95, 0.85, 0.3), Vector3(0, 0.5, 0))
        "chest":
            _add_mesh(_box(Vector3(0.9, 0.55, 0.6)), Color(0.45, 0.26, 0.1), Vector3(0, 0.28, 0))
            _add_mesh(_box(Vector3(0.95, 0.12, 0.65)), Color(0.85, 0.7, 0.2), Vector3(0, 0.58, 0))
        "pasir":
            _add_mesh(_sphere(0.6, 0.35), Color(0.9, 0.82, 0.55), Vector3(0, 0.1, 0))
        "liat":
            _add_mesh(_sphere(0.5, 0.45), Color(0.6, 0.42, 0.34), Vector3(0, 0.12, 0))
        "rumput":
            for i in 4:
                _add_mesh(_cyl(0.03, 0.06, 1.2), Color(0.12, 0.5, 0.28), Vector3(randf_range(-0.25, 0.25), 0.6, randf_range(-0.25, 0.25)))
        "kerang":
            _add_mesh(_sphere(0.3, 0.5), Color(0.95, 0.85, 0.85), Vector3(0, 0.1, 0))

func _give(id: String, n: int) -> String:
    GameState.add_item(id, n)
    return "+%d %s" % [n, GameState.item_name(id)]

func interact(tool_id: String) -> String:
    var bonus := 1 if tool_id == "kapak" else 0
    Audio.play("pick")
    match kind:
        "palm":
            hp -= 1.0 + float(bonus)
            var msg := _give("kayu", 1 + bonus)
            if randf() < 0.5:
                msg += ", " + _give("daun", 1)
            if hp <= 0.0:
                msg += " (pohon tumbang)"
                queue_free()
            return msg
        "rock":
            hp -= 1.0 + float(bonus)
            var msg2 := _give("batu", 1 + bonus)
            if hp <= 0.0:
                queue_free()
            return msg2
        "bush":
            var m3 := _give("daun", 2)
            if randf() < 0.35:
                m3 += ", " + _give("bibit", 1)
            queue_free()
            return m3
        "plant":
            var m4 := _give("kentang", 2) + ", " + _give("bibit", 1)
            queue_free()
            return m4
        "chest":
            var picks := LOOT.duplicate()
            picks.shuffle()
            var got: PackedStringArray = []
            for i in 3:
                var row: Array = picks[i]
                got.append(_give(str(row[0]), randi_range(int(row[1]), int(row[2]))))
            queue_free()
            return "Peti: " + ", ".join(got)
        "pasir":
            queue_free()
            return _give("pasir", 2)
        "liat":
            queue_free()
            return _give("liat", 2)
        "rumput":
            queue_free()
            return _give("rumput_laut", 2)
        "kerang":
            var m5 := _give("kerang", 1)
            if randf() < 0.25:
                m5 += ", " + _give("besi", 1)
            queue_free()
            return m5
    return ""

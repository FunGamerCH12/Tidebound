extends Node3D
class_name FloatingItem

var id := "kayu"
var amount := 1
var flow := Vector3.ZERO
var phase := 0.0
var puller: Node3D = null
var rope: MeshInstance3D = null

const LOOT := [["kayu", 2, 4], ["plastik", 1, 3], ["besi", 1, 2], ["jerami", 1, 3], ["bibit", 1, 1], ["kentang", 1, 2], ["tali", 1, 1], ["batu", 1, 2]]

func setup(item_id: String, amt: int, flow_v: Vector3) -> void:
    id = item_id
    amount = amt
    flow = flow_v
    phase = randf() * TAU
    add_to_group("floating_items")
    add_child(_visual(item_id))

static func _mat(c: Color, metal: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.8
    m.metallic = metal
    return m

func _visual(item_id: String) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    match item_id:
        "kayu":
            var b := BoxMesh.new()
            b.size = Vector3(0.95, 0.16, 0.26)
            mi.mesh = b
            mi.material_override = _mat(Color(0.5, 0.28, 0.11))
        "plastik":
            var c := CapsuleMesh.new()
            c.radius = 0.14
            c.height = 0.52
            mi.mesh = c
            mi.rotation_degrees = Vector3(0, 0, 90)
            mi.material_override = _mat(Color(0.95, 0.72, 0.18))
        "jerami":
            var b2 := BoxMesh.new()
            b2.size = Vector3(0.55, 0.16, 0.42)
            mi.mesh = b2
            mi.material_override = _mat(Color(0.85, 0.75, 0.36))
        "besi":
            var b3 := BoxMesh.new()
            b3.size = Vector3(0.42, 0.2, 0.32)
            mi.mesh = b3
            mi.material_override = _mat(Color(0.6, 0.64, 0.7), 0.8)
        "daun":
            var b4 := BoxMesh.new()
            b4.size = Vector3(0.7, 0.04, 0.42)
            mi.mesh = b4
            mi.material_override = _mat(Color(0.2, 0.62, 0.28))
        "tong":
            var cy := CylinderMesh.new()
            cy.top_radius = 0.38
            cy.bottom_radius = 0.38
            cy.height = 0.8
            mi.mesh = cy
            mi.material_override = _mat(Color(0.18, 0.4, 0.78))
        _:
            var s := SphereMesh.new()
            s.radius = 0.2
            s.height = 0.4
            mi.mesh = s
            mi.material_override = _mat(Color(0.8, 0.8, 0.8))
    return mi

func _process(delta: float) -> void:
    if puller != null:
        if not is_instance_valid(puller):
            puller = null
            return
        var target := puller.global_position + Vector3(0, 1.0, 0)
        global_position = global_position.move_toward(target, 16.0 * delta)
        _draw_rope(target)
        if global_position.distance_to(target) < 0.7:
            _finish()
        return
    position += flow * delta
    position.y = -0.06 + sin(phase + Time.get_ticks_msec() * 0.0018) * 0.05
    rotate_y(delta * 0.2)

func pull_to(who: Node3D) -> void:
    if puller != null:
        return
    puller = who
    rope = MeshInstance3D.new()
    rope.mesh = ImmediateMesh.new()
    rope.top_level = true
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color = Color(0.95, 0.9, 0.7)
    rope.material_override = m
    add_child(rope)

func _draw_rope(to: Vector3) -> void:
    if rope == null:
        return
    var im := rope.mesh as ImmediateMesh
    im.clear_surfaces()
    im.surface_begin(Mesh.PRIMITIVE_LINES)
    im.surface_add_vertex(puller.global_position + Vector3(0, 1.2, 0))
    im.surface_add_vertex(global_position)
    im.surface_end()

func _finish() -> void:
    var text := ""
    if id == "tong":
        var picks := LOOT.duplicate()
        picks.shuffle()
        var got: PackedStringArray = []
        for i in 3:
            var row: Array = picks[i]
            var n := randi_range(int(row[1]), int(row[2]))
            GameState.add_item(str(row[0]), n)
            got.append("%d %s" % [n, GameState.item_name(str(row[0]))])
        text = "Tong dibuka: " + ", ".join(got)
    else:
        var left := GameState.add_item(id, amount)
        text = "+%d %s" % [amount - left, GameState.item_name(id)] if left < amount else "Tas penuh!"
    GameState.notice.emit(text)
    Audio.play("pick")
    queue_free()

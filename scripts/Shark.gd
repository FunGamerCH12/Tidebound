extends Node3D
class_name Shark

var hp := 100.0
var raft: Node3D
var player: Node3D
var state := "circle"
var t := 0.0
var life := 0.0
var angle := 0.0
var bite_cd := 1.5
var target_key := ""
var flash := 0.0
var body_mat: StandardMaterial3D

func _ready() -> void:
    add_to_group("sharks")
    angle = randf() * TAU
    body_mat = StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.4, 0.46, 0.52)
    body_mat.roughness = 0.6
    var body := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 1.0
    sm.height = 2.0
    body.mesh = sm
    body.scale = Vector3(2.0, 0.5, 0.7)
    body.position.y = -0.25
    body.material_override = body_mat
    add_child(body)
    var fin := MeshInstance3D.new()
    var fm := CylinderMesh.new()
    fm.top_radius = 0.0
    fm.bottom_radius = 0.3
    fm.height = 0.95
    fm.radial_segments = 4
    fin.mesh = fm
    fin.position = Vector3(0.1, 0.2, 0)
    fin.scale = Vector3(1.4, 1.0, 0.3)
    fin.material_override = body_mat
    add_child(fin)
    var tail := MeshInstance3D.new()
    var tm := CylinderMesh.new()
    tm.top_radius = 0.0
    tm.bottom_radius = 0.35
    tm.height = 0.9
    tm.radial_segments = 4
    tail.mesh = tm
    tail.rotation_degrees = Vector3(0, 0, 90)
    tail.position = Vector3(-2.1, -0.1, 0)
    tail.scale = Vector3(1.0, 1.0, 0.3)
    tail.material_override = body_mat
    add_child(tail)

func _steer(to: Vector3, spd: float, delta: float) -> void:
    var d := to - global_position
    d.y = 0.0
    if d.length() > 0.05:
        d = d.normalized()
        global_position += d * spd * delta
        rotation.y = lerp_angle(rotation.y, atan2(-d.z, d.x), clampf(delta * 5.0, 0.0, 1.0))
    global_position.y = -0.05

func _process(delta: float) -> void:
    if raft == null or not is_instance_valid(raft):
        queue_free()
        return
    life += delta
    t += delta
    bite_cd -= delta
    if flash > 0.0:
        flash -= delta
        body_mat.albedo_color = Color(0.9, 0.3, 0.25) if flash > 0.0 else Color(0.4, 0.46, 0.52)
    var c: Vector3 = raft.call("center_global")
    if life > 75.0 and state != "flee":
        state = "flee"
    var swimmer: bool = player != null and bool(player.get("swimming"))
    if swimmer and state != "flee":
        var pd := player.global_position.distance_to(global_position)
        if pd < 16.0:
            _steer(player.global_position, 5.5, delta)
            if pd < 2.2 and bite_cd <= 0.0:
                bite_cd = 2.2
                player.call("hurt", 14.0)
                Audio.play("bite")
            return
    match state:
        "circle":
            angle += delta * 0.5
            _steer(c + Vector3(cos(angle), 0, sin(angle)) * 9.0, 5.0, delta)
            if t > 6.0:
                var keys: Array = raft.call("foundation_keys")
                if keys.is_empty():
                    state = "flee"
                else:
                    target_key = str(keys.pick_random())
                    state = "attack"
                    t = 0.0
        "attack":
            if not bool(raft.call("has_part", target_key)):
                state = "circle"
                t = 0.0
                return
            var tp: Vector3 = raft.call("part_global_pos", target_key)
            _steer(tp, 6.5, delta)
            if global_position.distance_to(Vector3(tp.x, global_position.y, tp.z)) < 2.2 and bite_cd <= 0.0:
                bite_cd = 3.0
                raft.call("damage_part", target_key, 25.0)
                Audio.play("bite")
                state = "retreat"
                t = 0.0
            elif t > 14.0:
                state = "circle"
                t = 0.0
        "retreat":
            _steer(global_position + (global_position - c).normalized() * 6.0, 6.0, delta)
            if t > 2.5:
                state = "circle"
                t = 0.0
        "flee":
            _steer(global_position + (global_position - c).normalized() * 6.0, 7.5, delta)
            if global_position.distance_to(c) > 50.0:
                queue_free()

func hit(dmg: float) -> void:
    hp -= dmg
    flash = 0.25
    Audio.play("hit")
    if hp <= 0.0:
        GameState.add_item("ikan_mentah", 2)
        GameState.notice.emit("Hiu kabur terluka parah! +2 Ikan Mentah")
        queue_free()
    elif hp < 35.0:
        state = "flee"

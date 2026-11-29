extends CharacterBody3D
class_name Player

var move_input := Vector2.ZERO
var cam_yaw := 0.0
var want_jump := false
var swim_up := false
var swim_down := false
var swimming := false
var head_under := false
var hurt_flash := 0.0

func _ready() -> void:
    collision_layer = 1
    collision_mask = 1
    floor_snap_length = 0.6
    floor_max_angle = deg_to_rad(50.0)
    var skin := StandardMaterial3D.new()
    skin.albedo_color = Color(0.92, 0.63, 0.43)
    var suit := StandardMaterial3D.new()
    suit.albedo_color = Color(0.93, 0.45, 0.2)
    var body := MeshInstance3D.new()
    var cap := CapsuleMesh.new()
    cap.radius = 0.32
    cap.height = 1.4
    body.mesh = cap
    body.material_override = suit
    body.position.y = 0.75
    add_child(body)
    var head := MeshInstance3D.new()
    var sm := SphereMesh.new()
    sm.radius = 0.24
    sm.height = 0.48
    head.mesh = sm
    head.material_override = skin
    head.position.y = 1.55
    add_child(head)
    var pack := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.4, 0.5, 0.2)
    pack.mesh = bm
    pack.material_override = _dark()
    pack.position = Vector3(0, 0.95, 0.3)
    add_child(pack)
    var cs := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.5
    cs.shape = shape
    cs.position.y = 0.78
    add_child(cs)

func _dark() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.2, 0.22, 0.25)
    return m

func hurt(amount: float) -> void:
    GameState.change_stat("nyawa", -amount)
    hurt_flash = 0.45
    Audio.play("hurt")

func climb_onto(pos: Vector3) -> void:
    global_position = pos + Vector3(0, 0.4, 0)
    velocity = Vector3.ZERO
    swimming = false
    Audio.play("splash")

func _physics_process(delta: float) -> void:
    hurt_flash = maxf(0.0, hurt_flash - delta)
    var fwd := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
    var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
    var dir := right * move_input.x + fwd * move_input.y
    if dir.length() > 1.0:
        dir = dir.normalized()
    var was := swimming
    if not swimming and global_position.y < -0.45:
        swimming = true
    elif swimming and global_position.y > -0.2:
        swimming = false
    if swimming and not was:
        Audio.play("splash")
    if swimming:
        velocity.x = dir.x * 2.8
        velocity.z = dir.z * 2.8
        var vy := (-0.85 - global_position.y) * 3.0
        if swim_down:
            vy = -3.0
        elif swim_up:
            vy = 3.0
        elif (is_on_wall() or is_on_floor()) and dir.length() > 0.2 and global_position.y > -2.5:
            vy = maxf(vy, 2.4)
        velocity.y = vy
    else:
        velocity.x = dir.x * 4.2
        velocity.z = dir.z * 4.2
        if is_on_floor():
            velocity.y = -0.5
            if want_jump:
                velocity.y = 6.2
        else:
            velocity.y -= 18.0 * delta
    want_jump = false
    move_and_slide()
    head_under = global_position.y + 1.55 < -0.05

extends Node3D

const JOYSTICK = preload("res://scripts/VirtualJoystick.gd")
const ITEM = preload("res://scripts/FloatingItem.gd")
const OCEAN_SHADER = preload("res://assets/ocean.gdshader")

var raft: StaticBody3D
var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var joystick: VirtualJoystick
var status_label: Label
var inventory_label: Label
var notice_label: Label
var sun: DirectionalLight3D
var ocean_material: ShaderMaterial
var elapsed := 0.0
var spawn_timer := 0.0
var daylight := 0.8
var inventory_visible := false
var looking := false
var last_touch := Vector2.ZERO

func _ready() -> void:
    randomize()
    _build_world()
    _build_player()
    _build_ui()
    GameState.load_game()
    GameState.inventory_changed.connect(_refresh_inventory)
    _refresh_inventory()
    for i in range(8):
        _spawn_item()

func _build_world() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.10, 0.38, 0.65)
    sky_mat.sky_horizon_color = Color(0.72, 0.86, 0.91)
    sky_mat.ground_bottom_color = Color(0.05, 0.13, 0.18)
    sky_mat.ground_horizon_color = Color(0.42, 0.57, 0.61)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.7
    world.environment = env
    add_child(world)

    sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.2
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    add_child(sun)

    var sea := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(300, 300)
    plane.subdivide_width = 100
    plane.subdivide_depth = 100
    sea.mesh = plane
    ocean_material = ShaderMaterial.new()
    ocean_material.shader = OCEAN_SHADER
    sea.material_override = ocean_material
    sea.position.y = -0.48
    add_child(sea)

    raft = StaticBody3D.new()
    raft.name = "Rakit"
    var deck := MeshInstance3D.new()
    var deck_mesh := BoxMesh.new()
    deck_mesh.size = Vector3(4.8, 0.34, 4.8)
    deck.mesh = deck_mesh
    var wood := StandardMaterial3D.new()
    wood.albedo_color = Color(0.55, 0.31, 0.14)
    wood.roughness = 0.9
    deck.material_override = wood
    raft.add_child(deck)
    var deck_collision := CollisionShape3D.new()
    var deck_shape := BoxShape3D.new()
    deck_shape.size = Vector3(4.8, 0.34, 4.8)
    deck_collision.shape = deck_shape
    raft.add_child(deck_collision)
    for i in range(4):
        var plank := MeshInstance3D.new()
        var plank_mesh := BoxMesh.new()
        plank_mesh.size = Vector3(4.65, 0.06, 0.12)
        plank.mesh = plank_mesh
        plank.position = Vector3(0, 0.21, -1.65 + i * 1.1)
        plank.material_override = wood
        raft.add_child(plank)
    add_child(raft)

func _build_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Pemain"
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.32
    capsule.height = 1.45
    body.mesh = capsule
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.95, 0.72, 0.42)
    body.material_override = body_mat
    body.position.y = 0.75
    player.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.24
    head_mesh.height = 0.48
    head.mesh = head_mesh
    var head_mat := StandardMaterial3D.new()
    head_mat.albedo_color = Color(0.92, 0.63, 0.43)
    head.material_override = head_mat
    head.position.y = 1.58
    player.add_child(head)

    var shape_node := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.45
    shape_node.shape = shape
    shape_node.position.y = 0.75
    player.add_child(shape_node)
    player.position = Vector3(0, 0.2, 0)
    add_child(player)

    camera_pivot = Node3D.new()
    camera_pivot.position = Vector3(0, 1.25, 0)
    player.add_child(camera_pivot)
    camera = Camera3D.new()
    camera.position = Vector3(0, 3.0, 6.6)
    camera.rotation_degrees.x = -18
    camera.current = true
    camera_pivot.add_child(camera)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    joystick = JOYSTICK.new()
    joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    joystick.position = Vector2(28, -205)
    joystick.size = Vector2(180, 180)
    root.add_child(joystick)

    status_label = Label.new()
    status_label.position = Vector2(24, 18)
    status_label.add_theme_font_size_override("font_size", 22)
    status_label.add_theme_color_override("font_color", Color.WHITE)
    root.add_child(status_label)

    inventory_label = Label.new()
    inventory_label.position = Vector2(24, 55)
    inventory_label.add_theme_font_size_override("font_size", 16)
    inventory_label.add_theme_color_override("font_color", Color(0.88, 0.97, 1.0))
    root.add_child(inventory_label)

    notice_label = Label.new()
    notice_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    notice_label.position = Vector2(-190, -82)
    notice_label.size = Vector2(380, 42)
    notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    notice_label.add_theme_font_size_override("font_size", 18)
    notice_label.add_theme_color_override("font_color", Color(1.0, 0.91, 0.61))
    notice_label.text = "Dekati barang hanyut lalu tekan AMBIL."
    root.add_child(notice_label)

    _make_button(root, "AMBIL", Vector2(-150, -164), Vector2(118, 64), _collect_nearby)
    _make_button(root, "LOMPAT", Vector2(-285, -92), Vector2(112, 58), _jump)
    _make_button(root, "TAS", Vector2(-145, -88), Vector2(90, 54), _toggle_inventory)
    _make_button(root, "SIMPAN", Vector2(-125, 18), Vector2(100, 48), _save_game)

func _make_button(parent: Control, caption: String, offset: Vector2, button_size: Vector2, action: Callable) -> void:
    var button := Button.new()
    button.text = caption
    button.size = button_size
    button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    button.position = offset
    button.add_theme_font_size_override("font_size", 17)
    button.add_theme_color_override("font_color", Color.WHITE)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.04, 0.20, 0.27, 0.9)
    style.set_corner_radius_all(16)
    style.set_border_width_all(1)
    style.border_color = Color(0.55, 0.88, 0.91, 0.7)
    button.add_theme_stylebox_override("normal", style)
    button.pressed.connect(action)
    parent.add_child(button)

func _physics_process(delta: float) -> void:
    _move_player(delta)
    elapsed += delta
    raft.position.y = sin(elapsed * 0.8) * 0.10
    raft.rotation.z = sin(elapsed * 0.55) * 0.012
    raft.rotation.x = cos(elapsed * 0.62) * 0.012
    spawn_timer += delta
    if spawn_timer > 6.0:
        spawn_timer = 0.0
        _spawn_item()
    daylight = 0.55 + 0.45 * sin(elapsed * 0.0022 - PI * 0.5)
    sun.light_energy = 0.35 + daylight * 1.0
    ocean_material.set_shader_parameter("daylight", daylight)
    status_label.text = "TIDEB0UND  •  HARI %d" % (1 + int(elapsed / 240.0))

func _process(_delta: float) -> void:
    if inventory_visible:
        inventory_label.text = "INVENTARIS\n" + GameState.get_inventory_text()
    else:
        inventory_label.text = "Barang terkumpul: %d" % _total_items()

func _move_player(delta: float) -> void:
    var input_vec: Vector2 = joystick.output
    var forward := -camera.global_basis.z
    forward.y = 0.0
    forward = forward.normalized()
    var right := camera.global_basis.x
    right.y = 0.0
    right = right.normalized()
    var direction := (right * input_vec.x + forward * input_vec.y).normalized()
    player.velocity.x = direction.x * 3.8
    player.velocity.z = direction.z * 3.8
    if not player.is_on_floor():
        player.velocity.y -= 18.0 * delta
    else:
        player.velocity.y = -0.2
    player.move_and_slide()
    player.position.x = clampf(player.position.x, -2.0, 2.0)
    player.position.z = clampf(player.position.z, -2.0, 2.0)

func _input(event: InputEvent) -> void:
    var screen_width := get_viewport().get_visible_rect().size.x
    if event is InputEventScreenTouch:
        if event.pressed and event.position.x > screen_width * 0.48:
            looking = true
            last_touch = event.position
        elif not event.pressed:
            looking = false
    elif event is InputEventScreenDrag and looking:
        var delta_pos: Vector2 = event.position - last_touch
        last_touch = event.position
        camera_pivot.rotation.y -= delta_pos.x * 0.006
        camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - delta_pos.y * 0.004, -0.65, 0.35)

func _spawn_item() -> void:
    var names := ["Kayu", "Plastik", "Jerami", "Benih"]
    var item: FloatingItem = ITEM.new()
    item.item_name = names[randi() % names.size()]
    item.amount = 2 if randf() < 0.12 else 1
    var visual := MeshInstance3D.new()
    var mat := StandardMaterial3D.new()
    match item.item_name:
        "Kayu":
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.85, 0.18, 0.22)
            visual.mesh = mesh
            mat.albedo_color = Color(0.48, 0.25, 0.10)
        "Plastik":
            var mesh := SphereMesh.new()
            mesh.radius = 0.24
            mesh.height = 0.42
            visual.mesh = mesh
            mat.albedo_color = Color(0.94, 0.67, 0.18)
        "Jerami":
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.48, 0.18, 0.38)
            visual.mesh = mesh
            mat.albedo_color = Color(0.82, 0.72, 0.35)
        _:
            var mesh := SphereMesh.new()
            mesh.radius = 0.20
            mesh.height = 0.36
            visual.mesh = mesh
            mat.albedo_color = Color(0.24, 0.72, 0.39)
    visual.material_override = mat
    item.add_child(visual)
    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.55
    collision.shape = sphere
    item.add_child(collision)
    var angle := randf() * TAU
    var distance := randf_range(5.0, 10.0)
    item.position = Vector3(cos(angle) * distance, -0.12, sin(angle) * distance)
    add_child(item)

func _collect_nearby() -> void:
    var closest: FloatingItem = null
    var best_distance := 4.0
    for node in get_tree().get_nodes_in_group("floating_items"):
        if node is FloatingItem and not node.collected:
            var distance := player.global_position.distance_to(node.global_position)
            if distance < best_distance:
                best_distance = distance
                closest = node
    if closest:
        var name := closest.item_name
        closest.collect()
        _show_notice("Berhasil mengambil %s." % name)
    else:
        _show_notice("Dekati barang hanyut terlebih dahulu.")

func _jump() -> void:
    if player.is_on_floor():
        player.velocity.y = 5.8

func _toggle_inventory() -> void:
    inventory_visible = not inventory_visible
    _refresh_inventory()

func _refresh_inventory() -> void:
    if inventory_label:
        inventory_label.text = "INVENTARIS\n" + GameState.get_inventory_text() if inventory_visible else "Barang terkumpul: %d" % _total_items()

func _total_items() -> int:
    var total := 0
    for value in GameState.inventory.values():
        total += int(value)
    return total

func _save_game() -> void:
    GameState.save_game()
    _show_notice("Progres tersimpan di perangkat.")

func _show_notice(message: String) -> void:
    notice_label.text = message
    await get_tree().create_timer(2.0).timeout
    if is_instance_valid(notice_label) and notice_label.text == message:
        notice_label.text = "Dekati barang hanyut lalu tekan AMBIL."

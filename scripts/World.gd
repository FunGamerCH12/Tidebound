extends Node3D
class_name World

const OCEAN_SHADER = preload("res://assets/ocean.gdshader")

var sea: Node3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var ocean_mat: ShaderMaterial
var rain_fx: CPUParticles3D
var raft: Node3D
var player: Node3D

var tod := 0.30
var weather := "cerah"
var weather_t := 70.0
var wave_amp := 1.0
var wave_target := 1.0
var rain := 0.0
var rain_target := 0.0
var wind_angle := 0.8
var wind_target := 0.8
var wind_strength := 0.8
var daylight := 1.0
var raft_vel := Vector3.ZERO
var anchored := false
var distance := 0.0
var last_island_dist := 0.0
var item_timer := 2.0
var shark_timer := 55.0
var seabed_timer := 0.0
var underwater := false
var islands: Array = []

func _ready() -> void:
    sea = Node3D.new()
    sea.name = "Laut"
    add_child(sea)
    _build_env()
    _build_ocean()
    _build_seabed()
    _build_rain()
    _spawn_island(Vector3(cos(wind_angle), 0, sin(wind_angle)))

func _build_env() -> void:
    var we := WorldEnvironment.new()
    env = Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    sky_mat = ProceduralSkyMaterial.new()
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.fog_enabled = true
    env.fog_density = 0.0012
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    we.environment = env
    add_child(we)
    sun = DirectionalLight3D.new()
    sun.shadow_enabled = true
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    sun.directional_shadow_max_distance = 45.0
    add_child(sun)

func _build_ocean() -> void:
    var mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(700, 700)
    pm.subdivide_width = 140
    pm.subdivide_depth = 140
    mi.mesh = pm
    ocean_mat = ShaderMaterial.new()
    ocean_mat.shader = OCEAN_SHADER
    mi.material_override = ocean_mat
    mi.extra_cull_margin = 20.0
    add_child(mi)

func _build_seabed() -> void:
    var body := StaticBody3D.new()
    var mi := MeshInstance3D.new()
    var pm := PlaneMesh.new()
    pm.size = Vector2(900, 900)
    mi.mesh = pm
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(0.55, 0.5, 0.36)
    mi.material_override = m
    body.add_child(mi)
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = Vector3(900, 2, 900)
    cs.shape = bs
    cs.position.y = -1.0
    body.add_child(cs)
    body.position.y = -13.0
    add_child(body)

func _build_rain() -> void:
    rain_fx = CPUParticles3D.new()
    rain_fx.amount = 500
    rain_fx.lifetime = 1.0
    rain_fx.emitting = false
    rain_fx.local_coords = false
    rain_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    rain_fx.emission_box_extents = Vector3(14, 0.5, 14)
    rain_fx.direction = Vector3(0, -1, 0)
    rain_fx.spread = 3.0
    rain_fx.initial_velocity_min = 18.0
    rain_fx.initial_velocity_max = 22.0
    rain_fx.gravity = Vector3.ZERO
    var bm := BoxMesh.new()
    bm.size = Vector3(0.015, 0.5, 0.015)
    rain_fx.mesh = bm
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.albedo_color = Color(0.75, 0.85, 1.0, 0.5)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    rain_fx.material_override = m
    add_child(rain_fx)

func day_number() -> int:
    return 1 + int(GameState.play_time / GameState.DAY_LENGTH)

func time_text() -> String:
    var h := int(tod * 24.0)
    var mnt := int(fposmod(tod * 24.0, 1.0) * 60.0)
    return "Hari %d  %02d:%02d" % [day_number(), h, mnt]

func _pick_weather() -> void:
    var r := randf()
    if r < 0.6:
        weather = "cerah"
        wave_target = 1.0
        rain_target = 0.0
        wind_strength = 0.8
    elif r < 0.88:
        weather = "hujan"
        wave_target = 1.5
        rain_target = 0.6
        wind_strength = 1.0
    else:
        weather = "badai"
        wave_target = 2.2
        rain_target = 1.0
        wind_strength = 1.6
    weather_t = randf_range(60.0, 150.0)
    wind_target = wind_angle + randf_range(-0.8, 0.8)
    GameState.notice.emit("Cuaca: " + weather)

func _process(delta: float) -> void:
    GameState.play_time += delta
    tod = fposmod(tod + delta / GameState.DAY_LENGTH, 1.0)
    var ang := (tod - 0.25) * TAU
    var h := sin(ang)
    sun.rotation = Vector3(-ang, deg_to_rad(-30.0), 0.0)
    daylight = clampf(h * 1.6 + 0.35, 0.06, 1.0)
    weather_t -= delta
    if weather_t <= 0.0:
        _pick_weather()
    var k := clampf(delta * 0.3, 0.0, 1.0)
    wave_amp = lerpf(wave_amp, wave_target, k)
    rain = lerpf(rain, rain_target, clampf(delta * 0.25, 0.0, 1.0))
    wind_angle = lerp_angle(wind_angle, wind_target, clampf(delta * 0.05, 0.0, 1.0))
    sun.light_energy = clampf(h * 1.3, 0.0, 1.2) * (1.0 - 0.55 * rain)
    env.ambient_light_energy = 0.22 + daylight * 0.6
    var top := Color(0.01, 0.02, 0.07).lerp(Color(0.10, 0.38, 0.65), daylight).lerp(Color(0.3, 0.33, 0.37) * daylight, rain * 0.7)
    var hor := Color(0.02, 0.04, 0.1).lerp(Color(0.72, 0.86, 0.91), daylight).lerp(Color(0.5, 0.55, 0.6) * daylight, rain * 0.7)
    sky_mat.sky_top_color = top
    sky_mat.sky_horizon_color = hor
    sky_mat.ground_horizon_color = hor
    sky_mat.ground_bottom_color = top * 0.5
    if underwater:
        env.fog_density = 0.06
        env.fog_light_color = Color(0.05, 0.3, 0.4) * (0.3 + daylight * 0.7)
    else:
        env.fog_density = lerpf(0.0012, 0.004, rain)
        env.fog_light_color = hor
    ocean_mat.set_shader_parameter("daylight", daylight)
    ocean_mat.set_shader_parameter("amp", wave_amp)
    ocean_mat.set_shader_parameter("offset", Vector2(-sea.position.x, -sea.position.z))
    rain_fx.emitting = rain > 0.15 and not underwater
    _spawn_loop(delta)

func set_underwater(v: bool) -> void:
    underwater = v

func update_motion(delta: float, sails: int, paddle: Vector3) -> void:
    var wind := Vector3(cos(wind_angle), 0, sin(wind_angle))
    var target := Vector3.ZERO
    if not anchored:
        target = wind * wind_strength * 1.4 * float(mini(sails, 3)) + paddle * 2.4
    raft_vel = raft_vel.lerp(target, clampf(delta * 0.7, 0.0, 1.0))
    var v := raft_vel * dock_scale(raft_vel)
    sea.position -= v * delta
    distance += v.length() * delta

func dock_scale(vel: Vector3) -> float:
    var s := 1.0
    for isl in islands:
        if not is_instance_valid(isl):
            continue
        var p: Vector3 = isl.global_position
        p.y = 0.0
        if vel.dot(p) > 0.0:
            var r: float = isl.get_meta("radius")
            s = minf(s, clampf((p.length() - r * 1.2 - 14.0) / 18.0, 0.0, 1.0))
    return s

func nearest_island() -> Node3D:
    var best: Node3D = null
    var bd := 1e9
    for isl in islands:
        if is_instance_valid(isl):
            var d: float = isl.global_position.length()
            if d < bd:
                bd = d
                best = isl
    return best

func _spawn_loop(delta: float) -> void:
    item_timer -= delta
    if item_timer <= 0.0:
        item_timer = randf_range(2.5, 5.0) / (1.0 + rain * 0.5)
        if get_tree().get_nodes_in_group("floating_items").size() < 22:
            _spawn_item()
    for it in get_tree().get_nodes_in_group("floating_items"):
        if it.global_position.length() > 95.0 and it.puller == null:
            it.queue_free()
    shark_timer -= delta
    if shark_timer <= 0.0:
        shark_timer = randf_range(45.0, 80.0)
        if raft != null and not raft.call("foundation_keys").is_empty() and get_tree().get_nodes_in_group("sharks").size() < 2:
            spawn_shark()
    if distance - last_island_dist > 260.0 and islands.size() < 3:
        last_island_dist = distance
        var d := raft_vel.normalized() if raft_vel.length() > 0.3 else Vector3(cos(wind_angle), 0, sin(wind_angle))
        _spawn_island(d.rotated(Vector3.UP, randf_range(-0.5, 0.5)))
    for isl in islands.duplicate():
        if not is_instance_valid(isl):
            islands.erase(isl)
        elif isl.global_position.length() > 340.0:
            islands.erase(isl)
            isl.queue_free()
    _maintain_seabed(delta)

func spawn_item(id: String, pos: Vector3) -> void:
    var it := FloatingItem.new()
    sea.add_child(it)
    it.setup(id, 1, Vector3(cos(wind_angle), 0, sin(wind_angle)) * 1.2)
    it.global_position = Vector3(pos.x, -0.06, pos.z)

func _spawn_item() -> void:
    var flow := Vector3(cos(wind_angle), 0, sin(wind_angle)) * 1.2
    var rel := flow - raft_vel
    if rel.length() < 0.3:
        rel = flow
    var back := -rel.normalized()
    var side := Vector3(-back.z, 0, back.x)
    var r := randf()
    var id := "daun"
    if r < 0.34:
        id = "kayu"
    elif r < 0.58:
        id = "plastik"
    elif r < 0.72:
        id = "jerami"
    elif r < 0.80:
        id = "besi"
    elif r < 0.90:
        id = "tong"
    spawn_item(id, back * 55.0 + side * randf_range(-28.0, 28.0))

func spawn_shark() -> void:
    var s := Shark.new()
    s.raft = raft
    s.player = player
    sea.add_child(s)
    var a := randf() * TAU
    var c: Vector3 = raft.call("center_global")
    s.global_position = c + Vector3(cos(a), 0, sin(a)) * 38.0
    GameState.notice.emit("Hiu mendekat! Ambil tombak dan jaga rakit")

func _maintain_seabed(delta: float) -> void:
    seabed_timer -= delta
    if seabed_timer > 0.0:
        return
    seabed_timer = 0.8
    var list := get_tree().get_nodes_in_group("seabed")
    for h in list:
        if h.global_position.length() > 70.0:
            h.queue_free()
    if list.size() < 14:
        var a := randf() * TAU
        var rr := randf_range(6.0, 45.0)
        var h2 := Harvestable.new()
        sea.add_child(h2)
        h2.setup(["pasir", "liat", "rumput", "kerang"].pick_random())
        h2.global_position = Vector3(cos(a) * rr, -12.95, sin(a) * rr)

func _mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.95
    return m

func _spawn_island(dir: Vector3) -> void:
    var r := randf_range(12.0, 18.0)
    var isl := Node3D.new()
    isl.set_meta("radius", r)
    sea.add_child(isl)
    isl.global_position = Vector3(dir.x, 0, dir.z).normalized() * 135.0
    islands.append(isl)
    var body := StaticBody3D.new()
    body.collision_layer = 1
    isl.add_child(body)
    var low := CylinderMesh.new()
    low.top_radius = r * 1.0
    low.bottom_radius = r * 1.6
    low.height = 12.6
    low.radial_segments = 16
    low.rings = 1
    var lm := MeshInstance3D.new()
    lm.mesh = low
    lm.material_override = _mat(Color(0.55, 0.5, 0.36))
    lm.position.y = -0.4 - 6.3
    body.add_child(lm)
    var lc := CollisionShape3D.new()
    lc.shape = low.create_convex_shape()
    lc.position = lm.position
    body.add_child(lc)
    var beach := CylinderMesh.new()
    beach.top_radius = r * 0.62
    beach.bottom_radius = r * 1.0
    beach.height = 1.1
    beach.radial_segments = 16
    beach.rings = 1
    var bm := MeshInstance3D.new()
    bm.mesh = beach
    bm.material_override = _mat(Color(0.9, 0.82, 0.55))
    bm.position.y = 0.15
    body.add_child(bm)
    var bc := CollisionShape3D.new()
    bc.shape = beach.create_convex_shape()
    bc.position = bm.position
    body.add_child(bc)
    var grass := CylinderMesh.new()
    grass.top_radius = r * 0.55
    grass.bottom_radius = r * 0.6
    grass.height = 0.06
    grass.radial_segments = 16
    var gm := MeshInstance3D.new()
    gm.mesh = grass
    gm.material_override = _mat(Color(0.3, 0.6, 0.25))
    gm.position.y = 0.72
    isl.add_child(gm)
    var plan := {"palm": 7, "rock": 4, "bush": 5, "plant": 2, "chest": 1}
    for kind in plan.keys():
        for i in int(plan[kind]):
            var h := Harvestable.new()
            isl.add_child(h)
            h.setup(str(kind))
            var a := randf() * TAU
            var rr := sqrt(randf()) * r * 0.5
            h.position = Vector3(cos(a) * rr, 0.72, sin(a) * rr)

func save_data() -> Dictionary:
    return {"tod": tod, "distance": distance, "wind": wind_angle}

func load_data(d: Dictionary) -> void:
    tod = float(d.get("tod", tod))
    distance = float(d.get("distance", 0.0))
    last_island_dist = distance
    wind_angle = float(d.get("wind", wind_angle))
    wind_target = wind_angle

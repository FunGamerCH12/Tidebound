extends Node3D

const SAVE_INTERVAL := 40.0

var world: World
var raft: Raft
var player: Player
var hud: HUD
var cam_pivot: Node3D
var cam: Camera3D
var yaw := 0.6
var pitch := -0.38
var cam_dist := 6.5
var save_t := 0.0
var hook_cd := 0.0
var build_mode := false
var build_sel := ""
var build_target := {}
var fishing_t := -1.0
var dead := false
var prompt_t := 0.0
var quality_high := true
var chest_key := ""
var elapsed := 0.0

func _ready() -> void:
    randomize()
    world = World.new()
    add_child(world)
    raft = Raft.new()
    add_child(raft)
    player = Player.new()
    add_child(player)
    world.raft = raft
    world.player = player
    cam_pivot = Node3D.new()
    add_child(cam_pivot)
    cam = Camera3D.new()
    cam.position = Vector3(0, 0, cam_dist)
    cam.far = 900.0
    cam.current = true
    cam_pivot.add_child(cam)
    hud = HUD.new()
    add_child(hud)
    hud.hotbar_pressed.connect(_on_hotbar)
    hud.slot_used.connect(_on_hotbar)
    hud.action_pressed.connect(_action)
    hud.hook_pressed.connect(_throw_hook)
    hud.jump_pressed.connect(_on_jump)
    hud.build_toggled.connect(_on_build_toggled)
    hud.part_selected.connect(func(id: String): build_sel = id)
    hud.remove_pressed.connect(_remove_part)
    hud.repair_pressed.connect(_repair_part)
    hud.anchor_toggled.connect(func(on: bool): world.anchored = on)
    hud.craft_requested.connect(_on_craft)
    hud.research_requested.connect(_on_research)
    hud.chest_action.connect(_on_chest)
    hud.menu_action.connect(_on_menu)
    hud.look.connect(_on_look)
    GameState.notice.connect(hud.notice)
    raft.destroyed.connect(func(): _die("Rakitmu hancur dimakan hiu."))
    var extra := GameState.load_game()
    if extra.has("raft"):
        raft.deserialize(extra["raft"])
        var wd = extra.get("world", {})
        if wd is Dictionary:
            world.load_data(wd)
    else:
        raft.new_game_layout()
    player.global_position = raft.center_global() + Vector3(0, 0.5, 0)
    cam_pivot.global_position = player.global_position + Vector3(0, 1.5, 0)
    hud.sound_on = not Audio.muted
    hud.notice("Ketuk KAIT untuk mengambil barang hanyut. Buka TAS untuk crafting.")

func _on_look(rel: Vector2) -> void:
    yaw -= rel.x * 0.006
    pitch = clampf(pitch - rel.y * 0.004, -1.25, 0.2)

func _process(delta: float) -> void:
    if dead:
        return
    elapsed += delta
    hook_cd = maxf(0.0, hook_cd - delta)
    player.cam_yaw = yaw
    player.move_input = hud.stick
    player.swim_up = hud.btn_jump.held and player.swimming
    player.swim_down = hud.btn_dive.held and player.swimming
    cam_pivot.rotation = Vector3(pitch, yaw, 0)
    var follow := player.global_position + Vector3(0, 1.5, 0)
    cam_pivot.global_position = cam_pivot.global_position.lerp(follow, clampf(delta * 14.0, 0.0, 1.0))
    var under := cam.global_position.y < -0.05
    world.set_underwater(under)
    hud.set_underwater(under)
    world.rain_fx.global_position = cam.global_position + Vector3(0, 10, 0)
    hud.set_swimming(player.swimming)
    if player.hurt_flash > 0.3:
        hud.flash_damage()
    _update_stats(delta)
    _update_fishing(delta)
    if build_mode:
        _update_build()
    prompt_t -= delta
    if prompt_t <= 0.0:
        prompt_t = 0.12
        _update_prompt()
    save_t += delta
    if save_t > SAVE_INTERVAL:
        save_t = 0.0
        _save()
    if player.global_position.y < -16.0:
        player.global_position = raft.center_global() + Vector3(0, 1.0, 0)

func _physics_process(delta: float) -> void:
    if dead:
        return
    raft.position.y = sin(elapsed * 0.9) * 0.04 * world.wave_amp
    var paddle := Vector3.ZERO
    if GameState.equipped_id() == "dayung" and hud.btn_action.held and not build_mode:
        paddle = Vector3(-sin(yaw), 0, -cos(yaw))
    world.update_motion(delta, raft.sail_count(), paddle)

func _update_stats(delta: float) -> void:
    GameState.change_stat("lapar", -0.11 * delta)
    GameState.change_stat("haus", -0.15 * delta)
    if player.head_under:
        GameState.change_stat("oksigen", -4.0 * delta)
    else:
        GameState.change_stat("oksigen", 45.0 * delta)
    var s: Dictionary = GameState.stats
    if float(s["oksigen"]) <= 0.01:
        GameState.change_stat("nyawa", -12.0 * delta)
        hud.flash_damage()
    if float(s["lapar"]) <= 0.0 or float(s["haus"]) <= 0.0:
        GameState.change_stat("nyawa", -1.5 * delta)
    elif float(s["lapar"]) > 50.0 and float(s["haus"]) > 50.0:
        GameState.change_stat("nyawa", 0.6 * delta)
    if float(s["nyawa"]) <= 0.0:
        _die("Kamu tidak selamat di tengah laut.")

func _die(msg: String) -> void:
    if dead:
        return
    dead = true
    GameState.delete_save()
    hud.show_game_over("%s\nBertahan %d hari, menempuh %d m." % [msg, world.day_number(), int(world.distance)])

# ---------- aksi ----------

func _cam_forward_flat() -> Vector3:
    return Vector3(-sin(yaw), 0, -cos(yaw))

func _screen_center() -> Vector2:
    return get_viewport().get_visible_rect().size * 0.5

func _hook_candidate() -> FloatingItem:
    var best: FloatingItem = null
    var best_ang := 0.25
    var fwd := -cam.global_basis.z
    for n in get_tree().get_nodes_in_group("floating_items"):
        var fi := n as FloatingItem
        if fi == null or fi.puller != null:
            continue
        if player.global_position.distance_to(fi.global_position) > 28.0:
            continue
        var ang := fwd.angle_to(fi.global_position - cam.global_position)
        if ang < best_ang:
            best_ang = ang
            best = fi
    return best

func _throw_hook() -> void:
    if dead or hook_cd > 0.0:
        return
    var fi := _hook_candidate()
    if fi != null:
        fi.pull_to(player)
        hook_cd = 0.7
        Audio.play("hook")
    else:
        hook_cd = 0.4
        hud.notice("Bidik barang hanyut dengan titik tengah layar")

func _on_jump() -> void:
    if dead:
        return
    if player.swimming:
        var best := ""
        var bd := 4.0
        for k in raft.foundation_keys():
            var d := raft.part_global_pos(k).distance_to(player.global_position)
            if d < bd:
                bd = d
                best = k
        if best != "":
            player.climb_onto(raft.part_global_pos(best))
            hud.notice("Naik ke rakit")
        return
    player.want_jump = true

func _nearest_harvestable() -> Harvestable:
    var best: Harvestable = null
    var bd := 3.2
    var ppos := player.global_position + Vector3(0, 0.8, 0)
    for n in get_tree().get_nodes_in_group("harvestables"):
        var h := n as Harvestable
        if h == null or h.is_queued_for_deletion():
            continue
        var d := h.global_position.distance_to(ppos)
        if d < bd:
            bd = d
            best = h
    return best

func _action() -> void:
    if dead:
        return
    if build_mode:
        _place()
        return
    var key := raft.interactable_near(player.global_position, 3.2)
    if key != "":
        var r := raft.interact(key)
        if r.has("open"):
            if r["open"] == "riset":
                hud.research_ok = true
                hud.open_modal("riset")
            elif r["open"] == "peti":
                chest_key = str(r["key"])
                _refresh_chest_info()
                hud.open_modal("peti")
        elif str(r["msg"]) != "":
            hud.notice(str(r["msg"]))
            Audio.play("click")
        return
    var h := _nearest_harvestable()
    if h != null:
        hud.notice(h.interact(GameState.equipped_id()))
        return
    _use_tool()

func _water_hit() -> bool:
    var o := cam.project_ray_origin(_screen_center())
    var d := cam.project_ray_normal(_screen_center())
    var hit = Plane(Vector3.UP, 0.0).intersects_ray(o, d)
    return hit != null and o.distance_to(hit as Vector3) < 14.0

func _use_tool() -> void:
    var id := GameState.equipped_id()
    match id:
        "tombak":
            var best: Shark = null
            var bd := 6.0
            for n in get_tree().get_nodes_in_group("sharks"):
                var sh := n as Shark
                if sh == null:
                    continue
                var to := sh.global_position - player.global_position
                if to.length() < bd and _cam_forward_flat().dot(Vector3(to.x, 0, to.z).normalized()) > 0.1:
                    bd = to.length()
                    best = sh
            if best != null:
                best.hit(30.0)
            else:
                hud.notice("Tidak ada hiu dalam jangkauan tombak")
        "pancing":
            if fishing_t >= 0.0:
                fishing_t = -1.0
                hud.notice("Pancing ditarik")
            elif _water_hit():
                fishing_t = randf_range(4.0, 8.0)
                hud.notice("Memancing...")
            else:
                hud.notice("Bidik ke air")
        "gelas":
            if _water_hit():
                if GameState.remove_item("gelas", 1):
                    GameState.add_item("air_asin", 1)
                    Audio.play("splash")
                    hud.notice("Gelas terisi air asin. Suling di Penyuling!")
            else:
                hud.notice("Bidik ke air laut")
        "dayung":
            hud.notice("Tahan tombol AKSI untuk mendayung")
        "palu":
            hud.notice("Buka BANGUN untuk memasang bagian rakit")
        "kapak":
            hud.notice("Dekati pohon atau batu lalu tekan AKSI")
        _:
            hud.notice("Pilih alat di hotbar")

func _update_fishing(delta: float) -> void:
    if fishing_t < 0.0:
        return
    if GameState.equipped_id() != "pancing":
        fishing_t = -1.0
        return
    fishing_t -= delta
    if fishing_t <= 0.0:
        fishing_t = -1.0
        Audio.play("splash")
        if randf() < 0.85:
            GameState.add_item("ikan_mentah", 1)
            hud.notice("Dapat Ikan Mentah!")
        else:
            GameState.add_item("plastik", 1)
            hud.notice("Menarik Plastik")

func _on_hotbar(i: int) -> void:
    var s = GameState.slots[i]
    if s == null:
        return
    var id: String = s["id"]
    var t := GameState.item_type(id)
    var msg := GameState.use_slot(i)
    if t == "tool":
        build_mode = (id == "palu")
        hud.set_build_mode(build_mode)
        if not build_mode:
            raft.clear_ghost()
    if msg != "":
        hud.notice(msg)
    hud._refresh_hotbar()

# ---------- bangun ----------

func _on_build_toggled(on: bool) -> void:
    build_mode = on
    if not on:
        raft.clear_ghost()
        build_target = {}
        hud.set_target("")
    else:
        hud.notice("Pilih bagian di kiri, bidik lokasi, tekan PASANG")

func _update_build() -> void:
    build_target = {}
    if build_sel == "" or not GameState.PARTS.has(build_sel):
        raft.clear_ghost()
        hud.set_target("Pilih bagian di daftar kiri")
        return
    var o := cam.project_ray_origin(_screen_center())
    var d := cam.project_ray_normal(_screen_center())
    var cell := Vector2i.ZERO
    var edge := -1
    if build_sel == "fondasi":
        var hit = Plane(Vector3.UP, 0.0).intersects_ray(o, d)
        if hit == null or o.distance_to(hit as Vector3) > 18.0:
            raft.clear_ghost()
            hud.set_target("Bidik air di tepi rakit")
            return
        cell = raft.nearest_foundation_cell(raft.to_local(hit as Vector3))
    else:
        var q := PhysicsRayQueryParameters3D.create(o, o + d * 14.0, 4)
        var res := get_world_3d().direct_space_state.intersect_ray(q)
        if res.is_empty():
            raft.clear_ghost()
            hud.set_target("Bidik lantai rakit")
            return
        var local := raft.to_local(res["position"])
        cell = raft.nearest_foundation_cell(local)
        edge = Raft.edge_from_offset(local.x - cell.x * Raft.CELL, local.z - cell.y * Raft.CELL)
    var why := raft.placement_check(build_sel, cell, edge if build_sel == "dinding" else -1)
    build_target = {"cell": cell, "edge": edge, "reason": why}
    raft.set_ghost(build_sel, cell, edge, why == "")
    hud.set_target("OK" if why == "" else why)

func _place() -> void:
    if build_target.is_empty():
        hud.notice("Bidik lokasi dulu")
        return
    var why := raft.place(build_sel, build_target["cell"], build_target["edge"])
    if why != "":
        hud.notice(why)
    else:
        hud.notice("%s dipasang" % GameState.PARTS[build_sel]["n"])
        hud.refresh_build_list()

func _ray_part() -> String:
    var o := cam.project_ray_origin(_screen_center())
    var d := cam.project_ray_normal(_screen_center())
    var res := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 14.0, 4))
    if res.is_empty():
        return ""
    var col = res["collider"]
    if col != null and col.has_meta("key"):
        return str(col.get_meta("key"))
    return ""

func _remove_part() -> void:
    var key := _ray_part()
    if key == "":
        hud.notice("Bidik bagian rakit")
        return
    if raft.part_type(key) == "fondasi" and raft.foundation_keys().size() <= 1:
        hud.notice("Fondasi terakhir tidak bisa dibongkar")
        return
    raft.remove_part(key, true)
    hud.notice("Dibongkar (50% bahan kembali)")
    hud.refresh_build_list()

func _repair_part() -> void:
    var key := _ray_part()
    hud.notice(raft.repair(key) if key != "" else "Bidik bagian rakit")

# ---------- crafting, riset, peti, menu ----------

func _has_room(id: String) -> bool:
    if GameState.slots.find(null) != -1:
        return true
    if GameState.stack_max(id) > 1:
        for s in GameState.slots:
            if s != null and s["id"] == id and int(s["n"]) < GameState.stack_max(id):
                return true
    return false

func _on_craft(id: String) -> void:
    var def: Dictionary = GameState.RECIPES[id]
    if not GameState.has_items(def["cost"]):
        hud.notice("Bahan kurang")
        return
    GameState.spend(def["cost"])
    if not _has_room(id):
        for k in def["cost"].keys():
            GameState.add_item(str(k), int(def["cost"][k]))
        hud.notice("Tas penuh")
        return
    GameState.add_item(id, 1)
    Audio.play("build")
    hud.notice("%s dibuat" % GameState.item_name(id))
    hud.render_modal()

func _on_research(id: String) -> void:
    var cost: Dictionary = GameState.RESEARCH[id]
    if not GameState.spend(cost):
        hud.notice("Bahan kurang")
        return
    GameState.unlocked[id] = true
    Audio.play("pick")
    hud.notice("Riset selesai: %s" % (GameState.item_name(id) if GameState.ITEMS.has(id) else str(GameState.PARTS[id]["n"])))
    hud.refresh_build_list()
    hud.render_modal()

func _refresh_chest_info() -> void:
    if not raft.has_part(chest_key):
        hud.chest_info = ""
        return
    var d: Dictionary = raft.parts[chest_key]["d"]
    var items: Dictionary = d.get("items", {})
    var lines: PackedStringArray = []
    for id in items.keys():
        lines.append("%s x%d" % [GameState.item_name(str(id)), int(items[id])])
    hud.chest_info = "Isi peti:\n" + (", ".join(lines) if not lines.is_empty() else "(kosong)")

func _on_chest(what: String) -> void:
    if not raft.has_part(chest_key):
        return
    var d: Dictionary = raft.parts[chest_key]["d"]
    if not d.has("items"):
        d["items"] = {}
    var items: Dictionary = d["items"]
    if what == "simpan":
        for i in GameState.slots.size():
            var s = GameState.slots[i]
            if s != null and GameState.item_type(str(s["id"])) != "tool":
                items[s["id"]] = int(items.get(s["id"], 0)) + int(s["n"])
                GameState.slots[i] = null
    else:
        for id in items.keys():
            var left := GameState.add_item(str(id), int(items[id]))
            if left > 0:
                items[id] = left
            else:
                items.erase(id)
    GameState.inventory_changed.emit()
    _refresh_chest_info()
    hud.render_modal()

func _on_menu(what: String) -> void:
    match what:
        "simpan":
            _save()
            hud.notice("Progres tersimpan")
            hud.close_modal()
        "suara":
            Audio.set_muted(not Audio.muted)
            hud.sound_on = not Audio.muted
        "grafik":
            quality_high = not quality_high
            get_viewport().scaling_3d_scale = 1.0 if quality_high else 0.7
            hud.quality_high = quality_high
        "baru", "baru_langsung":
            GameState.delete_save()
            GameState.reset_new_game()
            get_tree().reload_current_scene()

func _save() -> void:
    if dead:
        return
    GameState.save_game({"raft": raft.serialize(), "world": world.save_data()})

func _update_prompt() -> void:
    var txt := ""
    var act := "AKSI"
    if build_mode:
        act = "PASANG"
        txt = "Bangun: " + (GameState.PARTS[build_sel]["n"] if GameState.PARTS.has(build_sel) else "pilih bagian")
        hud.set_compass_info(world, yaw)
    else:
        var key := raft.interactable_near(player.global_position, 3.2)
        var h := _nearest_harvestable()
        if key != "":
            txt = str(GameState.PARTS[raft.part_type(key)]["n"])
            act = "BUKA"
        elif h != null:
            txt = h.title()
            act = "AMBIL"
        else:
            match GameState.equipped_id():
                "tombak": act = "SERANG"
                "pancing": act = "TARIK" if fishing_t >= 0.0 else "PANCING"
                "gelas": act = "ISI AIR"
                "dayung": act = "DAYUNG"
        var fi := _hook_candidate()
        hud.set_target("" if fi == null else "Kait: %s (%d m)" % [GameState.item_name(fi.id) if fi.id != "tong" else "Tong", int(player.global_position.distance_to(fi.global_position))])
    hud.set_prompt(txt)
    hud.set_action_text(act)
    var isl := world.nearest_island()
    var isl_txt := ""
    if isl != null:
        isl_txt = "\nPulau: %d m" % maxi(0, int(isl.global_position.length() - float(isl.get_meta("radius"))))
    hud.set_info("%s\nCuaca: %s%s\nJarak: %d m" % [world.time_text(), world.weather, isl_txt, int(world.distance)])
    hud.set_compass_info(world, yaw)

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
        _save()

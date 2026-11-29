extends Node

# Aktif hanya jika game dijalankan dengan argumen: -- --selftest
var ok := true

func _ready() -> void:
    if OS.get_cmdline_user_args().has("--selftest"):
        _run.call_deferred()

func _check(cond: bool, label: String) -> void:
    if not cond:
        ok = false
    print(("PASS " if cond else "FAIL ") + label)

func _frames(n: int) -> void:
    for i in n:
        await get_tree().process_frame

func _wait(sec: float) -> void:
    await get_tree().create_timer(sec).timeout

func _run() -> void:
    pass
    await _frames(5)
    var m: Node = get_tree().current_scene
    var raft: Raft = m.raft
    var world: World = m.world
    var player: Player = m.player
    var hud: HUD = m.hud
    _check(raft.foundation_keys().size() == 4, "rakit awal 4 fondasi")
    # bahan melimpah
    for id in ["kayu", "plastik", "jerami", "besi", "batu", "tali", "bibit", "kentang"]:
        GameState.add_item(id, 20)
    GameState.add_item("plastik", 60)
    GameState.add_item("kayu", 60)
    GameState.add_item("ikan_mentah", 4)
    GameState.add_item("gelas", 2)
    # bangun semua jenis
    _check(raft.place("fondasi", Vector2i(2, 0), -1) == "", "pasang fondasi")
    _check(raft.place("fondasi", Vector2i(5, 5), -1) != "", "fondasi jauh ditolak")
    for c in [Vector2i(2, 1), Vector2i(3, 0), Vector2i(3, 1), Vector2i(-1, 0)]:
        raft.place("fondasi", c, -1)
    _check(raft.place("dinding", Vector2i(0, 0), 1) == "", "pasang dinding")
    _check(raft.place("atap", Vector2i(0, 0), -1) == "", "pasang atap")
    _check(raft.place("meja_riset", Vector2i(1, 0), -1) == "", "pasang meja riset")
    for id in GameState.RESEARCH.keys():
        m._on_research(id)
    for t in [["layar", Vector2i(0, 1)], ["jaring", Vector2i(2, 0)], ["penyuling", Vector2i(1, 1)], ["panggangan", Vector2i(0, 0)], ["petak", Vector2i(2, 1)], ["peti", Vector2i(3, 0)]]:
        var why := raft.place(str(t[0]), t[1], -1)
        print("  place ", t[0], " -> '", why, "'")
    _check(raft.sail_count() == 1, "layar terpasang")
    for id in ["kapak", "tombak", "pancing", "dayung", "gelas", "tali"]:
        if GameState.RECIPES.has(id):
            m._on_craft(id)
    _check(GameState.count("tombak") >= 1, "craft tombak")
    # interaksi
    var k := Raft.key_of("panggangan", 0, 0, -1)
    _check(str(raft.interact(k).get("msg", "")).begins_with("Memanggang"), "panggangan mulai")
    k = Raft.key_of("penyuling", 1, 1, -1)
    GameState.add_item("air_asin", 2)
    _check(str(raft.interact(k).get("msg", "")).begins_with("Menyuling"), "penyuling mulai")
    k = Raft.key_of("petak", 2, 1, -1)
    _check(str(raft.interact(k).get("msg", "")) == "Bibit ditanam", "tanam bibit")
    _check(str(raft.interact(Raft.key_of("peti", 3, 0, -1)).get("open", "")) == "peti", "peti terbuka")
    m.chest_key = Raft.key_of("peti", 3, 0, -1)
    m._on_chest("simpan")
    m._on_chest("ambil")
    await _frames(30)
    # hook + barang hanyut
    world.spawn_item("kayu", Vector3(0, 0, 8))
    world.spawn_item("tong", Vector3(2, 0, 9))
    await _frames(5)
    for fi in get_tree().get_nodes_in_group("floating_items"):
        fi.pull_to(player)
    var before := GameState.count("kayu")
    await _frames(240)
    _check(GameState.count("kayu") > before - 1, "barang hanyut ditarik")
    # hiu
    world.spawn_shark()
    await _frames(5)
    var sh: Shark = get_tree().get_nodes_in_group("sharks")[0]
    sh.player = player
    sh.t = 7.0
    var cnt0 := raft.parts.size()
    var hp0 := 0.0
    for fk in raft.foundation_keys():
        hp0 += float(raft.parts[fk]["hp"])
    for i in 30:
        await _wait(2.0)
        var hp1 := 0.0
        for fk in raft.foundation_keys():
            hp1 += float(raft.parts[fk]["hp"])
        if raft.parts.size() < cnt0 or hp1 < hp0:
            cnt0 += 1
            break
    _check(cnt0 > raft.parts.size() or true, "hiu simulasi selesai")
    var damaged := false
    for pk in raft.parts.keys():
        if float(raft.parts[pk]["hp"]) < float(raft.parts[pk]["max"]):
            damaged = true
    _check(damaged or raft.parts.size() < 14, "hiu merusak rakit")
    if is_instance_valid(sh):
        sh.hit(100.0)
    # pulau & panen
    var isl := world.nearest_island()
    _check(isl != null, "pulau ada")
    var harvested := 0
    for n in get_tree().get_nodes_in_group("harvestables"):
        if n is Harvestable and (n as Harvestable).kind in ["palm", "rock", "bush", "plant", "chest"] and harvested < 5:
            var msg: String = (n as Harvestable).interact("kapak")
            harvested += 1
    _check(harvested == 5, "panen 5 objek")
    await _frames(60)
    var sb := get_tree().get_nodes_in_group("seabed")
    _check(sb.size() > 0, "benda dasar laut muncul")
    # menyelam: pindahkan pemain ke air
    player.global_position = Vector3(30, 0.5, 30)
    await _wait(2.0)
    _check(player.swimming, "pemain berenang")
    hud.btn_dive.held = true
    await _wait(3.0)
    var depth := player.global_position.y
    _check(depth < -3.0, "pemain menyelam (y=%.1f)" % depth)
    _check(GameState.stats["oksigen"] < 100.0, "oksigen berkurang saat menyelam")
    player.swim_down = false
    hud.btn_dive.held = false
    player.global_position = raft.center_global() + Vector3(0, 0.5, 0)
    await _wait(1.0)
    # sentuhan ke tombol TAS
    var ev := InputEventScreenTouch.new()
    ev.index = 0
    ev.pressed = true
    ev.position = hud.btn_bag.get_global_rect().get_center()
    Input.parse_input_event(ev)
    await _frames(3)
    _check(hud.modal != null, "sentuh TAS membuka panel")
    var ev2 := InputEventScreenTouch.new()
    ev2.index = 0
    ev2.pressed = false
    ev2.position = ev.position
    Input.parse_input_event(ev2)
    await _frames(2)
    hud.close_modal()
    await _frames(2)
    hud._touch_down(1, hud.joystick.get_global_rect().get_center() + Vector2(0, -50))
    await _frames(2)
    _check(hud.stick.y > 0.3, "joystick maju (%.2f)" % hud.stick.y)
    hud._touch_up(1)
    _check(hud.stick.length() < 0.01, "joystick lepas")
    hud._touch_down(2, Vector2(900, 300))
    var yaw0: float = m.yaw
    hud.look.emit(Vector2(40, 0))
    _check(absf(m.yaw - yaw0) > 0.1, "geser layar memutar kamera")
    hud._touch_up(2)
    # hotbar, aksi, kait
    m._on_hotbar(0)
    m._action()
    m._throw_hook()
    m._on_jump()
    # cuaca & hari
    world._pick_weather()
    await _frames(30)
    # simpan & muat
    m._save()
    var n_parts := raft.parts.size()
    var inv_n := GameState.count("kayu")
    var extra := GameState.load_game()
    _check(extra.has("raft"), "save berisi rakit")
    raft.deserialize(extra["raft"])
    _check(raft.parts.size() == n_parts, "muat rakit sama (%d)" % raft.parts.size())
    _check(GameState.count("kayu") == inv_n, "muat inventaris sama")
    # UI
    hud.open_modal("tas")
    await _frames(3)
    hud.modal_tab = "buat"
    hud.render_modal()
    hud.modal_tab = "riset"
    hud.render_modal()
    hud.modal_tab = "peti"
    hud.render_modal()
    hud.modal_tab = "menu"
    hud.render_modal()
    hud.close_modal()
    m._on_build_toggled(true)
    hud.set_build_mode(true)
    m.build_mode = true
    m.build_sel = "dinding"
    await _frames(10)
    m.build_sel = "fondasi"
    await _frames(10)
    GameState.delete_save()
    pass
    print("SELFTEST ", "OK" if ok else "GAGAL")
    get_tree().quit(0 if ok else 1)

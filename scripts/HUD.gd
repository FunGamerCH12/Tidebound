extends CanvasLayer
class_name HUD

signal hotbar_pressed(i: int)
signal action_pressed
signal hook_pressed
signal jump_pressed
signal build_toggled(on: bool)
signal part_selected(id: String)
signal remove_pressed
signal repair_pressed
signal anchor_toggled(on: bool)
signal slot_used(i: int)
signal craft_requested(id: String)
signal research_requested(id: String)
signal chest_action(what: String)
signal menu_action(what: String)
signal look(delta: Vector2)

class Bars extends Control:
    func _draw() -> void:
        var names := ["nyawa", "lapar", "haus", "oksigen"]
        var labels := ["Nyawa", "Lapar", "Haus", "Oksigen"]
        var cols := [Color(0.9, 0.3, 0.3), Color(0.95, 0.65, 0.2), Color(0.3, 0.65, 0.95), Color(0.5, 0.9, 0.95)]
        var font := ThemeDB.fallback_font
        var y := 0.0
        for i in 4:
            var v: float = GameState.stats[names[i]]
            if i == 3 and v > 99.0:
                continue
            draw_rect(Rect2(0, y, 250, 22), Color(0, 0, 0, 0.45))
            draw_rect(Rect2(2, y + 2, 246.0 * v / 100.0, 18), cols[i])
            draw_string(font, Vector2(8, y + 17), "%s %d" % [labels[i], int(v)], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
            y += 26.0

class Cross extends Control:
    var big := false
    func _draw() -> void:
        var c := size * 0.5
        draw_arc(c, 14.0 if big else 4.0, 0.0, TAU, 24, Color(1, 1, 1, 0.85), 2.0)

class Compass extends Control:
    var vec := Vector2.ZERO
    func _draw() -> void:
        var c := size * 0.5
        draw_circle(c, 34.0, Color(0, 0, 0, 0.4))
        draw_arc(c, 34.0, 0.0, TAU, 32, Color(0.75, 0.95, 1.0, 0.6), 2.0)
        var d := Vector2(vec.x, -vec.y)
        if d.length() > 0.01:
            d = d.normalized() * 26.0
            draw_line(c - d * 0.4, c + d, Color(1.0, 0.9, 0.5), 4.0)
            draw_circle(c + d, 5.0, Color(1.0, 0.9, 0.5))
        draw_string(ThemeDB.fallback_font, Vector2(c.x - 18, size.y + 12), "ANGIN", HORIZONTAL_ALIGNMENT_CENTER, 36, 11, Color(0.9, 0.95, 1.0))

var root: Control
var joystick: VirtualJoystick
var bars: Bars
var cross: Cross
var compass: Compass
var info_label: Label
var notice_label: Label
var prompt_label: Label
var target_label: Label
var tint: ColorRect
var flash: ColorRect
var hotbar: Array = []
var btn_hook: TouchButton
var btn_action: TouchButton
var btn_jump: TouchButton
var btn_dive: TouchButton
var btn_remove: TouchButton
var btn_repair: TouchButton
var btn_anchor: TouchButton
var btn_bag: TouchButton
var btn_build: TouchButton
var btn_menu: TouchButton
var build_list: Control
var modal: Control = null
var modal_tab := "tas"
var sel_slot := -1
var build_sel := ""
var build_mode := false
var build_page := 0
var owners := {}
var look_index := -1
var notice_t := 0.0
var flash_t := 0.0
var chest_info := ""
var research_ok := false
var sound_on := true
var quality_high := true
var confirm_new := false
var over_text := ""
var vp := Vector2(1280, 720)

var stick: Vector2:
    get:
        return joystick.output

func _ready() -> void:
    layer = 5
    root = Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    tint = ColorRect.new()
    tint.set_anchors_preset(Control.PRESET_FULL_RECT)
    tint.color = Color(0.05, 0.35, 0.5, 0.35)
    tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tint.visible = false
    root.add_child(tint)
    flash = ColorRect.new()
    flash.set_anchors_preset(Control.PRESET_FULL_RECT)
    flash.color = Color(0.9, 0.1, 0.1, 0.0)
    flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(flash)
    cross = Cross.new()
    cross.set_anchors_preset(Control.PRESET_FULL_RECT)
    cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(cross)
    joystick = VirtualJoystick.new()
    root.add_child(joystick)
    bars = Bars.new()
    bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(bars)
    compass = Compass.new()
    compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(compass)
    info_label = _label(15, Color(0.9, 0.97, 1.0))
    notice_label = _label(20, Color(1.0, 0.91, 0.61))
    notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt_label = _label(18, Color.WHITE)
    prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    target_label = _label(16, Color(0.8, 1.0, 0.8))
    target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    btn_bag = _mk("TAS", 20)
    btn_build = _mk("BANGUN", 18)
    btn_menu = _mk("MENU", 18)
    btn_anchor = _mk("JANGKAR", 16)
    btn_hook = _mk("KAIT", 22)
    btn_action = _mk("AKSI", 22)
    btn_jump = _mk("LOMPAT", 18)
    btn_dive = _mk("SELAM", 18)
    btn_remove = _mk("BONGKAR", 16)
    btn_repair = _mk("PERBAIKI", 16)
    for i in GameState.HOTBAR:
        var hb := _mk("", 15)
        hb.pressed.connect(func(): hotbar_pressed.emit(i))
        hotbar.append(hb)
    build_list = Control.new()
    build_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(build_list)
    btn_bag.pressed.connect(func(): open_modal("tas"))
    btn_menu.pressed.connect(func(): open_modal("menu"))
    btn_build.pressed.connect(func(): set_build_mode(not build_mode); build_toggled.emit(build_mode))
    btn_anchor.pressed.connect(func(): btn_anchor.toggled = not btn_anchor.toggled; btn_anchor.queue_redraw(); anchor_toggled.emit(btn_anchor.toggled))
    btn_hook.pressed.connect(func(): hook_pressed.emit())
    btn_action.pressed.connect(func(): action_pressed.emit())
    btn_jump.pressed.connect(func(): jump_pressed.emit())
    btn_remove.pressed.connect(func(): remove_pressed.emit())
    btn_repair.pressed.connect(func(): repair_pressed.emit())
    btn_dive.visible = false
    btn_remove.visible = false
    btn_repair.visible = false
    get_viewport().size_changed.connect(_layout)
    GameState.inventory_changed.connect(_refresh_hotbar)
    _layout()
    _refresh_hotbar()

func _label(fs: int, col: Color) -> Label:
    var l := Label.new()
    l.add_theme_font_size_override("font_size", fs)
    l.add_theme_color_override("font_color", col)
    l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
    l.add_theme_constant_override("shadow_offset_x", 1)
    l.add_theme_constant_override("shadow_offset_y", 1)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(l)
    return l

func _mk(text: String, fs: int, parent: Control = null) -> TouchButton:
    var b := TouchButton.new()
    b.text = text
    b.font_size = fs
    (parent if parent != null else root).add_child(b)
    return b

func _place(c: Control, x: float, y: float, w: float, h: float) -> void:
    c.position = Vector2(x, y)
    c.size = Vector2(w, h)

func _layout() -> void:
    vp = get_viewport().get_visible_rect().size
    _place(bars, 16, 14, 250, 100)
    _place(joystick, 36, vp.y - 236, 200, 200)
    _place(btn_bag, vp.x - 390, 12, 118, 54)
    _place(btn_build, vp.x - 264, 12, 118, 54)
    _place(btn_menu, vp.x - 138, 12, 118, 54)
    _place(btn_anchor, vp.x - 138, 74, 118, 46)
    _place(compass, vp.x - 214, 78, 70, 70)
    _place(info_label, vp.x - 330, 150, 310, 90)
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _place(notice_label, vp.x * 0.5 - 330, 64, 660, 34)
    _place(prompt_label, vp.x * 0.5 - 300, vp.y - 186, 600, 30)
    _place(target_label, vp.x * 0.5 - 200, vp.y * 0.5 + 24, 400, 26)
    _place(btn_action, vp.x - 176, vp.y - 150, 150, 120)
    _place(btn_hook, vp.x - 344, vp.y - 120, 150, 90)
    _place(btn_jump, vp.x - 176, vp.y - 262, 150, 90)
    _place(btn_dive, vp.x - 344, vp.y - 224, 150, 90)
    _place(btn_remove, vp.x - 344, vp.y - 326, 150, 74)
    _place(btn_repair, vp.x - 176, vp.y - 366, 150, 74)
    var hx := vp.x * 0.5 - 262.0
    for i in hotbar.size():
        _place(hotbar[i], hx + i * 106.0, vp.y - 100, 98, 80)
    cross.big = build_mode
    if modal != null:
        render_modal()

func _refresh_hotbar() -> void:
    for i in hotbar.size():
        var s = GameState.slots[i]
        var b: TouchButton = hotbar[i]
        if s == null:
            b.set_text("%d" % (i + 1))
        else:
            var n := int(s["n"])
            b.set_text("%s\n%s" % [GameState.item_name(str(s["id"])), ("x%d" % n) if n > 1 else ""])
        b.toggled = (i == GameState.equipped)
        b.queue_redraw()

func set_info(t: String) -> void:
    info_label.text = t

func set_prompt(t: String) -> void:
    prompt_label.text = t

func set_target(t: String) -> void:
    target_label.text = t

func notice(t: String) -> void:
    notice_label.text = t
    notice_t = 3.0

func set_underwater(v: bool) -> void:
    tint.visible = v

func flash_damage() -> void:
    flash_t = 0.4

func set_swimming(v: bool) -> void:
    btn_dive.visible = v
    btn_jump.set_text("NAIK" if v else "LOMPAT")

func set_action_text(t: String) -> void:
    btn_action.set_text(t)

func set_build_mode(on: bool) -> void:
    build_mode = on
    btn_build.toggled = on
    btn_build.queue_redraw()
    btn_remove.visible = on
    btn_repair.visible = on
    cross.big = on
    cross.queue_redraw()
    refresh_build_list()

func set_compass_info(w: Node, yaw: float) -> void:
    var a: float = w.get("wind_angle")
    var wd := Vector3(cos(a), 0, sin(a))
    var f := Vector3(-sin(yaw), 0, -cos(yaw))
    var r := Vector3(cos(yaw), 0, -sin(yaw))
    compass.vec = Vector2(wd.dot(r), wd.dot(f))
    compass.queue_redraw()

func refresh_build_list() -> void:
    for c in build_list.get_children():
        c.queue_free()
    if not build_mode:
        return
    var ids: Array = []
    for id in GameState.PARTS.keys():
        if GameState.unlocked.has(id):
            ids.append(id)
    var per := 5
    var pages := maxi(1, ceili(float(ids.size()) / float(per)))
    build_page = clampi(build_page, 0, pages - 1)
    var y := 130.0
    for i in range(build_page * per, mini(ids.size(), build_page * per + per)):
        var id: String = ids[i]
        var def: Dictionary = GameState.PARTS[id]
        var b := _mk("%s\n%s" % [def["n"], GameState.cost_text(def["cost"])], 14, build_list)
        b.align_left = true
        _place(b, 16, y, 300, 50)
        b.toggled = (id == build_sel)
        if not GameState.has_items(def["cost"]):
            b.bg = Color(0.25, 0.08, 0.08, 0.88)
        b.pressed.connect(func():
            build_sel = id
            part_selected.emit(id)
            refresh_build_list())
        y += 54.0
    if pages > 1:
        var prev := _mk("<", 20, build_list)
        _place(prev, 16, y, 90, 44)
        prev.pressed.connect(func():
            build_page = (build_page - 1 + pages) % pages
            refresh_build_list())
        var nxt := _mk(">", 20, build_list)
        _place(nxt, 226, y, 90, 44)
        nxt.pressed.connect(func():
            build_page = (build_page + 1) % pages
            refresh_build_list())

func show_game_over(text: String) -> void:
    over_text = text
    open_modal("over")

func open_modal(tab: String) -> void:
    modal_tab = tab
    sel_slot = -1
    confirm_new = false
    render_modal()

func close_modal() -> void:
    if modal != null:
        modal.queue_free()
        modal = null
    _set_hud_visible(true)

func _set_hud_visible(v: bool) -> void:
    for b in [btn_hook, btn_action, btn_jump, btn_anchor, btn_bag, btn_build, btn_menu]:
        b.visible = v
    for b in hotbar:
        b.visible = v
    joystick.visible = v
    btn_remove.visible = v and build_mode
    btn_repair.visible = v and build_mode
    build_list.visible = v

func render_modal() -> void:
    if modal != null:
        modal.queue_free()
    modal = Control.new()
    modal.set_anchors_preset(Control.PRESET_FULL_RECT)
    modal.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(modal)
    _set_hud_visible(false)
    var dim := ColorRect.new()
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    dim.color = Color(0, 0, 0, 0.6)
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    modal.add_child(dim)
    var pw := minf(vp.x - 40.0, 860.0)
    var ph := minf(vp.y - 30.0, 600.0)
    var px := (vp.x - pw) * 0.5
    var py := (vp.y - ph) * 0.5
    var panel := ColorRect.new()
    panel.color = Color(0.04, 0.12, 0.17, 0.96)
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _place(panel, px, py, pw, ph)
    modal.add_child(panel)
    var title := Label.new()
    title.add_theme_font_size_override("font_size", 22)
    title.position = Vector2(px + 18, py + 12)
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    modal.add_child(title)
    if modal_tab in ["tas", "buat", "riset"]:
        var tabs := {"tas": "TAS", "buat": "BUAT", "riset": "RISET"}
        var tx := px + 14.0
        for t in tabs.keys():
            var tb := _mk(tabs[t], 18, modal)
            _place(tb, tx, py + 10, 110, 48)
            tb.toggled = (t == modal_tab)
            tb.pressed.connect(func():
                modal_tab = t
                sel_slot = -1
                render_modal())
            tx += 118.0
        title.text = ""
    var close := _mk("TUTUP", 18, modal)
    _place(close, px + pw - 134, py + 10, 120, 48)
    close.pressed.connect(close_modal)
    close.visible = modal_tab != "over"
    var cy := py + 72.0
    var cw := pw - 28.0
    match modal_tab:
        "tas":
            var cols := 5
            var cell := (cw - 8.0 * (cols - 1)) / cols
            for i in GameState.SLOTS:
                var s = GameState.slots[i]
                var b := _mk("", 15, modal)
                var cx := px + 14.0 + (i % cols) * (cell + 8.0)
                var cyy := cy + floori(float(i) / cols) * 78.0
                _place(b, cx, cyy, cell, 70)
                if s != null:
                    b.set_text("%s\nx%d" % [GameState.item_name(str(s["id"])), int(s["n"])])
                else:
                    b.set_text("-")
                if i < GameState.HOTBAR:
                    b.bg = Color(0.1, 0.25, 0.2, 0.9)
                b.toggled = (i == sel_slot)
                b.pressed.connect(func(): _slot_tap(i))
            var hint := Label.new()
            hint.text = "Baris atas = hotbar. Ketuk slot, lalu slot lain untuk menukar. Ketuk lagi untuk memakai/memegang."
            hint.add_theme_font_size_override("font_size", 14)
            hint.position = Vector2(px + 18, cy + 4 * 78.0 + 6)
            hint.size = Vector2(cw, 40)
            hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
            modal.add_child(hint)
        "buat":
            var y := cy
            for id in GameState.RECIPES.keys():
                if not GameState.unlocked.has(id):
                    continue
                var cost: Dictionary = GameState.RECIPES[id]["cost"]
                var b2 := _mk("%s   -   %s" % [GameState.item_name(id), GameState.cost_text(cost)], 17, modal)
                b2.align_left = true
                b2.enabled = GameState.has_items(cost)
                _place(b2, px + 14, y, cw, 52)
                b2.pressed.connect(func(): craft_requested.emit(id))
                y += 58.0
        "riset":
            var y2 := cy
            var lbl := Label.new()
            lbl.text = "Riset membuka resep baru." if research_ok else "Bangun Meja Riset di rakit untuk meriset."
            lbl.position = Vector2(px + 18, y2)
            lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
            modal.add_child(lbl)
            y2 += 34.0
            for id in GameState.RESEARCH.keys():
                if GameState.unlocked.has(id):
                    continue
                var cost2: Dictionary = GameState.RESEARCH[id]
                var nm := GameState.item_name(id) if GameState.ITEMS.has(id) else str(GameState.PARTS[id]["n"])
                var b3 := _mk("%s   -   %s" % [nm, GameState.cost_text(cost2)], 17, modal)
                b3.align_left = true
                b3.enabled = research_ok and GameState.has_items(cost2)
                _place(b3, px + 14, y2, cw, 46)
                b3.pressed.connect(func(): research_requested.emit(id))
                y2 += 52.0
                if y2 > py + ph - 60.0:
                    break
        "peti":
            title.text = "PETI"
            var lb := Label.new()
            lb.text = chest_info
            lb.position = Vector2(px + 18, cy)
            lb.size = Vector2(cw, 200)
            lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
            modal.add_child(lb)
            var dep := _mk("SIMPAN SEMUA BAHAN", 18, modal)
            _place(dep, px + 14, cy + 220, cw * 0.5 - 6, 60)
            dep.pressed.connect(func(): chest_action.emit("simpan"))
            var tak := _mk("AMBIL SEMUA", 18, modal)
            _place(tak, px + 20 + cw * 0.5, cy + 220, cw * 0.5 - 6, 60)
            tak.pressed.connect(func(): chest_action.emit("ambil"))
        "menu":
            title.text = "JEDA"
            var items := [
                ["lanjut", "LANJUT"], ["simpan", "SIMPAN"],
                ["suara", "SUARA: " + ("NYALA" if sound_on else "MATI")],
                ["grafik", "GRAFIK: " + ("TINGGI" if quality_high else "HEMAT")],
                ["baru", "YAKIN? KETUK LAGI" if confirm_new else "MULAI BARU"]]
            var yy := cy
            for it in items:
                var mb := _mk(str(it[1]), 20, modal)
                _place(mb, px + 14, yy, cw, 56)
                var what: String = it[0]
                mb.pressed.connect(func(): _menu_tap(what))
                yy += 64.0
        "over":
            title.text = "TAMAT"
            var ol := Label.new()
            ol.text = over_text
            ol.add_theme_font_size_override("font_size", 24)
            ol.position = Vector2(px + 18, cy + 40)
            ol.size = Vector2(cw, 120)
            ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            ol.mouse_filter = Control.MOUSE_FILTER_IGNORE
            modal.add_child(ol)
            var again := _mk("MAIN LAGI", 22, modal)
            _place(again, px + 14, cy + 200, cw, 64)
            again.pressed.connect(func(): menu_action.emit("baru_langsung"))

func _slot_tap(i: int) -> void:
    if sel_slot == -1:
        if GameState.slots[i] != null:
            sel_slot = i
    elif sel_slot == i:
        slot_used.emit(i)
        sel_slot = -1
    else:
        GameState.swap_slots(sel_slot, i)
        sel_slot = -1
    render_modal()

func _menu_tap(what: String) -> void:
    if what == "baru":
        if not confirm_new:
            confirm_new = true
            render_modal()
            return
    elif what == "lanjut":
        close_modal()
        return
    menu_action.emit(what)
    if what == "suara" or what == "grafik":
        render_modal()

func _button_at(pos: Vector2) -> TouchButton:
    var list := get_tree().get_nodes_in_group("tb")
    for i in range(list.size() - 1, -1, -1):
        var b := list[i] as TouchButton
        if b == null or b.is_queued_for_deletion() or not b.is_visible_in_tree():
            continue
        if modal != null and not modal.is_ancestor_of(b):
            continue
        if b.get_global_rect().has_point(pos):
            return b
    return null

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            _touch_down(event.index, event.position)
        else:
            _touch_up(event.index)
    elif event is InputEventScreenDrag:
        if owners.has(event.index) and owners[event.index] == joystick:
            joystick.move(event.index, event.position)
        elif event.index == look_index:
            look.emit(event.relative)

func _touch_down(idx: int, pos: Vector2) -> void:
    var hit := _button_at(pos)
    if hit != null:
        owners[idx] = hit
        hit.set_held(true)
        if hit.enabled:
            Audio.play("click")
            hit.pressed.emit()
        return
    if modal != null:
        return
    if joystick.get_global_rect().grow(30.0).has_point(pos):
        owners[idx] = joystick
        joystick.begin(idx, pos)
        return
    if pos.x > vp.x * 0.3 and look_index == -1:
        look_index = idx

func _touch_up(idx: int) -> void:
    if owners.has(idx):
        var o = owners[idx]
        if o is TouchButton and is_instance_valid(o):
            o.set_held(false)
        elif o == joystick:
            joystick.end(idx)
        owners.erase(idx)
    if look_index == idx:
        look_index = -1

func _process(delta: float) -> void:
    bars.queue_redraw()
    if notice_t > 0.0:
        notice_t -= delta
        notice_label.modulate.a = clampf(notice_t, 0.0, 1.0)
    flash.color.a = clampf(flash_t, 0.0, 0.4) if flash_t > 0.0 else 0.0
    flash_t = maxf(0.0, flash_t - delta)

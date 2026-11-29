extends Node

var sfx := {}
var pool: Array[AudioStreamPlayer] = []
var amb: AudioStreamPlayer
var muted := false
var master_volume := 1.0

func _ready() -> void:
    sfx["pick"] = _make(520.0, 900.0, 0.12, 0.5, 0.0, 6.0)
    sfx["click"] = _make(700.0, 600.0, 0.05, 0.4, 0.0, 10.0)
    sfx["build"] = _make(140.0, 70.0, 0.22, 0.8, 0.25, 5.0)
    sfx["bite"] = _make(220.0, 60.0, 0.4, 0.8, 0.6, 3.5)
    sfx["hit"] = _make(300.0, 120.0, 0.18, 0.7, 0.4, 7.0)
    sfx["splash"] = _make(400.0, 150.0, 0.35, 0.5, 0.9, 4.0)
    sfx["eat"] = _make(260.0, 200.0, 0.2, 0.5, 0.5, 6.0)
    sfx["drink"] = _make(300.0, 500.0, 0.25, 0.4, 0.2, 5.0)
    sfx["hook"] = _make(900.0, 300.0, 0.25, 0.4, 0.3, 5.0)
    sfx["hurt"] = _make(180.0, 90.0, 0.3, 0.8, 0.3, 4.0)
    for i in 6:
        var p := AudioStreamPlayer.new()
        add_child(p)
        pool.append(p)
    amb = AudioStreamPlayer.new()
    amb.stream = _ocean_loop()
    amb.volume_db = -14.0
    add_child(amb)
    amb.play()

func _make(f0: float, f1: float, dur: float, vol: float, noise: float, decay: float) -> AudioStreamWAV:
    var rate := 22050
    var n := int(rate * dur)
    var data := PackedByteArray()
    data.resize(n * 2)
    var phase := 0.0
    for i in n:
        var t := float(i) / float(n)
        phase += TAU * lerpf(f0, f1, t) / float(rate)
        var env := exp(-t * decay) * minf(1.0, t * 40.0)
        var s := (sin(phase) * (1.0 - noise) + (randf() * 2.0 - 1.0) * noise) * env * vol
        data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 30000.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = rate
    w.data = data
    return w

func _ocean_loop() -> AudioStreamWAV:
    var rate := 11025
    var n := rate * 4
    var data := PackedByteArray()
    data.resize(n * 2)
    var lp := 0.0
    for i in n:
        lp += ((randf() * 2.0 - 1.0) - lp) * 0.07
        var env := 0.55 + 0.45 * sin(TAU * float(i) / float(n) * 2.0)
        data.encode_s16(i * 2, int(clampf(lp * env * 2.2, -1.0, 1.0) * 20000.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = rate
    w.data = data
    w.loop_mode = AudioStreamWAV.LOOP_FORWARD
    w.loop_begin = 0
    w.loop_end = n
    return w

func play(name: String) -> void:
    if muted or not sfx.has(name):
        return
    for p in pool:
        if not p.playing:
            p.stream = sfx[name]
            p.volume_db = linear_to_db(master_volume) - 4.0
            p.play()
            return

func set_muted(value: bool) -> void:
    muted = value
    AudioServer.set_bus_mute(0, muted)

func set_volume(value: float) -> void:
    master_volume = clampf(value, 0.0, 1.0)
    AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))

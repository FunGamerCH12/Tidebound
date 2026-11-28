extends Node

var master_volume: float = 1.0
var muted: bool = false

func set_muted(value: bool) -> void:
    muted = value
    AudioServer.set_bus_mute(0, muted)

func set_volume(value: float) -> void:
    master_volume = clampf(value, 0.0, 1.0)
    AudioServer.set_bus_volume_db(0, linear_to_db(master_volume))

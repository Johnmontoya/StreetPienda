extends Resource

@export var animation: StringName = &"punch"
@export_range(0.001, 5.0, 0.001, "or_greater") var startup := 0.09
@export_range(0.001, 5.0, 0.001, "or_greater") var active_end := 0.17
@export_range(0.001, 5.0, 0.001, "or_greater") var duration := 0.32
@export_range(0.0, 1000.0, 1.0, "or_greater") var reach := 94.0
@export var height := 67.0
@export_range(0, 100, 1, "or_greater") var damage := 10
@export_range(0.0, 5.0, 0.01, "or_greater") var hitstun := 0.22
@export_range(0.0, 1000.0, 1.0, "or_greater") var advance := 0.0
@export var follow_ups: Dictionary[StringName, StringName]

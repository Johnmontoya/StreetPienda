extends Resource

const AttackData := preload("res://scripts/combat/attack_data.gd")

@export var attacks: Dictionary[StringName, AttackData]

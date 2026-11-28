extends "res://scripts/abilities/ability_state.gd"

const Fighter := preload("res://scripts/fighter.gd")

var fighter: Fighter

func _setup() -> void:
	fighter = agent as Fighter

func _enter() -> void:
	super._enter()
	fighter.combat.set_guarding(true)
	fighter.block_reaction_scale = 0.0

func _exit() -> void:
	fighter.combat.set_guarding(false)
	fighter.block_reaction_scale = 1.0

func should_use(rival: Node, distance: float) -> bool:
	return distance <= 130.0 and (rival as Fighter).combat.is_attacking()

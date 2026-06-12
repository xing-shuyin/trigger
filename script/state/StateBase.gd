# StateBase.gd — 所有状态的基类
class_name StateBase
extends Node

var player: User
var fsm: StateMachine

func enter(_previous: StateBase) -> void:
	pass

func exit() -> void:
	pass

func update(_delta: float) -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func handle_input(_event: InputEvent) -> void:
	pass

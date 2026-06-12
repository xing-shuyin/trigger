# StateMachine.gd — 状态机管理器
class_name StateMachine
extends Node

var states: Dictionary = {}
var current: StateBase
var previous: StateBase
var current_name: String = ""
var player: User

func setup() -> void:
	_add("idle", IdleState.new())
	_add("move", MoveState.new())
	_add("skill", SkillState.new())
	_add("stun", StunState.new())
	_add("dead", DeadState.new())

func _add(name: String, state: StateBase) -> void:
	state.player = player
	state.fsm = self
	state.name = name
	states[name] = state
	add_child(state)

func change_to(name: String) -> void:
	if not states.has(name):
		return
	if current:
		current.exit()
	previous = current
	current = states[name]
	current_name = name
	current.enter(previous)

func physics_update(delta: float) -> void:
	if current:
		current.physics_update(delta)

func handle_input(event: InputEvent) -> void:
	if current:
		current.handle_input(event)

extends Node
class_name StateMachine
const KEEP_CURRENT:int = -1
var state_time:float = 0
var current_state:int = -1:
	set(v):
		owner.translation_state(current_state,v)
		current_state = v
		state_time = 0


func _physics_process(delta: float) -> void:
	while true:
		var next_state = owner.get_next_state(current_state)
		if next_state == KEEP_CURRENT:
			break
		else:
			current_state = next_state
	
	owner.tick_physics(delta,current_state)
	
	state_time += delta

extends CharacterBody2D
class_name Enemy

@onready var graphics: Node2D = $Graphics
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var body: CollisionShape2D = $Body
@onready var state_machine: StateMachine = $StateMachine
@onready var stats: Stats = $Stats

const MAX_FALL_SPEED:float = 300
var find_target:bool = false
@export var player_node:CharacterBody2D
@export var knockback:float
var speed:float
var acceleration:float
var knockbacked:float
var pending_damage:Damage
var direction:int = 1:
	set(v):
		if direction == v:
			return
		if v == 0:
			direction = v
			return
		graphics.scale.x = v
		direction = v

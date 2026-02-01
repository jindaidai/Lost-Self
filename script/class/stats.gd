extends Node
class_name Stats

@export var max_health:int
@onready var health:int = max_health:
	set(v):
		v = clampi(v,0,max_health)
		health = v

func refresh_health():
	health = max_health

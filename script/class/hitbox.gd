extends Area2D
class_name HitBox

signal hit(hurt:HurtBox)

func _init() -> void:
	area_entered.connect(attack)

func attack(hurt:HurtBox) -> void:
	hit.emit(hurt)
	hurt.hurt.emit(self)

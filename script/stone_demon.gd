extends Enemy
@onready var search_target: RayCast2D = $Graphics/SearchTarget
@onready var cliff_dection: RayCast2D = $Graphics/CliffDection
@onready var attack_timer: Timer = $AttackTimer

enum State{
	IDLE,
	WALKING,
	ATTACK,
	HURT,
	DEAD
}
var hit_time:bool = false
var can_hit:bool:
	set(v):
		if can_hit == v:
			return
		if v == true:
			attack_timer.start()
		else:
			attack_timer.stop()
		can_hit = v

func _ready() -> void:
	state_machine.current_state = State.IDLE

func translation_state(old,new) -> void:
	if old == State.ATTACK and can_hit == true:
		attack_timer.start()
	
	match new:
		State.IDLE:
			animation_player.play("idle")
		State.WALKING:
			animation_player.play("walking")
			direction = 1 if randi() % 2 == 0 else -1
		State.ATTACK:
			direction = 1 if self.global_position.direction_to(player_node.global_position).x > 0 else -1
			#攻击后将hit_time禁止在attack_timer信号打开
			hit_time = false
			animation_player.play("hit")
		State.HURT:
			stats.health -= pending_damage.amount
			#击退
			var dir = pending_damage.sourse.global_position.direction_to(self.global_position)
			knockbacked = pending_damage.sourse.knockback
			velocity += knockbacked * dir
			
			attack_timer.stop()
			
			pending_damage = null
			
			animation_player.play("hurt")
		State.DEAD:
			animation_player.play("dying")

func get_next_state(state) -> State:
	can_hit = search_target.is_colliding()
	find_target = player_node.global_position.distance_to(self.global_position) < 150 and not can_hit
	
	var should_hit = can_hit and hit_time
	
	if pending_damage:
		return State.HURT
	
	if stats.health == 0 and not state == State.DEAD:
		return State.DEAD
	
	match state:
		State.IDLE:
			if find_target:
				return State.WALKING
			if should_hit:
				return State.ATTACK
		State.WALKING:
			if not find_target:
				return State.IDLE
			if should_hit:
				return State.ATTACK
		State.ATTACK:
			if not animation_player.is_playing():
				if find_target:
					return State.WALKING
				else:
					return State.IDLE
		State.HURT:
			if not animation_player.is_playing():
				return State.IDLE
	
	return state_machine.KEEP_CURRENT

func tick_physics(delta,state) -> void:
	match state:
		State.IDLE:
			idle_move()
		State.DEAD:
			velocity.x = 0
			if not animation_player.is_playing():
				self.queue_free()
		State.WALKING:
			walking_move()
		State.ATTACK:
			hit_move()
		State.HURT:
			hurt_move()
	
	normal_move(delta,state)
	
	move_and_slide()

func normal_move(delta,state) -> void:
	velocity = velocity.move_toward(Vector2(velocity.x,MAX_FALL_SPEED),get_gravity().y * delta)
	
	velocity = velocity.move_toward(Vector2(speed * direction,velocity.y),acceleration * delta)

func walking_move() -> void:
	if find_target:
		direction = 1 if self.global_position.direction_to(player_node.global_position).x > 0 else -1
	if not cliff_dection.is_colliding() and not find_target:
		direction = -direction
	
	speed = 50
	var grand_acceleration = speed/0.2
	acceleration = grand_acceleration

func hit_move() -> void:
	speed = 130
	var grand_acceleration = speed/0.2
	acceleration = grand_acceleration

func hurt_move() -> void:
	speed = 0
	var friction = knockbacked / 0.1
	acceleration = friction

func idle_move() -> void:
	speed = 0
	acceleration = 800

func _on_hurt(hit: HitBox) -> void:
	pending_damage = Damage.new()
	pending_damage.amount = 1
	pending_damage.sourse = hit.owner


func _on_attack_timer_timeout() -> void:
	hit_time = true

extends CharacterBody2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var state_machine: StateMachine = $StateMachine
@onready var coyote_timer: Timer = $CoyoteTimer
@onready var hit_continue_timer: Timer = $HitContinueTimer
@onready var graphics: Node2D = $Graphics
@onready var stats: Stats = $Stats
@onready var invincible_timer: Timer = $InvincibleTimer
@onready var hurtshap: CollisionShape2D = $Graphics/HurtBox/CollisionShape2D

enum State{
	IDLE,
	RUNNING,
	JUMP,
	FALL,
	LANDING,
	SOMERSAULT_START,
	SOMERSAULT_END,
	ATTACK1,
	ATTACK2,
	ATTACK3,
	JUMP_HIT,
	HURT,
	DEAD
}

const ATTACK_STATE:Array[State] = [State.ATTACK1,State.ATTACK2,State.ATTACK3]
const GROUND_STATE:Array[State] = [State.IDLE,State.RUNNING,State.LANDING]
const AIR_STATE:Array[State] = [State.JUMP,State.FALL]
const SOMERSAULT:Array[State] = [State.SOMERSAULT_START,State.SOMERSAULT_END]
const MAX_FALL_SPEED:float = 300
const MAX_SOMERSAULT_SPEED:float = 180
var direction:int = 1:
	set(v):
		if direction == v:
			return
		graphics.scale.x *= -1
		direction = v

var combo_time:int
var speed:float = 100
var knockback:float
var knockbacked:float
var jump_speed:float
var max_jump_time:int
var jump_time:int 
var jump_over:bool
var pending_damage:Damage

func _ready() -> void:
	state_machine.current_state = State.IDLE
	combo_time = 0
	max_jump_time = 2
	jump_time = clampi(jump_time,0,max_jump_time)
	jump_over = false

func translation_state(old,new) -> void:
	
	if old in ATTACK_STATE:
		hit_continue_timer.start()
	
	if is_on_floor():
		jump_time = 0
	
	match new:
		State.IDLE:
			animation_player.play("idle")
		State.RUNNING:
			animation_player.play("running")
		State.JUMP:
			if old == State.FALL and coyote_timer.time_left == 0:
				jump_time += 1
			jump_over = false
			jump_time += 1
			animation_player.play("jump")
			SoundManager.play_sfx("Jump")
		State.FALL:
			if old in GROUND_STATE:
				coyote_timer.start()
			animation_player.play("fall")
		State.LANDING:
			animation_player.play("landing")
		State.HURT:
			stats.health -= pending_damage.amount
			#击退
			var dir = pending_damage.sourse.global_position.direction_to(self.global_position)
			knockbacked = pending_damage.sourse.knockback
			
			velocity = knockbacked * dir
			
			pending_damage = null
			
			animation_player.play("hurt")
		State.SOMERSAULT_START:
			animation_player.play("somersault")
		State.ATTACK1:
			animation_player.play("attack1")
		State.ATTACK2:
			animation_player.play("attack2")
		State.ATTACK3:
			animation_player.play("attack3")
		State.JUMP_HIT:
			animation_player.play("jump_hit")
		State.DEAD:
			animation_player.play("dying")

func get_next_state(state) -> State:
	var dir = Input.get_axis("left","right")
	if dir and state not in SOMERSAULT:
		direction = dir
	var is_running:bool = dir and is_on_floor()
	var is_idle:bool = not dir and is_on_floor()
	var can_jump:bool = coyote_timer.time_left > 0 or jump_time < max_jump_time
	var should_jump:bool = Input.is_action_just_pressed("jump") and can_jump
	var can_somersault:bool = Input.is_action_pressed("somersault") and is_on_floor()
	var is_fall:bool = velocity.y > 0 and coyote_timer.time_left == 0 and jump_over
	var should_hit:bool = Input.is_action_pressed("hit")

	if pending_damage:
		return State.HURT

	match state:
		State.IDLE:
			if is_running:
				return State.RUNNING
			if should_jump:
				return State.JUMP
			if can_somersault:
				return State.SOMERSAULT_START
			if is_fall:
				return State.FALL
			if should_hit:
				combo_time += 1
				var hit_model:int = combo_time % 3
				match hit_model:
					1:
						return State.ATTACK1
					2:
						return State.ATTACK2
					0:
						return State.ATTACK3
		State.RUNNING:
			if is_idle:
				return State.IDLE
			if should_jump:
				return State.JUMP
			if can_somersault:
				return State.SOMERSAULT_START
			if is_fall:
				return State.FALL
			if should_hit:
				combo_time += 1
				var hit_model:int = combo_time % 3
				match hit_model:
					1:
						return State.ATTACK1
					2:
						return State.ATTACK2
					0:
						return State.ATTACK3
		State.JUMP:
			if is_fall:
				return State.FALL
			if should_hit:
				return State.JUMP_HIT
		State.FALL:
			if state_machine.state_time > 1 and is_on_floor():
				return State.LANDING
			if is_running:
				return State.RUNNING
			if is_idle:
				return State.IDLE
			if should_jump:
				return State.JUMP
			if should_hit:
				combo_time += 1
				var hit_model:int = combo_time % 3
				match hit_model:
					1:
						return State.ATTACK1
					2:
						return State.ATTACK2
					0:
						return State.ATTACK3
		State.LANDING:
			if not animation_player.is_playing():
				return State.IDLE
		State.SOMERSAULT_START:
			if should_jump:
				return State.JUMP
			if state_machine.state_time > 0.4:
				return State.SOMERSAULT_END
		State.SOMERSAULT_END:
			if not animation_player.is_playing():
				if is_running:
					return State.RUNNING
				elif is_fall:
					return State.FALL
				else:
					return State.IDLE
		State.ATTACK1:
			if not animation_player.is_playing():
				return State.IDLE
		State.ATTACK2:
			if not animation_player.is_playing():
				return State.IDLE
		State.ATTACK3:
			if not animation_player.is_playing():
				return State.IDLE
		State.JUMP_HIT:
			if not animation_player.is_playing():
				if is_fall:
					return State.FALL
				if is_idle:
					return State.IDLE
				if is_running:
					return State.RUNNING
		State.HURT:
			invincible_timer.start()
			hurtshap.disabled = true
			if not animation_player.is_playing():
				if is_fall:
					return State.FALL
				if is_idle:
					return State.IDLE
				if is_running:
					return State.RUNNING
	return state_machine.KEEP_CURRENT

func tick_physics(delta,state) -> void:
	normal_move(delta,state)
	
	if state in ATTACK_STATE:
		attack_move(delta)
	
	match state:
		State.IDLE:
			pass
		State.HURT:
			pass
		State.RUNNING:
			running_move(delta)
		State.JUMP:
			jump_move(delta)
		State.FALL:
			fall_move(delta)
		State.LANDING:
			land_move(delta)
		State.SOMERSAULT_START:
			somersault_start_move(delta)
		State.SOMERSAULT_START:
			somersault_end_move(delta)
		State.JUMP_HIT:
			jump_move(delta)
	
	move_and_slide()


func running_move(delta) -> void:
	var dir = Input.get_axis("left","right")
	speed = 100
	var grand_acceleration = speed/0.2
	velocity = velocity.move_toward(Vector2(speed * dir,velocity.y),delta * grand_acceleration)


func somersault_start_move(delta) -> void:
	speed = MAX_SOMERSAULT_SPEED
	var grand_acceleration = speed / 0.1
	velocity = velocity.move_toward(Vector2(speed * direction,velocity.y),delta * grand_acceleration)

func somersault_end_move(delta) -> void:
	var friction = MAX_FALL_SPEED / 0.1
	velocity = velocity.move_toward(Vector2(0,velocity.y),friction * delta)

func jump_move(delta) -> void:
	if not jump_over:
		jump_speed = -300
		velocity.y = jump_speed
		coyote_timer.stop()
		jump_over = true
	if Input.is_action_just_released("jump"):
		if velocity.y < -100:
			velocity.y = -100
	var dir = Input.get_axis("left","right")
	speed = 100
	var air_acceleration = speed/0.1
	velocity = velocity.move_toward(Vector2(speed * dir,velocity.y),delta * air_acceleration)

func fall_move(delta) -> void:
	var dir = Input.get_axis("left","right")
	speed = 100
	var air_acceleration = speed/0.1
	velocity = velocity.move_toward(Vector2(speed * dir,velocity.y),delta * air_acceleration)

func land_move(delta) -> void:
	velocity = velocity.move_toward(Vector2(0,velocity.y),speed/0.1 * delta)

func normal_move(delta,state) -> void:
	velocity = velocity.move_toward(Vector2(velocity.x,MAX_FALL_SPEED),get_gravity().y * delta)
	
	if state not in SOMERSAULT:
		var dir = Input.get_axis("left","right")
		if not dir:
			var friction = speed / 0.1
			velocity = velocity.move_toward(Vector2(0,velocity.y),friction * delta)

func attack_move(delta) -> void:
	var friction = speed / 0.1
	velocity = velocity.move_toward(Vector2(0,velocity.y),friction * delta)

func hurt_move(delta) -> void:
	var friction = knockbacked / 0.1
	velocity = velocity.move_toward(Vector2(0,velocity.y),friction * delta)

func clear_combo_time() -> void:
	combo_time = 0


func _on_hurt(hit: HitBox) -> void:
	pending_damage = Damage.new()
	pending_damage.amount = 1
	pending_damage.sourse = hit.owner


func _on_hit(hurt: HurtBox) -> void:
	knockback = 100


func _on_invincible_timer_timeout() -> void:
	hurtshap.disabled = false

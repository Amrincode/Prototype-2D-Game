extends CharacterBody2D

signal interacted

@export var speed := 220.0
@export var movement_bounds := Rect2(82, 118, 988, 420)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var can_move := true
var last_direction := "down"

func _ready() -> void:
	global_position = GameState.player_pos

func _physics_process(_delta: float) -> void:
	if not can_move:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var input_vector := Vector2.ZERO

	input_vector.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	input_vector.y = Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	input_vector = input_vector.normalized()

	if input_vector != Vector2.ZERO:
		velocity = input_vector * speed
		_update_walk_animation(input_vector)
	else:
		velocity = Vector2.ZERO
		_update_idle_animation()

	move_and_slide()
	global_position.x = clamp(global_position.x, movement_bounds.position.x, movement_bounds.end.x)
	global_position.y = clamp(global_position.y, movement_bounds.position.y, movement_bounds.end.y)

	GameState.player_pos = global_position

	if Input.is_action_just_pressed("interact"):
		interacted.emit()

func _update_walk_animation(input_vector: Vector2) -> void:
	if abs(input_vector.x) > abs(input_vector.y):
		if input_vector.x > 0:
			# Moving right: normal right animation
			last_direction = "right"
			sprite.flip_h = false
			sprite.play("right_walk")
		else:
			# Moving left: same right animation, but flipped
			last_direction = "left"
			sprite.flip_h = true
			sprite.play("right_walk")
	else:
		sprite.flip_h = false

		if input_vector.y > 0:
			last_direction = "down"
			sprite.play("down_walk")
		else:
			last_direction = "up"
			sprite.play("up_walk")

func _update_idle_animation() -> void:
	if last_direction == "right":
		sprite.flip_h = false
		sprite.play("right_idle")
	elif last_direction == "left":
		sprite.flip_h = true
		sprite.play("right_idle")
	else:
		sprite.flip_h = false
		sprite.play(last_direction + "_idle")

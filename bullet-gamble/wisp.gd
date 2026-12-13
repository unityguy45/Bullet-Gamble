extends CharacterBody3D

@export var max_health := 25
@export var hover_speed := 4.0
@export var hover_distance := 10.0
@export var hover_height := 2.0
@export var detection_range := 40.0
@export var charge_cooldown := 2.5
@export var windup_time := 0.6
@export var charge_speed := 30.0
@export var charge_time := 0.6
@export var hit_range := 1.8
@export var damage := 15
@export var slow_amount := 0.5
@export var slow_time := 2.0

@onready var sprite: SpriteBase3D = $Sprite3D

enum State { HOVER, WINDUP, CHARGE, RECOVER }

var state := State.HOVER
var player: Node3D
var health := 25
var timer := 0.0
var charge_dir := Vector3.ZERO
var bob_time := 0.0
var has_hit := false


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	timer = charge_cooldown * randf_range(0.5, 1.0)
	bob_time = randf() * TAU


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	var to_player := player.global_position - global_position
	var dist := to_player.length()
	timer -= delta
	bob_time += delta * 3.0

	match state:
		State.HOVER:
			var flat := Vector3(to_player.x, 0, to_player.z)
			var target := player.global_position - flat.normalized() * hover_distance
			target.y = player.global_position.y + hover_height + sin(bob_time) * 0.5
			var speed := hover_speed
			if dist > hover_distance * 2.0:
				speed = hover_speed * 3.0
			var want := (target - global_position).limit_length(speed)
			velocity = velocity.move_toward(want, 12.0 * delta)
			if timer <= 0.0 and dist < hover_distance * 2.0:
				state = State.WINDUP
				timer = windup_time
		State.WINDUP:
			velocity = velocity.move_toward(Vector3.ZERO, 30.0 * delta)
			var pulse := 1.0 + absf(sin(timer * 30.0)) * 2.0
			sprite.modulate = Color(pulse, pulse, pulse, 1)
			if timer <= 0.0:
				charge_dir = (player.global_position + Vector3.UP * 0.5 - global_position).normalized()
				state = State.CHARGE
				timer = charge_time
				has_hit = false
				sprite.modulate = Color(2, 2, 2, 1)
		State.CHARGE:
			velocity = charge_dir * charge_speed
			if not has_hit and dist < hit_range:
				has_hit = true
				if player.has_method("take_damage"):
					player.take_damage(damage, global_position)
				if player.has_method("apply_slow"):
					player.apply_slow(slow_amount, slow_time)
				end_charge()
			elif timer <= 0.0 or get_slide_collision_count() > 0:
				end_charge()
		State.RECOVER:
			velocity = velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			if timer <= 0.0:
				state = State.HOVER
				timer = charge_cooldown

	move_and_slide()


func end_charge() -> void:
	state = State.RECOVER
	timer = 0.5
	sprite.modulate = Color.WHITE


func take_damage(amount: int) -> void:
	health -= amount
	sprite.modulate = Color(3, 3, 3, 1)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.12)
	if state == State.WINDUP:
		end_charge()
	if health <= 0:
		queue_free()

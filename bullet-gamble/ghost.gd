extends CharacterBody3D

@export var max_health := 20
@export var move_speed := 5.0
@export var float_height := 1.5
@export var bob_amount := 0.4
@export var contact_damage := 12
@export var contact_range := 2.0
@export var contact_cooldown := 1.0
@export var phase_alpha := 0.7

@onready var sprite: SpriteBase3D = $Sprite3D

var player: Node3D
var health := 20
var contact_timer := 0.0
var bob_time := 0.0


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	bob_time = randf() * TAU
	sprite.modulate.a = phase_alpha
	player = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		if player == null:
			return

	bob_time += delta * 2.0
	var target := player.global_position + Vector3.UP * (float_height + sin(bob_time) * bob_amount)
	var to_target := target - global_position
	var step := move_speed * delta
	if to_target.length() > step:
		global_position += to_target.normalized() * step
	else:
		global_position = target

	sprite.modulate.a = phase_alpha + sin(bob_time * 1.5) * 0.15

	contact_timer = maxf(contact_timer - delta, 0.0)
	if contact_timer <= 0.0 and player.has_method("take_damage"):
		if global_position.distance_to(player.global_position) < contact_range:
			player.take_damage(contact_damage, global_position)
			contact_timer = contact_cooldown


func take_damage(amount: int) -> void:
	health -= amount
	sprite.modulate = Color(3, 3, 3, 1)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color(1, 1, 1, phase_alpha), 0.12)
	if health <= 0:
		queue_free()

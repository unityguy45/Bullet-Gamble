extends Node3D

@export var enemy_scenes: Array[PackedScene] = []
@export var start_delay := 3.0
@export var spawn_interval := 8.0
@export var min_interval := 0.3
@export var double_every := 10.0
@export var max_enemies := 25
@export var cap_duration := 90.0
@export var spawn_radius := 6.0
@export var min_player_distance := 15.0

var timer := 0.0
var elapsed := 0.0


func _ready() -> void:
	timer = start_delay + randf() * spawn_interval


func _process(delta: float) -> void:
	elapsed += delta
	timer -= delta
	if timer <= 0.0:
		try_spawn()
		var rate_multiplier := pow(2.0, elapsed / double_every)
		timer = maxf(min_interval, spawn_interval / rate_multiplier)


func try_spawn() -> void:
	if enemy_scenes.is_empty():
		return
	if elapsed < cap_duration and get_tree().get_nodes_in_group("enemy").size() >= max_enemies:
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player and player.global_position.distance_to(global_position) < min_player_distance:
		return
	var scene: PackedScene = enemy_scenes.pick_random()
	if scene == null:
		return
	var enemy := scene.instantiate() as Node3D
	get_tree().current_scene.add_child(enemy)
	var offset := Vector3(randf_range(-spawn_radius, spawn_radius), 0.0, randf_range(-spawn_radius, spawn_radius))
	enemy.global_position = global_position + offset

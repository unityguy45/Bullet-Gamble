extends Node3D

@export var orbit_center := Vector3(-28.0, 100.0, 213.0)
@export var orbit_radius := 260.0
@export var orbit_height := 150.0
@export var orbit_speed := 0.08

@onready var cam: Camera3D = $Camera3D

var angle := 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$UI/Buttons/Play.pressed.connect(_on_play)
	$UI/Buttons/Quit.pressed.connect(_on_quit)
	$UI/Buttons/Play.grab_focus()


func _process(delta: float) -> void:
	angle += orbit_speed * delta
	cam.global_position = orbit_center + Vector3(cos(angle) * orbit_radius, orbit_height, sin(angle) * orbit_radius)
	cam.look_at(orbit_center + Vector3.UP * 20.0, Vector3.UP)


func _on_play() -> void:
	get_tree().change_scene_to_file("res://Main.tscn")


func _on_quit() -> void:
	get_tree().quit()

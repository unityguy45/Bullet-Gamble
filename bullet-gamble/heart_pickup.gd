extends Area3D

@export var heal_amount := 20
@export var lifetime := 15.0
@export var bob_height := 0.3
@export var bob_speed := 3.0

@onready var sprite: Sprite3D = $Sprite3D

var time := 0.0
var base_y := 0.0


func _ready() -> void:
	base_y = sprite.position.y
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	time += delta
	sprite.position.y = base_y + sin(time * bob_speed) * bob_height
	if time > lifetime - 3.0:
		sprite.visible = int(time * 8.0) % 2 == 0
	if time > lifetime:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body.has_method("heal"):
		body.heal(heal_amount)
		queue_free()

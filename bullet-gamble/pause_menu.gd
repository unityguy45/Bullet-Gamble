extends CanvasLayer

@onready var panel: Control = $Root


func _ready() -> void:
	panel.visible = false
	$Root/Buttons/Resume.pressed.connect(resume)
	$Root/Buttons/MainMenu.pressed.connect(_on_main_menu)
	$Root/Buttons/Quit.pressed.connect(_on_quit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused:
			resume()
		else:
			pause()
		get_viewport().set_input_as_handled()


func pause() -> void:
	get_tree().paused = true
	panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	$Root/Buttons/Resume.grab_focus()


func resume() -> void:
	get_tree().paused = false
	panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")


func _on_quit() -> void:
	get_tree().quit()

extends Label

var elapsed := 0.0


func _process(delta: float) -> void:
	elapsed += delta
	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	var hundredths := int((elapsed - floorf(elapsed)) * 100.0)
	text = "%02d:%02d.%02d" % [minutes, seconds, hundredths]

class_name FloatingText
extends Label

func setup(text_val: String, color: Color, start_pos: Vector2, duration: float = 1.15) -> void:
	text = text_val
	modulate = color
	z_index = 120
	reset_size()
	global_position = start_pos - size * 0.5
	pivot_offset = size * 0.5
	
	# Анимация взлета и растворения
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "global_position:y", global_position.y - 52.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.22, 1.22), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, duration * 0.65).set_delay(duration * 0.35)
	tween.chain().tween_callback(queue_free)

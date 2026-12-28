extends Control
class_name VirtualJoystick

signal moved(value: Vector2)

var value := Vector2.ZERO
var _finger := -1
var _radius := 62.0

func _ready() -> void:
	custom_minimum_size = Vector2(150, 150)
	mouse_filter = Control.MOUSE_FILTER_STOP

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, _radius, Color(0.05, 0.08, 0.12, 0.34))
	draw_arc(center, _radius, 0.0, TAU, 48, Color(1, 1, 1, 0.48), 3.0)
	draw_circle(center + value * 39.0, 27.0, Color(0.88, 0.93, 1.0, 0.82))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
			_update_value(event.position)
		elif not event.pressed and event.index == _finger:
			_finger = -1
			value = Vector2.ZERO
			moved.emit(value)
			queue_redraw()
	elif event is InputEventScreenDrag and event.index == _finger:
		_update_value(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_finger = 0
			_update_value(event.position)
		else:
			_finger = -1
			value = Vector2.ZERO
			moved.emit(value)
			queue_redraw()
	elif event is InputEventMouseMotion and _finger == 0:
		_update_value(event.position)

func _update_value(point: Vector2) -> void:
	var offset := point - size * 0.5
	value = offset.limit_length(_radius) / _radius
	moved.emit(value)
	queue_redraw()

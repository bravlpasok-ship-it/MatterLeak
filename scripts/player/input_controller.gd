class_name InputController
extends Node
var config: GameConfig
var touch_multiplier: float = 1.0
var is_ui_position: Callable
var pointer_id: int = -2
var anchor := Vector2.ZERO
var pointer := Vector2.ZERO

func _unhandled_input(event: InputEvent) -> void:
	# Touch-generated mouse events are needed by built-in Buttons, but movement
	# reads the original finger events to avoid two competing pointer streams.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch and event.pressed and is_ui_position.is_valid() and is_ui_position.call(event.position):
		return
	if event is InputEventScreenTouch:
		if event.pressed and pointer_id == -2:
			pointer_id = event.index
			anchor = event.position
			pointer = anchor
		elif not event.pressed and event.index == pointer_id:
			reset()
	elif event is InputEventScreenDrag and event.index == pointer_id:
		pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and pointer_id == -2:
			pointer_id = -1
			anchor = event.position
			pointer = anchor
		elif not event.pressed and pointer_id == -1:
			reset()
	elif event is InputEventMouseMotion and pointer_id == -1:
		pointer = event.position

func _input(event: InputEvent) -> void:
	# Release must be seen even when a UI control consumes it.
	if event is InputEventScreenTouch and not event.pressed and event.index == pointer_id:
		reset()
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and pointer_id == -1:
		reset()

func direction() -> Vector2:
	var keyboard := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)))
	if keyboard != Vector2.ZERO:
		return keyboard.normalized()
	if pointer_id == -2:
		return Vector2.ZERO
	# Coordinates are viewport units: consistent across canvas stretch/resolutions.
	var drag := pointer - anchor
	if drag.length() <= config.drag_dead_zone:
		return Vector2.ZERO
	return drag.normalized() * clampf((drag.length() - config.drag_dead_zone) * touch_multiplier / config.drag_sensitivity, 0.0, 1.0)

func reset() -> void:
	pointer_id = -2
	pointer = Vector2.ZERO
	anchor = Vector2.ZERO

# Demo controller for versatile tentacle tool
# Adapted from Smitner-Studio/tentacle-arm-showcase

@tool

extends Node2D

# Demo controller for eye add/remove API
# Demonstrates the dynamic eye API from Arm.gd:

@export_tool_button("Add Eye") var add_eye_action = _add_eye
@export_tool_button("Remove Eye") var remove_eye_action = _remove_eye
@export_tool_button("Next Mode") var next_mode_action = _next_mode

@export var tentacle: Arm

# Stack of added eyes for undo functionality
var _added_eyes: Array = []

func _add_eye() -> void:
	var new_eye = tentacle.add_eye()
	if new_eye:
		_added_eyes.append(new_eye)
		print("Added eye! Total: ", tentacle.get_eye_count())
	else:
		print("No room for more eyes!")

func _remove_eye() -> void:
	if _added_eyes.size() > 0:
		var last_eye = _added_eyes.pop_back()
		tentacle.remove_eye(last_eye)
		print("Removed eye! Total: ", tentacle.get_eye_count())
	else:
		print("No eyes to remove!")

func _next_mode() -> void:
	# Cycle through operation modes
	var current_mode: int = tentacle.operation_mode
	var modes: Array[Syntax] = [Syntax.MODE_WAVE, Syntax.MODE_RANDOM, Syntax.MODE_TARGET_FOLLOW, Syntax.MODE_USER_CONTROLLED]
	var next_index: int = (current_mode + 1) % modes.size()
	tentacle.operation_mode = modes[next_index]
	print("Switched to mode: ", modes[next_index])

func _input(event: InputEvent) -> void:
	if not tentacle:
		return

	# Cycle modes with F5 key
	if event.is_action_pressed("ui_accept"):
		_next_mode()

	# Space/Enter: Add eye
	if event.is_action_pressed("ui_accept"):
		_add_eye()

	# Escape: Remove last added eye
	if event.is_action_pressed("ui_cancel"):
		_remove_eye()

	# F5: Cycle mode (alternative)
	if event.is_action_pressed("ui_left"):
		_next_mode()
# Eye script for versatile tentacle tool
# Adapted from original Arm.gd eye functionality

extends Node2D
@icon("res://sprites/eye.png")

# Reference to the tentacle arm
@export var tentacle: Arm

# Position parameters
export_range(1.0, 100.0, 1.0) var offset_distance: float = 4.0
export var side: int = 1  # +1 or -1 for alternating sides

func _ready() -> void:
	# Connect to tentacle signals if needed
	pass


# Update position based on arm segment
func update_position(segment_index: int, arm_segments: Array[Vector2], container: Node2D) -> void:
	if segment_index < 1 or segment_index >= arm_segments.size():
		return

	# Calculate world position perpendicular to arm direction
	var direction := (arm_segments[segment_index] - arm_segments[segment_index - 1]).normalized()
	var perpendicular := Vector2(-direction.y, direction.x)
	var world_pos := arm_segments[segment_index] + perpendicular * offset_distance * float(side)

	# Convert to container's local space (inside SubViewport)
	position = container.to_local(world_pos)

	# Make eye look at arm tip
	set_target(arm_segments[-1])


# Make eye look at target position
func set_target(target_pos: Vector2) -> void:
	# Simple look-at behavior
	var direction := target_pos - global_position
	if direction.length() > 0:
		var angle := atan2(direction.y, direction.x)
		rotation = angle


#region Signals

# Signal when clicked (for interaction)
signal clicked

#endregion
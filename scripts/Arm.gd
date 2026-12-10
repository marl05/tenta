# Versatile Tentacle Tool - FABRIK IK with Multiple Motion Modes
# Adapted from Smitner-Studio/tentacle-arm-showcase
# Now a reusable Godot 4.5 node with extended API

# Godot 4.5 compatible
# @tool annotation for editor usage

# Name: VersatileTentacle
# Description: A modular tentacle with FABRIK inverse kinematics, wave motion, and configurable rendering.
# Usage: Instantiate as a Node2D child, set base_node and optionally target. All parameters are exposed in the inspector.

#region Exports - Node References
# Main tentacle line
export (NodePath, "") var base_node: Line2D:
	set(value):
		base_node = value
		if base_node:
			_base_position = base_node.position
		_apply_line_width()
		_apply_width_curve()
		_initialize_segments()

# Shadow tentacle (optional)
export (NodePath, "") var shadow_node: Line2D:
	set(value):
		shadow_node = value
		_apply_line_width()
		_apply_width_curve()

# Optional target node to track. If not set, tracks mouse position instead.
export (NodePath, "") var target: Node2D

#endregion

#region Exports - IK Configuration
# More segments = smoother curves but higher computation cost. Start low, increase if jerky.
# The setter rebuilds the segment arrays so you can see changes immediately in the editor.
export_range(3, 200, 1) var num_segments: int = 24:
	set(value):
		num_segments = value
		_initialize_segments()

# Total arm length. IK will compress the arm when target is closer than this distance.
# The setter recalculates segment lengths for immediate visual feedback in the editor.
export_range(10.0, 512.0, 1.0) var max_length: float = 128.0:
	set(value):
		max_length = value
		_initialize_segments()

# Higher iterations = more accurate target tracking but diminishing returns after 3-4.
export_range(1, 10, 1) var ik_iterations: int = 2

# Constraint iterations for maintaining segment lengths
export_range(1, 50, 1) var constraint_iterations: int = 10

# Enable or disable constraints
export var enable_constraints: bool = true

# Mode of operation
enum OperationMode {
	MODE_WAVE,          # Organic sine wave motion (default)
	MODE_RANDOM,        # Random perturbations for organic feel
	MODE_TARGET_FOLLOW, # Follow target with smooth interpolation
	MODE_USER_CONTROLLED # User controls tip position via signal
}
export_enum OperationMode, "wave,random,target_follow,user_controlled" var operation_mode: OperationMode = OperationMode.MODE_WAVE

# Wave-specific parameters
export_range(0.0, 20.0, 0.1) var wave_amplitude: float = 2.5
export_range(0.0, 10.0, 0.1) var wave_frequency: float = 2.0
export_range(0.0, 50.0, 0.1) var wave_speed: float = 3.0

# Random mode parameters
export_range(0.0, 10.0, 0.1) var random_amplitude: float = 1.0
export_range(0.0, 10.0, 0.1) var random_frequency: float = 1.0

# Target follow parameters
export_range(0.0, 1.0, 0.01) var follow_smoothness: float = 0.1

# User controlled - will be driven by signals
export_signal var set_target_position: Vector2

#endregion

#region Exports - Visual Properties
# Base width of the Line2D in pixels. The width_curve modulates this value along the length.
export_range(1.0, 200.0, 0.5) var line_width: float = 24.0:
	set(value):
		line_width = value
		_apply_line_width()

# Width curve controls tapering from base (thick) to tip (thin)
export var width_curve: Curve

#endregion

#region Exports - Shadow
export var min_shadow_offset: Vector2 = Vector2(0, 5)
export var max_shadow_offset: Vector2 = Vector2(0, 20)

#endregion

#region Exports - Eyes (Debug/Interaction)
# Container node for spawned eyes (should be inside SubViewport for outline treatment)
export var eye_container: Node2D

# Eye scene to instantiate when add_eye() is called
export var eye_scene: PackedScene

# Minimum segments between eyes - prevents clustering
export_range(1, 20, 1) var segment_spacing: int = 2

# Perpendicular distance from arm centerline
export_range(1.0, 100.0, 1.0) var eye_offset_distance: float = 4.0

#endregion

#region Private Variables
var _segments: Array[Vector2] = []
var _segment_lengths: Array[float] = []
var _base_position: Vector2
var _wave_time: float = 0.0
var _eyes: Array[Dictionary] = []
var _current_mode_index: int = 0
var _target_velocity: Vector2 = Vector2.ZERO
#endregion

#region Constants
const TAU = 6.283185307179586
#endregion

#region Core Methods

# Runs on scene load and sets up segments.
func _ready() -> void:
	if base_node:
		_base_position = base_node.position
	_apply_line_width()
	_apply_width_curve()
	_initialize_segments()


# Runs each physics frame applying IK, constraints, wave motion, then constraints again.
func _physics_process(delta: float) -> void:
	# Determine target position based on mode
	var target_pos: Vector2
	
	switch operation_mode:
		mode OperationMode.MODE_WAVE:
			# Track mouse position (default behavior)
			target_pos = get_global_mouse_position()
		mode OperationMode.MODE_RANDOM:
			# Add random perturbation to mouse position
			var mouse_pos = get_global_mouse_position()
			var random_offset = Vector2(randf() * random_amplitude, randf() * random_amplitude)
			target_pos = mouse_pos + random_offset
		mode OperationMode.MODE_TARGET_FOLLOW:
			# Smoothly follow target if set, otherwise mouse
			if target and target.is_inside_tree():
				_target_velocity = (_global_position - _target_velocity) * (1.0 - follow_smoothness) + target.global_position * follow_smoothness
				target_pos = _target_velocity
			else:
				target_pos = get_global_mouse_position()
		mode OperationMode.MODE_USER_CONTROLLED:
			# Use signaled target position
			if has_signal("set_target_position"):
				target_pos = get("_set_target_position")
			else:
				target_pos = get_global_mouse_position()
	
	solve_ik(target_pos)
	
	apply_constraints()
	
	# Apply mode-specific motion
	switch operation_mode:
		mode OperationMode.MODE_WAVE:
			apply_wave_motion(delta)
		mode OperationMode.MODE_RANDOM:
			apply_random_motion(delta)
		mode OperationMode.MODE_TARGET_FOLLOW:
			# No additional wave, just constraints
			pass
		mode OperationMode.MODE_USER_CONTROLLED:
			# No additional motion, just constraints
			pass
	
	apply_constraints()
	update_line2d()
	_update_eyes()


#endregion

#region FABRIK IK Solver

# Two-pass FABRIK IK: backward pass pulls tip to target, forward pass anchors base.
# Iterate both to satisfy tip and base constraints simultaneously.
func solve_ik(target_position: Vector2) -> void:
	# Set the tip to the target
	_segments[-1] = target_position

	for _iter in range(ik_iterations):
		# Backward: Start from the known good tip position and work back
		# After this pass, tip is correct but base has drifted
		for i in range(num_segments - 1, -1, -1):
			var vec: Vector2 = _segments[i] - _segments[i + 1]
			var direction: Vector2 = vec.normalized()
			_segments[i] = _segments[i + 1] + direction * _segment_lengths[i]

		# Forward: Re-anchor the base and propagate correct lengths forward
		# After this pass, base is correct but tip has moved slightly off target
		# That's why we iterate - each iteration gets closer to satisfying both
		_segments[0] = _base_position
		for i in range(num_segments):
			var vec: Vector2 = _segments[i + 1] - _segments[i]
			var direction: Vector2 = vec.normalized()
			_segments[i + 1] = _segments[i] + direction * _segment_lengths[i]


#endregion

#region Constraint Maintenance

# Moves both _segments toward each other to fix segment stretching.
# Multiple iterations let corrections ripple through the chain.
func apply_constraints() -> void:
	if not enable_constraints:
		return
	_segments[0] = _base_position

	for _iter in range(constraint_iterations):
		for i in range(num_segments):
			var current_vec: Vector2 = _segments[i + 1] - _segments[i]
			var distance: float = current_vec.length()

			# Segments can overlap during extreme IK solving (rapid target movements).
			# If that happens _segments can stay stuck.
			# If the distance is small, separate them with an arbitrary direction.
			if distance < 0.0001:
				_segments[i + 1] = _segments[i] + Vector2.RIGHT * _segment_lengths[i]
				continue

			# Calculate the error between current and target length
			var target_vec: Vector2 = current_vec.normalized() * _segment_lengths[i]
			var error_vec: Vector2 = target_vec - current_vec

			# Apply 25% of error to each segment (bilateral correction = 50% total)
			# Base is immovable anchor point - only its neighbor moves toward it
			if i > 0:
				_segments[i] -= error_vec * 0.25
			_segments[i + 1] += error_vec * 0.25

		_segments[0] = _base_position

#endregion

#region Motion Systems

# Adds sine wave displacement perpendicular to arm direction so waves don't fight IK.
# Phase-based animation creates traveling waves from base to tip.
func apply_wave_motion(delta: float) -> void:
	# No amplitude, no wave!! (╯°o°）╯︵ ┻━┻
	if wave_amplitude <= 0.0:
		return

	_wave_time += delta * wave_speed

	var total_length: float = 0.0
	for length in _segment_lengths:
		total_length += length

	var accumulated_length: float = 0.0
	for i in range(1, _segments.size()):
		accumulated_length += _segment_lengths[i - 1]

		# Normalized position (0-1) along the arm determines wave phase offset
		var t: float = accumulated_length / total_length

		var vec: Vector2 = _segments[i] - _segments[i - 1]
		var direction: Vector2 = vec.normalized()
		var perpendicular: Vector2 = direction.orthogonal()

		# Phase combines time (animation) with position (traveling wave) ᶘ ◕ᴥ◕ᶅ
		var wave_phase: float = _wave_time + t * wave_frequency * TAU
		var wave_offset: float = sin(wave_phase) * wave_amplitude
		_segments[i] += perpendicular * wave_offset


# Adds random perturbations for organic, less predictable movement.
func apply_random_motion(delta: float) -> void:
	if random_amplitude <= 0.0:
		return

	_wave_time += delta * random_frequency

	var total_length: float = 0.0
	for length in _segment_lengths:
		total_length += length

	var accumulated_length: float = 0.0
	for i in range(1, _segments.size()):
		accumulated_length += _segment_lengths[i - 1]

		# Normalized position along the arm
		var t: float = accumulated_length / total_length

		# Random offset that changes over time
		var noise: float = sin(t * TAU + _wave_time) * random_amplitude * 0.5
		var vec: Vector2 = _segments[i] - _segments[i - 1]
		var direction: Vector2 = vec.normalized()
		var perpendicular: Vector2 = direction.orthogonal()

		_segments[i] += perpendicular * noise


#endregion

#region Line2D Updates

# Updates Line2D points
# Shadow offset interpolates from small (base) to large (tip) for depth trick.
func update_line2d() -> void:
	base_node.clear_points()
	for pos in _segments:
		base_node.add_point(base_node.to_local(pos))

	if shadow_node:
		shadow_node.clear_points()
		for i in range(_segments.size()):
			var t: float = float(i) / float(_segments.size() - 1)
			var shadow_offset: Vector2 = min_shadow_offset.lerp(max_shadow_offset, t)
			var offset_pos: Vector2 = _segments[i] + shadow_offset
			shadow_node.add_point(shadow_node.to_local(offset_pos))


#endregion

#region Segment Initialization

# Rebuilds segment arrays when num_segments or max_length change.
# Starts with straight horizontal line so IK has valid initial positions.
func _initialize_segments() -> void:
	# Early exit if called from setter before nodes are ready
	if not base_node:
		return

	# Clear and rebuild arrays
	_segments.clear()
	_segment_lengths.clear()

	_segments.append(_base_position)
	for i in range(num_segments):
		# Equal-length segments simplify math and create even wave distribution
		var length: float = max_length / num_segments
		_segment_lengths.append(length)
		_segments.append(_base_position + Vector2(length * (i + 1), 0))

	# Update visual immediately for editor feedback
	update_line2d()


#endregion

#endregion

#region Width Management

# Syncs width to both Line2Ds so shadow matches main tentacle perfectly.
# Setter pattern enables live editor updates with @tool.
func _apply_line_width() -> void:
	# Null checks because setter runs before _ready() during scene load
	if base_node:
		base_node.width = line_width
	if shadow_node:
		shadow_node.width = line_width


# Syncs width curve to both Line2Ds.
# Runs in setter for live editor updates, includes null checks since setters run before _ready().
func _apply_width_curve() -> void:
	if not width_curve:
		return

	# Null checks because setter runs before _ready() during scene load
	if base_node:
		base_node.width_curve = width_curve
	if shadow_node:
		shadow_node.width_curve = width_curve


#endregion

#region Eye API

# Spawns an eye at the first available segment position.
# Returns EyeData if successful, null if no room or missing dependencies.
func add_eye() -> Dictionary:
	if not eye_container or not eye_scene:
		return null
	if _segments.size() < 4:
		return null

	var valid_index := _find_valid_segment()
	if valid_index == -1:
		return null  # No room for more eyes

	var eye_instance: Node2D = eye_scene.instantiate()
	eye_container.add_child(eye_instance)

	var eye_data := {
		"node": eye_instance,
		"segment_index": valid_index,
		"side": 1 if (_eyes.size() % 2 == 0) else -1,  # Alternate sides
		"offset_distance": eye_offset_distance
	}

	_eyes.append(eye_data)
	return eye_data


# Removes a specific eye and frees its node.
func remove_eye(eye_data: Dictionary) -> void:
	if eye_data == null:
		return

	_eyes.erase(eye_data)
	if eye_data.has("node") and eye_data["node"].is_instance_valid():
		eye_data["node"].queue_free()


# Returns current number of eyes.
func get_eye_count() -> int:
	return _eyes.size()


# Returns all eyes for external inspection (debug visualization etc).
func get_eyes() -> Array[Dictionary]:
	return _eyes


#endregion

#region Eye Private Methods

# Finds first valid segment index for a new eye.
# Searches tip-to-base as tip is more visible... ;)
func _find_valid_segment() -> int:
	var segment_count := _segments.size()
	if segment_count < 4:
		return -1

	# Collect used indices
	var used: Array[int] = []
	for eye_data in _eyes:
		if eye_data.has("segment_index"):
			used.append(eye_data["segment_index"])

	# Search tip-to-base for first valid position
	var segment_count_minus_1 := _segments.size() - 1
	for candidate in range(segment_count_minus_1, 1, -1):
		var is_valid := true
		for u in used:
			if abs(candidate - u) < segment_spacing:
				is_valid = false
				break
		if is_valid:
			return candidate

	return -1


# Updates all eye positions and targets each frame.
func _update_eyes() -> void:
	if not eye_container or _segments.size() < 4:
		return

	for eye_data in _eyes:
		var idx := eye_data.segment_index
		if idx < 1 or idx >= _segments.size():
			continue

		# Calculate world position perpendicular to arm direction
		var direction := (_segments[idx] - _segments[idx - 1]).normalized()
		var perpendicular := Vector2(-direction.y, direction.x)
		var world_pos := _segments[idx] + perpendicular * eye_data.offset_distance * float(eye_data.side)

		# Convert to eye_container's local space (inside SubViewport)
		if eye_data.has("node") and eye_data["node"].is_instance_valid():
			eye_data["node"].position = eye_container.to_local(world_pos)

		# Eyes track arm tip for creepy effect, but could be anything..
		if eye_data.has("node") and eye_data["node"].is_instance_valid():
			eye_data["node"].set_target(_segments[-1])


#endregion

#region Signal Handling

# Handle set_target_position signal for user-controlled mode
func _on_set_target_position(position: Vector2) -> void:
	set_target_position = position


#endregion
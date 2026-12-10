# Main scene script for Versatile Tentacle Tool
# Handles initialization and input routing

extends Node2D

@onready var tentacle: Arm = $VersatileTentacle
@onready var arm_target: ArmTarget = $ArmTarget
@onready var debug_draw: DebugDraw = $DebugDraw
@onready var demo_controller: DemoController = $DemoController

func _ready() -> void:
	# Set up references
	tentacle.target = arm_target
	
	# Connect debug draw to tentacle
	debug_draw.arm = tentacle
	
	# Set up demo controller
	demo_controller.tentacle = tentacle
	
	# Initialize with some eyes
	tentacle.add_eye()
	tentacle.add_eye()
	
	print("Versatile Tentacle Tool ready!")
	
	# Demo: Add an eye every 5 seconds using a timer
	# (This is just example code - remove or modify as needed)
	

func _input(event: InputEvent) -> void:
	# Pass input to demo controller for mode switching and eye management
	if event.is_action_pressed("ui_accept"):
		demo_controller._add_eye()
		
	if event.is_action_pressed("ui_cancel"):
		demo_controller._remove_eye()
		
	if event.is_action_pressed("ui_left"):  # F5 equivalent
		demo_controller._next_mode()
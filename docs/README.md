# Versatile Tentacle Tool
## Adapted from Smitner-Studio/tentacle-arm-showcase

A modular Godot 4.5 tentacle system with FABRIK inverse kinematics, multiple motion modes, and configurable rendering.

## Features

- **FABRIK IK Solver** - Bidirectional algorithm for accurate target tracking
- **4 Operation Modes**:
  - `Wave` - Organic sine wave motion (default)
  - `Random` - Random perturbations for natural feel
  - `Target Follow` - Smoothly follow a target node
  - `User Controlled` - Drive tip position via signals
- **Configurable Visuals**:
  - Line width and width curve for tapering
  - Shadow offset interpolation (base to tip)
  - Optional outline shader
  - Two-tone shading
- **Eye System** - Spawn debug/interaction eyes along the tentacle
- **Editor Friendly** - @tool annotation, all parameters exposed in inspector

## Installation

1. Clone this repository to your Godot projects assets folder
2. Or import the `scenes/TentacleScene.tscn` directly into your project
3. The main scene is `TentacleScene.tscn` containing:
   - `VersatileTentacle` - The core tentacle node
   - `ArmTarget` - Draggable target node
   - `DebugDraw` - IK visualizer
   - `DemoController` - Eye management and mode switching

## Usage

### Basic Instantiation

```gdscript
# Add to your scene
var tentacle = VersatileTentacle.instantiate()
add_child(tentacle)

# Set base attachment point
var base_line = Line2D.new()
base_line.width = 24.0
tentacle.base_node = base_line

# Set target (optional - defaults to mouse)
var target = ArmTarget.instantiate()
tentacle.target = target

# Configure parameters in inspector or code
tentacle.num_segments = 32
tentacle.wave_amplitude = 3.0
tentacle.wave_speed = 2.0

# Add eyes along the tentacle
tentacle.add_eye()
```

### Operation Modes

#### Wave Mode (Default)
- Tentacle follows mouse with organic sine wave motion
- Parameters: `wave_amplitude`, `wave_frequency`, `wave_speed`

#### Random Mode
- Adds random perturbations for less predictable movement
- Parameters: `random_amplitude`, `random_frequency`

#### Target Follow Mode
- Smoothly follows a target node
- Parameter: `follow_smoothness` (0.0-1.0)

#### User Controlled Mode
- Drive tip position via `set_target_position` signal
- Connect to: `tentacle.set_target_position.connect(...)`

### Eye API

```gdscript
# Add eye at first available position
var eye_data = tentacle.add_eye()

# Remove specific eye
tentacle.remove_eye(eye_data)

# Get eye count
var count = tentacle.get_eye_count()

# Get all eyes
var eyes = tentacle.get_eyes()
```

### Custom Signals

The tentacle emits `set_target_position` in User Controlled mode. Connect to this signal to drive the tip:

```gdscript
func _ready():
    tentacle.set_target_position.connect(_on_set_target)

func _on_set_target(position: Vector2):
    # Update some UI element or follow finger position
    pass
```

## Project Structure

```
tentacle-tool/
├── scenes/
│   ├── TentacleScene.tscn    # Main scene to instantiate
│   ├── TentacleScene.gd      # Optional controller script
│   ├── ArmTarget.tscn        # Draggable target
│   ├── DebugDraw.tscn        # IK visualization
│   └── Eye.tscn              # Eye scene
├── scripts/
│   ├── Arm.gd                # Core tentacle logic (FABRIK + modes)
│   ├── Eye.gd                # Eye node script
│   └── DemoController.gd     # Demo/eye management
├── shaders/
│   ├── canvas_group_shadow.gdshader  # Shadow overlay
│   ├── outline.gdshader              # Outline effect
│   └── canvas_group_two_tone.gdshader # Two-tone shading
├── docs/
│   └── README.md               # This documentation
└── project.godot              # Godot project config
```

## Credits

Original concept: Smitner-Studio/tentacle-arm-showcase
- FABRIK IK system
- Wave motion algorithm
- Rendering with shadow and outline

Adaptation: Versatile tool with modular API, multiple modes, and extended features.

## License

MIT License - see LICENSE.txt for details (original) / adapted for this tool.
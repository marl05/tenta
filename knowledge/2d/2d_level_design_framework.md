# 2D Level Design Framework - Specialist Knowledge Base

## Extracted from: deepnight/ldtk, mapeditor/tiled, jjones26/free-and-open-source-game-dev-resources

## Classification by System and Workflow

---

## 1. Tiled Editor Workflow

### Project Structure
```
project/
├── levels/
│   └── level_01.tmx
├── tilesets/
│   ├── terrain_tileset.tsx
│   └── objects_tileset.tsx
├── maps/
│   ├── ground_layer.png
│   ├── decoration_layer.png
│   └── collision_layer.png
└── docs/
    └── level_design_guide.md
```

### Layer System (from Tiled)
| Layer Type | Purpose | Godot Equivalent |
|------------|---------|------------------|
| **Background** | Distant mountains, sky, far buildings | CanvasLayer / Node2D (z-index) |
| **Ground** | Main terrain, floors, walkable areas | TileMap layer |
| **Objects** | Entities, enemies, items, spawn points | Area3D / CharacterBody3D (2D) |
| **Collision** | Invisible collision shapes | CollisionShape2D |
| **Decoration** | Trees, rocks, props, details | StaticBody2D / Marker2D |
| **Foreground** | Foreground elements, UI overlays | CanvasLayer |

### Autotiling Rules (Tiled)
Configure auto-tiling based on neighbor connections:

```
NEMA Pattern (8-neighbor):
  5 4 6
  2 X 3
  1 0 7
  
Where:
0 = West
1 = North-West
2 = North
3 = North-East
4 = West (wait, let me reorganize)
```

Actually, typical Tiled autotile uses this binary mask:
- Bit 0: North neighbor
- Bit 1: North-East neighbor  
- Bit 2: East neighbor
- Bit 3: South-East neighbor
- Bit 4: South neighbor
- Bit 5: South-West neighbor
- Bit 6: West neighbor
- Bit 7: North-West neighbor

### Godot 4.5 Implementation
```gdscript
# Tiled TMX import and autotiling
func import_tiled_map(tmx_path: String) -> TileMap:
    var tile_map = TileMap2D.new()
    tile_map.preset_rendering(256, 256)  # or use default
    
    # Load tileset from TMX
    var tileset_resource = load_tileset_from_tmx(tmx_path)
    tile_map.tileset = tileset_resource
    
    # Parse map layers
    var map_data = parse_tmx(tmx_path)
    for layer in map_data.layers:
        var tile_layer = TileMapLayer2D.new()
        for y in range(map_data.height):
            for x in range(map_data.width):
                var tile_id = layer.tiles[x][y]
                if tile_id > 0:
                    var pos = Vector2(x, y)
                    tile_layer.set_tile(tile_id, pos)
        
        tile_map.add_child(tile_layer)
    
    # Parse object groups for entities
    for obj_group in map_data.object_groups:
        parse_object_group(obj_group, tile_map)
    
    return tile_map
```

### LDTK Integration
LDTK uses JSON format with these key fields:
- `px, py`: Pixel coordinates
- `gid`: Global tile ID
- `tileset`: Tileset reference
- `layer`: Layer name
- `tags`: Array of string tags for events/triggers
- `properties`: Dictionary of key-value pairs

### Godot LDTK Loader
```gdscript
# Simple LDTK to Godot converter
func ldtk_to_godot(ldtk_json: Dictionary) -> TileMap:
    var tile_map = TileMap2D.new()
    var tileset = preload("res://tilesets/main_tileset.tres")
    tile_map.tileset = tileset
    
    # Process each layer
    for layer_data in ldtk_json["level"]["layers"]:
        var layer_name = layer_data["name"]
        var is_collision = layer_name == "collision"
        
        var tile_layer = TileMapLayer2D.new()
        tile_layer.name = layer_name
        
        for instance in layer_data["instances"]:
            var position = Vector2(instance["px"], instance["py"])
            var tile_id = instance["gid"]
            
            # Handle different entity types
            var tag = instance.get("tags", [])
            var properties = instance.get("properties", {})
            
            match tag:
                case "player":
                    # Spawn player entity
                    pass
                case "enemy":
                    # Spawn enemy
                    pass
                case "item":
                    # Spawn item
                    pass
                case _:
                    # Regular tile
                    tile_layer.set_tile(tile_id, position)
        
        tile_map.add_child(tile_layer)
    
    return tile_map
```

---

## 2. Level Composition Principles

### MDA Framework (from Miticoval/learn-awesome-gamedev)
**M**echanics → **D**ynamics → **A**esthetics

| Component | Definition | Level Design Application |
|-----------|------------|------------------------|
| **Mechanics** | Rules of the game | Platform jumps, enemy AI, resource collection |
| **Dynamics** | Emergent behavior from mechanics | Player creates shortcuts, enemy patterns emerge |
| **Aesthetics** | Player emotions | Challenge, discovery, triumph, fear |

### Level Design Checklist
- [ ] **Clear objective**: Player knows what to achieve
- [ ] **Progressive difficulty**: Learning curve respected
- [ ] **Multiple paths**: Replayability through different routes
- [ ] **Visual signposting**: Clear direction of progression
- [ ] **Risk/reward decisions**: Meaningful choices
- [ ] **Pacing variation**: High-intensity and low-intensity segments
- [ ] **Save points/checkpoints**: Fair progression saving
- [ ] **Environmental storytelling**: Details that convey narrative

### Visual Composition Rules
- **Rule of thirds**: Important elements at intersection points
- ** Leading lines**: Guide player eye toward objectives
- **Color coding**: Different colors for different gameplay areas
- **Contrast**: Visual contrast for interactive vs decorative elements
- **Depth layers**: Foreground/midground/background for depth perception

---

## 3. Vegetation and Structure Distribution

### Procedural Placement Algorithm
```gdscript
# Procedural vegetation distribution
func distribute_vegetation(area: Rectangle2D, 
                          min_distance: float,
                          max_attempts: int = 100) -> Array[Dictionary]:
    var placements = []
    var used_positions = []
    
    for attempt in range(max_attempts):
        var random_pos = Vector2(
            randf() * area.size.x + position.x,
            randf() * area.size.y + position.y
        )
        
        # Check minimum distance from existing placements
        var too_close = false
        for existing in used_positions:
            if random_pos.distance_to(existing) < min_distance:
                too_close = true
                break
        
        if not too_close and is_valid_terrain(random_pos):
            var placement = {
                "position": random_pos,
                "type": pick_vegetation_type(random_pos),
                "rotation": randf() * PI * 2,
                "scale": randf() * 0.3 + 0.7  # 0.7 to 1.0
            }
            placements.append(placement)
            used_positions.append(random_pos)
    
    return placements
```

### Vegetation Types by Biome (from GameArchitect 6 biomes)
| Biome | Trees | Flowers | Rocks | Special |
|-------|-------|---------|-------|---------|
| Meadow | Oak, Birch | Daisies, Poppies | Small boulders | Fireflies at night |
| Forest | Pine, Maple | Bluebells, Moss | Fallen logs | Fireflies, mist |
| Desert | Cactus, Succulents | Desert flowers | Rock formations | Heat haze effect |
| Tundra | Birch (stunted) | Moss, Lichen | Ice formations | Northern lights |
| Mountains | Pine (high altitude) | Alpine flowers | Large boulders | Snow caps |
| Island | Palm, Coconut | Beach flowers | Driftwood | Tide pools |

### Distribution Parameters per Biome
```gdscript
var biome_distribution = {
    "meadow": {"tree_density": 0.3, "flower_density": 0.8, "min_distance": 20.0},
    "forest": {"tree_density": 0.7, "flower_density": 0.3, "min_distance": 15.0},
    "desert": {"tree_density": 0.1, "flower_density": 0.1, "min_distance": 30.0},
    "tundra": {"tree_density": 0.2, "flower_density": 0.1, "min_distance": 25.0},
    "mountains": {"tree_density": 0.15, "flower_density": 0.05, "min_distance": 35.0},
    "island": {"tree_density": 0.4, "flower_density": 0.6, "min_distance": 18.0}
}
```

---

## 4. Parallax Scrolling System

### Layered Parallax Implementation
```gdscript
# Parallax background system
class_name ParallaxBackground

export var layers: Array[Dictionary] = []
var last_camera_pos = Vector2()

func _ready():
    get_node("%Camera2D").position_changed.connect(_on_camera_moved)

func _on_camera_moved(new_pos: Vector2):
    var delta = last_camera_pos - new_pos
    last_camera_pos = new_pos
    
    for layer in layers:
        var factor = layer.parallax_factor  # 0.0-1.0, lower = slower
        var speed = delta * factor
        
        layer.position += speed
        
        # Loop background when off-screen
        if layer.position.x < -layer.texture_width:
            layer.position.x = layer.texture_width
        if layer.position.y < -layer.texture_height:
            layer.position.y = layer.texture_height
```

### Parallax Factor Examples
| Layer Type | Parallax Factor | Visual Effect |
|------------|-----------------|---------------|
| Far mountains | 0.1-0.2 | Very slow, distant feeling |
| Medium hills | 0.3-0.5 | Moderate speed |
| Near trees | 0.6-0.8 | Fast, creates foreground depth |
| Foreground objects | 1.0 | Stationary relative to camera |

### Godot Native Node: `ParallaxLayer`
Godot 4.5 has built-in `ParallaxBackground` and `ParallaxLayer` nodes:
```gdscript
# Using Godot's native parallax
var parallax_bg = ParallaxBackground.new()
add_child(parallax_bg)

var far_layer = ParallaxLayer.new()
far_layer.parallax_offset = Vector2(0.1, 0.1)  # Slow movement
far_layer.texture = preload("res://textures/far_mountains.png")
parallax_bg.add_child(far_layer)

var mid_layer = ParallaxLayer.new()
mid_layer.parallax_offset = Vector2(0.5, 0.5)
mid_layer.texture = preload("res://textures/hills.png")
parallax_bg.add_child(mid_layer)

var near_layer = ParallaxLayer.new()
near_layer.parallax_offset = Vector2(1.0, 1.0)
near_layer.texture = preload("res://textures/trees.png")
parallax_bg.add_child(near_layer)
```

---

## 5. Lighting and Atmospheric Effects

### 2D Lighting System (Godot 4.5)
```gdscript
# Basic 2D lighting setup
func setup_2d_lighting():
    # Create light world
    var light_world = World2D.new()
    add_child(light_world)
    
    # Add ambient light
    light_world ambient_light = Color(0.2, 0.2, 0.3, 1.0)
    
    # Add dynamic light (torch, sun, etc.)
    var sun_light = ParallelLight2D.new()
    sun_light.position = Vector2(0, -1)  # Direction
    sun_light.energy = 1.0
    sun_light.size = 100
    sun_light.bounce_level = 3
    add_child(sun_light)
    
    # Add area light (torch)
    var torch_light = AreaLight2D.new()
    torch_light.position = Vector2(player.position.x, player.position.y - 50)
    torch_light.energy = 0.5
    torch_light.range = 300
    torch_light.affect_objects = true
    add_child(torch_light)
```

### Atmospheric Effects
- **Fog**: Linear or exponential fog based on distance
- **Haze**: Distance-based color shift toward atmosphere color
- **Bloom**: Post-processing for bright areas
- **God Rays**: Volumetric light shafts

### Godot 4.5 Fog Example
```gdscript
# Exponential fog
func setup_fog():
    var fog = WorldEnvironment3D.new()  # or WorldEnvironment2D in 2D
    add_child(fog)
    
    fog.space_quadrant_size = Vector2(512, 512)
    fog.fog_distance = 100.0
    fog.fog_gradient = 0.2
    fog.sky_sun_position = Vector3(1, -1, 0)
    fog.energy_conservation = true
    
    # Fog color
    fog.fog_color = Color(0.6, 0.7, 0.8, 1)  # Subtle blue haze
    
    # Enable bloom for bright areas
    fog.bloom_enabled = true
    bloom.intensity = 0.3
    bloom.threshold = 0.8
```

---

## 6. Save/Checkpoint System

### Persistent Level Data
```gdscript
# Level save format
class_name LevelSaveData

var player_position: Vector2
var current_room: String
var collected_items: Array[String] = []
var unlocked_doors: Array[String] = []
var flags: Dictionary = {}  # Key-value persistent flags

func save_level(file_path: String):
    var save_data = {
        "player_position": player_position,
        "current_room": current_room,
        "collected_items": collected_items,
        "unlocked_doors": unlocked_doors,
        "flags": flags
    }
    
    var json = JSON.stringify(save_data)
    var file = FileAccess.open(file_path, FileAccess.WRITE)
    if file:
        file.store_string(json)
        file.close()
    
func load_level(file_path: String):
    var file = FileAccess.open(file_path, FileAccess.READ)
    if file:
        var json = file.get_string()
        file.close()
        
        var save_data = JSON.parse(json)
        player_position = save_data.value("player_position", Vector2.ZERO)
        current_room = save_data.value("current_room", "start")
        collected_items = save_data.value("collected_items", [])
        unlocked_doors = save_data.value("unlocked_doors", [])
        flags = save_data.value("flags", {})
```

### Checkpoint System
```gdscript
# Checkpoint node
class_name CheckpointNode

export var checkpoint_name: String = "checkpoint_1"
export var respawn_position: Vector2
export var respawn_rotation: float = 0.0
export var items_preserved: Array[String] = []

func _on_player_enter_body(body):
    if body.is_name("Player"):
        # Save checkpoint data
        get_tree().checkpoint_name = checkpoint_name
        get_tree().checkpoint_position = respawn_position
        get_tree().checkpoint_rotation = respawn_rotation
        
        # Visual feedback
        $Sprite.modulate = Color.GREEN
        wait(0.2)
        $Sprite.modulate = Color.WHITE
```

---

## 📊 2D Level Design Workflow Checklist

### Pre-Production
- [ ] Define game mechanics and player goals
- [ ] Sketch high-level layout on paper
- [ ] Determine art style and color palette
- [ ] Create tileset with all necessary variants
- [ ] Define layer structure (background, ground, objects, collision, decoration)

### Production
- [ ] Block out main layout using simple shapes
- [ ] Place key objectives and progression points
- [ ] Add parallax background layers
- [ ] Implement lighting and atmospheric effects
- [ ] Distribute vegetation and structures per biome
- [ ] Add decorative elements and storytelling details
- [ ] Test walkability and adjust collision
- [ ] Playtest and iterate on difficulty/pacing

### Post-Production
- [ ] Implement save/ checkpoint system
- [ ] Optimize performance (batch drawing, reduce overdraw)
- [ ] Add sound effects and music cues
- [ ] Final playtest with fresh eyes
- [ ] Export to target platform

### Tools Checklist
- [ ] Tiled or LDTK for level editing
- [ ] Godot 4.5 with TileMap2D system
- [ ] Parallax background system
- [ ] 2D lighting (AreaLight2D, ParallelLight2D)
- [ ] Vegetation distribution system
- [ ] Save/load system
- [ ] Playtest build

---

## 🎮 Godot 4.5 2D Level Template Structure

```
res://scenes/2d_level.tscn
├── Camera2D
├── PaletteController
├── Light2D (Sun)
├── WorldEnvironment2D (Fog, Bloom)
├── TileMap2D (main ground layer)
│   ├── Tileset (main_tileset.tres)
│   ├── Layer "ground"
│   ├── Layer "collision" (invisible)
│   ├── Layer "objects" (entities, items)
│   └── Layer "decoration" (trees, rocks)
├── ParallaxBackground (3 layers: far, mid, near)
│   ├── ParallaxLayer (far_mountains, factor 0.1)
│   ├── ParallaxLayer (hills, factor 0.5)
│   └── ParallaxLayer (trees, factor 1.0)
├── PlayerStart (Position2D)
├── CheckpointNodes (multiple)
└── Area2D (triggers, exits)
```

### Essential Autotile Configuration
Create a `main_tileset.tres` with:
- 16x16 or 32x32 pixel tiles
- Autotile mode: "Extended" or "Isometric"
- neighbor definitions for all 8 directions
- Tags for: ground, wall, floor, door, etc.
- Properties for: walkable, solid, breakable

---

## 📝 2D Specialist Checklist

### Fundamentals
- [ ] Master Tiled/LDTK editor workflow
- [ ] Understand layer systems and purposes
- [ ] Create proper autotile configurations
- [ ] Implement parallax scrolling with 3+ layers
- [ ] Set up 2D lighting and shadows
- [ ] Design biome-appropriate vegetation distribution

### Godot 4.5 Specific
- [ ] Configure TileMap2D with proper autotiling
- [ ] Set up WorldEnvironment2D with fog/bloom
- [ ] Implement parallax using native nodes or custom
- [ ] Parse LDTK/JSON level format
- [ ] Implement 2D physics body setup
- [ ] Create save/checkpoint system

### Aesthetic Quality
- [ ] Consistent color palette across all layers
- [ ] Visual depth (foreground/midground/background)
- [ ] Clear visual signposting for player progression
- [ ] Atmospheric effects (fog, haze, bloom) balanced
- [ ] Storytelling through environmental details

### Optimization
- [ ] Batch drawing optimization
- [ ] Overdraw reduction
- [ ] Texture atlas usage
- [ ] Limited light bounce calculations
- [ ] Efficient save/load format

**Specialist Level: Intermediate to Expert**
**Primary Engine: Godot 4.5**
**Secondary Tools: Tiled, LDTK**
**Focus: 2D scenarios with depth, identity, and ambient elements**
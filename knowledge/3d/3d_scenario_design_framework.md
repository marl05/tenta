# 3D Scenario Design Framework - Specialist Knowledge Base

## Extracted from: dottyboy/GameArchitect, ZyFou/ProceduralTerrains, Miticoval/learn-awesome-gamedev

## Classification by Dimension and System

---

## 1. Terrain Generation Systems

### GPU Height Evaluation (ZyFou/ProceduralTerrains)
**Core Concept**: Height values computed on GPU per fragment, not baked CPU heightmap.

### Key Node: `NoiseStack`
- **Layered noise**: Typed, serializable noise layers
- **Code-generated GLSL**: Noise functions compiled into terrain shader
- **Parameters saved with projects**: Reproducible generation

### Godot 4.5 Equivalent
```gdscript
# Godot terrain shader with noise
shader_type spatial;

uniform int seed = 42;
uniform float scale = 0.02;
uniform int octaves = 4;
uniform float persistence = 0.5;
uniform float terrain_height = 10.0;

func _world_to_local(position: Vector3) -> float:
    var total = 0.0
    var frequency = scale
    var amplitude = 1.0
    var q = position * frequency
    
    for i in range(octaves):
        # Godot's deterministic noise
        var n = noise.deterministic_3d(seed + int(q.x * 1000.0 + q.y * 1000.0 + q.z * 10000.0)) * amplitude
        total += n
        frequency *= 2.0
        amplitude *= persistence
        q *= 2.0
    
    return (total / octaves) * terrain_height

func vertex():
    # Position vertex based on noise
    var pos = global_vertex_position
    var height = _world_to_local(pos)
    
    # Set Y coordinate
    var new_pos = pos
    new_pos.y = height
    set_vertex_position(new_pos)
```

### Terrain LOD System (Crack-Free)
- **Skirt rings**: Hide transitions between chunks at different detail levels
- **Performance controls**: Quality tiers, LOD budgets
- **Live editing**: Most controls update shader uniforms without rebuilding geometry

### Godot LOD Implementation
```gdscript
# Simple LOD based on distance
func _process(delta: float):
    var camera = get_node("/root/Camera3D")
    var distance = camera.global_position.distance_to(global_position)
    
    if distance > 100.0:
        # Low LOD: simple mesh
        mesh.use_low_lod = true
    elif distance > 50.0:
        # Medium LOD
        mesh.use_low_lod = false
        mesh.lod_level = 1
    else:
        # High LOD: full detail
        mesh.use_low_lod = false
        mesh.lod_level = 2
```

---

## 2. Biome System (6 Biomes from GameArchitect)

### Biome Assignment by Altitude/Latitude

| Biome | Altitude Range | Temperature | Precipitation | Vegetation | Water Color |
|-------|---------------|-------------|---------------|------------|-------------|
| **Meadow** | 0.0 - 0.3 | Warm | Moderate | Grass, flowers, gentle hills | Light blue |
| **Forest** | 0.3 - 0.5 | Mild | High | Dense trees, darker terrain | Darker blue |
| **Desert** | 0.5 - 0.6 | Hot | Low | Cacti, sparse vegetation | Sandy beige |
| **Tundra** | 0.6 - 0.7 | Cold | Low | Snowy, rocky, sparse | Light blue with white |
| **Mountains** | 0.7 - 0.85 | Cold (varies) | Low | Alpine, rocky peaks | Grayish white |
| **Island** | 0.85 - 1.0 | Variable | Variable | Palm trees, beaches | Coastal gradients |

### Godot Biome System Implementation
```gdscript
# Biome assignment based on height and position
enum BiomeType { MEADOW, FOREST, DESERT, TUNDRA, MOUNTAINS, ISLAND }

func get_biome(height: float, y_position: float, sea_level: float = 0.5) -> BiomeType:
    var altitude = (height - sea_level) / (1.0 - sea_level)  # Normalized 0-1
    
    match altitude:
        range 0.0 .. 0.3: return BiomeType.MEADOW
        range 0.3 .. 0.5: return BiomeType.FOREST
        range 0.5 .. 0.6: return BiomeType.DESERT
        range 0.6 .. 0.7: return BiomeType.TUNDRA
        range 0.7 .. 0.85: return BiomeType.MOUNTAINS
        range 0.85 .. 1.0: return BiomeType.ISLAND
```

### Biome Properties Dictionary
```gdscript
var biome_properties = {
    "meadow": {
        "grass_color": Color(0.4, 0.8, 0.3),
        "tree_color": Color(0.2, 0.5, 0.2),
        "water_color": Color(0.5, 0.7, 0.9),
        "flower_probability": 0.8,
        "tree_density": 0.3,
        "sky_color": Color(0.5, 0.7, 1.0),
    },
    "forest": {
        "grass_color": Color(0.2, 0.4, 0.1),
        "tree_color": Color(0.1, 0.3, 0.1),
        "water_color": Color(0.2, 0.4, 0.6),
        "flower_probability": 0.3,
        "tree_density": 0.7,
        "sky_color": Color(0.4, 0.6, 0.8),
    },
    # ... other biomes
}
```

### Godot Shader Material per Biome
```gdscript
# Biome-specific shader parameters
func apply_biome_shader(biome_type: BiomeType, material: ShaderMaterial):
    match biome_type:
        BiomeType.MEADOW:
            material.set_shader_parameter("grass_color", Color(0.4, 0.8, 0.3))
            material.set_shader_parameter("tree_color", Color(0.2, 0.5, 0.2))
            material.set_shader_parameter("water_color", Color(0.5, 0.7, 0.9))
            
        BiomeType.FOREST:
            material.set_shader_parameter("grass_color", Color(0.2, 0.4, 0.1))
            material.set_shader_parameter("tree_color", Color(0.1, 0.3, 0.1))
            material.set_shader_parameter("water_color", Color(0.2, 0.4, 0.6))
            
        # ... other biomes
```

---

## 3. River and Water Systems

### River Flow Algorithm (gdquest-demos)
**Core Concept**: Rivers flow from high elevation to sea level, following terrain contours.

### Key Parameters
- `source_elevation`: Starting elevation for rivers
- `min_slope`: Minimum slope threshold for river flow
- `max_meander`: How much rivers can deviate from straight path
- `fork_probability`: Chance of river branching
- `min_fork_distance`: Minimum distance between branches

### Godot River Generation
```gdscript
# River generation on heightmap
func generate_rivers(height_map: Array, sea_level: float = 0.5) -> Array[Dictionary]:
    var river_segments = []
    
    # Find start points (above certain elevation)
    var start_points = []
    for y in range(height_map.size()):
        for x in range(height_map[y].size()):
            var height = height_map[y][x]
            if height > sea_level + 0.3:
                start_points.append(Vector2(x, y))
    
    for start in start_points:
        var path = []
        var current = start
        var current_height = height_map[current.y][current.x]
        
        while current_height > sea_level:
            path.append(current)
            
            # Find lowest valid neighbor
            var neighbors = get_neighbors(current, height_map)
            var valid_neighbors = []
            
            for neighbor in neighbors:
                var nx, ny = neighbor.x, neighbor.y
                if is_valid_position(nx, ny, height_map.size()):
                    var neighbor_height = height_map[ny][nx]
                    # Flow to lower elevation
                    if neighbor_height < current_height and 
                       (current_height - neighbor_height) > min_slope:
                        valid_neighbors.append(neighbor)
            
            if valid_neighbors.is_empty():
                break
            
            # Choose neighbor with lowest elevation (or add meander)
            valid_neighbors.shuffle()  # Add some randomness/meander
            current = valid_neighbors[0]
            current_height = height_map[current.y][current.x]
        
        river_segments.append({ "path": path, "source": start, "mouth": current })
    
    return river_segments
```

### Water System Types (ZyFou/ProceduralTerrains)
| Mode | Features | Best For |
|------|----------|----------|
| **Realistic** | Depth-based absorption, refraction, waves, shoreline foam | Natural-looking oceans/lakes |
| **Volumetric** | Scene reflections, caustics, underwater effects, fog | High-quality visuals |
| **Cinematic** | Displaced geometry, planar reflections | Movie-quality scenes |
| **Stylized/Diorama** | Flat-world water, displaced geometry | Low-poly, artistic styles |
| **Legacy** | Original water rendering | Backward compatibility |

### Godot Water Implementation
```gdscript
# Basic water scene
func setup_water(scene_width: float, scene_height: float) -> Node3D:
    var water_plane = MeshInstance3D.new()
    var water_mesh = PlaneMesh.new()
    water_mesh.size = Vector2(scene_width, 1.0)  # 1 unit tall
    water_mesh.subdivisions = 10
    water_plane.mesh = water_mesh
    water_plane.material = WaterMaterial.new()
    water_plane.position = Vector3(0, -1, 0)  # Below ground
    add_child(water_plane)
    
    # Water material parameters
    var water_material = WaterMaterial.new()
    water_material.base_color = Color(0.2, 0.4, 0.8)
    water_material.wave_amplitude = 0.1
    water_material.wave_frequency = 3.0
    water_material.water_reflectiveness = 0.8
    water_material.water_refraction = 0.95
    water_material.shore_foam_intensity = 0.3
    
    return water_plane
```

### Coastal Shoreline Generation
```gdscript
# Generate smooth shoreline from heightmap
func generate_shoreline(height_map: Array, sea_level: float = 0.5) -> Array[Vector2]:
    var shoreline = []
    
    for y in range(height_map.size()):
        for x in range(height_map[y].size()):
            var height = height_map[y][x]
            var is_land = height > sea_level
            var is_sea = height <= sea_level
            
            # Check if this tile transitions land<->sea
            var has_land_neighbor = false
            var has_sea_neighbor = false
            
            for dx in [-1, 0, 1]:
                for dz in [-1, 0, 1]:
                    if dx == 0 and dz == 0: continue
                    var nx, ny = (x + dx) % height_map[0].size(), (y + dz) % height_map.size()
                    var neighbor_height = height_map[ny][nx]
                    var neighbor_is_land = neighbor_height > sea_level
                    
                    if is_land and neighbor_is_sea: has_sea_neighbor = true
                    if is_sea and neighbor_is_land: has_land_neighbor = true
            
            if has_land_neighbor and has_sea_neighbor:
                shoreline.append(Vector2(x, y))
    
    return shoreline
```

---

## 3. Cities and Structures Procedural Generation

### Floor-Plan Parsing (GameArchitect)
**Core Concept**: Interpret images or structured data to generate 3D buildings/levels.

### Input Types
- **Greyscale heightmap**: Pixel brightness = terrain elevation
- **Color-coded PNG**: Different colors = different building types
- **SVG/DXF floor plans**: Vector outlines for walls, rooms, features
- **Tile map images**: 2D top-down maps with tile-based roles

### Processing Pipeline
```gdscript
# Floor-plan to 3D building pipeline
func floor_plan_to_3d(image: Image, resolution: float = 1.0) -> Dictionary:
    var result = {
        "buildings": [],
        "roads": [],
        "objects": []
    }
    
    var width = image.get_width()
    var height = image.get_height()
    
    for y in range(height):
        for x in range(width):
            var color = image.get_pixel(x, y)
            var brightness = (color.r + color.g + color.b) / 3.0
            var world_pos = Vector3(x * resolution, 0, y * resolution)
            
            # Classify based on brightness
            if brightness > 0.8:  # Light = background/sky
                continue
            elif brightness > 0.6:  # Medium-light = walls
                result.buildings.append({
                    "position": world_pos,
                    "height": brightness * 5.0,  # Scale to 3D height
                    "thickness": 2.0,
                    "type": "wall"
                })
            elif brightness > 0.4:  # Medium = rooms, floors
                result.buildings.append({
                    "position": world_pos,
                    "height": brightness * 3.0,
                    "thickness": 5.0,
                    "type": "room"
                })
            elif brightness > 0.2:  # Dark = water, special objects
                result.objects.append({
                    "position": world_pos,
                    "type": classify_object(color),
                    "subtype": "water" | "tree" | "statue" | "well"
                })
            else:  # Very dark = special features
                result.objects.append({
                    "position": world_pos,
                    "type": "special",
                    "subtype": "well" | "tree" | "statue"
                })
    
    return result
```

### 7 Style Packs (GameArchitect)
| Style | Roof Type | Wall Material | Proportions | Cultural Influence |
|-------|-----------|---------------|-------------|-------------------|
| **Medieval** | Gable, hip | Stone, brick | Towering, narrow | European Middle Ages |
| **Egyptian** | Flat, pyramid | Limestone, adobe | Massive, blocky | Ancient Egypt |
| **Mexican** | Flat, tile | Adobe, stucco | Courtyard-centered | Mesoamerican |
| **Chinese** | Curved, tiled | Wood, paint | Symmetrical, pagoda | Traditional China |
| **Inca** | Terraced, stone | Stone blocks | Fortified, geometric | Inca Empire |
| **Modern** | Flat, minimal | Glass, steel | Clean, geometric | Contemporary |
| **Alpine** | Gable, chalet | Wood, chinking | Cozy, mountainous | Alpine regions |

### Mixed Style (GameArchitect)
Every building can pick its own style pack, or use **Mixed** where different buildings have different styles.

### City Generation from Plans
```gdscript
# City generation from nested plans
func generate_city_from_plans(plans: Dictionary, style_pack: String = "mixed") -> Dictionary:
    var city = {
        "blocks": [],
        "buildings": [],
        "roads": [],
        "biomes": {}
    }
    
    # Process each plan level
    for plan_level in plans:
        var plan_type = plan_level["type"]  # "block", "building", "city"
        
        match plan_type:
            case "block":
                # Generate city block with roads
                var block = generate_city_block(plan, style_pack)
                city.blocks.append(block)
                
            case "building":
                # Generate individual building
                var building = generate_building(plan, style_pack)
                city.buildings.append(building)
                
            case "city":
                # Generate overall city layout
                var layout = generate_city_layout(plan, style_pack)
                city.roads = layout.roads
    
    # Apply style pack to all buildings
    for building in city.buildings:
        apply_style_to_building(building, style_pack)
    
    return city
```

### Terrain with Biomes (6 types)
```gdscript
# Apply biome styling to terrain
func apply_terrain_biome(height: float, position: Vector3, biomes: Dictionary) -> Dictionary:
    var altitude = height / 100.0  # Normalized (adjust scale)
    
    # Determine biome
    var biome_type = get_biome_type(altitude)
    
    # Get biome properties
    var props = biomes[biome_type]
    
    return {
        "biome": biome_type,
        "grass_color": props.grass_color,
        "tree_color": props.tree_color,
        "water_color": props.water_color,
        "sky_override": props.sky_color,
        "vegetation_density": props.tree_density,
        "special_features": props.special
    }
```

---

## 4. Export Pipelines and Formats

### Godot 3D Export (glTF/glB)
```gdscript
# Export Godot-ready glTF
func export_godot_ready(scene: Node3D, path: String) -> void:
    # Configure export settings
    var export_settings = {
        "export_materials": true,
        "export_animations": false,
        "export_lights": true,
        "export_cameras": false,
        "generate_normals": true,
        "optimize_meshes": true,
        "use_embedded_textures": true,
        "save_unit_scale": true,
        "save_preview_mesh": true
    }
    
    # Export scene
    scene.save_compressed(path.glb, export_settings)
    
    # Also export raw JSON for gameplay data parsing
    var gameplay_data = parse_gameplay_data(scene)
    var json_path = path.replace(".glb", ".json")
    save_json(gameplay_data, json_path)
```

### Gameplay Data Format (from GameArchitect)
```json
{
    "gameplay": {
        "spawns": {
            "player": [100.0, 2.0, 100.0],
            "enemies": [[200.0, 2.0, 50.0], [150.0, 2.0, 150.0]],
            "items": [[300.0, 2.0, 100.0, "sword"], [310.0, 2.0, 90.0, "shield"]]
        },
        "loot": [[300.0, 2.0, 100.0, "gold_pile", 50]],
        "triggers": [
            {"enter_room": "room_1", "exit_level": null},
            {"exit_room": "room_2", "enter_room": "room_1"}
        ],
        "locked_rooms": {
            "room_3": {"keys_required": 1, "key_type": "bronze"},
            "room_5": {"keys_required": 2, "key_types": ["bronze", "silver"]}
        },
        "doors": [
            {"room_a": "room_1", "room_b": "room_2", "key_required": null},
            {"room_a": "room_3", "room_b": "room_4", "key_required": "bronze"}
        ],
        "rooms": [
            {"id": "room_1", "center": [100.0, 2.0, 100.0], "size": [50.0, 5.0, 50.0], "entrance": "south"},
            {"id": "room_2", "center": [200.0, 2.0, 150.0], "size": [40.0, 5.0, 40.0], "entrance": "west"}
        ],
        "stairs": [
            {"from": "room_1", "to": "room_2", "direction": "up", "floors": 1},
            {"from": "room_3", "to": "room_1", "direction": "down", "floors": 1}
        ]
    },
    "level": {
        "manifest": "gla-export/1",
        "walkable_areas": [...],
        "collision_mesh": "...",
        "lods": [
            {"resolution": 1.0, "mesh": "high"},
            {"resolution": 0.5, "mesh": "medium"},
            {"resolution": 0.1, "mesh": "low"}
        ]
    }
}
```

### Godot Import and Parsing
```gdscript
# Parse exported gameplay data
func import_gameplay_data(file_path: String) -> Dictionary:
    var file = FileAccess.open(file_path, FileAccess.READ)
    var json_string = file.get_string()
    file.close()
    
    var data = JSON.parse(json_string)
    return data
    
# Apply gameplay data to scene
func apply_gameplay_data(data: Dictionary, scene: Node3D):
    var gameplay = data.value("gameplay", {})
    
    # Spawn player
    var player_spawn = gameplay.value("spawns", {}).value("player", [])
    if player_spawn.size() == 3:
        var player = scene.root.find_child("Player")
        if player:
            player.global_position = Vector3(player_spawn[0], player_spawn[1], player_spawn[2])
    
    # Spawn enemies
    var enemies = gameplay.value("spawns", {}).value("enemies", [])
    for enemy_pos in enemies:
        if enemy_pos.size() >= 3:
            var enemy_scene = preload("res://scenes/enemy.tscn")
            var enemy = enemy_scene.instantiate()
            enemy.global_position = Vector3(enemy_pos[0], enemy_pos[1], enemy_pos[2])
            scene.add_child(enemy)
    
    # Place items
    var items = gameplay.value("spawns", {}).value("items", [])
    for item_data in items:
        if item_data.size() >= 4:
            var item_scene = preload("res://scenes/item.tscn")
            var item = item_scene.instantiate()
            item.global_position = Vector3(item_data[0], item_data[1], item_data[2])
            # Store item type
            item.set("item_type", item_data[3])
            item.set("item_quantity", item_data.size() > 4 ? item_data[4] : 1)
            scene.add_child(item)
    
    # Set up locked doors and keys
    var locked_rooms = gameplay.value("locked_rooms", {})
    # ... setup logic
    
    # Place rooms
    var rooms = gameplay.value("rooms", [])
    for room_data in rooms:
        if room_data.has("center") and room_data.has("size"):
            var room_scene = preload("res://scenes/room_marker.tscn")
            var room_marker = room_scene.instantiate()
            room_marker.global_position = Vector3(
                room_data.value("center", [0,0,0])[0],
                room_data.value("center", [0,0,0])[1],
                room_data.value("center", [0,0,0])[2]
            )
            # Store room size for gameplay
            room_marker.set("room_size", Vector3(
                room_data.value("size", [0,0,0])[0],
                room_data.value("size", [0,0,0])[1],
                room_data.value("size", [0,0,0])[2]
            ))
            room_marker.set("room_id", room_data.value("id", "unknown"))
            scene.add_child(room_marker)
    
    # Set up stairs
    var stairs = gameplay.value("stairs", [])
    for stair_data in stairs:
        # ... setup logic for multi-floor levels
```

---

## 5. Validation and Optimization

### Walkability Checks (GameArchitect - 1600+ checks)
```gdscript
# Comprehensive walkability validation
func validate_scene_walkability(scene_root: Node3D) -> Dictionary:
    var results = {
        "passable": true,
        "errors": [],
        "warnings": []
    }
    
    # Get navigation region
    var nav_region = scene_root.find_child("NavigationRegion3D")
    if not nav_region:
        results.errors.append("No NavigationRegion3D found")
        results.passable = false
        return results
    
    # Get all polygons
    var polygons = nav_region.get_navigation_polygons()
    
    for (idx, polygon) in polygons.enumerate():
        # Check polygon validity
        if polygon.size() < 3:
            results.errors.append("Polygon $idx has fewer than 3 vertices")
            results.passable = false
            continue
        
        # Check for very short edges
        for (i, vertex) in polygon.enumerate():
            var next_idx = (i + 1) % polygon.size()
            var prev_idx = (i - 1 + polygon.size()) % polygon.size()
            
            var edge_start = polygon[prev_idx]
            var edge_end = polygon[(i + 1) % polygon.size()]
            var edge_length = vertex.distance_to(polygon[next_idx])
            
            if edge_length < 0.1:
                results.errors.append("Polygon $idx, vertex $i: edge too short (${edge_length})")
                results.passable = false
            
            # Check angle (no sharp turns)
            var vec1 = vertex - edge_start
            var vec2 = polygon[next_idx] - vertex
            
            if vec1.length() > 0 and vec2.length() > 0:
                var dot = vec1.normalized().dot(vec2.normalized())
                var angle = acos(clamp(dot, -1.0, 1.0)) * (180.0 / PI)
                
                if angle < 10.0:  # Very sharp turn
                    results.warnings.append("Polygon $idx, vertex $i: sharp angle (${angle:.1f}°)")
    
    # Check connectivity (can player reach all areas?)
    # ... connectivity checks
    
    return results
```

### Performance Optimization
```gdscript
# LOD and performance optimization
func optimize_scene_performance(scene_root: Node3D) -> void:
    # 1. Enable LOD for all MeshInstance3D
    var meshes = scene_root.find_all(MeshInstance3D)
    for mesh in meshes:
        if not mesh.has_method("set_lod_enabled"): continue
        mesh.set_lod_enabled(true)
        mesh.lod_begin_distance = 20.0
        mesh.lod_end_distance = 100.0
        mesh.lod_error_threshold = 1.0
    
    # 2. Batch identical materials
    var materials = scene_root.find_all(Material3D)
    var material_groups = {}
    for mat in materials:
        var key = mat.get_instance_id()  # or material hash
        if not material_groups.has(key):
            material_groups[key] = []
        material_groups[key].append(mat)
    
    # 3. Merge meshes with same material
    for key, mat_meshes in material_groups.enumerate():
        if mat_meshes.size() > 1:
            # Merge meshes (Godot has merge meshes functionality)
            var merged = MeshInstance3D.new()
            # ... merge logic
            scene_root.remove_child(mat_meshes[0])
            scene_root.add_child(merged)
    
    # 4. Disable shadows on distant objects
    for mesh in meshes:
        if mesh.distance_to_camera > 150.0:
            mesh.shadow_caster_enabled = false
            mesh.receive_shadows_enabled = false
    
    # 5. Use GPU instancing for repeated objects
    var repeated_objects = find_repeated_objects(scene_root)
    for obj_data in repeated_objects:
        obj_data.instance.use_gpu_instancing = true
```

---

## 6. Godot 3D Scenario Template Structure

```
res://scenes/3d_scenario.tscn
├── Camera3D (follow player, orbit options)
├── WorldEnvironment3D (ambient, fog, sky)
│   ├── FogExponential (distance-based)
│   ├── Sky (gradient, sun position)
│   └── Bloom (for bright areas)
├── DirectionalLight3D (sun, shadows)
├── SkinnedMeshInstance3D (player character)
├── TileMapLayer3D (optional for hybrid 2D/3D)
├── ProceduralTerrain (MeshInstance3D with terrain shader)
│   ├── Heightmap data
│   ├── Biome assignment
│   ├── Vegetation distribution
│   └── River/lakes
├── CityDistrict (MeshInstance3D with instancing)
│   ├── Buildings with style packs
│   ├── Road system
│   ├── Sidewalks, lampposts
│   └── Utilities
├── CheckpointNodes (multiple, named)
├── NavigationRegion3D (auto-generated)
└── GameplayData (custom node with parsed JSON)
```

### Essential Shader Materials
1. **Terrain shader** with noise-based height and biome coloring
2. **Water shader** with waves, reflections, refraction
3. **Building materials** per style pack (7 styles)
4. **Foliage shader** with wind animation
5. **Sky shader** with day/night cycle

### Performance Presets (from ZyFou)
| Preset | Pixel Ratio | Octave Count | Water Quality | Cloud Quality | LOD Budget |
|--------|-------------|--------------|---------------|---------------|------------|
| **Fantastic** | 1.0x | 6 octaves | High | High | Generous |
| **Good** | 0.75x | 5 octaves | Medium | Medium | Moderate |
| **Fast** | 0.5x | 4 octaves | Low | Low | Conservative |
| **Lite** | 0.25x | 3 octaves | Stylized | Disabled | Minimal |

---

## 📊 3D Scenario Design Workflow

### Phase 1: Terrain Generation (Week 1-2)
- [ ] Generate heightmap using noise functions (Perlin/Simplex)
- [ ] Apply 6 biomes based on altitude/latitude
- [ ] Set up water bodies and shorelines
- [ ] Generate rivers following terrain contours
- [ ] Configure terrain LOD system

### Phase 2: City/Structure Generation (Week 3-4)
- [ ] Parse floor plans or generate city layout
- [ ] Apply 7 style packs or mixed styles
- [ ] Generate road network connecting districts
- [ ] Place buildings with proper proportions
- [ ] Add infrastructure (utilities, sidewalks)

### Phase 3: Vegetation and Details (Week 5-6)
- [ ] Distribute trees/vegetation per biome
- [ ] Place rocks, boulders, natural features
- [ ] Add decorative elements (statues, wells, etc.)
- [ ] Set up wind animation for foliage
- [ ] Place atmospheric effects (mist, haze)

### Phase 4: Lighting and Atmosphere (Week 7-8)
- [ ] Configure directional light (sun, shadows)
- [ ] Set up exponential fog based on distance
- [ ] Add ambient occlusion or ambient light
- [ ] Configure post-processing (bloom, god rays)
- [ ] Set up sky gradient/gradient based on time of day

### Phase 5: Validation and Optimization (Week 9-10)
- [ ] Run walkability checks (1600+ validation)
- [ ] Optimize LOD transitions
- [ ] Merge meshes with same materials
- [ ] Disable shadows on distant objects
- [ ] GPU instancing for repeated objects
- [ ] Profile and adjust quality presets

### Phase 6: Export and Integration (Week 11-12)
- [ ] Export glTF with gameplay data JSON
- [ ] Parse and apply gameplay data in Godot
- [ ] Set up navigation mesh
- [ ] Configure player spawn and checkpoints
- [ ] Final playtest and iterate

---

## 🎮 3D Specialist Checklist

### Terrain & Biomes
- [ ] Heightmap generated with proper noise parameters
- [ ] 6 biomes assigned by altitude (meadow, forest, desert, tundra, mountains, island)
- [ ] Water bodies with shorelines generated
- [ ] Rivers flowing from high to low elevation
- [ ] Biome-specific colors and vegetation

### Cities & Structures
- [ ] City layout generated from floor-plan parsing or algorithm
- [ ] 7 style packs applicable (Medieval, Egyptian, Chinese, etc.)
- [ ] Mixed style mode available
- [ ] Road network connecting all districts
- [ ] Buildings with proper proportions per style

### Vegetation & Details
- [ ] Trees distributed per biome density
- [ ] Rocks and natural features placed
- [ ] Decorative elements added (statues, wells, etc.)
- [ ] Foliage wind animation configured

### Lighting & Atmosphere
- [ ] Directional light with proper shadows
- [ ] Exponential fog based on distance
- [ ] Sky gradient for day/night cycle
- [ ] Post-processing (bloom, god rays) configured
- [ ] Ambient occlusion or ambient light

### Technical & Optimization
- [ ] LOD system configured (begin/end distances)
- [ ] Mesh merging for performance
- [ ] GPU instancing for repeated objects
- [ ] Shadow caster/receiver optimization
- [ ] Quality presets (Fantastic, Good, Fast, Lite)

### Export & Integration
- [ ] glTF exported with embedded textures
- [ ] Gameplay data JSON parsed correctly
- [ ] Navigation mesh generated and valid
- [ ] Player spawn points set
- [ ] Checkpoints configured
- [ ] Godot scene imported without errors

### Aesthetic Quality
- [ ] Consistent art style across entire scene
- [ ] Visual depth (foreground/midground/background)
- [ ] Color palette cohesive and intentional
- [ ] Environmental storytelling through details
- [ ] Atmospheric mood appropriate to genre

### Specialized Knowledge
- [ ] Understand Noise Stack system (ZyFou)
- [ ] Master Geometry Nodes concepts (GameArchitect)
- [ ] Know 6 biome types and their characteristics
- [ ] Master 7 style packs and mixed mode
- [ ] Walkability validation framework (1600+ checks)
- [ ] Export pipeline glTF + gameplay data

**Specialist Level: Expert**
**Primary Engine: Godot 4.5**
**Secondary Tools: Blender + GameArchitect, Tiled, LDTK**
**Focus: Original 3D scenarios with depth, identity, and commercial-quality ambience**
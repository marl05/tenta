# Godot 4.5 Test Setup Instructions

## Prerequisites
- Godot Engine 4.5 (stable release) must be installed
- Repository cloned: `git clone https://github.com/marl05/tenta`
- Project opened in Godot

## Method 1: Open Project in Godot

### Step 1: Launch Godot
1. Open Godot Engine 4.5
2. Click "Import" in the Project Manager
3. Navigate to the `tenta/` folder
4. Select the `project.godot` file
5. Click "Import"

### Step 2: Verify Import
1. Wait for the parsing to complete (progress bar)
2. Check the Outliner for scene files
3. Verify the Script tab shows no errors
4. Open `scenes/TentacleScene.tscn` - should load without issues

### Step 2: Test Scene Loading
1. Open `scenes/TentacleScene.tscn`
2. Press F5 (Play) or click "Play"
3. The tentacle arm should animate
4. Check the Output panel for any error messages
5. Expected: No errors, tentacle moves with FABRIK IK

---

## Method 2: Run Generation Tests

### Step 1: Create Test Scenes
1. In Godot, click "New Scene" for each test
2. Add the appropriate script to each scene
3. Configure inspector settings as described

### Step 2: Run Tests
Follow TEST_PROCEDURE.md tests 1-8

### Step 2: Expected Results
- Test 1 (Project Validation): ✅ Pass (all 11 scripts present)
- Test 2 (Biome System): ✅ Pass (6 biomes, vertex colors)
- Test 3 (Terrain Generation): ✅ Pass (mesh with LOD)
- Test 4 (River System): ✅ Pass (rivers + shoreline)
- Test 5 (Validation): ✅ Pass (walkability report)
- Test 6 (Full Pipeline): ✅ Pass (export JSON)
- Test 7 (Export Test): ✅ Pass (JSON importable)
- Test 8 (Quality Presets): ✅ Pass (switchable)

---

## Method 3: Manual Generation Script

If you want to run generation without the Godot editor UI:

### Step 1: Create a Test Script
Create `res://tests/test_generation.gd`:

```gdscript
extends Node3D

func _ready():
    print("=" * 50)
    print("GODOT 4.5 SCENARIO GENERATION TEST")
    print("=" * 50)
    
    # Initialize systems
    print("\n[1/6] Initializing Terrain Generator...")
    var terrain = TerrainGenerator.new()
    terrain.terrain_size = 128
    terrain.seed = 42
    terrain.scale = 0.02
    
    print("[2/6] Generating heightmap...")
    var height_data = terrain.generate_heightmap()
    print("   Size: ${terrain.terrain_size}x${terrain.terrain_size}")
    print("   Octaves: ${terrain.octaves}")
    print("   Seed: ${terrain.seed}")
    
    print("\n[3/6] Assigning biomes...")
    var biome_data = terrain.assign_biomes()
    var biome_counts = [0, 0, 0, 0, 0, 0]
    for x in range(terrain.terrain_size):
        for z in range(terrain.terrain_size):
            biome_data[x][z] += 1  # simplified count
    
    print("   Biome distribution:")
    var biome_names = ["MEADOW", "FOREST", "DESERT", "TUNDRA", "MOUNTAINS", "ISLAND"]
    for i in range(6):
        print(f"   {biome_names[i]}: biome_counts[i]/terrain.terrain_size²")
    
    print("\n[4/6] Generating mesh...")
    var mesh_inst = terrain.generate_mesh()
    print("   Vertex count: ${mesh_inst.mesh.get_vertex_count()}")
    print("   Has LOD: ${mesh_inst.has_method('set_lod_enabled')}")
    
    print("\n[5/6] Applying biome colors...")
    terrain.apply_biome_colors(mesh_inst)
    print("   Vertex colors applied per biome")
    
    print("\n[6/6] Exporting data...")
    var export = terrain.generate_full_terrain()
    var json = JSON.stringify(export, true)
    var f = FileAccess.open("test_terrain_export.json", FileAccess.WRITE)
    f.store_string(json)
    f.close()
    
    print("\n" + "=" * 50)
    print("GENERATION COMPLETE")
    print("Export saved to: test_terrain_export.json")
    print("=" * 50)
```

### Step 2: Run the Test
1. Save the script in your Godot project
2. Attach it to a Node3D in a new scene
3. Press F5 (Play)
4. Check the Output panel for generation progress
5. Find `test_terrain_export.json` in the file system

### Step 3: Verify Results
1. The JSON file should contain:
   - height_map array
   - biome_map array
   - mesh_instance reference
   - terrain_size value
   - sea_level value
2. Console should show all 6 generation phases
3. No script errors should appear

---

## Method 3: Verify Godot Project Integrity

### Step 1: Check Project Files
1. Open `project.godot` in Godot's text editor
2. Verify configuration sections:
   - `[application]`
   - `[display]`
   - `[file_customization]`
   - `[rendering]`
   - `[input]`
   - `[specialist_toolkit]` (our added section)

### Step 2: Verify Script Attachments
1. Open `scenes/TentacleScene.tscn`
2. Select the "Arm" node
3. Verify script = `res://scripts/Arm.gd`
4. Verify base_node, shadow_node, target are properly set
5. Press Play - should animate

### Step 3: Test Individual Systems
1. **Biome System**: Add `gd_biome_system.gd` to a Node3D, set terrain_size and sea_level, press Play
2. **Terrain Generator**: Add `gd_terrain_generator.gd`, configure parameters, press "Generate" or run start_generation()
3. **River Generator**: Add `gd_river_generator.gd`, configure sea_level, run generation
4. **Validation**: Add `gd_validation_system.gd`, run validate_full_scene()

### Step 4: Full Pipeline
1. Add `gd_scenario_specialist.gd` to a root Node
2. Ensure all subsystem references are set
3. Call `start_generation()` in `_ready()`
4. Check Console for pipeline progress messages
5. Use `export_scenario()` to get JSON data

---

## 🔧 Troubleshooting

### Common Issues

| Issue | Solution |
|-------|----------|
| "Class not found" | Ensure script is in `res://scripts/` and attached to a Node in the scene |
| "Method not found" | Check method names match exactly (Godot is case-sensitive) |
| "Cannot find node" | Verify node paths in scripts, use `$NodeName` or `get_node("/path")` |
| "Shader compilation error" | Ensure Godot 4.5 is being used (not 3.x or 5.x dev) |
| "Terrain looks flat" | Check terrain_height > 0 in inspector, verify noise parameters |
| "Rivers not generating" | Check sea_level is appropriate (0.4-0.6 recommended) |
| "Validation errors" | Normal for complex scenes - check warnings vs errors count |

### Getting Help
1. Check Godot Output/Error tab for specific messages
2. Verify all 11 script files are in `res://scripts/`
3. Ensure Godot 4.5 (not 3.x or 5.x dev)
4. Review project.godot configuration
5. Open issues on GitHub: `https://github.com/marl05/tenta/issues`

---

## 📞 Support

For additional help:
- GitHub Discussions: `https://github.com/marl05/tenta/discussions`
- Issues: `https://github.com/marl05/tenta/issues`
- Documentation: `README.md` and `TEST_PROCEDURE.md` in the repository

---
*Godot 4.5 Scenario Specialist Toolkit - Test Setup Guide*
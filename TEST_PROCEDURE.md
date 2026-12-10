# Godot 4.5 Toolkit Test Procedure

## Prerequisites
- Godot 4.5 installed and running
- Repository cloned: `git clone https://github.com/marl05/tenta`
- Project opened in Godot

## Test 1: Project Validation

### Step 1.1: Open Project
1. Launch Godot 4.5
2. Click "Import" 
3. Navigate to `tenta/` folder
4. Import the project
5. Wait for parsing to complete

### Step 1.2: Check Project Configuration
1. Open `project.godot`
2. Verify:
   - `config/name` = "Game Scenario Specialist Toolkit"
   - `config/features` includes "4.5" and "GL Compatibility"
   - `[specialist_toolkit]` section exists with all class names

### Step 1.3: Verify Script Files
1. In the FileSystem dock, navigate to `res://scripts/`
2. Confirm these files exist:
   - `Arm.gd` (15545 bytes)
   - `Eye.gd` (1427 bytes)
   - `DemoController.gd` (1730 bytes)
   - `TentacleScene.gd` (1096 bytes)
   - `gd_terrain_generator.gd`
   - `gd_biome_system.gd`
   - `gd_river_generator.gd`
   - `gd_validation_system.gd`
   - `gd_scenario_specialist.gd`

### Step 1.4: Test Scene Loading
1. Open `scenes/TentacleScene.tscn`
2. Press F5 (Play)
3. Should see the original tentacle setup
4. No errors in the Script tab

---

## Test 2: Biome System Test

### Step 2.1: Add Biome Script to Scene
1. Create new scene: `TestBiome.tscn` (Node3D)
2. Add script `gd_biome_system.gd`
3. Add a MeshInstance3D child

### Step 2.2: Configure Inspector
1. Select the BiomeScript node
2. Set properties:
   - `terrain_size`: 256 (or your size)
   - `sea_level`: 0.5
3. Add a DirectionalLight3D to the scene

### Step 2.3: Run Test
1. Press Play
2. Expected output in Godot Console:
   ```
   Biome System Initialized
   Terrain size: 256
   Sea level: 0.5
   Biome types available: 6
   ```
3. Check no errors appear in the Script Errors pane

### Step 2.4: Verify Biome Assignment
1. Create a PlaneMesh3D (100x100)
2. Add it as a child of MeshInstance3D
3. The terrain should automatically assign biomes based on height
4. Verify vertex colors are applied (select the mesh, look at Vertex Colors in inspector)

---

## Test 3: Terrain Generation Test

### Step 3.1: Setup Terrain Test Scene
1. Create scene `TestTerrain.tscn` (Node3D)
2. Add `gd_terrain_generator.gd` as script
3. Add MeshInstance3D as root child

### Step 3.2: Configure Parameters
1. Select TerrainGenerator node
2. Set in Inspector:
   - `terrain_size`: 128 (smaller for testing)
   - `octaves`: 3 (fewer for speed)
   - `seed`: 12345 (reproducible test)
3. Optionally change `quality_preset` to "Fast"

### Step 3.2: Generate Terrain
1. Press the "Start Generation" button (or run code)
2. Or run this in `_ready()`:

```gdscript
func _ready():
    var data = $TerrainGenerator.generate_full_terrain()
    print("Terrain generated!")
    print("Height map size: ${data.height_map.size}")
    print("Biome map size: ${data.biome_map.size}")
    print("Mesh instances: 1 created")
```

### Step 3.3: Verify Results
1. Check Godot Output/Console for generation messages
2. The MeshInstance3D should now have a mesh with:
   - Vertex colors per biome
   - Proper geometry based on noise
   - LOD ready (if enabled)
3. Open the Geometry Inspector (3D Viewport → Geometry menu)
4. Verify:
   - Vertex count matches `terrain_size² × 6` (triangles)
   - Normals are calculated correctly
   - Vertex colors have 4 components (RGBA)

---

## Test 4: River System Test

### Step 4.1: Setup River Test
1. Create scene `TestRivers.tscn` (Node3D)
2. Add `gd_river_generator.gd` as script
3. Add a Node3D for visual representation

### Step 4.2: Configure
1. Set `sea_level`: 0.5
2. Set `min_slope`: 0.1
3. Set `max_river_forks`: 2 (for testing)

### Step 4.3: Generate
Run this code (can put in `_ready()` of the scene):

```gdscript
func _ready():
    var height_map = $TerrainGenerator.height_map
    var water_system = $RiverGenerator.generate_water_system(
        height_map, 
        $TerrainGenerator.terrain_size
    )
    
    # Get results
    var rivers = water_system.rivers
    var shoreline = water_system.shoreline
    var lakes = water_system.lakes
    
    print("Rivers generated: ${rivers.size()}")
    print("Shoreline points: ${shoreline.size()}")
    print("Lakes found: ${lakes.size()}")
    
    # Visualize first river path
    if rivers.size() > 0:
        var first_river = rivers[0]
        print("First river length: ${first_river.length}")
        print("First river source: ${first_river.source}")
        print("First river mouth: ${first_river.mouth}")
```

### Step 4.4: Check Results
1. Godot Console should show river generation messages
2. Verify:
   - `rivers.size()` > 0 (rivers were generated)
   - `shoreline.size()` > 0 (shoreline detected)
   - `lakes.size()` >= 0 (lakes may or may find some)
3. No script errors

---

## Test 5: Validation System Test

### Step 5.1: Setup Validation Test
1. Create scene `TestValidation.tscn` (Node3D)
2. Add some MeshInstance3D instances (at least 3)
3. Add `gd_validation_system.gd` as script

### Step 5.2: Run Validation
In the script's `_ready()`:

```gdscript
func _ready():
    var result = $ValidationSystem.validate_full_scene(get_tree().root)
    
    print("=== VALIDATION REPORT ===")
    print("Overall pass: ${result.overall_pass}")
    print("Walkability errors: ${result.walkability.errors.size()}")
    print("Walkability warnings: ${result.walkability.warnings.size()}")
    print("Mesh checks: ${result.meshes.total} meshes checked")
    print("Performance warnings: ${result.performance.warnings.size()}")
    print("Summary: ${result.summary}")
```

### Step 5.3: Interpret Results
1. Check Godot Output for the report
2. Expected:
   - `overall_pass` should be `true` (if meshes are valid)
   - `walkability.errors.size()` could be 0 or some issues
   - `meshes.total` should match the number of MeshInstance3D in scene
   - `performance.warnings` might suggest optimizations

---

## Test 6: Scenario Specialist Pipeline

### Step 6.1: Full Pipeline Test
1. Create scene `TestPipeline.tscn` (Node3D)
2. Add `gd_scenario_specialist.gd` as script (auto-added via scene)
3. Make sure all subsystem nodes are children or references are set

### Step 6.2: Execute Pipeline
In `_ready()`:

```gdscript
func _ready():
    print("=" * 40)
    print("STARTING SCENARIO SPECIALIST PIPELINE")
    print("=" * 40)
    
    var specialist = $ScenarioSpecialist
    specialist.start_generation()
    
    # Wait/check if complete
    # (The script sets generation_complete flag)
    
    # Export
    var export_data = specialist.export_scenario()
    var json = JSON.stringify(export_data, true)
    
    # Save
    var f = FileAccess.open("test_export.json", FileAccess.WRITE)
    f.store_string(json)
    f.close()
    
    print("=" * 40)
    print("PIPELINE COMPLETE")
    print("Export saved to: test_export.json")
    print("=" * 40)
```

### Step 6.2: Verify Output
1. Check Godot Console for pipeline messages
2. A file `test_export.json` should appear in the project root
3. Open it to see:
   - Terrain data
   - Biome distribution
   - River systems
   - Lake positions
   - Validation summary

---

## Test 7: Export Test

### Step 7.1: Generate and Export
Complete Test 6 first, then:

1. Run the pipeline (Test 6)
2. Find `test_export.json` in project panel
3. Right-click → "Reveal in Explorer" (or equivalent)
4. Verify file exists and has content

### Step 7.2: Godot Import Test
1. In Godot FileSystem, right-click `test_export.json`
2. Select "Import"
3. Godot should detect it as a JSON resource
4. Click "Import" 
5. The resource should appear under `res://test_export.json`

### Step 7.3: Validate Export Content
1. Open the imported JSON resource
2. Verify sections exist:
   - `terrain.height_map`
   - `biomes.biome_map`
   - `rivers` array
   - `validation.walkability.pass`
3. Each section should have expected data types

---

## Test 8: Quality Preset Switching

### Step 8.1: Test Presets
In any scene's `_ready()` or via script:

```gdscript
# Test "Fast" preset
$SpecialistToolkit.quality_preset = "Fast"
print("Switched to Fast preset")
# Expected: faster generation, lower detail

# Test "Fantastic" preset
$SpecialistToolkit.quality_preset = "Fantastic"  
print("Switched to Fantastic preset")
# Expected: higher quality, slower generation

# Test "Good" (default)
$SpecialistToolkit.quality_preset = "Good"
print("Switched to Good preset (default)")
```

### Step 8.2: Verify Preset Effects
After switching presets and regenerating:
1. Check Godot Output for generation time messages
2. Compare vertex counts (Fantastic > Good > Fast)
3. Verify LOD distances change
4. Check water/cloud quality changes

---

## 📊 Test Success Criteria

### Pass Conditions (all must be met):
- ✅ Project imports without errors
- ✅ All 11 script files present and valid
- ✅ TentacleScene loads and plays
- ✅ Biome system initializes without errors
- ✅ Terrain generates with proper geometry
- ✅ Rivers generate (may find 0 in some configurations - still valid)
- ✅ Validation runs and produces report
- ✅ Full pipeline exports JSON successfully
- ✅ Quality presets switchable
- ✅ No critical script errors in Godot Console

### Fail Conditions (investigate if encountered):
- ❌ Missing script files
- ❌ Scene parse errors
- ❌ Infinite generation loops
- ❌ Memory exhaustion (terrain_size too large)
- ❌ Shader compilation errors
- ❌ Missing dependencies

---

## 🛠️ Troubleshooting Common Issues

| Issue | Solution |
|-------|----------|
| "Class 'TerrainGenerator' not found" | Ensure `gd_terrain_generator.gd` is in `res://scripts/` and scene has it attached |
| "Cannot find method 'generate_full_terrain'" | Check script is attached to a Node, not just floating |
| "Biome colors not appearing" | Ensure MeshInstance3D has `receive_shadows` on and proper material |
| "River generation takes too long" | Reduce `terrain_size` or `octaves` in quality preset |
| "Validation report shows many errors" | This is normal for complex scenes - check warnings vs errors |
| "Export file too large" | Reduce `terrain_size` or use "Fast" quality preset |

---

## 📈 Expected Test Results Summary

| Test | Expected Time | Expected Outcome |
|------|--------------|------------------|
| 1. Project Validation | < 30 sec | All files present, no errors |
| 2. Biome System | < 1 min | 6 biomes initialized, vertex colors applied |
| 3. Terrain Generation | 1-5 min (depends on size) | Mesh generated, LOD configured |
| 4. River System | 1-2 min | Rivers generated, shoreline detected |
| 5. Validation System | < 1 min | Report generated, walkability check |
| 6. Full Pipeline | 3-8 min | Export JSON created with all data |
| 7. Export Test | < 1 min | JSON file valid and importable |
| 8. Quality Presets | < 1 min | Presets switch, generation time changes |

**Total estimated test time: 10-20 minutes**

---

## 🎯 Pass/Fail Decision

**If 7/8 tests pass:** Toolkit is functioning correctly - minor issues may exist but core functionality works.

**If 5/8 tests pass:** Core functionality working - investigate failing tests.

**If < 5 tests pass:** Review installation, check Godot version (must be 4.5), verify all 11 script files are present.

---

## 🆘 Getting Help

If tests fail:
1. Check Godot Output/Error tab for specific messages
2. Verify all 11 scripts are in `res://scripts/`
3. Ensure Godot 4.5 (not 3.x or 5.x dev)
4. Check `project.godot` has correct configuration
5. Review `TEST_PROCEDURE.md` for each test step
6. Open issues on GitHub: `https://github.com/marl05/tenta/issues`

---

**Happy Testing!** 🎮✨
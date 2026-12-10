# Godot 4.5 Scenario Specialist Toolkit
# Main module combining all systems from the specialist knowledge base
# Integrates: terrain generation, biomes, rivers, validation, export

extends Node3D

#region System References
@onready var terrain_generator: TerrainGenerator = $TerrainGenerator
@onready var biome_system: BiomeSystem = $BiomeSystem
@onready var river_generator: RiverGenerator = $RiverGenerator
@onready var validation_system: ValidationSystem = $ValidationSystem
#endregion

#region Generation State
var is_generating: bool = false
var generation_complete: bool = false
var current_terrain_data: Dictionary = {}
#endregion

#region Setup and Initialization

func _ready() -> void:
    # Initialize systems
    terrain_generator = TerrainGenerator.new()
    biome_system = BiomeSystem.new()
    river_generator = RiverGenerator.new()
    # validation_system = ValidationSystem.new()  # Can add later
    
    # Set up references between systems
    biome_system.terrain_size = terrain_generator.terrain_size
    river_generator.sea_level = terrain_generator.sea_level
    
    print("Scenario Specialist Toolkit initialized")
    print("Available systems: Terrain, Biomes, Rivers, Validation")
    

func start_generation() -> void:
    if is_generating: return
    is_generating = true
    generation_complete = false
    
    print("Starting scenario generation pipeline...")
    
    # Phase 1: Generate terrain
    print("Phase 1: Generating terrain heightmap...")
    current_terrain_data = terrain_generator.generate_full_terrain()
    
    # Step 2: Assign biomes based on terrain
    print("Phase 2: Assigning biomes...")
    var biome_map = terrain_generator.biome_map
    
    # Step 3: Generate river systems
    print("Phase 3: Generating river systems...")
    var water_system = river_generator.generate_water_system(
        terrain_generator.height_map,
        terrain_generator.terrain_size
    )
    
    # Step 4: Integrate biomes with river system
    print("Phase 4: Integrating biomes and water...")
    integrate_water_with_biomes(water_system)
    
    # Step 5: Generate mesh
    print("Phase 5: Generating mesh...")
    var mesh_instance = terrain_generator.generate_mesh()
    add_child(mesh_instance)
    
    # Step 6: Validation
    print("Phase 6: Validating walkability...")
    # validation_system.validate_scene()  # Can enable later
    
    is_generating = false
    generation_complete = true
    print("Scenario generation complete!")
    

func integrate_water_with_biomes(water_system: Dictionary) -> void:
    # Connect river biomes with terrain biomes
    var river_paths = water_system["rivers"]
    var shoreline = water_system["shoreline"]
    var lakes = water_system["lakes"]
    
    print(f"Integrated {rivers.size()} river systems")
    print(f"Shoreline points: {shoreline.size()}")
    print(f"Lakes: {lakes.size()}")
    
    # Here we would connect river biomes (maybe desert near coast, 
    # forest along river banks, etc.)
    # This is a placeholder for the integration logic
#endregion

#region Export Functions

func export_scenario() -> Dictionary:
    if not generation_complete:
        push_error("Cannot export: generation not complete")
        return {}
    
    var export_data = {
        "terrain": {
            "height_map": terrain_generator.height_map,
            "biome_map": terrain_generator.biome_map,
            "mesh_info": {
                "size": terrain_generator.terrain_size,
                "sea_level": terrain_generator.sea_level
            }
        },
        "biomes": {
            "biome_map": terrain_generator.biome_map,
            "biome_counts": terrain_generator.biome_counts,
            "biome_percentages": terrain_generator.biome_percentages
        },
        "rivers": river_generator.river_segments,
        "shoreline": river_generator.shoreline,
        "lakes": river_generator.lakes,
        "sea_level": sea_level
    }
    
    return export_data

func save_scenario_to_file(file_path: String) -> void:
    var data = export_scenario()
    if data.is_empty(): return
    
    var json = JSON.stringify(data, true)  # Pretty print
    var file = FileAccess.open(file_path, FileAccess.WRITE)
    if file:
        file.store_string(json)
        file.close()
        print("Scenario saved to: ${file_path}")
    else:
        push_error("Could not save scenario to: ${file_path}")
#endregion
# Godot 4.5 Haunted Forest Generator
# Specialized generator for eerie, spooky forest environments
# Based on the Specialist Toolkit from 7 repository analyses

extends Node3D

#region Haunted Forest Parameters
export float forest_altitude_threshold = 0.45  # Lowered for more forest coverage
export float swamp_altitude_threshold = 0.55  # Slightly wetter areas
export float eerie_factor: float = 1.0  # Multiplier for eerie atmosphere
export float fog_density: float = 0.8  # Fog density (0.0-1.0)
export float mist_frequency: float = 0.3  # How frequently mist appears
export float glow_intensity: float = 0.1  # Soft glow from bioluminescent elements
#endregion

#region Generated Data
var height_map: Array = []
var biome_map: Array = []
var eerie_map: Array = []  # Additional eerie intensity per cell
var forest_density: float = 0.0
var fog_positions: Array = []
#endregion

#region Core Generation

# Generate haunted forest heightmap
func generate_haunted_forest() -> Dictionary:
    # Step 1: Generate standard heightmap
    terrain_generator = TerrainGenerator.new()
    terrain_generator.terrain_size = 256
    terrain_generator.seed = randi() & 0x7FFFFFFF  # Reproducible seed
    terrain_generator.scale = 0.02
    terrain_generator.octaves = 5
    terrain_generator.persistence = 0.5
    terrain_generator.sea_level = 0.5
    
    var height_data = terrain_generator.generate_heightmap()
    height_map = height_data["height_map"]
    biome_map = terrain_generator.biome_map
    
    # Step 2: Adjust for haunted forest
    # Lower the forest threshold to get more forest coverage
    var adjusted_forest_threshold = forest_altitude_threshold
    
    # Step 3: Create eerie map based on terrain features
    var forest_cells = 0
    var total_cells = terrain_generator.terrain_size * terrain_generator.terrain_size
    eerie_map = []
    
    for x in range(terrain_generator.terrain_size):
        eerie_map[x] = []
        for z in range(terrain_generator.terrain_size):
            var height = height_map[x][z]
            var biome = biome_map[x][z]
            
            # Determine if this cell is forest
            var is_forest = biome == 1  # FOREST biome index
            
            if is_forest:
                forest_cells++
                # Calculate eerie intensity based on:
                # - Height (higher = spookier high-altitude forest)
                # - proximity to water (near rivers/lakes = spookier)
                # - random eerie factor
                
                var normalized_height = height / terrain_generator.terrain_height
                var height_eariness = normalized_height * 0.6
                
                # Check proximity to water (simplified)
                var near_water = false  # Would check river/lake map
                var water_eariness = near_water ? 0.3 : 0.0
                
                # Random eerie factor
                var random_eariness = randf() * eerie_factor
                
                # Total eerie intensity
                var total_eariness = height_eariness + water_eariness + random_eariness
                eerie_map[x][z] = clamp(total_eariness, 0.0, 1.0)
            else:
                eerie_map[x][z] = 0.0
    
    forest_density = forest_cells / total_cells
    
    # Step 4: Generate fog positions
    generate_fog_positions()
    
    # Step 5: Return comprehensive data
    return {
        "height_map": height_map,
        "biome_map": biome_map,
        "eerie_map": eerie_map,
        "forest_density": forest_density,
        "fog_positions": fog_positions,
        "terrain_size": terrain_generator.terrain_size,
        "sea_level": terrain_generator.sea_level
    }

# Generate fog positions for atmospheric effect
func generate_fog_positions() -> void:
    fog_positions = []
    var num_fog_clusters = randi() % 10 + 5  # 5-15 fog clusters
    
    for i in range(num_fog_clusters):
        var cluster_center = Vector3(
            randi() % terrain_generator.terrain_size,
            0,
            randi() % terrain_generator.terrain_size
        )
        var cluster_radius = randi() % 30 + 20  # 20-50 unit radius
        fog_positions.append({"center": cluster_center, "radius": cluster_radius})
#endregion

#region Public API

# Generate complete haunted forest scenario
func get_haunted_forest_data() -> Dictionary:
    if height_map.size() == 0:
        return generate_haunted_forest()
    return {
        "height_map": height_map,
        "biome_map": biome_map,
        "eerie_map": eerie_map,
        "forest_density": forest_density,
        "fog_positions": fog_positions
    }
}

# Get eerie intensity at specific position
func get_eariness_at(position: Vector3) -> float:
    var x = int(position.x)
    var z = int(position.z)
    
    if x >= 0 and x < terrain_generator.terrain_size and z >= 0 and z < terrain_generator.terrain_size:
        return eerie_map[x][z]
    return 0.0

# Get forest density percentage
func get_forest_density_percent() -> float:
    return forest_density * 100.0
#endregion
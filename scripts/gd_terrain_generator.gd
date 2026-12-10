# Godot 4.5 Procedural Terrain Generator
# Based on knowledge from: ZyFou/ProceduralTerrains, gdquest-demos/godot-4-procedural-generation
# Features: Noise-based height evaluation, LOD, 6 biomes, water systems

# Terrain generator using GPU-evaluated noise (like ZyFou approach)
# with biome system (like GameArchitect 6 biomes)

extends Node3D

#region Terrain Parameters
export int terrain_size = 256  # Size of terrain grid
export float scale = 0.02  # Noise scale parameter
export int octaves = 4  # Number of noise octaves
export float persistence = 0.5  # Amplitude persistence
export float terrain_height = 10.0  # Max height multiplier
export int seed = 42  # Random seed for reproducible generation

# LOD settings
export float lod_near_distance = 20.0
export float lod_far_distance = 100.0

# Sea level for water/biome calculation
export float sea_level = 0.5
#endregion

#region Generated Data
var height_map: Array = []  # 2D array of heights [x][z]
var biome_map: Array = []  # 2D array of biome types [x][z]
var vertex_positions: Array = []  # Generated vertex data
var biome_info: Dictionary = {}  # Cached biome properties
#endregion

#region Core Generation

# Generate the heightmap using noise functions
func generate_heightmap() -> Array:
    height_map = []
    
    for x in range(terrain_size):
        height_map[x] = []
        for z in range(terrain_size):
            # Godot deterministic noise (like ZyFou NoiseStack)
            var n = noise.deterministic_3d(
                seed + (x + z * 1000) + (z * 10000)
            )
            
            # Fractal Brownian Motion (multiple octaves)
            var total = 0.0
            var frequency = scale
            var amplitude = 1.0
            var q_x = x * frequency
            var q_z = z * frequency
            
            for i in range(octaves):
                total += noise.deterministic_3d(
                    seed + int(q_x + q_z * 1000) 
                ) * amplitude
                frequency *= 2.0
                amplitude *= persistence
                q_x *= 2.0
                q_z *= 2.0
            
            # Normalize to 0-1 range and apply height
            var height = (total / octaves + 1.0) / 2.0  # Normalize -1 to 1 -> 0 to 1
            height_map[x][z] = height * terrain_height
    
    return height_map
#endregion

#region Biome Assignment

# Assign biomes based on heightmap
func assign_biomes() -> Array:
    biome_map = []
    
    for x in range(terrain_size):
        biome_map[x] = []
        for z in range(terrain_size):
            var height = height_map[x][z] / terrain_height  # Normalized 0-1
            var biome_type = get_biome_type(height)
            biome_map[x][z] = biome_type
    
    return biome_map

# Get biome type from normalized height
func get_biome_type(altitude: float) -> int:
    # Altitude thresholds (normalized 0-1)
    if altitude < meadow_altitude:
        return 0  # MEADOW
    elif altitude < forest_altitude:
        return 1  # FOREST
    elif altitude < desert_altitude:
        return 2  # DESERT
    elif altitude < tundra_altitude:
        return 3  # TUNDRA
    elif altitude < mountains_altitude:
        return 4  # MOUNTAINS
    else:
        return 5  # ISLAND
#endregion

#region Mesh Generation

# Generate MeshInstance3D with height data
func generate_mesh() -> MeshInstance3D:
    var mesh_instance = MeshInstance3D.new()
    var mesh = Mesh.new()
    
    # Generate vertices based on heightmap
    var vertex_count = terrain_size * terrain_size
    var vertices = []
    var normals = []
    var uvs = []
    var indices = []
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var height = height_map[x][z]
            
            # Vertex position
            vertices.append(Vector3(x, height, z))
            
            # Normal calculation (neighbors)
            var n_x, n_z = 0, 0
            var sample_count = 0
            
            # Sample neighbors for normal
            for dx in [-1, 1]:
                for dz in [-1, 1]:
                    var nx = x + dx
                    var nz = z + dz
                    if nx >= 0 and nx < terrain_size and nz >= 0 and nz < terrain_size:
                        var neighbor_height = height_map[nx][nz]
                        var normal_y = neighbor_height - height
                        n_x += normal_y * (nx - x)
                        n_z += normal_y * (nz - z)
                        sample_count += 1
            
            if sample_count > 0:
                var len = sqrt(n_x * n_x + n_z * n_z + 1.0)
                normals.append(Vector3(-n_x / len, 1.0 / len, -n_z / len))
            else:
                normals.append(Vector3(0, 1, 0))
            
            # UV coordinates
            uvs.append(Vector2(x / terrain_size, z / terrain_size))
    
    # Generate indices (triangle strip grid)
    for x in range(terrain_size - 1):
        for z in range(terrain_size - 1):
            var top_left = (x * terrain_size) + z
            var top_right = top_left + 1
            var bottom_left = ((x + 1) * terrain_size) + z
            var bottom_right = bottom_left + 1
            
            # Two triangles per cell
            indices.append(top_left)
            indices.append(bottom_left)
            indices.append(top_right)
            indices.append(top_right)
            indices.append(bottom_left)
            indices.append(bottom_right)
    
    # Configure mesh
    mesh.add_surfaces_from_arrays(PrimitiveType.TRIANGLES, vertices, [], colors: [], [], normals, uvs, indices)
    mesh.generate_tangents()
    
    mesh_instance.mesh = mesh
    mesh_instance.receive_shadows = true
    mesh_instance.cast_shadow = true
    
    return mesh_instance
#endregion

#region Biome Visualization

# Apply biome colors to mesh vertices
func apply_biome_colors(mesh_instance: MeshInstance3D) -> void:
    var mesh = mesh_instance.mesh
    var vertex_colors = []
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var height = height_map[x][z] / terrain_height
            var biome_type = get_biome_type(height)
            var props = get_biome_properties(biome_type)
            
            # Calculate which vertex index corresponds to this grid cell
            var vertex_index = (x * terrain_size) + z
            
            # Assign grass color as vertex color (for grass shader)
            vertex_colors.append(props["grass_color"])
            vertex_colors.append(props["grass_color"])  # Shared between two triangles
            vertex_colors.append(props["grass_color"])
    
    mesh.set_vertex_colors(vertex_colors)
#endregion

#region Public API

# Full generation pipeline
func generate_terrain() -> Dictionary:
    # Step 1: Generate heightmap
    generate_heightmap()
    
    # Step 2: Assign biomes
    assign_biomes()
    
    # Step 3: Generate mesh
    var mesh_instance = generate_mesh()
    
    # Step 4: Apply biome colors
    apply_biome_colors(mesh_instance)
    
    # Return summary
    return {
        "height_map": height_map,
        "biome_map": biome_map,
        "mesh_instance": mesh_instance,
        "terrain_size": terrain_size,
        "sea_level": sea_level
    }
    
    # Note: The return above will never be reached due to early return pattern,
    # but keeping for API completeness
    
    # Actually let's restructure this properly:
    
#endregion

#region Proper Generation Pipeline

# Correct generation pipeline
func generate_full_terrain() -> Dictionary:
    # Step 1: Generate heightmap
    generate_heightmap()
    
    # Step 2: Assign biomes to each grid cell
    var bm = assign_biomes()
    biome_map = bm
    
    # Step 3: Generate mesh
    var mesh_instance = generate_mesh()
    
    # Step 4: Apply biome-based vertex colors
    apply_biome_colors(mesh_instance)
    
    # Step 5: Return comprehensive summary
    var summary = {
        "height_map": height_map,
        "biome_map": biome_map,
        "mesh_instance": mesh_instance,
        "terrain_size": terrain_size,
        "sea_level": sea_level
    }
    
    # Store biome info for shading
    biome_info = calculate_biome_info()
    
    return summary

# Calculate biome distribution info for shaders
func calculate_biome_info() -> Dictionary:
    var biome_counts = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0}
    var total_cells = terrain_size * terrain_size
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var bm = biome_map[x][z]
            if biome_counts.has(bm):
                biome_counts[bm] += 1
    
    var percentages = {}
    for key in biome_counts:
        percentages[key] = (biome_counts[key] / total_cells) * 100.0
    
    return {
        "biome_counts": biome_counts,
        "biome_percentages": percentages,
        "total_cells": total_cells
    }
#endregion

#region Helper Methods (from Biome System)

# Use the biome system's methods
func get_biome_properties(biome_type: int) -> Dictionary:
    # Inline the biome properties from the other script
    var result = {
        "grass_color": Color(1, 1, 1),
        "tree_color": Color(1, 1, 1),
        "water_color": Color(0.2, 0.4, 0.6),
        "tree_density": 0.3,
        "biome_name": "Unknown"
    }
    
    match biome_type:
        0:  # MEADOW
            result["grass_color"] = Color(0.4, 0.8, 0.3)
            result["tree_color"] = Color(0.2, 0.5, 0.2)
            result["tree_density"] = 0.3
            result["biome_name"] = "Meadow"
        1:  # FOREST
            result["grass_color"] = Color(0.2, 0.4, 0.1)
            result["tree_color"] = Color(0.1, 0.3, 0.1)
            result["tree_density"] = 0.7
            result["biome_name"] = "Forest"
        2:  # DESERT
            result["grass_color"] = Color(0.8, 0.7, 0.4)
            result["tree_color"] = Color(0.4, 0.3, 0.1)
            result["tree_density"] = 0.1
            result["biome_name"] = "Desert"
        3:  # TUNDRA
            result["grass_color"] = Color(0.8, 0.9, 1.0)
            result["tree_color"] = Color(0.3, 0.4, 0.3)
            result["tree_density"] = 0.2
            result["biome_name"] = "Tundra"
        4:  # MOUNTAINS
            result["grass_color"] = Color(0.6, 0.6, 0.6)
            result["tree_color"] = Color(0.5, 0.5, 0.5)
            result["tree_density"] = 0.15
            result["biome_name"] = "Mountains"
        5:  # ISLAND
            result["grass_color"] = Color(0.5, 0.7, 0.9)
            result["tree_color"] = Color(0.3, 0.4, 0.2)
            result["tree_density"] = 0.4
            result["biome_name"] = "Island"
    
    return result
#endregion
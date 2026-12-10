# Godot 4.5 Biome System - Altitude/Latitude Based Biome Assignment
# Based on knowledge from: GameArchitect (6 biomes), Miticoval/learn-awesome-gamedev

# Biome system for 3D scenarios with 6 biome types
# Features:
# - Altitude-based biome assignment
# - Latitude modification
# - Biome-specific visual properties
# - Vegetation distribution parameters

extends Node

#region Biome Enum and Parameters
enum BiomeType { MEADOW, FOREST, DESERT, TUNDRA, MOUNTAINS, ISLAND }

# Altitude thresholds (normalized 0-1, where 0 = sea level, 1 = peak)
export float meadow_altitude = 0.3
export float forest_altitude = 0.5
export float desert_altitude = 0.6
export float tundra_altitude = 0.7
export float mountains_altitude = 0.85

# Biome visual properties (from GameArchitect 6 biomes)
export var biome_grass_color: Color = Color(0.4, 0.8, 0.3)
export var biome_tree_color: Color = Color(0.2, 0.5, 0.2)
export var biome_water_color: Color = Color(0.2, 0.4, 0.6)
export var biome_tree_density: float = 0.3
export var biome_sky_override: bool = false

# Biome name for display
export var biome_name: String = "Meadow"
#endregion

#region Biome Assignment

# Determine biome based on normalized altitude
func get_biome_type(altitude: float) -> BiomeType:
    if altitude < meadow_altitude:
        return BiomeType.MEADOW
    elif altitude < forest_altitude:
        return BiomeType.FOREST
    elif altitude < desert_altitude:
        return BiomeType.DESERT
    elif altitude < tundra_altitude:
        return BiomeType.TUNDRA
    elif altitude < mountains_altitude:
        return BiomeType.MOUNTAINS
    else:
        return BiomeType.ISLAND

# Assign biome based on height value (0-1 normalized)
func assign_biome_by_height(height_normalized: float) -> BiomeType:
    return get_biome_type(height_normalized)

# Get biome properties for shading/visuals
func get_biome_properties(biome_type: BiomeType) -> Dictionary:
    var result = {
        "grass_color": Color(1, 1, 1),
        "tree_color": Color(1, 1, 1),
        "water_color": Color(0.2, 0.4, 0.6),
        "tree_density": 0.3,
        "sky_override": false
    }
    
    match biome_type:
        BiomeType.MEADOW:
            result["grass_color"] = Color(0.4, 0.8, 0.3)
            result["tree_color"] = Color(0.2, 0.5, 0.2)
            result["tree_density"] = 0.3
            result["biome_name"] = "Meadow"
            
        BiomeType.FOREST:
            result["grass_color"] = Color(0.2, 0.4, 0.1)
            result["tree_color"] = Color(0.1, 0.3, 0.1)
            result["tree_density"] = 0.7
            result["biome_name"] = "Forest"
            
        BiomeType.DESERT:
            result["grass_color"] = Color(0.8, 0.7, 0.4)
            result["tree_color"] = Color(0.4, 0.3, 0.1)
            result["tree_density"] = 0.1
            result["biome_name"] = "Desert"
            
        BiomeType.TUNDRA:
            result["grass_color"] = Color(0.8, 0.9, 1.0)
            result["tree_color"] = Color(0.3, 0.4, 0.3)
            result["tree_density"] = 0.2
            result["biome_name"] = "Tundra"
            
        BiomeType.MOUNTAINS:
            result["grass_color"] = Color(0.6, 0.6, 0.6)
            result["tree_color"] = Color(0.5, 0.5, 0.5)
            result["tree_density"] = 0.15
            result["biome_name"] = "Mountains"
            
        BiomeType.ISLAND:
            result["grass_color"] = Color(0.5, 0.7, 0.9)
            result["tree_color"] = Color(0.3, 0.4, 0.2)
            result["tree_density"] = 0.4
            result["biome_name"] = "Island"
    
    return result

# Get biome based on world position (height + latitude)
func get_biome_by_position(height: float, latitude: float = 0.0, sea_level: float = 0.5) -> BiomeType:
    # Normalize altitude (-1 to 1 -> 0 to 1)
    var altitude = (height - sea_level) / (1.0 - sea_level)
    altitude = clamp(altitude, 0.0, 1.0)
    
    # Basic altitude-based biome
    var biome = get_biome_type(altitude)
    
    # Latitude modification (optional - affects polar/equatorial distribution)
    # var lat_factor = abs(latitude) * 0.15
    # Adjust biome boundaries based on latitude (optional implementation)
    
    return biome
#endregion

#region Biome Visual Integration

# Apply biome properties to a ShaderMaterial
func apply_biome_to_shader(material: ShaderMaterial, biome_type: BiomeType) -> void:
    var props = get_biome_properties(biome_type)
    
    material.set_shader_parameter("grass_color", props["grass_color"])
    material.set_shader_parameter("tree_color", props["tree_color"])
    material.set_shader_parameter("water_color", props["water_color"])
    material.set_shader_parameter("tree_density", props["tree_density"])
    material.set_shader_parameter("biome_name", String(props["biome_name"]))

# Apply biome to a VisualShader (alternative approach)
func apply_biome_to_visual_shader(visual_shader: VisualShader, biome_type: BiomeType) -> void:
    var props = get_biome_properties(biome_type)
    
    var grass_param = VisualShaderNodeParam.new()
    grass_param.name = "grass_color"
    grass_param.type = VisualShaderNode.PARAM_TYPE_VECTOR4
    grass_param.default_value = Vector4(props["grass_color"].r, props["grass_color"].g, props["grass_color"].b, 1.0)
    visual_shader.add_node(grass_param)
    
    # Similar for other parameters...
    
    push_warning("Visual shader integration partial - use apply_biome_to_shader instead")
#endregion

#region Biome Distribution (Vegetation)

# Get vegetation density for a biome
func get_vegetation_density(biome_type: BiomeType) -> float:
    var props = get_biome_properties(biome_type)
    return props["tree_density"]

# Calculate number of trees to place in a given area
func calculate_tree_count(area_size: float, biome_type: BiomeType) -> int:
    var density = get_vegetation_density(biome_type)
    var count = floor(area_size * density * 0.01)  # Scale factor
    return max(1, count)  # At least 1 tree

# Biome-specific placement parameters
func get_placement_params(biome_type: BiomeType) -> Dictionary:
    var result = {
        "min_distance": 20.0,
        "max_attempts": 100
    }
    
    match biome_type:
        BiomeType.MEADOW: result["min_distance"] = 20.0
        BiomeType.FOREST: result["min_distance"] = 15.0
        BiomeType.DESERT: result["min_distance"] = 30.0
        BiomeType.TUNDRA: result["min_distance"] = 25.0
        BiomeType.MOUNTAINS: result["min_distance"] = 35.0
        BiomeType.ISLAND: result["min_distance"] = 18.0
    
    return result
#endregion

#region Debugging

func print_biome_info(biome_type: BiomeType) -> void:
    push_conditional_message("Biome: ${biome_name}
    Altitude thresholds:
    - Meadow: < ${meadow_altitude}
    - Forest: ${meadow_altitude} - ${forest_altitude}
    - Desert: ${forest_altitude} - ${desert_altitude}
    - Tundra: ${desert_altitude} - ${tundra_altitude}
    - Mountains: ${tundra_altitude} - ${mountains_altitude}
    - Island: > ${mountains_altitude}")
    
    print("Current biome: ${biome_name}
    Grass color: ${biome_grass_color}
    Tree color: ${biome_tree_color}
    Tree density: ${biome_tree_density}")

#endregion
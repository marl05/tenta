# Godot 4.5 River Generator
# Based on knowledge from: gdquest-demos (RandomWalker, WorldMap), GameArchitect
# Features: River flow from peaks to sea, shoreline generation, lake placement

# River generation system for 3D scenarios

extends Node3D

#region River Parameters
export float sea_level = 0.5
export float min_slope = 0.1
export float max_meander = 0.3
export float fork_probability = 0.2
export int max_river_forks = 3
#endregion

#region Generated Data
var river_segments: Array = []  # List of river path dictionaries
var shoreline: Array = []  # Shoreline points
var lakes: Array = []  # Lake dictionaries
#endregion

#region Core Generation

# Generate rivers based on heightmap
func generate_rivers(height_map: Array, terrain_size: int) -> Array:
    river_segments = []
    
    # Find start points (above sea level with sufficient elevation)
    var start_points = []
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var height = height_map[x][z]
            if height > sea_level + 0.3:
                start_points.append(Vector2(x, z))
    
    # Generate river from each start point (limit to avoid overcrowding)
    var generated_starts = 0
    for start in start_points:
        if generated_starts >= terrain_size:  # Limit rivers
            break
        
        var path = _walk_river_path(Vector2.ToVector3(start), height_map, terrain_size)
        if path.size() > 3:  # Minimum river length
            river_segments.append({
                "path": path,
                "source": start,
                "mouth": path[path.size() - 1],
                "length": path.size()
            })
            generated_starts++
    
    return river_segments

# Walk river path from current position to sea level
func _walk_river_path(start_pos: Vector3, height_map: Array, terrain_size: int) -> Array[Vector3]:
    var path = [start_pos]
    var current = start_pos
    var current_height = get_height_at(current.x, current.z, height_map, terrain_size)
    
    while current_height > sea_level:
        path.append(current)
        
        # Find lowest valid neighbor
        var neighbors = _get_valid_neighbors(current, height_map, terrain_size, current_height)
        
        if neighbors.is_empty():
            break
        
        # Choose neighbor with lowest elevation (add some meander randomness)
        neighbors.shuffle()  # Add meander
        neighbors.sort_custom(_compare_by_height, height_map, terrain_size)
        current = neighbors[0]
        current_height = get_height_at(current.x, current.z, height_map, terrain_size)
    
    path.append(current)  # Add mouth position
    return path

# Get valid neighboring positions with downward slope
func _get_valid_neighbors(current: Vector3, height_map: Array, terrain_size: int, current_height: float) -> Array[Vector3]:
    var neighbors = []
    var x = int(current.x)
    var z = int(current.z)
    
    # Check 8 surrounding neighbors
    for dx in [-1, 0, 1]:
        for dz in [-1, 0, 1]:
            if dx == 0 and dz == 0: continue
            
            var nx = x + dx
            var nz = z + dz
            
            if nx >= 0 and nx < terrain_size and nz >= 0 and nz < terrain_size:
                var neighbor_height = get_height_at(nx, nz, height_map, terrain_size)
                var elevation_drop = current_height - neighbor_height
                
                # Valid if lower elevation and sufficient slope
                if elevation_drop > min_slope:
                    neighbors.append(Vector3(nx, neighbor_height, nz))
    
    return neighbors

# Get height at specific map coordinates
func get_height_at(x: float, z: float, height_map: Array, terrain_size: int) -> float:
    var ix = int(x)
    var iz = int(z)
    
    if ix >= 0 and ix < terrain_size and iz >= 0 and iz < terrain_size:
        return height_map[ix][iz]
    return 0.0

# Compare two positions by height (for sorting)
func _compare_by_height(v1: Vector3, v2: Vector3, height_map: Array, terrain_size: int) -> int:
    var h1 = get_height_at(v1.x, v1.z, height_map, terrain_size)
    var h2 = get_height_at(v2.x, v2.z, height_map, terrain_size)
    
    if h1 < h2: return -1
    if h1 > h2: return 1
    return 0
#endregion

#region Shoreline Generation

# Generate shoreline from heightmap
func generate_shoreline(height_map: Array, terrain_size: int) -> Array[Vector3]:
    shoreline = []
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var height = height_map[x][z]
            var is_land = height > sea_level
            var is_sea = height <= sea_level
            
            # Check if this tile transitions land<->sea
            var has_land_neighbor = false
            var has_sea_neighbor = false
            
            for dx in [-1, 0, 1]:
                for dz in [-1, 0, 1]:
                    if dx == 0 and dz == 0: continue
                    
                    var nx = (x + dx) % terrain_size
                    var nz = (z + dz) % terrain_size
                    var neighbor_height = height_map[nx][nz]
                    var neighbor_is_land = neighbor_height > sea_level
                    
                    if is_land and not neighbor_is_land: has_sea_neighbor = true
                    if is_sea and not neighbor_is_land: has_land_neighbor = true
            
            if has_land_neighbor and has_sea_neighbor:
                shoreline.append(Vector3(x, height, z))
    
    return shoreline
#endregion

#region Lake Generation

# Identify and generate lakes (depressions above sea level)
func generate_lakes(height_map: Array, terrain_size: int) -> Array[Dictionary]:
    lakes = []
    
    # Find closed depressions (areas completely surrounded by lower elevation)
    var visited = Array()
    
    for x in range(terrain_size):
        for z in range(terrain_size):
            var height = height_map[x][z]
            var key = "${x},${z}"
            
            if not visited.has(key) and height > sea_level:
                var basin = _find_basin(x, z, height_map, terrain_size)
                
                if basin.size() > 0 and basin.get("is_lake", false):
                    lakes.append({
                        "center": basin.get("center", Vector2(0, 0)),
                        "radius": basin.get("radius", 0),
                        "min_height": basin.get("min_height", height),
                        "area": basin.size()
                    })
                    
                    # Mark all cells in basin as visited
                    for cell in basin.get("cells", []):
                        visited[cell] = true
    
    return lakes

# Find basin/depression around starting point
func _find_basin(start_x: int, start_z: int, height_map: Array, terrain_size: int) -> Dictionary:
    var basin = {
        "cells": [],
        "center": Vector2(start_x, start_z),
        "radius": 0,
        "min_height": 10000,
        "is_lake": false
    }
    
    # Simple flood fill to find depression
    var queue = [Vector2(start_x, start_z)]
    var current_min = 10000
    
    while queue.size() > 0:
        var current = queue.pop_front()
        var cx = int(current.x)
        var cz = int(current.z)
        
        if cx < 0 or cx >= terrain_size or cz < 0 or cz >= terrain_size:
            continue
        
        var visited_key = "${cx},${cz}"
        if visited.has(visited_key): continue
        
        var h = height_map[cx][cz]
        basin.cells.append(visited_key)
        basin.min_height = min(basin.min_height, h)
        
        # Check neighbors for lower elevation (depression)
        for dx in [-1, 0, 1]:
            for dz in [-1, 0, 1]:
                if dx == 0 and dz == 0: continue
                var nx = cx + dx
                var nz = cz + dz
                
                if nx >= 0 and nx < terrain_size and nz >= 0 and nz < terrain_size:
                    var nh = height_map[nx][nz]
                    var nk = "${nx},${nz}"
                    
                    if nh < h and not visited.has(nk):
                        queue.append(Vector2(nx, nz))
    
    # Determine if this is a lake (depression surrounded by higher ground)
    if basin.cells.size() > 5:  # Minimum size for a lake
        # Check if all surrounding cells are higher
        var all_surrounded = true
        for cell_key in basin.cells:
            var cx, cz
            split_cell_key(cell_key, cx, cz)
            
            # Check 8 neighbors
            for dx in [-1, 0, 1]:
                for dz in [-1, 0, 1]:
                    if dx == 0 and dz == 0: continue
                    var nx = cx + dx
                    var nz = cz + dz
                    
                    if nx >= 0 and nx < terrain_size and nz >= 0 and nz < terrain_size:
                        var neighbor_h = height_map[nx][nz]
                        if neighbor_h <= basin.min_height:
                            all_surrounded = false
                            break
                
            if not all_surrounded: break
        
        basin.is_lake = all_surrounded
        basin.radius = basin.cells.size().sqrt()
    
    return basin

# Helper to split cell key
func split_cell_key(key: String, var cx: int, var cz: int) -> void:
    var parts = key.split(",")
    if parts.size() == 2:
        cx = int(parts[0])
        cz = int(parts[1])
#endregion

#region Public API

# Full river and water system generation
func generate_water_system(height_map: Array, terrain_size: int) -> Dictionary:
    # Generate rivers
    var rivers = generate_rivers(height_map, terrain_size)
    
    # Generate shoreline
    var shoreline = generate_shoreline(height_map, terrain_size)
    
    # Generate lakes
    var lakes = generate_lakes(height_map, terrain_size)
    
    return {
        "rivers": rivers,
        "shoreline": shoreline,
        "lakes": lakes,
        "sea_level": sea_level
    }
#endregion
# Godot 4.5 Validation System
# Based on knowledge from: GameArchitect (1600+ automated checks)
# Features: Walkability checks, mesh validation, performance profiling

# Walkability and scenario validation for Godot 3D scenes

extends Node3D

#region Validation Parameters
var check_walkability: bool = true
var check_mesh_quality: bool = true
var check_performance: bool = true
var detailed_report: bool = true
#endregion

#region Validation Results
var validation_passed: bool = true
var error_count: int = 0
var warning_count: int = 0
var info_count: int = 0
var results: Array = []
#endregion

#region Core Validation Methods

# Comprehensive scene walkability validation
func validate_scene_walkability(scene_root: Node3D) -> Dictionary:
    var result = {
        "passable": true,
        "errors": [],
        "warnings": [],
        "info": []
    }
    
    # Get navigation region
    var nav_region = scene_root.find_child("NavigationRegion3D")
    if nav_region:
        var polygons = nav_region.get_navigation_polygons()
        
        for (idx, polygon) in polygons.enumerate():
            # Check polygon validity
            if polygon.size() < 3:
                result["errors"].append("Polygon $idx has fewer than 3 vertices")
                result["passable"] = false
                continue
            
            # Check for very short edges
            for (i, vertex) in polygon.enumerate():
                var next_idx = (i + 1) % polygon.size()
                var edge_length = vertex.distance_to(polygon[next_idx])
                
                if edge_length < 0.1:
                    result["errors"].append("Polygon $idx, vertex $i: edge too short (${edge_length})")
                    result["passable"] = false
                
                # Check angle (no sharp turns)
                var prev_idx = (i - 1 + polygon.size()) % polygon.size()
                var vec1 = vertex - polygon[prev_idx]
                var vec2 = polygon[(i + 1) % polygon.size()] - vertex
                
                if vec1.length() > 0 and vec2.length() > 0:
                    var dot = vec1.normalized().dot(vec2.normalized())
                    var angle = max(-1, min(1, dot))  # Clamp acos argument
                    var deg_angle = acos(dot) * (180.0 / 3.14159)
                    
                    if deg_angle < 10.0:
                        result["warnings"].append("Polygon $idx, vertex $i: sharp angle (${deg_angle:.1f}°)")
    
    # Check connectivity (simplified: check if navigation is accessible)
    if nav_region and nav_region.get_used_navmesh():
        result["info"].append("Navigation mesh generated with ${nav_region.get_used_navmesh().get_triangle_count()} triangles")
    
    return result

# Validate mesh quality and optimization
func validate_mesh_quality(mesh_instance: MeshInstance3D) -> Dictionary:
    var result = {
        "valid": true,
        "errors": [],
        "warnings": [],
        "vertex_count": 0,
        "draw_call_estimate": 0
    }
    
    var mesh = mesh_instance.mesh
    if not mesh: return result
    
    results["vertex_count"] = mesh.get_vertex_count()
    results["warning"].append("Vertex count: ${mesh.get_vertex_count()}")
    
    # Check for degenerate triangles
    var idx_array = mesh.get_faces()
    var degenerate_count = 0
    
    for i in range(0, idx_array.size(), 3):
        var v1 = idx_array[i + 1]  # Godot uses different indexing
        var v2 = idx_array[i + 2]
        var v3 = idx_array[i + 3]
        
        # Skip if indices are -1 (invalid)
        if v1 < 0 or v2 < 0 or v3 < 0:
            degenerate_count += 1
    
    if degenerate_count > 0:
        results["warnings"].append("Found ${degenerate_count} potentially degenerate triangles")
    
    # Optimizations check
    if mesh.get_vertex_count() > 100000:
        results["warnings"].append("High vertex count may impact performance")
        results["draw_call_estimate"] = floor(mesh.get_vertex_count() / 1000) + 1
    
    return results

# Validate performance parameters
func validate_performance(scene_root: Node3D) -> Dictionary:
    var result = {
        "optimized": true,
        "warnings": [],
        "estimated_draw_calls": 0,
        "vertex_budget_pass": true
    }
    
    # Count MeshInstance3D nodes
    var meshes = scene_root.find_type(MeshInstance3D)
    result["estimated_draw_calls"] = meshes.size()
    
    if meshes.size() > 200:
        results["warnings"].append("High mesh count (${meshes.size()}) may increase draw calls")
        result["optimized"] = false
    
    # Check for GPU instancing
    var instanced_count = 0
    for mesh in meshes:
        if mesh.material_override and mesh.material_override.has_method("has_gpu_instancing"):
            if mesh.material_override.has_gpu_instancing():
                instanced_count += 1
    
    result["info"].append("GPU instanced: ${instanced_count}/${meshes.size()}")
    
    if instanced_count < meshes.size() / 2:
        results["warnings"].append("Consider GPU instancing for repeated objects (trees, rocks, buildings)")
    
    # Simple vertex budget check (PC target: <500K vertices)
    var total_vertices = 0
    for mesh in meshes:
        total_vertices += mesh.mesh.get_vertex_count()
    
    if total_vertices > 500000:
        result["vertex_budget_pass"] = false
        results["warnings"].append("Total vertices (${total_vertices}) exceeds PC target (<500K)")
    
    return result
#endregion

#region Public API

# Run full validation on a scene
func validate_full_scene(scene_root: Node3D) -> Dictionary:
    var full_result = {
        "overall_pass": true,
        "walkability": {},
        "meshes": {},
        "performance": {},
        "summary": ""
    }
    
    # Walkability check
    full_result["walkability"] = validate_scene_walkability(scene_root)
    if not full_result["walkability"]["passable"]:
        overall_pass = false
    
    # Mesh quality checks on all MeshInstance3D
    var meshes = scene_root.find_type(MeshInstance3D)
    var mesh_results = []
    for mesh in meshes:
        var r = validate_mesh_quality(mesh)
        mesh_results.append({"name": mesh.name, "result": r})
        if not r["valid"]: overall_pass = false
    
    full_result["meshes"] = {"results": mesh_results, "total": meshes.size()}
    
    # Performance check
    full_result["performance"] = validate_performance(scene_root)
    if not full_result["performance"]["optimized"]: overall_pass = false
    
    # Summary
    var error_total = 0
    var warning_total = 0
    
    if full_result["walkability"].has_key("errors"):
        error_total += full_result["walkability"]["errors"].size()
    if full_result["walkability"].has_key("warnings"):
        warning_total += full_result["walkability"]["warnings"].size()
    
    for mesh_result in mesh_results:
        error_total += mesh_result["result"]["errors"].size()
        warning_total += mesh_result["result"]["warnings"].size()
    
    if full_result["performance"]["warnings"].size() > 0:
        warning_total += full_result["performance"]["warnings"].size()
    
    full_result["summary"] = "${error_total} errors, ${warning_total} warnings found"
    
    return full_result

# Save validation report to file
func save_validation_report(file_path: String, validation_result: Dictionary) -> void:
    var json = JSON.stringify(validation_result, true)
    var file = FileAccess.open(file_path, FileAccess.WRITE)
    if file:
        file.store_string(json)
        file.close()
        print("Validation report saved to: ${file_path}")
    else:
        push_error("Could not save validation report to: ${file_path}")
#endregion
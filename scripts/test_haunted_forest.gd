# Haunted Forest Generation Test Script
# Tests the haunted forest generator and displays results

extends Node3D

func _ready():
    print("=" * 50)
    print("HAUNTED FOREST GENERATION TEST")
    print("=" * 50)
    
    # Initialize the generator
    print("\n[1/5] Initializing Haunted Forest Generator...")
    var forest = $HauntedForestGenerator
    forest.eerie_factor = 1.5  # Increase eerie atmosphere
    forest.fog_density = 0.9  # Heavy fog
    
    # Generate the forest
    print("[2/5] Generating haunted forest terrain...")
    var forest_data = forest.get_haunted_forest_data()
    
    # Display results
    print("\n[3/5] Analyzing generated forest...")
    print("   Forest density: ${forest.get_forest_density_percent()}%")
    print("   Total cells: ${forest_data.terrain_size}x${forest_data.terrain_size}")
    print("   Eerie factor: ${forest.eerie_factor}")
    print("   Fog density: ${forest.fog_density}")
    
    # Count eerie cells
    var total_cells = forest_data.terrain_size * forest_data.terrain_size
    var eerie_cells = 0
    for x in range(forest_data.terrain_size):
        for z in range(forest_data.terrain_size):
            if forest_data.eerie_map[x][z] > 0.5:
                eerie_cells++
    
    print("   Eerie cells (intensity > 0.5): ${eerie_cells}/${total_cells} (${(eerie_cells/total_cells*100).floor()}%)")
    
    # Find average eerie intensity
    var total_eariness = 0
    var counted_cells = 0
    for x in range(forest_data.terrain_size):
        for z in range(forest_data.terrain_size):
            if forest_data.eerie_map[x][z] > 0:
                total_eariness += forest_data.eerie_map[x][z]
                counted_cells++
    
    if counted_cells > 0:
        var avg_eariness = total_eariness / counted_cells
        print("   Average eerie intensity: ${avg_eariness:.2f}")
    
    # Print fog positions
    print("   Fog clusters: ${forest.fog_positions.size()}")
    for i, cluster in forest.fog_positions.enumerate():
        print("   Fog cluster ${i+1}: center=(${cluster.center.x}, ${cluster.center.z}), radius=${cluster.radius}")
    
    # Export data for saving
    print("\n[4/5] Exporting forest data...")
    var export_data = forest.export_scenario_if_available()
    if export_data:
        print("   Export data available")
    
    # Save forest data to file
    var json = JSON.stringify(forest_data, true)
    var f = FileAccess.open("haunted_forest_data.json", FileAccess.WRITE)
    if f:
        f.store_string(json)
        f.close()
        print("   Forest data saved to: haunted_forest_data.json")
    
    print("\n" + "=" * 50)
    print("TEST COMPLETE - Haunted Forest Generated")
    print("=" * 50)
    print("\nKey Features:")
    print("  • ${forest.get_forest_density_percent()}% forest coverage")
    print("   • Heavy fog atmosphere (density: ${forest.fog_density})")
    print("   • Enhanced eerie factor (${forest.eerie_factor})")
    print("   • ${eerie_cells}/${total_cells} cells with spooky intensity")
    print("   • ${forest.fog_positions.size()} fog clusters for atmosphere")
    print("=" * 50)
}

# Helper function for export (placeholder)
func export_scenario_if_available() -> Dictionary:
    # This would integrate with the specialist toolkit's export
    # For now, return the forest data we have
    return $HauntedForestGenerator.get_haunted_forest_data()
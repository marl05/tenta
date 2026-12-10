// Two-tone shading shader for tentacle segments

shader_type canvas_item;

uniform vec4 light_color : source_color = Color(0.996, 0.882, 0.722, 1);
uniform vec4 dark_color : source_color = Color(0.831, 0.776, 0.573, 1);
uniform float shade_ratio : hint_range(0.0, 1.0, 0.01) = 0.3;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	
	// Interpolate between light and dark based on vertical position (y coordinate)
	// This creates a two-tone effect simulating lighting from above
	var y = UV.y;
	var blend = mix(dark_color.a, light_color.a, y);
	
	// Mix colors based on shade_ratio
	var final_color = mix(dark_color.rgb, light_color.rgb, shade_ratio);
	
	COLOR = vec4(final_color, tex.a * blend);
}
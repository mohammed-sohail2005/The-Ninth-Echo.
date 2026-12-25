// A wall that only exists in one world. Bright and rippling where it is solid,
// a faint outline where you can walk through it.
shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded, shadows_disabled;

uniform vec3 color : source_color = vec3(1.0);
uniform float solidity = 1.0;
uniform vec3 extent = vec3(1.0);

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 edge3 = extent * 0.5 - abs(local_pos);
	float edge = extent.x > extent.z ? min(edge3.x, edge3.y) : min(edge3.z, edge3.y);
	float across = extent.x > extent.z ? local_pos.x : local_pos.z;
	float border = 1.0 - smoothstep(0.02, 0.07, edge);
	float ripple = 0.5 + 0.5 * sin(local_pos.y * 7.0 + sin(across * 3.0 + TIME) * 1.5 - TIME * 1.4);
	float strands = smoothstep(0.75, 1.0, 0.5 + 0.5 * sin(across * 16.0));
	ALBEDO = color * (0.8 + 0.5 * ripple);
	ALPHA = mix(border * 0.16, 0.30 + ripple * 0.18 + strands * 0.2 + border * 0.35, solidity);
}

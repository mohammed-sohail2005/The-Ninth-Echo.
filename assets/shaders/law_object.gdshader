// Objects that can hold a law. Each law has its own colour AND its own moving
// pattern, so it can be told apart without relying on colour.
shader_type spatial;

global uniform float echo_amount;
uniform vec3 base : source_color = vec3(0.5);
uniform vec3 law_color : source_color = vec3(1.0);
uniform int law = 0; // 0 none, 1 lightness, 2 stillness
uniform float glow = 0.0; // self-lit objects such as the lamp
uniform float focus = 0.0; // 1 while the player aims at it
uniform vec3 extent = vec3(0.0); // box size, for a darker frame along its edges

varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 n = abs(local_normal);
	vec2 uv = n.y > 0.6 ? local_pos.xz : (n.x > n.z ? local_pos.zy : local_pos.xy);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float mark = 0.0;
	if (law == 1) {
		// Chevrons drifting upwards.
		float v = local_pos.y * 3.0 - abs(fract(uv.x * 1.5) - 0.5) * 1.5 - TIME * 0.6;
		mark = smoothstep(0.80, 0.92, fract(v));
	} else if (law == 2) {
		// A fixed grid that never moves.
		vec2 g = abs(fract(uv * 3.0) - 0.5);
		mark = smoothstep(0.44, 0.48, max(g.x, g.y));
	}
	vec3 color = mix(base, vec3(dot(base, vec3(0.33))) * vec3(1.0, 1.08, 1.3), echo_amount * 0.55);
	if (extent.x > 0.0) {
		vec3 e = extent * 0.5 - abs(local_pos);
		float edge = n.y > 0.6 ? min(e.x, e.z) : (n.x > n.z ? min(e.z, e.y) : min(e.x, e.y));
		color *= mix(0.5, 1.0, smoothstep(0.07, 0.08, edge)) * (0.94 + 0.08 * sin(uv.x * 34.0 + sin(uv.y * 5.0) * 2.0));
	}
	ALBEDO = color;
	EMISSION = base * glow
			+ law_color * float(law != 0) * (rim * 0.9 + mark * 0.55 + 0.02)
			+ vec3(1.0, 0.97, 0.9) * focus * (rim * 0.5 + 0.05);
	ROUGHNESS = 0.7;
}

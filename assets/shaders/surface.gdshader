// Walls, floors and furniture. One material that shifts from the warm Room
// look to the cold Echo look as the global "echo_amount" goes from 0 to 1.
shader_type spatial;

global uniform float echo_amount;
uniform vec3 base : source_color = vec3(0.5);
uniform int pattern = 0; // 0 plain, 1 planks, 2 wallpaper, 3 smooth

varying vec3 world_pos;
varying vec3 world_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = abs(world_normal);
	vec2 uv = n.y > 0.6 ? world_pos.xz : (n.x > n.z ? world_pos.zy : world_pos.xy);
	vec3 color = base;
	float line = 0.0;

	if (pattern == 1) {
		float board = floor(uv.x / 0.32);
		float along = uv.y / 2.4 + hash(vec2(board, 3.0));
		color *= mix(0.8, 1.12, hash(vec2(board, floor(along))));
		float seam = min(fract(uv.x / 0.32), 1.0 - fract(uv.x / 0.32)) * 0.32;
		float butt = min(fract(along), 1.0 - fract(along)) * 2.4;
		line = 1.0 - smoothstep(0.004, 0.014, min(seam, butt));
		color *= 0.96 + 0.06 * sin(uv.y * 9.0 + hash(vec2(board, 7.0)) * 20.0 + sin(uv.x * 40.0));
	} else if (pattern == 2 && world_pos.y > -0.02) {
		if (world_pos.y < 0.95) {
			color *= 0.55;
			float panel = min(fract(uv.x / 0.9), 1.0 - fract(uv.x / 0.9)) * 0.9;
			line = 1.0 - smoothstep(0.01, 0.025, panel);
		} else {
			color *= mix(0.92, 1.06, step(0.5, fract(uv.x / 0.5)));
			float leaf = length(fract(vec2(uv.x / 0.5 + 0.25, uv.y / 0.8)) - 0.5);
			color *= 1.0 + 0.10 * (1.0 - smoothstep(0.10, 0.16, leaf));
		}
		float rail = 1.0 - smoothstep(0.02, 0.035, abs(world_pos.y - 0.95));
		color = mix(color, base * 1.35, rail);
		line = max(line, rail * 0.8 * echo_amount);
	} else if (pattern != 3) {
		vec2 g = min(fract(uv), 1.0 - fract(uv));
		line = 1.0 - smoothstep(0.006, 0.018, min(g.x, g.y));
		line *= 0.5;
	}

	// The drop below the floor fades into darkness.
	float depth_fade = smoothstep(-7.0, 0.0, world_pos.y);
	color = mix(color, color * 0.45, line * (1.0 - echo_amount));

	float grey = dot(color, vec3(0.3, 0.59, 0.11));
	vec3 echo_color = mix(vec3(grey), vec3(0.23, 0.27, 0.40), 0.55) * 0.85;
	color = mix(color, echo_color, echo_amount);

	ALBEDO = color * depth_fade;
	EMISSION = vec3(0.34, 0.46, 0.95) * line * echo_amount * depth_fade
			* (0.55 + 0.25 * sin(TIME * 1.3 + world_pos.x * 0.7 + world_pos.z * 0.5));
	ROUGHNESS = pattern == 1 ? 0.55 : 0.9;
	SPECULAR = 0.3;
}

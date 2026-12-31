shader_type spatial;

// Kar zemin + 2 metrelik ızgara çizgileri (hareketi görebilmek için).
// Çizgiler uzakta solar; düz zeminde yön ve hız hissi verir.

uniform vec3 snow_color : source_color = vec3(0.86, 0.9, 0.95);
uniform vec3 line_color : source_color = vec3(0.55, 0.66, 0.8);
uniform float cell_size = 2.0;
uniform float fade_start = 20.0;
uniform float fade_end = 70.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = world_pos.xz / cell_size;
	vec2 grid = abs(fract(cell - 0.5) - 0.5) / fwidth(cell);
	float line = 1.0 - clamp(min(grid.x, grid.y), 0.0, 1.0);
	float dist = length(VERTEX);
	float fade = 1.0 - smoothstep(fade_start, fade_end, dist);
	ALBEDO = mix(snow_color, line_color, line * 0.6 * fade);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}

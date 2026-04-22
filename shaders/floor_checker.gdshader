shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 color_a : source_color = vec4(0.4, 0.44, 0.5, 1.0);
uniform vec4 color_b : source_color = vec4(0.3, 0.34, 0.4, 1.0);
uniform float cell_size = 32.0;

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 xz = v_world.xz;
	float c = mod(floor(xz.x / cell_size) + floor(xz.y / cell_size), 2.0);
	ALBEDO = mix(color_a.rgb, color_b.rgb, c);
}

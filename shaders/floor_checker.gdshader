shader_type canvas_item;
// 2D 바닥 체크무늬 — 월드(캔버스) 좌표 기준으로 격자를 그린다.
// ColorRect 등에 ShaderMaterial로 적용하고, 노드의 글로벌 위치가 바뀌어도 무늬가 고정되도록 SCREEN 대신 월드좌표를 쓴다.

uniform vec4 color_a : source_color = vec4(0.4, 0.44, 0.5, 1.0);
uniform vec4 color_b : source_color = vec4(0.3, 0.34, 0.4, 1.0);
uniform float cell_size = 32.0;

varying vec2 v_world;

void vertex() {
	// 정점을 캔버스(월드) 좌표로 변환해 무늬가 화면이 아닌 월드에 고정되게 함
	v_world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float c = mod(floor(v_world.x / cell_size) + floor(v_world.y / cell_size), 2.0);
	COLOR = mix(color_a, color_b, c);
}

shader_type canvas_item;
// Escurece a fase, menos em volta da bola.

uniform vec2 center = vec2(0.0);
uniform float radius = 280.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float shade = smoothstep(radius * 0.55, radius, distance(world, center));
	COLOR = vec4(0.02, 0.01, 0.06, shade * 0.93);
}

shader_type canvas_item;
// Rastro da bola: miolo claro, bordas suaves e fios de luz que correm para trás.
// UV.x vai da bola (0) até a ponta (1) e UV.y atravessa a largura.

void fragment() {
	float along = UV.x;
	float across = abs(UV.y - 0.5) * 2.0;

	// A borda ondula mais perto da ponta, como uma chama.
	float wave = sin(along * 14.0 - TIME * 22.0) * 0.6 + sin(along * 27.0 - TIME * 31.0 + UV.y * 4.0) * 0.4;
	float edge = 1.0 - along * (0.22 + 0.18 * wave);
	float body = 1.0 - smoothstep(edge * 0.6, edge, across);

	float strands = 0.5 + 0.5 * sin(UV.y * 26.0 + sin(along * 7.0 - TIME * 12.0) * 1.6);
	body *= mix(1.0, 0.45 + 0.55 * strands, smoothstep(0.1, 0.8, along));

	float core = (1.0 - smoothstep(0.0, 0.5, across)) * (1.0 - smoothstep(0.0, 0.65, along));
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), core * 0.75);
	COLOR.a *= body;
}

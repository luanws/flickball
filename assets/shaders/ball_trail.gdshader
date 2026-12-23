shader_type canvas_item;
// Rastros da bola, um desenho para cada item de BallTrails.STYLES.
// UV.x vai da bola (0) até a ponta (1) e UV.y atravessa a largura.
// `place` é o ponto do rastro medido em larguras e parado no mundo: x cresce no sentido do movimento.

uniform int style = 0;
uniform vec3 palette[6];
uniform int color_count = 4;
uniform float travelled = 0.0;
uniform float aspect = 3.0;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 43.7);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
			mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 pick(float luck) {
	return palette[int(min(luck, 0.999) * float(color_count))];
}

vec2 turn(vec2 p, float angle) {
	return mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * p;
}

// Duas fileiras desencontradas de figuras. Devolve o ponto dentro da casa, com y para a frente, e o número dela.
vec4 rows(vec2 place) {
	vec2 grid = place * 2.0;
	grid.x += 0.5 * floor(grid.y);
	return vec4((fract(grid) - 0.5).yx, floor(grid));
}

float cloud(vec2 p) {
	return noise(p) * 0.6 + noise(p * 2.1 + 7.0) * 0.4;
}

// Miolo claro, bordas suaves e fios de luz que correm para trás.
vec4 beam(vec2 uv, float across, vec4 color, float time) {
	// A borda ondula mais perto da ponta, como uma chama.
	float wave = sin(uv.x * 14.0 - time * 22.0) * 0.6 + sin(uv.x * 27.0 - time * 31.0 + uv.y * 4.0) * 0.4;
	float edge = 1.0 - uv.x * (0.22 + 0.18 * wave);
	float body = 1.0 - smoothstep(edge * 0.6, edge, across);

	float strands = 0.5 + 0.5 * sin(uv.y * 26.0 + sin(uv.x * 7.0 - time * 12.0) * 1.6);
	body *= mix(1.0, 0.45 + 0.55 * strands, smoothstep(0.1, 0.8, uv.x));

	float core = (1.0 - smoothstep(0.0, 0.5, across)) * (1.0 - smoothstep(0.0, 0.65, uv.x));
	return vec4(mix(color.rgb, vec3(1.0), core * 0.75), color.a * body);
}

// Novelos que se desfazem.
vec4 smoke(vec2 place, vec2 uv, float across, vec4 color, float time) {
	float puffs = cloud(place * 4.0 + vec2(0.0, time * 0.8));
	float density = 1.0 - across * across * 0.9 - uv.x * 0.35 + (puffs - 0.5) * 1.5;
	float shade = 0.72 + 0.45 * cloud(place * 4.0 + vec2(0.15, 0.25 + time * 0.8));
	return vec4(color.rgb * min(shade, 1.0), color.a * smoothstep(0.15, 0.55, density) * (1.0 - smoothstep(0.85, 1.0, across)));
}

// Bolhas transparentes, com contorno e brilho.
vec4 bubbles(vec2 place, vec2 uv, vec4 color, float time) {
	vec2 grid = place * 3.0;
	vec2 cell = floor(grid);
	float luck = hash(cell);
	float radius = mix(0.24, 0.46, hash(cell + 19.0));
	vec2 center = vec2(0.5) + (0.48 - radius) * vec2(sin(time * 3.0 + luck * 40.0), cos(time * 2.3 + luck * 70.0));
	vec2 p = fract(grid) - center;
	float d = length(p) / radius;
	float inside = 1.0 - smoothstep(0.92, 1.0, d);
	float ring = smoothstep(0.62, 0.88, d);
	float shine = 1.0 - smoothstep(0.12, 0.24, length(p / radius - vec2(0.35, -0.38)));
	float alpha = inside * max(0.32 + 0.68 * ring, shine) * step(0.18, luck);
	return vec4(mix(color.rgb, vec3(1.0), max(shine, ring * 0.35)), color.a * alpha);
}

// Quadradinhos que vão sumindo.
vec4 pixels(vec2 place, vec2 uv, vec4 color) {
	vec2 cell = floor(place * 6.0);
	float luck = hash(cell);
	float middle = abs((cell.y + 0.5) / 6.0 - 0.5) * 2.0;
	float alive = step(uv.x * 1.05 + middle * 0.2 - 0.12, luck);
	return vec4(color.rgb * (0.75 + 0.45 * hash(cell + 31.0)), color.a * alive);
}

// Corações de dois tamanhos, com a ponta virada para trás.
vec4 hearts(vec2 place, vec2 uv, vec4 color, float time) {
	vec2 grid = place * 2.0;
	grid.x += 0.5 * floor(grid.y);
	vec2 cell = floor(grid);
	float beat = 1.0 + 0.1 * sin(time * 9.0 + hash(cell) * 6.0);
	float size = mix(0.27, 0.36, hash(cell + 5.0)) * beat * (1.0 - uv.x * 0.35);
	vec2 p = (fract(grid) - 0.5).yx / size;
	// O vinco entre os dois lados vem da raiz, que levanta as laterais.
	float heart = length(vec2(p.x, p.y + 0.15 - 0.7 * sqrt(abs(p.x)))) - 0.9;
	float shine = 1.0 - smoothstep(0.1, 0.35, length(p - vec2(-0.45, 0.45)));
	return vec4(mix(color.rgb, vec3(1.0), shine * 0.7), color.a * (1.0 - smoothstep(-0.03, 0.04, heart)));
}

// Estilhaços facetados, de borda serrilhada.
vec4 ice(vec2 place, vec2 uv, float across, vec4 color) {
	float side = step(0.5, uv.y);
	float tooth = place.x * 2.6 + side * 0.4;
	float edge = 1.0 - uv.x * 0.75 - fract(tooth) * mix(0.25, 0.6, hash(vec2(floor(tooth), side)));
	vec2 grid = vec2(place.x * 3.0 + place.y * 1.5, place.y * 3.0);
	vec2 f = fract(grid);
	float facet = hash(floor(grid) + step(f.x, f.y) * 57.0);
	float crack = min(abs(f.x - f.y), min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y)));
	vec3 tone = mix(color.rgb * 0.78, vec3(1.0), facet * facet * 0.8);
	tone = mix(vec3(1.0), tone, smoothstep(0.0, 0.07, crack));
	return vec4(tone, color.a * (1.0 - smoothstep(edge - 0.05, edge, across)));
}

// Labaredas: amarelas no miolo e vermelhas nas pontas.
vec4 fire(vec2 uv, float across, vec4 color, float time) {
	float tongues = cloud(vec2(uv.x * aspect * 2.2 - time * 9.0, uv.y * 4.5));
	float heat = 1.0 - across * 0.75 - uv.x * 0.95 + (tongues - 0.5) * (0.6 + uv.x * 1.3);
	vec3 tone = mix(color.rgb, palette[0], smoothstep(0.35, 0.65, heat));
	tone = mix(tone, vec3(1.0, 1.0, 0.8), smoothstep(0.7, 1.05, heat));
	return vec4(tone, color.a * smoothstep(0.08, 0.28, heat) * (1.0 - smoothstep(0.85, 1.0, across)));
}

// Caminho em zigue-zague de um raio, que muda várias vezes por segundo.
float bolt(float x, float seed) {
	float cell = floor(x);
	return mix(hash(vec2(cell, seed)), hash(vec2(cell + 1.0, seed)), fract(x)) - 0.5;
}

vec4 lightning(vec2 uv, float across, vec4 color, float time) {
	float x = uv.x * aspect * 3.0;
	float frame = floor(time * 14.0);
	float spread = smoothstep(0.0, 0.3, uv.x) * 0.8;
	float y = uv.y - 0.5;
	float main_bolt = abs(y - bolt(x, frame) * spread);
	float side_bolt = abs(y - bolt(x * 1.4 + 9.0, frame + 41.0) * spread * 1.15);
	float core = max(1.0 - smoothstep(0.025, 0.055, main_bolt), 0.8 * (1.0 - smoothstep(0.01, 0.035, side_bolt)));
	float halo = max(1.0 - smoothstep(0.03, 0.16, main_bolt), 0.7 * (1.0 - smoothstep(0.015, 0.1, side_bolt)));
	float alpha = max(core, halo * 0.75) * (1.0 - smoothstep(0.9, 1.0, across));
	return vec4(mix(color.rgb, vec3(1.0), core * 0.85), color.a * alpha);
}

// Faixas das cores da paleta, que ondulam perto da ponta.
vec4 stripes(vec2 uv, vec4 color, float time) {
	float y = uv.y + sin(uv.x * 9.0 - time * 10.0) * 0.07 * uv.x;
	float body = smoothstep(0.05, 0.08, y) * (1.0 - smoothstep(0.92, 0.95, y));
	return vec4(pick(clamp((0.93 - y) / 0.86, 0.0, 1.0)), color.a * body);
}

// Nebulosa escura com estrelas que piscam.
vec4 galaxy(vec2 place, vec2 uv, float across, vec4 color, float time) {
	float gas = cloud(place * 2.5 + vec2(time * 0.3, 0.0));
	float body = 1.0 - smoothstep(0.55, 1.0, across + (gas - 0.5) * 0.5 + uv.x * 0.2);
	vec3 tone = mix(color.rgb, palette[3], smoothstep(0.5, 0.8, gas) * 0.75);
	vec2 grid = place * 4.0;
	vec2 cell = floor(grid);
	float luck = hash(cell);
	vec2 p = abs(fract(grid) - vec2(0.35 + 0.3 * hash(cell + 3.0), 0.35 + 0.3 * hash(cell + 8.0)));
	float twinkle = 0.6 + 0.4 * sin(time * 7.0 + luck * 50.0);
	// Estrela de quatro pontas.
	float star = 1.0 - smoothstep(0.3, 0.42, sqrt(p.x) * 0.6 + sqrt(p.y) * 0.6 + 0.12 * (1.0 - twinkle));
	star *= step(0.4, luck);
	return vec4(mix(tone, vec3(1.0, 0.97, 0.85), star), color.a * max(body, star * (1.0 - smoothstep(0.8, 1.0, across))));
}

// Riscos finos que passam correndo.
vec4 wind(vec2 uv, vec4 color, float time) {
	float lane = floor(uv.y * 9.0);
	float luck = hash(vec2(lane, 3.0));
	float along = uv.x * aspect * 0.9 - time * (3.0 + 3.0 * luck) + luck * 9.0;
	float cut = fract(along);
	float line = smoothstep(0.0, 0.25, cut) * (1.0 - smoothstep(0.6, 0.8, cut));
	float middle = abs(fract(uv.y * 9.0) - 0.5) * 2.0;
	line *= 1.0 - smoothstep(0.35 + 0.3 * luck, 0.6 + 0.35 * luck, middle);
	return vec4(color.rgb, color.a * line);
}

// Bandeira quadriculada que tremula.
vec4 checker(vec2 place, vec2 uv, vec4 color, float time) {
	float y = uv.y + sin(uv.x * 8.0 - time * 10.0) * 0.08 * uv.x;
	float dark = mod(floor(place.x * 5.0) + floor((y - 0.06) / 0.88 * 5.0), 2.0);
	float body = smoothstep(0.05, 0.08, y) * (1.0 - smoothstep(0.92, 0.95, y));
	float fade = 1.0 - smoothstep(0.55, 1.0, uv.x);
	return vec4(mix(palette[0], palette[1], dark), body * fade);
}

// Papel picado que gira.
vec4 confetti(vec2 place, vec4 color, float time) {
	vec2 grid = place * 4.0;
	vec2 cell = floor(grid);
	float luck = hash(cell);
	vec2 p = turn(fract(grid) - 0.5, luck * 40.0 + time * (luck - 0.5) * 12.0);
	float flip = 0.35 + 0.65 * abs(cos(time * 5.0 + luck * 30.0));
	float body = step(abs(p.x), 0.32) * step(abs(p.y), 0.19 * flip) * step(0.12, luck);
	return vec4(pick(hash(cell + 13.0)) * (0.8 + 0.2 * flip), color.a * body);
}

// Setas que apontam para a bola.
vec4 chevrons(vec2 uv, float across, vec4 color, float time) {
	float x = uv.x * aspect * 2.4 - across * 0.9 + time * 3.0;
	float cut = fract(x);
	float body = smoothstep(0.0, 0.06, cut) * (1.0 - smoothstep(0.5, 0.56, cut));
	body *= 1.0 - smoothstep(0.86 - uv.x * 0.3, 0.92 - uv.x * 0.3, across);
	return vec4(color.rgb, color.a * body);
}

// Colcheias que balançam.
vec4 notes(vec2 place, vec4 color, float time) {
	vec4 cell = rows(place);
	vec2 p = turn(vec2(cell.y, cell.x), 0.25 * sin(time * 6.0 + hash(cell.zw) * 9.0)) * 2.6;
	vec2 head = turn(p - vec2(-0.25, -0.6), -0.35) / vec2(0.36, 0.26);
	float body = 1.0 - smoothstep(0.9, 1.05, length(head));
	body = max(body, step(abs(p.x - 0.03), 0.07) * step(-0.6, p.y) * step(p.y, 0.85));
	float flag = p.y - 0.75 + (p.x - 0.03) * 0.9;
	body = max(body, step(abs(flag), 0.17) * step(0.0, p.x) * step(p.x, 0.55));
	return vec4(color.rgb, color.a * body);
}

// Cinco pétalas em volta de um miolo, girando devagar.
vec4 flowers(vec2 place, vec4 color, float time) {
	vec4 cell = rows(place);
	float luck = hash(cell.zw);
	vec2 p = turn(cell.xy, luck * 6.0 + time * 1.5) / mix(0.36, 0.46, luck);
	float d = length(p);
	float petals = 0.62 + 0.36 * cos(atan(p.y, p.x) * 5.0);
	float middle = 1.0 - smoothstep(0.26, 0.32, d);
	vec3 tone = mix(palette[int(luck * 2.99)] * (0.82 + 0.2 * d), palette[3], middle);
	return vec4(tone, color.a * (1.0 - smoothstep(petals - 0.05, petals + 0.03, d)));
}

// Pegadas: uma almofada e quatro dedos virados para a frente.
vec4 paws(vec2 place, vec4 color) {
	vec2 p = rows(place).xy * 2.5;
	float d = length((p - vec2(0.0, -0.35)) / vec2(0.52, 0.42));
	vec2 side = vec2(abs(p.x), p.y);
	d = min(d, length((side - vec2(0.24, 0.52)) / vec2(0.18, 0.26)));
	d = min(d, length((side - vec2(0.64, 0.16)) / vec2(0.17, 0.24)));
	return vec4(color.rgb, color.a * (1.0 - smoothstep(0.92, 1.05, d)));
}

// Flocos de seis pontas.
vec4 snowflakes(vec2 place, vec4 color, float time) {
	vec4 cell = rows(place);
	float luck = hash(cell.zw);
	vec2 p = turn(cell.xy, luck * 6.0 + time * (luck - 0.5) * 3.0) / mix(0.34, 0.46, luck);
	float slice = PI / 3.0;
	float angle = abs(mod(atan(p.y, p.x) + slice * 0.5, slice) - slice * 0.5);
	vec2 arm = length(p) * vec2(cos(angle), sin(angle));
	float d = arm.y;
	// Os raminhos saem do braço em diagonal.
	d = min(d, abs(arm.y - (arm.x - 0.42) * 0.9) + step(arm.x, 0.42) + step(0.72, arm.x));
	float body = (1.0 - smoothstep(0.06, 0.11, d)) * (1.0 - smoothstep(0.92, 1.0, arm.x));
	return vec4(color.rgb, color.a * body);
}

// Estrelas de cinco pontas.
vec4 stars(vec2 place, vec4 color, float time) {
	vec4 cell = rows(place);
	float luck = hash(cell.zw);
	vec2 p = turn(cell.xy, luck * 6.0 + time * (luck - 0.5) * 5.0) / mix(0.34, 0.47, luck);
	float slice = PI / 2.5;
	float angle = abs(mod(atan(p.y, p.x) + slice * 0.5, slice) - slice * 0.5);
	vec2 arm = length(p) * vec2(cos(angle), sin(angle));
	// Reta que liga a ponta (1, 0) ao vão entre duas pontas.
	vec2 dent = 0.45 * vec2(cos(slice * 0.5), sin(slice * 0.5));
	vec2 edge = dent - vec2(1.0, 0.0);
	float outside = dot(arm - vec2(1.0, 0.0), normalize(vec2(edge.y, -edge.x)));
	float glow = 1.0 - smoothstep(-0.38, -0.2, outside);
	return vec4(mix(color.rgb, vec3(1.0), glow * 0.55), color.a * (1.0 - smoothstep(-0.03, 0.02, outside)));
}

// Duas fitas que se cruzam, ligadas por degraus.
vec4 helix(vec2 place, vec2 uv, float across, vec4 color, float time) {
	float phase = place.x * 5.0 + time * 4.0;
	float y = uv.y - 0.5;
	float wave = sin(phase) * 0.36;
	float first = 1.0 - smoothstep(0.06, 0.08, abs(y - wave));
	float second = 1.0 - smoothstep(0.06, 0.08, abs(y + wave));
	float rung = step(abs(fract(place.x * 5.0) - 0.5), 0.13) * step(abs(y), abs(wave));
	// A fita da frente troca a cada volta.
	float front = step(0.0, cos(phase));
	vec3 ribbons = mix(palette[3], palette[0], first * max(front, 1.0 - second));
	float ribbon = max(first, second);
	vec3 tone = mix(mix(palette[1], palette[2], step(0.0, y * wave)), ribbons, ribbon);
	return vec4(tone, max(ribbon, rung * 0.75) * (1.0 - smoothstep(0.6, 1.0, uv.x)));
}

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	vec2 place = vec2(travelled - UV.x * aspect, UV.y);
	if (style == 0) {
		COLOR = beam(UV, across, COLOR, TIME);
	} else if (style == 1) {
		COLOR = wind(UV, COLOR, TIME);
	} else if (style == 2) {
		COLOR = smoke(place, UV, across, COLOR, TIME);
	} else if (style == 3) {
		COLOR = bubbles(place, UV, COLOR, TIME);
	} else if (style == 4) {
		COLOR = checker(place, UV, COLOR, TIME);
	} else if (style == 5) {
		COLOR = pixels(place, UV, COLOR);
	} else if (style == 6) {
		COLOR = confetti(place, COLOR, TIME);
	} else if (style == 7) {
		COLOR = chevrons(UV, across, COLOR, TIME);
	} else if (style == 8) {
		COLOR = notes(place, COLOR, TIME);
	} else if (style == 9) {
		COLOR = flowers(place, COLOR, TIME);
	} else if (style == 10) {
		COLOR = paws(place, COLOR);
	} else if (style == 11) {
		COLOR = snowflakes(place, COLOR, TIME);
	} else if (style == 12) {
		COLOR = hearts(place, UV, COLOR, TIME);
	} else if (style == 13) {
		COLOR = stars(place, COLOR, TIME);
	} else if (style == 14) {
		COLOR = ice(place, UV, across, COLOR);
	} else if (style == 15) {
		COLOR = helix(place, UV, across, COLOR, TIME);
	} else if (style == 16) {
		COLOR = stripes(UV, COLOR, TIME);
	} else if (style == 17) {
		COLOR = fire(UV, across, COLOR, TIME);
	} else if (style == 18) {
		COLOR = lightning(UV, across, COLOR, TIME);
	} else if (style == 19) {
		COLOR = galaxy(place, UV, across, COLOR, TIME);
	}
}

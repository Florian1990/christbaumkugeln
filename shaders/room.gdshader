shader_type canvas_item;
// Brings the painted room to life: snow behind the window panes, flickering fire.

const vec2 SIZE = vec2(864.0, 1152.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float snow(vec2 px, float cell, float speed, float radius) {
	px.y -= TIME * speed;
	px.x += sin(TIME * 0.6 + px.y * 0.012) * 7.0;
	vec2 id = floor(px / cell);
	vec2 centre = vec2(0.25) + 0.5 * vec2(hash(id), hash(id + 17.3));
	float d = distance(fract(px / cell), centre) * cell;
	return smoothstep(radius, radius * 0.35, d) * step(0.35, hash(id + 5.1));
}

void fragment() {
	vec2 px = UV * SIZE;

	float fire = smoothstep(104.0, 80.0, px.x) * smoothstep(640.0, 690.0, px.y) * smoothstep(765.0, 735.0, px.y);
	vec2 wobble = vec2(noise(vec2(px.x * 0.05, px.y * 0.04 + TIME * 3.2)) - 0.5,
			noise(vec2(px.x * 0.06 + 9.0, px.y * 0.03 + TIME * 2.6)) - 0.5);
	vec3 color = texture(TEXTURE, UV + fire * wobble * vec2(12.0, 22.0) / SIZE).rgb;
	color *= 1.0 + fire * 0.35 * (noise(vec2(TIME * 5.0, 1.0)) - 0.4);

	// Only the panes are blue there; frame and curtain are red or brown.
	float pane = smoothstep(0.03, 0.14, color.b - color.r) * step(700.0, px.x) * step(px.y, 615.0);
	float flakes = snow(px, 26.0, 26.0, 2.0) * 0.55 + snow(px + 40.0, 40.0, 44.0, 3.0) * 0.8;
	color = mix(color, vec3(0.93, 0.96, 1.0), clamp(flakes, 0.0, 1.0) * pane);

	COLOR = vec4(color, 1.0);
}

// A small fall of white water (CourtPlacePlanting.cascades; Blossom Vale's
// Spring Pool): streaks running down a ribbon, soft at its sides, the pool's
// jade where the water is thin. UV.x runs across the fall, UV.y down it.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.56, 0.86, 0.78, 1.0);
uniform vec4 foam_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float speed = 1.5;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float t = TIME * speed;
	// long streaks, finer ones over them, both running down
	float streak = vnoise(vec2(UV.x * 9.0, UV.y * 2.2 - t)) * 0.6 + vnoise(vec2(UV.x * 24.0, UV.y * 5.0 - t * 1.7)) * 0.4;
	// more broken to white the further it has fallen
	float foam = smoothstep(0.36, 0.72, streak + UV.y * 0.4);
	// ragged sides: the ribbon is narrower where a streak is thin
	float side = min(UV.x, 1.0 - UV.x);
	float edge = smoothstep(0.02, 0.2, side + (streak - 0.5) * 0.14);
	ALBEDO = mix(water_color.rgb, foam_color.rgb, foam);
	ALPHA = edge * mix(0.5, 0.96, foam);
	ROUGHNESS = 0.3;
	SPECULAR = 0.4;
}

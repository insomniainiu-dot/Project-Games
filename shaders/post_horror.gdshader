shader_type canvas_item;
// Full-screen post pass for the derelict level:
// chromatic aberration (stronger toward edges) + vignette + animated film grain.
// Put on a ColorRect (full rect, mouse_filter = Ignore) inside a CanvasLayer.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;

group_uniforms vignette;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.008, 0.012, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.75;
uniform float vignette_radius : hint_range(0.1, 1.5) = 0.85;
uniform float vignette_softness : hint_range(0.01, 1.5) = 0.6;

group_uniforms grain;
uniform float grain_amount : hint_range(0.0, 0.3) = 0.05;
uniform float grain_fps : hint_range(1.0, 60.0) = 24.0;
uniform float grain_size : hint_range(1.0, 6.0) = 2.0; // screen px per grain cell

group_uniforms aberration;
uniform float aberration_px : hint_range(0.0, 12.0) = 1.5; // max RGB split at the corners

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x; // width / height
	float r = length(vec2(d.x * aspect, d.y));

	// chromatic aberration: radial offset, grows with distance from centre
	vec2 dir = r > 0.0001 ? normalize(d) : vec2(0.0);
	vec2 off = dir * aberration_px * SCREEN_PIXEL_SIZE * clamp(r * 1.6, 0.0, 1.0);
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;

	// vignette
	float vig = smoothstep(vignette_radius, vignette_radius - vignette_softness, r);
	col = mix(col, vignette_color.rgb, (1.0 - vig) * vignette_strength);

	// film grain (luma-weighted so blacks stay mostly black)
	vec2 cell = floor(FRAGCOORD.xy / grain_size);
	float t = floor(TIME * grain_fps);
	float n = hash(cell + vec2(t * 17.13, t * 5.71)) - 0.5;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	col += n * grain_amount * (0.35 + 0.65 * sqrt(clamp(luma, 0.0, 1.0)));

	COLOR = vec4(col, 1.0);
}

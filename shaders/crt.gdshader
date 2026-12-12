shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float scan_strength = 0.10;
uniform float vignette = 0.45;
uniform float aberration = 0.0012;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c;
	c.r = texture(screen_tex, uv + vec2(aberration, 0.0)).r;
	c.g = texture(screen_tex, uv).g;
	c.b = texture(screen_tex, uv - vec2(aberration, 0.0)).b;
	float scan = sin(FRAGCOORD.y * 3.14159) * 0.5 + 0.5;
	c *= 1.0 - scan_strength * scan;
	vec2 d = uv - 0.5;
	c *= 1.0 - vignette * dot(d, d) * 1.6;
	c *= 0.99 + 0.01 * sin(TIME * 7.0);
	COLOR = vec4(c, 1.0);
}

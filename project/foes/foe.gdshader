shader_type spatial;
// The enemies' paint: a baked picture lit by the room like the foxes, no shine. Vertex red is how much a part
// glows (lamps, eyes). `lift` and the edge light keep them clear of the dark rug and desks at phone size.
render_mode specular_disabled;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 edge_light : source_color = vec3(1.0, 0.86, 0.66);
uniform float edge = 0.85;
uniform float lift = 1.35;
varying float glow;
varying float up;
void vertex() {
	glow = COLOR.r * 4.0;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}
void fragment() {
	vec3 c = texture(paint, UV).rgb * mix(tint, vec3(1.0), min(glow, 1.0));
	vec3 lit = 1.0 - exp(-c * lift * (1.0 + c * 0.35));      // opens the darks, leaves the paper short of white
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6) * (0.45 + 0.55 * clamp(up + 0.4, 0.0, 1.0));
	ALBEDO = lit * (1.0 - min(glow, 1.0) * 0.6);
	ROUGHNESS = 1.0;
	EMISSION = lit * (glow * 0.6 + 0.05) + edge_light * rim * edge * (0.3 + 0.7 * lit);
}

shader_type spatial;
uniform sampler2D impression : filter_linear_mipmap, repeat_disable;
uniform bool inked = false;
uniform vec2 strike;
uniform bool paper = false;
uniform vec3 base : source_color;
uniform vec3 slate : source_color = vec3(0.31, 0.415, 0.51);
uniform vec3 brass : source_color = vec3(0.76, 0.54, 0.265);
uniform vec3 sheet : source_color = vec3(0.775);
varying vec3 local_pos;
varying vec3 local_normal;
void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
}
void fragment() {
	ALBEDO = base;
	ROUGHNESS = 0.78;
	if (paper) {
		ALBEDO = sheet;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
		if (inked && local_normal.y > 0.99) {
			vec2 uv = (local_pos.xz - strike) / vec2(0.128, 0.032) + 0.5;
			ALBEDO = mix(sheet, vec3(0.165), texture(impression, uv).r);
		}
	} else {
		float y = local_pos.y;
		if (y > 0.058 || (y > -0.070 && y < -0.058)) {
			ALBEDO = slate;
		}
		if (y > 0.051 && y <= 0.058) {
			ALBEDO = brass;
			ROUGHNESS = 0.45;
			METALLIC = 0.25;
		}
	}
}

shader_type spatial;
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
		// Preserve the blue side wall and a 5 mm lip around the sheet.
		float edge = max(abs(local_pos.x), abs(local_pos.z));
		if (local_normal.y > 0.99 && edge < 0.103) {
			ALBEDO = sheet;
			ROUGHNESS = 1.0;
			SPECULAR = 0.0;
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

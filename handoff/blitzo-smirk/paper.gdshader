shader_type spatial;
uniform sampler2D die : filter_linear_mipmap, repeat_disable;
uniform vec3 paper_color : source_color;
uniform vec3 ink_color : source_color;
uniform vec2 center;
uniform bool printed = false;
varying vec2 on_sheet;
void vertex(){
 on_sheet=VERTEX.xz-center;
}
void fragment(){
 // Undo the sheet's initial yaw in local coordinates. The print stays on the sheet.
 float c=cos(0.12);
 float s=sin(0.12);
 vec2 uv=0.5-vec2(c*on_sheet.x+s*on_sheet.y,-s*on_sheet.x+c*on_sheet.y)/0.105;
 float pigment=printed ? texture(die,uv).r : 0.0;
 ALBEDO=mix(paper_color,ink_color,pigment);
 ROUGHNESS=0.94;
}

shader_type spatial;
uniform sampler2D outfits : source_color, filter_nearest, repeat_disable;
varying flat float outfit_row;

void vertex() {
    outfit_row = INSTANCE_CUSTOM.r;
}

void fragment() {
    ALBEDO = texture(outfits, vec2(UV.x, outfit_row)).rgb;
    ROUGHNESS = 0.88;
}

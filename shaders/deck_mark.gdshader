shader_type spatial;
// Deski ze znakiem malowanym na całej platformie.
// Miejsce znaku liczy się dopiero w fragment(). Druga warstwa UV zmieniała wynik
// obliczeń wierzchołków, przez co część desek przegrywała z własną głębią i znikała.

uniform sampler2D boards : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mark : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 corner;  // róg znaku: x i z w układzie miasta
uniform vec2 size = vec2(1.0);

void fragment() {
	vec3 wood = texture(boards, UV).rgb * COLOR.rgb;
	vec4 world = INV_VIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 place = (inverse(MODEL_MATRIX) * world).xz;
	vec4 paint = texture(mark, (place - corner) / size);
	ALBEDO = mix(wood, paint.rgb, paint.a) * 1.15;
	ROUGHNESS = 0.9;
}

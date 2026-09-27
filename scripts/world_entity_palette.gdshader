shader_type canvas_item;

uniform vec4 accent : source_color = vec4(0.91, 0.95, 0.96, 1.0);
uniform vec4 shadow : source_color = vec4(0.06, 0.12, 0.17, 1.0);
uniform bool tonal_ramp = false;
uniform bool green_key = false;

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec3 rgb = pixel.rgb;
	if (tonal_ramp) {
		float light = dot(rgb, vec3(0.299, 0.587, 0.114));
		rgb = mix(shadow.rgb, accent.rgb, smoothstep(0.18, 0.60, light));
	} else {
		bool keyed = green_key
			? pixel.g > 0.35 && pixel.g > pixel.r * 1.20
			: pixel.r > 0.50 && pixel.r > pixel.g * 1.30;
		if (keyed) {
			rgb = accent.rgb * (0.85 + 0.15 * max(pixel.r, pixel.g));
		}
	}
	COLOR = vec4(rgb, pixel.a);
}

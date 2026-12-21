shader_type canvas_item;
// Spirit look (docs/PHASE6_PLAN.md 2.5): the sprite's brightness is remapped onto the spectral ramp so a
// ghost looks made of light, it fades to nothing over its bottom third, gets a 1 px outer glow (alpha-blended here; the additive halo is CharacterSprite's glow sprite), a sub-pixel
// sideways shimmer and a slow pulse. `reveal` is the 1 s fade-in, `dissolve` the exit into motes.
// "Reduce flashes" sets `pulse` to 0 (CharacterSprite does it); the shimmer is a slow sine, not a flash.

uniform vec4 ramp_dark : source_color = vec4(0.353, 0.541, 0.525, 1.0);   // #5A8A86
uniform vec4 ramp_mid : source_color = vec4(0.514, 0.753, 0.729, 1.0);    // #83C0BA
uniform vec4 ramp_light : source_color = vec4(0.969, 0.941, 0.878, 1.0);  // #F7F0E0
uniform float body_alpha : hint_range(0.0, 1.0) = 0.65;
uniform float fade_from : hint_range(-48.0, 0.0) = -16.0;   // local y where the bottom-third fade starts
uniform float fade_to : hint_range(-48.0, 8.0) = 2.0;       // local y where it reaches 0
uniform float pulse : hint_range(0.0, 0.3) = 0.08;           // 0 with "Reduce flashes"
uniform float shimmer : hint_range(0.0, 1.0) = 0.35;         // sideways shift, in pixels
uniform float glow_strength : hint_range(0.0, 1.0) = 0.55;
uniform float reveal : hint_range(0.0, 1.0) = 1.0;           // 0 -> 1 over the entrance
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;         // 0 -> 1 on exit

varying float local_y;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float sway = sin(TIME * 2.1 + UV.y * 60.0) * shimmer * px.x;
	vec4 c = texture(TEXTURE, UV + vec2(sway, 0.0));
	float a = c.a;
	// 1 px outer glow from the four neighbours
	float edge = 0.0;
	if (a < 0.5) {
		edge = max(max(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
			max(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a));
	}
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(ramp_dark.rgb, ramp_mid.rgb, smoothstep(0.05, 0.45, lum));
	col = mix(col, ramp_light.rgb, smoothstep(0.45, 0.95, lum));
	float fade = 1.0 - smoothstep(fade_from, fade_to, local_y);
	float breathe = 1.0 + sin(TIME * 1.6) * pulse;
	float out_a = a * body_alpha * fade * breathe;
	vec3 out_rgb = col;
	if (a < 0.5 && edge > 0.5) {
		out_a = glow_strength * fade * breathe * 0.6;
		out_rgb = ramp_mid.rgb;
	}
	// entrance fades the whole figure in; dissolve eats it away in a noisy dither
	float n = hash(floor(UV / px));
	if (n < dissolve) {
		out_a = 0.0;
	} else if (n < dissolve + 0.12 && dissolve > 0.0) {
		out_rgb = ramp_light.rgb;
	}
	COLOR = vec4(out_rgb, out_a * reveal);
}

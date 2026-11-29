shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

#include "res://gdshader/stage04_atmosphere.gdshaderinc"


uniform vec3 deep_color : source_color = vec3(0.13, 0.21, 0.23);
uniform vec3 stone_color : source_color = vec3(0.3, 0.42, 0.43);
uniform vec3 sky_color : source_color = vec3(0.66, 0.76, 0.86);
// 与 InfiniteValley 的 forward_speed 对齐：地面纹理向镜头流动
uniform float scroll_speed = 80.0;
uniform float brightness = 1.0;
// 远处地面淡入地平线色，避免平原尽头出现一条硬边。
uniform float horizon_fade_start = 12000.0;
uniform float horizon_fade_end = 40000.0;

varying vec3 v_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(v_world.x, v_world.z - TIME * scroll_speed);
	float broad = fbm(p * 0.018);
	float detail = fbm(p * 0.11 + 7.0);
	float stone = smoothstep(0.2, 0.8, broad * 0.7 + detail * 0.3);
	vec3 col = mix(deep_color, stone_color, stone);

	// 远处融进雾色

	// 掠射角把天空颜色带进来，像潮湿石面/薄雾的反光
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - v_world);
	float grazing = pow(1.0 - clamp(abs(view_dir.y), 0.0, 1.0), 2.0);
	col = mix(col, sky_color, grazing * 0.28);

	// 少量矿物斑点，近处可见、远处被雾吃掉
	float fleck = step(0.88, noise(p * 0.65 + 11.0));
	col += vec3(0.035, 0.05, 0.06) * fleck;

	float atmo = atmosphere_factor(length(VERTEX));
	ALBEDO = mix(col * brightness, stage04_atmosphere_color, atmo);
	// 远处地面渐隐，透出真实天空，消除地平线硬边。
	float horizon = smoothstep(horizon_fade_start, horizon_fade_end, length(VERTEX));
	ALPHA = 1.0 - horizon;
	EMISSION = mix(col * 0.12 * brightness, stage04_atmosphere_color * 0.04, atmo);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}

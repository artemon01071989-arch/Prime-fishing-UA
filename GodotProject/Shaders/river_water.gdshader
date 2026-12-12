shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.025, 0.16, 0.22, 0.94);
uniform vec4 shallow_color : source_color = vec4(0.10, 0.34, 0.36, 0.94);
uniform float wave_height = 0.075;
uniform float wave_scale = 0.42;
uniform float wave_speed = 0.75;
uniform float fresnel_power = 4.0;

varying vec3 world_position;

void vertex() {
	vec3 p = VERTEX;
	float a = sin(p.x * wave_scale + TIME * wave_speed) * 0.035;
	float b = cos(p.z * wave_scale * 1.7 + TIME * wave_speed * 0.72) * 0.026;
	float c = sin((p.x + p.z) * wave_scale * 0.55 - TIME * wave_speed * 0.48) * wave_height;
	p.z += a + b + c;
	world_position = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	VERTEX = p;
}

void fragment() {
	float ripple = sin(world_position.x * 1.8 + TIME * 0.8) * cos(world_position.z * 2.1 - TIME * 0.6);
	float depth_mix = clamp(0.48 + ripple * 0.10, 0.0, 1.0);
	vec3 view_dir = normalize(CAMERA_POSITION_WORLD - world_position);
	float fresnel = pow(1.0 - max(dot(normalize(NORMAL), view_dir), 0.0), fresnel_power);
	vec3 water = mix(deep_color.rgb, shallow_color.rgb, depth_mix);
	water = mix(water, vec3(0.48, 0.64, 0.58), fresnel * 0.38);
	ALBEDO = water;
	METALLIC = 0.12;
	ROUGHNESS = 0.19 + abs(ripple) * 0.08;
	SPECULAR = 0.82;
	ALPHA = 0.96;
}

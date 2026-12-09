shader_type spatial;
render_mode diffuse_burley;

uniform vec3 pavement : source_color = vec3(0.33, 0.345, 0.36);
varying vec2 ground;

float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	vec4 a = vec4(cell, cell + 1.0);
	vec4 n = fract(sin(a.xxzz * 41.33 + a.ywyw * 91.71) * 23987.2);
	return mix(mix(n.x, n.y, weight.y), mix(n.z, n.w, weight.y), weight.x);
}

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float detail = 1.0 - smoothstep(0.3, 1.6, length(fwidth(ground)) * 72.0);
	float variation = grain(ground * 0.34) * 0.067 + grain(ground * 3.5) * 0.031;
	variation += (grain(ground * 72.0) - 0.5) * detail * 0.13;
	ALBEDO = pavement * (0.85 + variation + 0.08);
	ROUGHNESS = 0.94;
}


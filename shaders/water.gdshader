shader_type spatial;
// Stylised lake water: gentle waves, painted colour bands and soft sparkles.

uniform vec3 deep : source_color = vec3(0.02, 0.12, 0.22);
uniform vec3 shallow : source_color = vec3(0.06, 0.28, 0.36);
uniform vec3 sky : source_color = vec3(0.75, 0.88, 0.98);

varying vec3 wpos;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = sin(w.x * 0.45 + TIME * 1.1) * 0.05 + cos(w.z * 0.38 + TIME * 0.9) * 0.05
		+ sin((w.x + w.z) * 1.3 + TIME * 2.0) * 0.012;
	VERTEX.y += h;
	wpos = w;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float dist = clamp(length(wpos.xz - vec2(0.0, -4.0)) / 60.0, 0.0, 1.0);
	vec3 c = mix(shallow, deep, smoothstep(0.0, 0.5, dist));
	float bands = sin(wpos.x * 0.9 + sin(wpos.z * 0.5 + TIME * 0.6) * 2.0 + TIME * 0.4);
	c += vec3(0.04, 0.06, 0.06) * smoothstep(0.85, 1.0, bands);
	c = mix(c, sky, fres * 0.5);
	float sparkle = pow(max(0.0, sin(wpos.x * 5.0 + TIME * 2.0) * sin(wpos.z * 4.0 - TIME * 1.7)), 90.0);
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.98, 0.9) * sparkle * 0.8;
	ROUGHNESS = 0.12;
	METALLIC = 0.0;
	SPECULAR = 0.5;
}

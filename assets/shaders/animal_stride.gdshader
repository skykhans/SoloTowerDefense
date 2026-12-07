shader_type canvas_item;

instance uniform float stride = 0.0;
instance uniform float stride_scale = 1.0;

varying vec4 sprite_tint;

void vertex() {
	sprite_tint = COLOR;
}

void fragment() {
	// Offset the front and rear feet in opposite directions while the torso stays fixed.
	float legs = smoothstep(0.58, 0.94, UV.y);
	float front = smoothstep(0.38, 0.62, UV.x);
	float phase = stride + front * PI;
	vec2 gait = vec2(cos(phase) * 0.055, max(0.0, sin(phase)) * -0.07);
	vec2 sample_uv = UV - gait * legs * stride_scale;
	float inside = step(0.0, sample_uv.x) * step(sample_uv.x, 1.0);
	inside *= step(0.0, sample_uv.y) * step(sample_uv.y, 1.0);
	COLOR = texture(TEXTURE, sample_uv) * sprite_tint * inside;
}

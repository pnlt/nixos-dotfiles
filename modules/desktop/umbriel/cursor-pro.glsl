// Cursor Pro–style rounded rhombus with subtle motion perspective warping.
// Uses no umbriel_time: zero idle GPU redraws when the pointer is still.

vec4 cursor(vec2 uv) {
  vec4 under = umbriel_sample(uv);
  float scale = max(umbriel_scale, 1.0);
  float aa = 1.0 / scale;

  vec2 p = (uv - umbriel_pointer) * umbriel_size;

  // Perspective warping along recent pointer motion.
  vec2 vel = vec2(0.0);
  if (umbriel_pointer_count > 0) {
    vec4 h = umbriel_pointer_history[0];
    float fade = clamp(1.0 - h.z / 0.14, 0.0, 1.0);
    vel = (umbriel_pointer - h.xy) * umbriel_size * fade;
  }
  float speed = length(vel);
  if (speed > 0.5) {
    vec2 dir = vel / speed;
    float warp = clamp(speed / 260.0, 0.0, 0.22);
    float along = dot(p, dir);
    vec2 perp = p - dir * along;
    float persp = 1.0 + clamp(along * warp * 0.0045, -0.18, 0.18);
    p = dir * (along / (1.0 + warp * 0.45)) + perp * persp;
  }

  // Rotate 45 deg for rounded rhombus (Regular size).
  vec2 q = vec2(p.x + p.y, p.y - p.x) * 0.70710678;
  vec2 half_inner = vec2(12.0);
  float corner_r = 10.5;
  vec2 b = abs(q) - half_inner;
  float d = length(max(b, 0.0)) + min(max(b.x, b.y), 0.0) - corner_r;

  // Medium solid border (2.8 logical px), Glow: Hidden, subtle inner edge shadow.
  float ring = 1.0 - smoothstep(1.4 - aa, 1.4 + aa, abs(d));
  float inner_rim = smoothstep(-5.5, -1.4, d) * (1.0 - smoothstep(-1.4, -0.4, d)) * 0.18;

  vec3 accent = (umbriel_palette_count > 0) ? umbriel_palette_at(0.0).rgb : vec3(0.10, 0.82, 0.54);
  float a = clamp(ring * 0.96 + inner_rim, 0.0, 1.0);
  vec3 rgb = accent * a;

  return vec4(rgb, a) + under * (1.0 - a);
}

#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 u_size;
uniform vec4 u_bounds;
uniform float u_corner_radius;
uniform float u_refraction;
uniform vec4 u_tint;

uniform sampler2D u_texture_input;

out vec4 frag_color;

float roundedRectSDF(vec2 p, vec2 halfSize, float r) {
  vec2 q = abs(p) - (halfSize - vec2(r));
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

vec2 roundedRectNormal(vec2 p, vec2 halfSize, float r) {
  const float eps = 1.0;
  float dx = roundedRectSDF(p + vec2(eps, 0.0), halfSize, r) -
             roundedRectSDF(p - vec2(eps, 0.0), halfSize, r);
  float dy = roundedRectSDF(p + vec2(0.0, eps), halfSize, r) -
             roundedRectSDF(p - vec2(0.0, eps), halfSize, r);
  vec2 grad = vec2(dx, dy);
  float len = length(grad);
  return len > 0.0001 ? grad / len : vec2(0.0, -1.0);
}

void main() {
  vec2 fragPx = FlutterFragCoord().xy;

  bool isLocalTex = abs(u_size.x - u_bounds.z) < 8.0 &&
                    abs(u_size.y - u_bounds.w) < 8.0;

  vec2 boxSize = max(u_bounds.zw, vec2(2.0));
  vec2 halfSize = boxSize * 0.5;
  vec2 localPx = isLocalTex ? fragPx : (fragPx - u_bounds.xy);
  vec2 p = localPx - halfSize;

  float r = clamp(u_corner_radius, 0.0, min(halfSize.x, halfSize.y));
  float sd = roundedRectSDF(p, halfSize, r);
  float edgeDist = max(0.0, -sd);

  float bevelWidth = max(14.0, min(min(halfSize.x, halfSize.y) * 0.85, max(r, 14.0) * 0.72));
  float rimT = clamp(1.0 - edgeDist / bevelWidth, 0.0, 1.0);
  float lensCurve = rimT * rimT * (1.35 - 0.35 * rimT);

  vec2 normal = roundedRectNormal(p, halfSize, r);
  vec2 refractPx = -normal * (lensCurve * u_refraction);

  vec2 safeSize = max(u_size, vec2(1.0));
  vec2 uvCenter = clamp((fragPx + refractPx) / safeSize, vec2(0.001), vec2(0.999));

#ifdef IMPELLER_TARGET_OPENGLES
  uvCenter.y = 1.0 - uvCenter.y;
#endif

  vec4 baseSample = texture(u_texture_input, uvCenter);
  vec3 glassColor = mix(baseSample.rgb, u_tint.rgb, u_tint.a);

  frag_color = vec4(glassColor, 1.0);
}

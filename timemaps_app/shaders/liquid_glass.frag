#include <flutter/runtime_effect.glsl>

// Impeller ImageFilter.shader contract:
// 1. First uniform MUST be vec2 (input texture size)
// 2. First sampler2D is automatically bound to the live backdrop texture
uniform vec2 uSize;
uniform vec2 uOrigin;      // Top-left offset of glass surface inside backdrop (optional, 0 for clipped)
uniform float uRadius;     // Corner radius in logical/device pixels
uniform float uRefract;    // Edge lens distortion strength (0..18)
uniform float uTintAlpha;  // Subtle optical tint opacity (0..1)
uniform vec4 uTintColor;   // RGB tint + unused alpha
uniform float uDarkMode;   // 0.0 light, 1.0 dark

uniform sampler2D uTexture;

out vec4 fragColor;

float roundedBoxSdf(vec2 p, vec2 b, float r) {
  vec2 q = abs(p) - b + vec2(r);
  return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

vec2 safeUv(vec2 p) {
  vec2 uv = p / max(uSize, vec2(1.0));
#ifdef IMPELLER_TARGET_OPENGLES
  uv.y = 1.0 - uv.y;
#endif
  return clamp(uv, vec2(0.002), vec2(0.998));
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 center = uSize * 0.5;
  vec2 halfSize = max(center, vec2(1.0));
  vec2 p = fragCoord - center;

  float radius = min(uRadius, min(halfSize.x, halfSize.y));
  float dist = roundedBoxSdf(p, halfSize, radius);

  // Normalized distance from outer rim going inward (0 at edge -> 1 deep inside)
  float edgeBand = clamp(min(halfSize.x, halfSize.y) * 0.55, 8.0, 26.0);
  float edgeT = clamp(-dist / edgeBand, 0.0, 1.0);
  float rimFactor = pow(1.0 - edgeT, 2.6);

  // Outward surface normal for lens refraction
  vec2 dir = length(p) > 0.001 ? normalize(p) : vec2(0.0);
  vec2 refractOffset = dir * (rimFactor * uRefract);

  // Subtle 4-tap bilinear-smoothed refraction + chromatic edge split
  vec2 baseCoord = fragCoord - refractOffset;
  vec2 chromaShift = dir * (rimFactor * 1.15);

  float r = texture(uTexture, safeUv(baseCoord + chromaShift)).r;
  vec4 centerTex = texture(uTexture, safeUv(baseCoord));
  float b = texture(uTexture, safeUv(baseCoord - chromaShift)).b;

  // Lightweight 4-neighbor soft blend for silky optical body without 120Hz jank
  vec2 s = vec2(1.5, 1.5);
  vec4 blurSample = (
    texture(uTexture, safeUv(baseCoord + vec2( s.x,  0.0))) +
    texture(uTexture, safeUv(baseCoord + vec2(-s.x,  0.0))) +
    texture(uTexture, safeUv(baseCoord + vec2( 0.0,  s.y))) +
    texture(uTexture, safeUv(baseCoord + vec2( 0.0, -s.y)))
  ) * 0.25;

  vec3 refracted = mix(vec3(r, centerTex.g, b), blurSample.rgb, 0.42);

  // Soft translucent tint matching light ceramic or obsidian dark glass
  vec3 tinted = mix(refracted, uTintColor.rgb, uTintAlpha);

  // Diagonal specular Fresnel highlight (stronger along top-left lip)
  vec2 nPos = p / halfSize;
  float lightAlign = clamp(dot(normalize(vec2(-0.65, -0.76)), normalize(nPos + vec2(0.001))), 0.0, 1.0);
  float rimLine = smoothstep(2.2, 0.0, abs(dist + 0.8));
  float specBoost = uDarkMode > 0.5 ? 0.28 : 0.48;
  vec3 spec = vec3(1.0) * (rimLine * (0.14 + lightAlign * specBoost) + rimFactor * lightAlign * (uDarkMode > 0.5 ? 0.07 : 0.14));

  fragColor = vec4(clamp(tinted + spec, 0.0, 1.0), 1.0);
}

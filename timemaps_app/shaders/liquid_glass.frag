#include <flutter/runtime_effect.glsl>

// Fast single-pass Impeller crystal-clear Liquid Glass shader (iOS 26 style):
// - Zero heavy Gaussian blur (keeps 60/120Hz scrolling fast on mobile GPUs)
// - Optical edge-only lens refraction + subtle chromatic split at the rim
// - Clear translucent interior + crisp specular meniscus top lip
uniform vec2 uSize;
uniform vec2 uOrigin;
uniform float uRadius;
uniform float uRefract;
uniform float uTintAlpha;
uniform vec4 uTintColor;
uniform float uDarkMode;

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

  // Curved glass lip sits in outer 24px band; interior stays razor-clear
  float lipBand = clamp(min(halfSize.x, halfSize.y) * 0.48, 8.0, 22.0);
  float edgeT = clamp(-dist / lipBand, 0.0, 1.0);
  float rimFactor = pow(1.0 - edgeT, 2.2);

  vec2 dir = length(p) > 0.001 ? normalize(p) : vec2(0.0);
  vec2 baseCoord = fragCoord - dir * (rimFactor * uRefract);

  vec3 glassRgb;
  if (rimFactor > 0.04) {
    // Only run RGB dispersion inside the curved optical rim band
    vec2 chroma = dir * (rimFactor * 1.4);
    float r = texture(uTexture, safeUv(baseCoord + chroma)).r;
    float g = texture(uTexture, safeUv(baseCoord)).g;
    float b = texture(uTexture, safeUv(baseCoord - chroma)).b;
    glassRgb = vec3(r, g, b);
  } else {
    // Single fast fetch in the clear glass center
    glassRgb = texture(uTexture, safeUv(fragCoord)).rgb;
  }

  // Light optical tint (low opacity so it looks like clear glass, NOT frost)
  vec3 tinted = mix(glassRgb, uTintColor.rgb, uTintAlpha);

  // Sharp curved specular meniscus highlight (top edge bright, bottom subtle bounce)
  vec2 nPos = p / halfSize;
  float topLight = clamp(-nPos.y * 0.72 - nPos.x * 0.28, 0.0, 1.0);
  float botBounce = clamp(nPos.y * 0.75 + nPos.x * 0.25, 0.0, 1.0);
  float outerLip = smoothstep(2.0, 0.0, abs(dist + 0.8));
  float innerGlow = rimFactor * topLight * (uDarkMode > 0.5 ? 0.16 : 0.28);

  float specAmt = outerLip * (0.14 + topLight * (uDarkMode > 0.5 ? 0.42 : 0.65) + botBounce * 0.12) + innerGlow;
  vec3 spec = vec3(1.0) * specAmt;

  fragColor = vec4(clamp(tinted + spec, 0.0, 1.0), 1.0);
}

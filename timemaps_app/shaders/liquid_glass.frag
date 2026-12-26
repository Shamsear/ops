#include <flutter/runtime_effect.glsl>

// Fast single-pass Impeller Liquid Glass shader (iOS 26 style):
// - Compact 9-tap optical diffusion softens busy text behind nav labels
//   without heavy milky frost or multi-pass Gaussian cost (stays 60/120Hz)
// - Curved meniscus edge-lens refraction + subtle chromatic rim dispersion
// - Slight chroma lift + balanced optical tint for crisp foreground legibility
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

vec3 sampleSoft(vec2 centerPx, float radiusPx) {
  vec3 acc = texture(uTexture, safeUv(centerPx)).rgb * 0.28;
  acc += texture(uTexture, safeUv(centerPx + vec2(radiusPx, 0.0))).rgb * 0.11;
  acc += texture(uTexture, safeUv(centerPx - vec2(radiusPx, 0.0))).rgb * 0.11;
  acc += texture(uTexture, safeUv(centerPx + vec2(0.0, radiusPx))).rgb * 0.11;
  acc += texture(uTexture, safeUv(centerPx - vec2(0.0, radiusPx))).rgb * 0.11;
  float d = radiusPx * 1.45 * 0.7071;
  acc += texture(uTexture, safeUv(centerPx + vec2(d, d))).rgb * 0.07;
  acc += texture(uTexture, safeUv(centerPx + vec2(-d, d))).rgb * 0.07;
  acc += texture(uTexture, safeUv(centerPx + vec2(d, -d))).rgb * 0.07;
  acc += texture(uTexture, safeUv(centerPx + vec2(-d, -d))).rgb * 0.07;
  return acc;
}

void main() {
  vec2 fragCoord = FlutterFragCoord().xy;
  vec2 center = uSize * 0.5;
  vec2 halfSize = max(center, vec2(1.0));
  vec2 p = fragCoord - center;

  float radius = min(uRadius, min(halfSize.x, halfSize.y));
  float dist = roundedBoxSdf(p, halfSize, radius);

  // Curved optical meniscus sits along the outer rim; center diffuses cleanly
  float lipBand = clamp(min(halfSize.x, halfSize.y) * 0.52, 10.0, 22.0);
  float edgeT = clamp(-dist / lipBand, 0.0, 1.0);
  float rimFactor = pow(1.0 - edgeT, 2.0);

  vec2 dir = length(p) > 0.001 ? normalize(p) : vec2(0.0);
  vec2 baseCoord = fragCoord - dir * (rimFactor * uRefract);

  // Soften background detail ~3.6px so labels inside the capsule stay readable
  vec3 glassRgb = sampleSoft(baseCoord, 3.6);
  if (rimFactor > 0.08) {
    // Subtle chromatic prism split along the curved outer glass lip
    vec2 chroma = dir * (rimFactor * 1.6);
    glassRgb.r = mix(glassRgb.r, texture(uTexture, safeUv(baseCoord + chroma)).r, rimFactor * 0.45);
    glassRgb.b = mix(glassRgb.b, texture(uTexture, safeUv(baseCoord - chroma)).b, rimFactor * 0.45);
  }

  // Slight vibrancy boost keeps refracted colors looking wet & liquid (not muddy grey)
  float luma = dot(glassRgb, vec3(0.2126, 0.7152, 0.0722));
  glassRgb = clamp(mix(vec3(luma), glassRgb, 1.14), 0.0, 1.0);

  // Balanced optical tint so foreground icons/labels hold strong contrast
  vec3 tinted = mix(glassRgb, uTintColor.rgb, uTintAlpha);

  // Crisp curved specular meniscus highlight (top lip bright, subtle bottom caustic)
  vec2 nPos = p / halfSize;
  float topLight = clamp(-nPos.y * 0.72 - nPos.x * 0.28, 0.0, 1.0);
  float botBounce = clamp(nPos.y * 0.75 + nPos.x * 0.25, 0.0, 1.0);
  float outerLip = smoothstep(2.0, 0.0, abs(dist + 0.8));
  float innerGlow = rimFactor * topLight * (uDarkMode > 0.5 ? 0.14 : 0.24);

  float specAmt = outerLip * (0.12 + topLight * (uDarkMode > 0.5 ? 0.40 : 0.58) + botBounce * 0.12) + innerGlow;
  vec3 spec = vec3(1.0) * specAmt;

  fragColor = vec4(clamp(tinted + spec, 0.0, 1.0), 1.0);
}

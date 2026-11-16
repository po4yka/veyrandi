// The shader effects of the Lumen foundation (docs/design/overview-visual-foundation.md). Each effect serves a
// reading purpose; each has a calm fallback in Swift when the shader is off.
#include <SwiftUI/SwiftUI_Metal.h>
#include <metal_stdlib>
using namespace metal;

/// A stable pseudo-random value from 0 to 1 for a 2D cell.
static float lumenHash(float2 cell) {
    float3 p = fract(float3(cell.xyx) * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}

/// Lumen grain: a noise of `strength` 8-bit steps for each device pixel (`scale` pixels for each point), so that a
/// soft gradient shows no bands. It changes no hue and keeps the alpha.
[[ stitchable ]] half4 lumenGrain(float2 position, half4 color, float strength, float scale) {
    float noise = (lumenHash(floor(position * max(scale, 1.0))) - 0.5) * strength / 255.0;
    return half4(clamp(color.rgb + half(noise) * color.a, 0.0h, color.a), color.a);
}

/// Lumen sheen: a specular highlight on a stroked edge. `light` is the light direction in view space (y down);
/// the edge that faces it is bright and the far edge is clear. The result is white in premultiplied alpha.
[[ stitchable ]] half4 lumenSheen(float2 position, half4 color, float2 size, float2 light, float intensity) {
    float2 offset = (position - size * 0.5) / max(size * 0.5, float2(1.0));
    float2 direction = normalize(offset + float2(0.0001));
    float2 source = normalize(light + float2(0.0001));
    float facing = max(dot(direction, source), 0.0);
    half alpha = half(pow(facing, 5.0) * intensity) * color.a;
    return half4(alpha, alpha, alpha, alpha);
}

/// Lumen shimmer: a soft bright band that crosses a loading placeholder from leading to trailing at `phase`
/// (0 to 1). It brightens the fill; it adds no color.
[[ stitchable ]] half4 lumenShimmer(float2 position, half4 color, float2 size, float phase) {
    float x = position.x / max(size.x, 1.0);
    float center = phase * 1.6 - 0.3;
    float band = exp(-pow((x - center) * 5.0, 2.0));
    return half4(min(color.rgb * half(1.0 + 0.55 * band) + half(0.06 * band) * color.a, color.a), color.a);
}

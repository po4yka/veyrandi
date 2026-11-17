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

/// Lumen shimmer: a soft bright band that crosses a loading placeholder from leading to trailing at `phase`
/// (0 to 1). It brightens the fill; it adds no color.
[[ stitchable ]] half4 lumenShimmer(float2 position, half4 color, float2 size, float phase) {
    float x = position.x / max(size.x, 1.0);
    float center = phase * 1.6 - 0.3;
    float band = exp(-pow((x - center) * 5.0, 2.0));
    return half4(min(color.rgb * half(1.0 + 0.55 * band) + half(0.06 * band) * color.a, color.a), color.a);
}

/// Lumen aurora: a slow field of the three mood colors behind the Overview hero. Two warped sine fields mix the
/// colors and a ridge gives the curtain its bright folds. The field is clear at its bottom edge and reaches its
/// full strength `fade` points above it, on a steep curve: it is strong behind the title and weak behind the hero
/// text, so the text keeps its contrast. `time` is in seconds; a fixed time gives the
/// still form for Reduce Motion. `tilt` (-1 to 1) moves the folds a little. A sine field costs a few
/// instructions for each pixel: no loop and no texture read.
[[ stitchable ]] half4 lumenAurora(
    float2 position, half4 color, float2 size, float time, half4 first, half4 second, half4 third,
    float2 tilt, float fade, float intensity, float scale
) {
    float2 uv = float2(position.x / max(size.x, 1.0), (size.y - position.y) / max(fade, 1.0));
    float t = time * 0.11;
    float2 q = float2(uv.x, uv.y * 0.6) + tilt * 0.05;
    q.x += 0.20 * sin(q.y * 3.1 + t * 1.7) + 0.07 * sin(q.y * 7.3 - t * 1.1);
    q.y += 0.16 * sin(q.x * 2.7 - t * 1.3) + 0.05 * sin(q.x * 6.1 + t * 0.9);
    float blendA = 0.5 + 0.5 * sin(q.x * 3.4 + t);
    float blendB = 0.5 + 0.5 * sin((q.x + q.y) * 2.6 - t * 0.8 + 1.7);
    half3 rgb = mix(first.rgb, second.rgb, half(blendA * 0.8));
    rgb = mix(rgb, third.rgb, half(blendB * 0.65));
    float ridge = 0.5 + 0.5 * sin(q.x * 5.0 + q.y * 2.2 + t * 1.5);
    float fall = pow(smoothstep(0.0, 1.0, uv.y), 2.6);
    float alpha = clamp(fall * (0.62 + 0.38 * ridge) * intensity, 0.0, 1.0);
    // A dither of 1.5 steps of 8 bits, so the soft field shows no bands.
    float noise = (lumenHash(floor(position * max(scale, 1.0))) - 0.5) * 1.5 / 255.0;
    half3 lit = clamp(rgb + half(noise), 0.0h, 1.0h);
    return half4(lit * half(alpha), half(alpha)) * color.a;
}

/// Lumen arc glow: the light of the hero arc. It keeps the color of the stroke and adds a soft bright core along
/// the leading part of the stroke, up to `progress` of the width, so the filled part reads as a light source and
/// the rest as its track. It changes no alpha.
[[ stitchable ]] half4 lumenArcGlow(float2 position, half4 color, float2 size, float progress) {
    float x = position.x / max(size.x, 1.0);
    float head = exp(-pow((x - progress) * 9.0, 2.0)) * step(x, progress + 0.02);
    return half4(min(color.rgb + half(0.35 * head) * color.a, color.a), color.a);
}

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

/// Lumen aurora: a slow field of the three mood colors behind the Overview hero. It has two layers. The far layer
/// is wide and slow; it sets the color. Three weights that are 120 degrees apart mix the colors, so each color
/// has the same part of the field and no color covers the others. The near layer is a curtain of fine folds; it
/// adds light only. A tilt moves the near layer more than the far layer, and the top of the curtain more than its
/// foot, so the field has depth. The field has its full strength `fade` points above its bottom edge and falls
/// below that line on a bell curve; a larger `steep` makes the fall shorter. It is strong behind the title and
/// weak behind the hero text, so the text keeps its contrast, and it is clear at the bottom edge. `time` is in
/// seconds; a fixed time gives the still form for Reduce Motion. `tilt` is from
/// -1 to 1 on each axis. A sine field costs a few instructions for each pixel: no loop and no texture read.
[[ stitchable ]] half4 lumenAurora(
    float2 position, half4 color, float2 size, float time, half4 first, half4 second, half4 third,
    float2 tilt, float fade, float steep, float intensity, float scale
) {
    float2 uv = float2(position.x / max(size.x, 1.0), (size.y - position.y) / max(fade, 1.0));
    float t = time * 0.11;
    float2 far = float2(uv.x, uv.y * 0.6) + tilt * 0.03;
    far.x += 0.20 * sin(far.y * 3.1 + t * 1.7) + 0.07 * sin(far.y * 7.3 - t * 1.1);
    far.y += 0.16 * sin(far.x * 2.7 - t * 1.3) + 0.05 * sin(far.x * 6.1 + t * 0.9);
    float hue = far.x * 3.4 + 0.9 * sin((far.x + far.y) * 2.6 - t * 0.8 + 1.7) + t;
    float3 weight = 0.5 + 0.5 * cos(hue - float3(0.0, 2.0944, 4.1888));
    // The squares make each color zone clear; their sum is constant, so the division keeps the brightness.
    weight = weight * weight / 1.125;
    half3 rgb = first.rgb * half(weight.x) + second.rgb * half(weight.y) + third.rgb * half(weight.z);
    float2 near = float2(uv.x * 1.7 + tilt.x * (0.10 + 0.06 * uv.y), uv.y * 0.9 + tilt.y * 0.08);
    near.x += 0.12 * sin(near.y * 4.3 - t * 2.1 + 1.3);
    float broad = 0.5 + 0.5 * sin(far.x * 5.0 + far.y * 2.2 + t * 1.5);
    float fine = 0.5 + 0.5 * sin(near.x * 9.0 + near.y * 3.0 - t * 1.9);
    // The fine folds show in the upper part of the field only, away from the hero text.
    float folds = 0.54 + 0.28 * broad + 0.18 * fine * fine * smoothstep(0.3, 0.9, uv.y);
    float depth = 1.0 - clamp(uv.y, 0.0, 1.0);
    float fall = exp(-steep * depth * sqrt(depth)) * (1.0 - smoothstep(0.85, 1.0, depth));
    float alpha = clamp(fall * folds * intensity, 0.0, 1.0);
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

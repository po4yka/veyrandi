// The shader effects of the Lumen foundation (docs/design/overview-visual-foundation.md). Each effect serves a
// reading purpose; each has a calm fallback in Swift when the shader is off.
#include <SwiftUI/SwiftUI_Metal.h>
#include <metal_stdlib>
using namespace metal;

/// Lumen shimmer: a soft bright band that crosses a loading placeholder from leading to trailing at `phase`
/// (0 to 1). It brightens the fill; it adds no color.
[[ stitchable ]] half4 lumenShimmer(float2 position, half4 color, float2 size, float phase) {
    float x = position.x / max(size.x, 1.0);
    float center = phase * 1.6 - 0.3;
    float band = exp(-pow((x - center) * 5.0, 2.0));
    return half4(min(color.rgb * half(1.0 + 0.55 * band) + half(0.06 * band) * color.a, color.a), color.a);
}


/// Lumen goal film: one wave of a thin film of light, for the goal moment. The wave starts at `origin`, the
/// target point of the goal mark, and its front is a circle with the radius `front`, in points. Inside a band of
/// `width` points at the front, a mark takes the color of the film at the part `strength`. With `edge` at 1 the
/// mark shows only inside the band, so an edge has no color before and after the pass. The thickness of the
/// film grows along `light`, so the color bands lie across the light vector, and they move while the front
/// moves. The film has the three colors of the light (`first`, `second`, `third`): the thickness sets a phase,
/// and three weights that are 120 degrees apart mix the colors, as the aurora mixes them.
[[ stitchable ]] half4 lumenGoalFilm(
    float2 position, half4 color, float2 origin, float front, float width, float2 light,
    half4 first, half4 second, half4 third, float strength, float edge
) {
    float2 offset = position - origin;
    float band = exp(-pow((length(offset) - front) / max(width, 1.0), 2.0)) * clamp(strength, 0.0, 1.0);
    float2 across = float2(-light.y, light.x);
    // From 130 nm to 760 nm on a card of 362 by 132 points, so the thickness is never zero.
    float thickness = 360.0 + 2.2 * dot(offset, light) - 0.35 * front + 26.0 * sin(dot(offset, across) * 0.045);
    float3 weight = 0.5 + 0.5 * cos(6.2831853 * thickness / 210.0 - float3(0.0, 2.0944, 4.1888));
    // The sum of the squares is constant, so the division keeps the brightness.
    weight = weight * weight / 1.125;
    float3 film = float3(first.rgb) * weight.x + float3(second.rgb) * weight.y + float3(third.rgb) * weight.z;
    half alpha = color.a * half(mix(1.0, band, clamp(edge, 0.0, 1.0)));
    half3 base = color.rgb * (alpha / max(color.a, 0.001h));
    return half4(mix(base, half3(film) * alpha, half(band)), alpha);
}

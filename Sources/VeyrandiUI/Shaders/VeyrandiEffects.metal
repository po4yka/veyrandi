// The five native shader effects of Veyrandi (DESIGN.md section 10). No effect adds a color of its own: the
// frost grain and the ink edge are transient alpha masks, the sweep band uses the label color, and the unit
// ring uses the aurora color that the caller passes.
#include <SwiftUI/SwiftUI_Metal.h>
#include <metal_stdlib>
using namespace metal;

/// A stable pseudo-random value from 0 to 1 for a 2D cell.
static float veyrandiHash(float2 cell) {
    return fract(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453);
}

/// A smooth one-dimensional value noise from 0 to 1.
static float veyrandiNoise(float value) {
    float cell = floor(value);
    float blend = smoothstep(0.0, 1.0, value - cell);
    return mix(veyrandiHash(float2(cell, 1.0)), veyrandiHash(float2(cell + 1.0, 1.0)), blend);
}

/// Frost reveal: a blur of up to 6 pt under a monochrome grain mask. At progress 1 the layer is blurred and
/// grainy; at progress 0 it is the plain layer.
[[ stitchable ]] half4 veyrandiFrost(float2 position, SwiftUI::Layer layer, float progress) {
    float radius = 6.0 * clamp(progress, 0.0, 1.0);
    half4 sum = layer.sample(position);
    for (int index = 0; index < 12; index++) {
        float angle = float(index) * 0.5235988;
        float ring = (index % 2 == 0) ? radius : radius * 0.5;
        sum += layer.sample(position + ring * float2(cos(angle), sin(angle)));
    }
    half4 color = sum / 13.0h;
    float grain = veyrandiHash(floor(position * 1.5));
    float keep = 1.0 - 0.55 * clamp(progress, 0.0, 1.0) * grain;
    return color * half(keep);
}

/// Frost grain: the grain of the frost reveal alone, as a black mask that darkens what is under it as much as
/// the frost does. A page with UIKit views cannot go through a layer effect, so it blurs with the system blur
/// under this mask.
[[ stitchable ]] half4 veyrandiGrain(float2 position, half4 color, float progress) {
    float grain = veyrandiHash(floor(position * 1.5));
    return half4(0.0h, 0.0h, 0.0h, half(0.55 * clamp(progress, 0.0, 1.0) * grain));
}

/// Ink bleed: the colored part grows from its left edge with an irregular leading edge. At progress 0 nothing
/// shows; at progress 1 the whole part shows.
[[ stitchable ]] half4 veyrandiInk(float2 position, half4 color, float progress, float2 size) {
    float amount = clamp(progress, 0.0, 1.0);
    float irregular = (veyrandiNoise(position.y * 0.9) - 0.5) * 10.0 * sin(3.14159265 * amount);
    float front = amount * (size.x + 8.0) - 4.0 + irregular;
    return position.x <= front ? color : half4(0.0h);
}

/// Scrub lens: magnifies the content inside a circle around the center by `scale`. Outside the circle the
/// content does not move.
[[ stitchable ]] float2 veyrandiLens(float2 position, float2 center, float radius, float scale) {
    float2 offset = position - center;
    if (length(offset) >= radius) { return position; }
    return center + offset / scale;
}

/// Scan sweep: one hard-edged band across the height at `phase` (0 to 1) in the given color at the given
/// opacity. The band is 18 percent of the height.
[[ stitchable ]] half4 veyrandiSweep(
    float2 position, half4 color, float phase, float2 size, half4 label, float opacity
) {
    float band = size.y * 0.18;
    float top = phase * (size.y + band) - band;
    bool inside = position.y >= top && position.y < top + band;
    return inside ? label * half(opacity) : half4(0.0h);
}

/// Unit ring light: a soft band of `light` at `radius` from `center`, `width` points wide, on a clear layer.
/// The caller passes the color of the aurora mood, so the band adds no color of its own.
[[ stitchable ]] half4 veyrandiRingLight(
    float2 position, half4 color, float2 center, float radius, float width, half4 light
) {
    float bell = exp(-pow((length(position - center) - radius) / max(width, 1.0), 2.0));
    return light * half(bell) * color.a;
}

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

/// Smooth value noise from 0 to 1: four hashed corners of a cell, joined with a quintic curve.
static float lumenNoise(float2 point) {
    float2 cell = floor(point);
    float2 f = fract(point);
    float2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(mix(lumenHash(cell), lumenHash(cell + float2(1.0, 0.0)), u.x),
               mix(lumenHash(cell + float2(0.0, 1.0)), lumenHash(cell + float2(1.0, 1.0)), u.x), u.y);
}

/// Interleaved gradient noise from 0 to 1 for a pixel: its error is spread more evenly than a plain hash.
static float lumenGrain(float2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, float2(0.06711056, 0.00583715))));
}

/// Lumen aurora: soft curtains of the three mood colors, fixed to the screen behind a root page, on a weak tint
/// of the same colors. Noise makes the field, and `seed` moves the noise, so each launch has its own pattern.
/// A screen shows two or three curtains. They are about 2.5 times longer down the page than across it, and
/// they lean.
///
/// The layers of noise are turned against each other and go in different directions, so the curtains change
/// their form and the field has no common drift. A second noise bends the field. The bend is small: the field
/// cannot fold, and a fold shows as a sharp line. Three weights that are 120 degrees apart mix the colors, so no
/// color covers the others.
///
/// The alpha of each color is the strongest field that keeps the contrast of the text on that color, so the mix
/// is never stronger than its colors permit. A curtain has the part `crown` of that strength from the top of
/// the screen to `top` points (the bars). Below that line it falls to the part `base`, which it reaches at
/// `reach` points. The weak tint between the curtains falls in the same way, from 70 % to 25 % of a curtain. `time` is in seconds; a fixed time gives the still form for Reduce Motion. `scale` is the number of
/// pixels in a point. Five noise reads for each pixel; no texture read.
[[ stitchable ]] half4 lumenAurora(
    float2 position, half4 color, float time, half4 first, half4 second, half4 third, float2 seed,
    float top, float reach, float crown, float base, float scale
) {
    // One unit is 267 points across the page and 667 points down it. The second term makes the lean.
    float2 uv = position / 400.0;
    float2 p = float2(1.5 * uv.x + 0.375 * uv.y, uv.y * 0.6) + seed;
    float2 bend = float2(lumenNoise(p * 0.8 + time * float2(0.154, -0.095)),
                         lumenNoise(p * 0.8 + float2(37.2, 0.0) + time * float2(-0.127, 0.138))) - 0.5;
    // The slope of the noise is 1.875 at most, so 0.5 * 0.8 * 1.875 is less than 1 and the field does not fold.
    float2 q = p + 0.5 * bend;
    // Each layer has its own turn and its own direction, at about 40 points each second: a slower field
    // looks still.
    float wide = lumenNoise(float2(1.2 * q.x - 0.9 * q.y, 0.9 * q.x + 1.2 * q.y) + time * float2(0.245, 0.088));
    float fine = lumenNoise(float2(1.38 * q.x + 1.84 * q.y, -1.84 * q.x + 1.38 * q.y)
                            + float2(0.0, 53.0) + time * float2(-0.208, 0.189));
    float depth = max(position.y - top, 0.0) / max(reach, 1.0);
    float fall = 1.0 - smoothstep(0.0, 1.0, depth);
    // A quarter of the strength is at each place, so no launch shows an empty page. Under the bars the
    // weakest place has 70 %: the noise there cannot be weaker than the field below, so the top is always
    // the strongest part.
    float least = 0.25 + 0.45 * fall;
    float light = least + (1.0 - least) * smoothstep(0.3, 0.75, 0.65 * wide + 0.35 * fine);
    float hue = 9.4248 * lumenNoise(float2(0.5 * q.x + 0.3 * q.y, -0.3 * q.x + 0.5 * q.y)
                                    + float2(11.7, 0.0) + time * float2(-0.08, 0.064));
    float3 weight = 0.5 + 0.5 * cos(hue - float3(0.0, 2.0944, 4.1888));
    // The squares make each color zone clear; their sum is constant, so the division keeps the brightness.
    weight = weight * weight / 1.125;
    half4 mixed = first * half(weight.x) + second * half(weight.y) + third * half(weight.z);
    half4 lit = mixed * half(clamp((base + (crown - base) * fall) * light, 0.0, 1.0));
    // A dither of one step of 8 bits with a triangular spread, as the last step, so the weak field shows no
    // bands. It fades out with the field, so a page with no field gets no grain.
    float2 pixel = floor(position * max(scale, 1.0));
    float grain = (lumenGrain(pixel) + lumenGrain(pixel + float2(47.0, 17.0)) - 1.0) / 255.0;
    lit.rgb = clamp(lit.rgb + half(grain * min(float(lit.a) * 50.0, 1.0)), 0.0h, 1.0h);
    return lit * color.a;
}

/// Lumen film: one pass of a thin film of light across a mark, for a rare moment. `phase` goes from 0 to 1 and
/// moves a band along the diagonal of `size`. Inside the band the mark takes the color of a film whose
/// thickness changes with the place. With `edge` at 1 the mark shows only inside the band, so an edge has no
/// color before and after the pass. The color is two-beam interference at three wavelengths with a refractive
/// index of 1.33; it is not the full Airy sum.
[[ stitchable ]] half4 lumenFilm(
    float2 position, half4 color, float2 size, float phase, float strength, float edge
) {
    float along = (position.x + position.y) / max(size.x + size.y, 1.0);
    float center = phase * 1.5 - 0.25;
    float band = exp(-pow((along - center) * 4.5, 2.0));
    float thickness = 260.0 + 520.0 * along + 60.0 * sin(position.y * 0.05);
    float3 wave = float3(650.0, 532.0, 465.0);
    float3 film = 0.5 + 0.5 * cos(12.566371 * 1.33 * thickness / wave);
    film = film / max(max(film.r, max(film.g, film.b)), 0.2);
    half alpha = color.a * half(mix(1.0, band, clamp(edge, 0.0, 1.0)));
    half3 base = color.rgb * (alpha / max(color.a, 0.001h));
    half3 lit = half3(film) * alpha;
    return half4(mix(base, lit, half(clamp(strength * band, 0.0, 1.0))), alpha);
}

/// Lumen goal film: one wave of a thin film of light, for the goal moment. The wave starts at `origin`, the
/// point where the ring closes, and its front is a circle with the radius `front`, in points. Inside a band of
/// `width` points at the front, a mark takes the color of the film at the part `strength`. With `edge` at 1 the
/// mark shows only inside the band, so an edge has no color before and after the pass. The thickness of the
/// film grows along `light`, so the color bands lie across the light vector, and they move while the front
/// moves. With `field` at 0 the color is two-beam interference at three wavelengths, normalized to full
/// brightness, as in `lumenFilm`. With `field` at 1 the film has only the three colors of the light (`first`,
/// `second`, `third`): the thickness sets a phase, and three weights that are 120 degrees apart mix the
/// colors, as the aurora mixes them.
[[ stitchable ]] half4 lumenGoalFilm(
    float2 position, half4 color, float2 origin, float front, float width, float2 light,
    half4 first, half4 second, half4 third, float field, float strength, float edge
) {
    float2 offset = position - origin;
    float band = exp(-pow((length(offset) - front) / max(width, 1.0), 2.0)) * clamp(strength, 0.0, 1.0);
    float2 across = float2(-light.y, light.x);
    // From 130 nm to 760 nm on a card of 362 by 132 points, so the thickness is never zero.
    float thickness = 360.0 + 2.2 * dot(offset, light) - 0.35 * front + 26.0 * sin(dot(offset, across) * 0.045);
    float3 wave = float3(650.0, 532.0, 465.0);
    float3 beam = 0.5 + 0.5 * cos(12.566371 * 1.33 * thickness / wave);
    float3 spectral = beam / max(max(beam.r, max(beam.g, beam.b)), 0.2);
    float3 weight = 0.5 + 0.5 * cos(6.2831853 * thickness / 210.0 - float3(0.0, 2.0944, 4.1888));
    // The sum of the squares is constant, so the division keeps the brightness.
    weight = weight * weight / 1.125;
    float3 mixed = float3(first.rgb) * weight.x + float3(second.rgb) * weight.y + float3(third.rgb) * weight.z;
    float3 film = mix(spectral, mixed, clamp(field, 0.0, 1.0));
    half alpha = color.a * half(mix(1.0, band, clamp(edge, 0.0, 1.0)));
    half3 base = color.rgb * (alpha / max(color.a, 0.001h));
    return half4(mix(base, half3(film) * alpha, half(band)), alpha);
}

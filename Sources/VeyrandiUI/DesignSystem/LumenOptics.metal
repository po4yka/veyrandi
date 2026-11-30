// The light optics (docs/design/overview-visual-foundation.md, "Light optics"). The Overview root of an iPhone and
// the DEBUG gallery use these shaders. One light function serves the page and each card: a card computes the
// light again at the refracted point, because a shader cannot read the content behind its view.
#include <SwiftUI/SwiftUI_Metal.h>
#include <metal_stdlib>
using namespace metal;

/// PCG hash: the same integers give the same value on each GPU and in a CPU copy.
static uint opticsPCG(uint n) {
    uint state = n * 747796405u + 2891336453u;
    uint word = ((state >> ((state >> 28u) + 4u)) ^ state) * 277803737u;
    return (word >> 22u) ^ word;
}

/// A stable value from 0 to 1 for an integer cell.
static float opticsHash(int2 cell, uint seed) {
    uint h = opticsPCG(uint(cell.x) + opticsPCG(uint(cell.y) + opticsPCG(seed)));
    return float(h >> 8u) * (1.0 / 16777216.0);
}

/// Smooth value noise from 0 to 1 with a quintic curve.
static float opticsNoise(float2 point, uint seed) {
    float2 cell = floor(point);
    float2 f = point - cell;
    float2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    int2 c = int2(cell);
    return mix(mix(opticsHash(c, seed), opticsHash(c + int2(1, 0), seed), u.x),
               mix(opticsHash(c + int2(0, 1), seed), opticsHash(c + int2(1, 1), seed), u.x), u.y);
}

/// The values that make one light. `clock` is time in seconds, the two seeds, and the pixels in a point.
/// `shape` is the top line in points, the reach in points, the softness of the lower edge, and the decay
/// above it. `form` is the strength of the light, the part of the rays in it (1 gives clear rays, 0 gives a
/// curtain with folds only), and the glow. `sky` is the part of the soft glow of the sky in the light, the level
/// of the hem of the first band in parts of the reach, the contrast of the rays, and the part of each band that
/// has no bright and dim areas along it. The colors are premultiplied with the strongest alpha that the text contrast permits. `shift` moves
/// the whole light by some points when the device tilts. The speed of a scroll does not move the light: a lean
/// of the folds with that speed moved them to a side that changed with the direction of the scroll.
struct OpticsLight {
    float4 clock;
    float4 shape;
    float3 form;
    float4 sky;
    float4 first;
    float4 second;
    float4 third;
    float2 shift;
    float2 grid;
};

/// The profile of the light along the page width. The hem of a band, the scale of its color, its bright and dim
/// areas, and the tone of the glow depend only on the place along the width and on time, and not on the height.
/// Swift calculates them one time for a frame (`LumenOpticsProfile`), and each pixel reads them here. Before,
/// each pixel calculated them again, with four noises for each band; a frame of the Overview root then took
/// about 49 ms on the GPU of a hot device, and the old light took 3 ms. A row has seven values: the bend of the
/// hem, the slow noise, and the areas for each of the two bands, then the tone. `grid` is the place of the
/// first row and the step between rows, in points.
static float3 opticsBand(float x, int band, OpticsLight light, device const float *profile, int count) {
    int rows = count / 7;
    if (rows < 2) { return float3(0.5, 0.5, 1.0); }
    float place = clamp((x - light.grid.x) / light.grid.y, 0.0, float(rows - 1) - 0.001);
    int row = int(place);
    int at = row * 7 + band * 3;
    return mix(float3(profile[at], profile[at + 1], profile[at + 2]),
               float3(profile[at + 7], profile[at + 8], profile[at + 9]), place - float(row));
}

static float opticsTone(float x, OpticsLight light, device const float *profile, int count) {
    int rows = count / 7;
    if (rows < 2) { return 0.5; }
    float place = clamp((x - light.grid.x) / light.grid.y, 0.0, float(rows - 1) - 0.001);
    int row = int(place);
    return mix(profile[row * 7 + 6], profile[row * 7 + 13], place - float(row));
}

/// The shift of the light for a tilt. `motion` is the tilt (two values, in parts of gravity), the largest
/// shift in points, and the strength of the reflection on a card.
static float2 opticsShift(float4 motion) {
    return clamp(motion.xy * 40.0, -motion.z, motion.z);
}

/// One band of the aurora: its strength at a point, the height of the point above the hem in parts of the
/// reach, and its crest. The crest is the band before a strength above 1 fills it: it is bright only above the
/// lower edge, where an aurora is brightest. A slow noise along the page width scales that height, so the color of the light changes along the
/// band. The hem is a slow bent line across the sky: the band has a clear lower edge, is brightest above it, and
/// fades to the top, so it reads as a ribbon and not as single streaks. The rays are a fine texture in the band:
/// many, soft, and of a small contrast. They change slowly with the height, and each has its own length. Time
/// moves them along the band; it does not make a ray appear in its place. `detail` from 0 to 1 removes the rays:
/// 0 gives the light as frosted glass shows it.
///
/// An earlier form made each ray the density of a folded sheet: a few bright soft streaks on a dim body. The
/// owner saw them as defects of the display.
static float3 opticsCurtain(
    float2 point, OpticsLight light, float depth, float detail, device const float *profile, int count
) {
    uint seed = uint(light.clock.y * 1000.0) * 13u + uint(depth * 71.0) + 1u;
    float t = light.clock.x;
    float3 along = opticsBand(point.x, int(depth), light, profile, count);
    float warp = along.x;
    float q = along.y;
    float reach = max(light.shape.y, 1.0);
    float hem = light.shape.x + reach * (light.sky.y + 0.16 * depth + 0.42 * (warp - 0.5));
    float h = (hem - point.y) / reach;
    // Frost that removes the rays needs no texture: the light then has its mean. This is most of a card. The
    // rays come in over a range of the detail, so the light has no step where they start.
    float grain = 0.5;
    float textured = smoothstep(0.02, 0.1, detail);
    if (textured > 0.0) {
        float ray = point.x / 30.0 + warp * 4.0 + h * 0.7 + t * 0.03;
        float bend = h * 1.6 + t * 0.012;
        grain = 0.6 * opticsNoise(float2(ray, bend), seed + 23u)
              + 0.4 * opticsNoise(float2(ray * 2.6, bend * 1.7 + 3.1), seed + 29u);
        grain = mix(0.5, grain, textured);
    }
    float body = smoothstep(0.0, max(light.shape.z, 0.001), h)
               * exp(-max(h, 0.0) * light.shape.w * (0.6 + 0.8 * grain));
    float crest = body;
    // A strength above 1 fills the body of the band to its limit. The rays are applied after it, so they keep
    // their texture at each strength.
    if (light.form.x > 1.0) { body = 1.0 - exp(-light.form.x * body); }
    // The mean of the rays is 0.55, so the light with no rays has the same amount.
    float rays = clamp(0.55 + 2.0 * light.sky.z * (grain - 0.5), 0.0, 1.0);
    float folds = light.sky.w + (1.0 - light.sky.w) * along.z;
    return float3(body * mix(0.55, rays, light.form.y) * folds, h * (0.4 + 1.2 * q), crest * folds);
}

/// The light at a point of the screen, as a premultiplied tint: two bands and the glow of the sky. The glow is a
/// wide soft field in the colors of the mood from the top of the screen, so the bands stand in a lit sky and not
/// on an empty page. The color of a band depends on the height above its hem only, so time moves the luminance
/// and not the hue. The weights sum to 1, so the tint is never stronger than its colors permit. `amount` gets
/// the larger crest of the two bands with no color, from 0 to 1.
static float4 opticsLightAmount(
    float2 point, OpticsLight light, float detail, device const float *profile, int count, thread float &amount
) {
    point += light.shift;
    float4 sum = float4(0.0);
    amount = 0.0;
    // The lowest hem is at 1.15 of the reach, so a point below that line has no light and needs no noise.
    if (point.y >= light.shape.x + 1.2 * light.shape.y) { return sum; }
    float room = 1.0 - clamp(light.sky.x, 0.0, 0.6);
    float bands = 0.0;
    for (int index = 0; index < 2; index++) {
        float depth = float(index);
        float3 curtain = opticsCurtain(point, light, depth, detail, profile, count);
        float high = clamp(curtain.y * 1.2, 0.0, 1.0);
        float fringe = 0.6 * (1.0 - smoothstep(0.0, 0.14, curtain.y)) * smoothstep(-0.02, 0.0, curtain.y);
        float4 color = mix(mix(light.first, light.second, high), light.third, fringe);
        float weight = 0.62 - 0.24 * depth;
        sum += color * (curtain.x * weight * room);
        bands += curtain.x * weight;
        amount = max(amount, curtain.z * (1.0 - 0.2 * depth));
    }
    float end = light.shape.x + light.shape.y * (light.sky.y + 0.45);
    float mist = (1.0 - room) * (1.0 - smoothstep(0.0, 1.0, point.y / max(end, 1.0)));
    float tone = opticsTone(point.x, light, profile, count);
    sum += mix(light.second, light.first, tone) * mist;
    // A glow above 1 makes the light stronger. The weights give the part of the permitted alpha that the light
    // has at this point; the glow moves that part to 1 with a soft limit, so the alpha stays under the alpha
    // that the colors of this point permit.
    float part = bands * room + mist;
    if (light.form.z > 1.0 && part > 0.0001) { sum *= (1.0 - exp(-light.form.z * part)) / part; }
    return sum * clamp(light.form.x, 0.0, 1.0);
}

static float4 opticsLight(
    float2 point, OpticsLight light, float detail, device const float *profile, int count
) {
    float amount;
    return opticsLightAmount(point, light, detail, profile, count, amount);
}

/// A ring that goes out from a touch and fades. `touch` is the point of the screen, the seconds since the touch,
/// and its strength. The ring is 40 points wide at the start; it grows by 520 points each second.
static float opticsRing(float2 point, float4 touch) {
    if (touch.w <= 0.0) { return 0.0; }
    float width = 26.0 + 60.0 * touch.z;
    float away = (distance(point, touch.xy) - (40.0 + 520.0 * touch.z)) / width;
    return touch.w * exp(-away * away) * exp(-touch.z / 0.6);
}

/// Interleaved gradient noise from 0 to 1 for a pixel.
static float opticsGrain(float2 pixel) {
    return fract(52.9829189 * fract(dot(pixel, float2(0.06711056, 0.00583715))));
}

/// A dither of one step of 8 bits with a triangular spread.
static float opticsDither(float2 position, float scale) {
    float2 pixel = floor(position * max(scale, 1.0));
    return (opticsGrain(pixel) + opticsGrain(pixel + float2(47.0, 17.0)) - 1.0) / 255.0;
}

/// The light behind a page, as a tint above the page color. The view covers the screen, so `position` is a
/// point of the screen. The ring of a touch makes the light stronger for a part of a second; its alpha stays
/// under the largest alpha of the three colors.
[[ stitchable ]] half4 lumenOpticsPage(
    float2 position, half4 color, float4 clock, float4 shape, float3 form, float4 sky,
    float4 first, float4 second, float4 third, device const float *profile, int count, float2 grid,
    float4 motion, float4 touch, float zoom
) {
    // The view is `zoom` times smaller than the screen, and the result is drawn larger: the light has no fine
    // detail, and a scroll needs each frame in time.
    position *= zoom;
    OpticsLight light = { clock, shape, form, sky, first, second, third, opticsShift(motion), grid };
    float4 tint = opticsLight(position, light, 1.0, profile, count);
    float most = max(first.a, max(second.a, third.a));
    tint *= min(1.0 + 1.5 * opticsRing(position, touch), max(most / max(tint.a, 0.001), 1.0));
    tint.rgb = clamp(tint.rgb + opticsDither(position, clock.w / zoom) * min(tint.a * 50.0, 1.0), 0.0, 1.0);
    return half4(tint) * color.a;
}

/// The cores of the rays, for a display with more range: white with the bright part of the two curtains as its
/// alpha. A view with a color that is brighter than white takes it as its mask above the page light, so the
/// light keeps its color and its cores are brighter than white.
[[ stitchable ]] half4 lumenOpticsCore(
    float2 position, half4 color, float4 clock, float4 shape, float3 form, float4 sky,
    float4 first, float4 second, float4 third, device const float *profile, int count, float2 grid,
    float4 motion, float4 touch, float zoom
) {
    position *= zoom;
    OpticsLight light = { clock, shape, form, sky, first, second, third, opticsShift(motion), grid };
    float amount;
    opticsLightAmount(position, light, 1.0, profile, count, amount);
    // Only the part of a band just above its lower edge is brighter than white, as in an aurora.
    float core = smoothstep(0.5, 0.78, amount) * (1.0 + 1.5 * opticsRing(position, touch));
    return half4(half(clamp(core, 0.0, 1.0))) * color.a;
}

/// Optical veil: an opaque card that shows the page light through a slab of frosted glass.
///
/// `frame` is the origin and the size of the card on the screen. `glass` is the corner radius, the width of the
/// bevel, the thickness of the slab (all in points), and the index of refraction. `look` is the share of the
/// card color in the middle, the gain of the light at the edge, the detail of the light in the middle, and the
/// largest alpha of a tint under text. `rim` is the weight of the sheen, the part of the top line that does
/// not depend on the light, the strength of the rim, and the alpha of the hairline. `guide` is the gain of the
/// light that enters the top edge, the length in points over which it fades in the slab, the part of white
/// in that light, and the share of the card color at the edge as a part of its share in the middle. `motion` is the tilt; `touch` is the last touch.
///
/// The light reaches a card in four ways.
/// 1. Through the slab. The bevel is a quarter circle. Its normal bends a ray that goes down into the slab
///    (Snell), and the ray arrives at another point of the page. The middle
///    is flat: it shows the light with no rays and no shift. This needs the light behind the card.
/// 2. Into the top edge. The curtain is a lamp above the page. Its light enters the top edge, travels in the
///    slab, and the frost shows it: a tint that is strongest under the top edge and fades with the depth. The
///    frost removes the rays in a short distance. A card that is nearer to the curtain gets more light. On a
///    light page a color can only make a white card darker, so there the tint has a part of white: the card
///    stays as light as its page and takes the hue of the light.
/// 3. On the rim. The top line of the card is bright where the curtain above it is bright, and the sheen leans
///    to the side of a tilt. The ring of a touch makes the light in the slab and each edge brighter when it
///    passes; the soft limit holds in the text area.
/// 4. On the front. The front of the slab is polished. A tilt of the device makes one wide band of the color of
///    the curtain move across the card; with no tilt the card has no reflection.
///
/// In the area with text, the light behind the card, the tint in the slab, and the reflection together stay
/// under `look.w`, which Swift calculates from the text colors. The limit is soft, so the fade with the depth
/// stays visible under it. The bevel has no text; its limit is twice as large. A touch bends the light under
/// the finger for a part of a second.
///
/// The prototype had a different index for each color channel. The channels moved apart by 1.8 points at most,
/// but the light has no detail of that size, so no capture showed a color fringe. One ray is enough. It also had
/// a pool of light under the card; in dark appearance it was 1 to 3 levels and no capture showed it.
///
/// A card in two views (the inside at one half of the size, and the bevel band at the full size) made a scroll
/// worse: 118 hitches in 12 seconds against 19, because each card then has one more pass off the screen.
[[ stitchable ]] half4 lumenOpticsPane(
    float2 position, half4 color, float4 frame, float4 clock, float4 shape, float3 form, float4 sky,
    float4 first, float4 second, float4 third, device const float *profile, int count, float2 grid,
    float4 page, float4 card, float4 glass, float4 look, float4 rim, float4 guide, float4 motion, float4 touch
) {
    OpticsLight light = { clock, shape, form, sky, first, second, third, opticsShift(motion), grid };
    float2 halfSize = frame.zw * 0.5;
    float2 p = position - halfSize;
    float radius = min(glass.x, min(halfSize.x, halfSize.y));
    float2 q = abs(p) - (halfSize - radius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float cover = clamp(0.5 - d * max(clock.w, 1.0), 0.0, 1.0);
    if (cover <= 0.0) { return half4(0.0h); }
    // A small card gets a narrower bevel, so the middle stays flat and the two sides do not meet.
    float bevel = max(min(glass.y, min(radius, 0.5 * min(halfSize.x, halfSize.y))), 1.0);
    float t = clamp(-d / bevel, 0.0, 1.0);
    float2 world = frame.xy + position;

    // A touch is a lens for a part of a second: each read of the light moves to the point of the touch.
    float2 away = world - touch.xy;
    float bulge = touch.w * exp(-touch.z / 0.35) * exp(-dot(away, away) / 4900.0);
    float2 lensed = world - away * (0.25 * bulge);

    // The light that enters the top edge above this pixel, and the part of it that this card gets.
    float source = shape.x + (sky.y - 0.12) * shape.y;
    float depth = max(position.y, 0.0);
    float4 entry = opticsLight(float2(lensed.x, source), light, exp(-depth / 25.0), profile, count);
    float near = 1.0 / (1.0 + max(frame.y - source, 0.0) / 300.0);
    float taken = near * smoothstep(-120.0, 40.0, frame.y - source);

    float2 side = float2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
    float2 outward = (q.x > 0.0 && q.y > 0.0) ? normalize(q) * side
                   : (q.x > q.y ? float2(side.x, 0.0) : float2(0.0, side.y));
    // The slope of a quarter circle has no limit at the edge; 0.3 holds the normal at 73 degrees.
    float slope = (1.0 - t) / max(sqrt(t * (2.0 - t)), 0.3);
    float3 normal = normalize(float3(outward * slope, 1.0));

    // Way 1: the light behind the card.
    float2 shift = float2(0.0);
    if (t < 1.0) {
        float3 ray = refract(float3(0.0, 0.0, -1.0), normal, 1.0 / glass.w);
        shift = ray.xy / max(-ray.z, 0.25) * glass.z;
    }
    float4 through = opticsLight(
        lensed + shift, light, mix(1.0, look.z, smoothstep(0.5, 1.0, t)), profile, count);
    through *= min(1.0 + look.y * pow(1.0 - t, 1.5), 1.0 / max(through.a, 0.001));
    float3 back = page.rgb * (1.0 - through.a) + through.rgb;
    float share = look.x * (guide.w + (1.0 - guide.w) * t);
    float3 body = mix(back, card.rgb, share);

    // Way 2: the light in the slab.
    float ring = opticsRing(world, touch);
    float want = guide.x * taken * exp(-depth / max(guide.y, 1.0)) * (1.0 + 2.0 * ring);
    float4 inside = entry * min(want, 1.0 / max(entry.a, 0.001));

    // Way 4: the reflection on the front, one wide band that a tilt moves from corner to corner.
    float4 gloss = float4(0.0);
    float lean = clamp(length(motion.xy) * 4.0, 0.0, 1.0);
    if (motion.w > 0.0 && lean > 0.0) {
        float across = (position.x + position.y) / max(frame.z + frame.w, 1.0);
        float band = (across - 0.5 - 1.2 * (motion.x - motion.y)) / 0.18;
        float4 seen = opticsLight(float2(lensed.x + motion.x * 900.0, source), light, 0.0, profile, count);
        gloss = seen * min(motion.w * lean * exp(-band * band), 1.0 / max(seen.a, 0.001));
    }
    // The ring of a touch is a band of the same light on the front. The band and the ring keep the color of
    // the light, so a white card shows them as a tint.
    gloss += entry * min(1.5 * ring, 1.0 / max(entry.a, 0.001));

    inside.rgb = mix(inside.rgb, float3(inside.a), guide.z);

    // The soft limit: the light behind the card takes its part first, and the veil lets a part of it through.
    float room = mix(2.0 * look.w, max(look.w - through.a * (1.0 - share), 0.0), smoothstep(0.0, 1.0, t));
    float sum = inside.a + gloss.a;
    float fit = sum > 0.0001 ? room * (1.0 - exp(-sum / max(room, 0.0001))) / sum : 1.0;
    inside *= fit;
    gloss *= fit;
    body = body * (1.0 - inside.a) + inside.rgb;
    body = body * (1.0 - gloss.a) + gloss.rgb;

    float edge = 1.0 - smoothstep(0.0, 1.5, -d);
    // A hairline of the label color at each edge, so the form of the card does not depend on the light.
    float3 ink = float3(page.r > 0.5 ? 0.0 : 1.0);
    body = mix(body, ink, rim.w * edge);

    // Way 3: the rim.
    if (t < 1.0) {
        float2 lamp = normalize(float2(1.5 * motion.x, -1.0));
        float facing = clamp(dot(outward, lamp), 0.0, 1.0);
        float lit = clamp(entry.a * 5.0, 0.0, 1.0);
        float3 mirror = mix(float3(1.0), entry.rgb / max(entry.a, 0.001), clamp(entry.a * 4.0, 0.0, 0.6) * taken);
        float line = edge * (pow(facing, 1.5) * (rim.y + (1.0 - rim.y) * lit) + ring);
        float3 halfway = normalize(float3(lamp * 1.2, 1.0));
        float glint = pow(clamp(dot(normal, halfway), 0.0, 1.0), 10.0) * (0.4 + 0.6 * lit);
        body = mix(body, mirror, clamp(rim.z * (line + rim.x * glint), 0.0, 1.0));
    }

    body = clamp(body + opticsDither(position, clock.w), 0.0, 1.0);
    return half4(half3(body) * half(cover), half(cover)) * color.a;
}

/// The part of a card that is brighter than white on a display with more range: the top line where the curtain
/// above it is bright, and a glow under that line. It returns white with that part as its alpha. A view with a
/// color that is brighter than white takes it as its mask, so the light on a light page adds brightness and does
/// not make the page darker. The view is only the top strip of the card, and `frame` has a large height, so the
/// shape has no bottom edge. The band of a tilt and the ring of a touch were in this mask over the whole card;
/// a scroll then lost up to 15 of 60 frames in a second, and the device got hot.
[[ stitchable ]] half4 lumenOpticsShine(
    float2 position, half4 color, float4 frame, float4 clock, float4 shape, float3 form, float4 sky,
    float4 first, float4 second, float4 third, device const float *profile, int count, float2 grid,
    float4 glass, float4 rim, float4 motion, float4 touch
) {
    OpticsLight light = { clock, shape, form, sky, first, second, third, opticsShift(motion), grid };
    float2 halfSize = frame.zw * 0.5;
    float2 p = position - halfSize;
    float radius = min(glass.x, min(halfSize.x, halfSize.y));
    float2 q = abs(p) - (halfSize - radius);
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
    float cover = clamp(0.5 - d * max(clock.w, 1.0), 0.0, 1.0);
    if (cover <= 0.0) { return half4(0.0h); }
    float2 world = frame.xy + position;
    float2 side = float2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);
    float2 outward = (q.x > 0.0 && q.y > 0.0) ? normalize(q) * side
                   : (q.x > q.y ? float2(side.x, 0.0) : float2(0.0, side.y));

    float source = shape.x + (sky.y - 0.12) * shape.y;
    float depth = max(position.y, 0.0);
    float4 entry = opticsLight(float2(world.x, source), light, exp(-depth / 25.0), profile, count);
    float near = 1.0 / (1.0 + max(frame.y - source, 0.0) / 300.0);
    float lit = clamp(entry.a * 5.0, 0.0, 1.0) * near;

    float edge = 1.0 - smoothstep(0.0, 1.5, -d);
    float2 lamp = normalize(float2(1.5 * motion.x, -1.0));
    float line = edge * pow(clamp(dot(outward, lamp), 0.0, 1.0), 1.5) * lit;
    // `rim.w` is the height of the strip; the glow ends above its lower edge.
    float glow = 0.5 * lit * exp(-depth / 40.0) * (1.0 - smoothstep(0.5 * rim.w, rim.w, depth));
    return half4(half(clamp(rim.z * line + glow, 0.0, 1.0) * cover)) * color.a;
}

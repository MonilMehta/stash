#include <metal_stdlib>
using namespace metal;

// Inverse warp. Work in a unit square with the slot below the paper, then
// undo the axis swap and reflection for horizontal and upward travel.
[[ stitchable ]] float2 tuckAway(float2 position, float4 bounds, float progress, float2 anchor) {
    float2 size = max(bounds.zw, float2(0.001f));
    float2 uv = (position - bounds.xy) / size;
    bool sideways = abs(anchor.x - 0.5f) > abs(anchor.y - 0.5f);
    float2 slot = saturate(sideways ? anchor.yx : anchor);
    float2 point = sideways ? uv.yx : uv;
    bool reverse = slot.y < 0.5f;
    if (reverse) {
        slot.y = 1.0f - slot.y;
        point.y = 1.0f - point.y;
    }

    // The edge closest to the slot leads. The trailing edge lags, then
    // catches up. Both reach the anchor together at the end of the pull.
    float lag = 0.45f * progress * (1.0f - progress);
    float front = mix(1.0f, slot.y, progress + lag);
    float back = slot.y * (progress - lag);
    float distance = front - point.y;
    float t = distance / max(front - back, 0.0001f);

    // Pack the paper near its leading edge while keeping the back legible.
    // The inverse is monotone, so the texture never folds over itself.
    float strip = t * (1.0f + progress) / (1.0f + progress * saturate(t));
    float neck = 1.0f - progress;
    neck *= neck;
    float width = mix(neck * neck, 1.0f, smoothstep(0.0f, 0.88f, distance));
    float2 sample = float2(slot.x + (point.x - slot.x) / max(width, 0.0001f),
                           reverse ? strip : 1.0f - strip);

    // Out-of-paper pixels sample transparent space within maxSampleOffset.
    float2 source = sideways ? sample.yx : sample;
    return position + size * clamp(source - uv, -1.0f, 1.0f);
}

#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// GPU-accelerated liquid antique-gold CTA sweep shader.
/// Renders a refined diagonal specular ribbon over a dark/gold button surface with near-zero CPU cost.
[[ stitchable ]] half4 veritasLiquidGoldCTA(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float intensity
) {
    if (currentColor.a <= 0.001h) {
        return currentColor;
    }

    float2 uv = position / max(size, float2(1.0, 1.0));

    // Smooth diagonal ribbon moving gently left-to-right every ~3.4 seconds
    float cycle = fract(time * 0.28);
    float sweepCenter = mix(-0.45, 1.45, cycle);
    float diagonal = uv.x + uv.y * 0.32;
    float dist = abs(diagonal - sweepCenter);
    float ribbon = exp(-pow(dist * 7.2, 2.0));

    // Subtle secondary warm harmonic shimmer along the top bevel
    float topBevel = exp(-pow(uv.y * 5.2, 2.0)) * (0.14 + 0.08 * sin(time * 1.9 + uv.x * 4.5));

    // Warm antique champagne-gold specular tint
    half3 warmSpecular = half3(1.0h, 0.94h, 0.78h);
    half boost = half((ribbon * 0.34 + topBevel) * intensity);

    half3 outRGB = clamp(currentColor.rgb + warmSpecular * boost, 0.0h, 1.0h);
    return half4(outRGB, currentColor.a);
}

/// GPU-accelerated subtle cathedral gold aura wave for hero headers and study spotlight cards.
[[ stitchable ]] half4 veritasCathedralAura(
    float2 position,
    half4 currentColor,
    float2 size,
    float time,
    float intensity
) {
    if (currentColor.a <= 0.001h) {
        return currentColor;
    }

    float2 uv = position / max(size, float2(1.0, 1.0));
    float2 center = float2(0.5 + 0.14 * sin(time * 0.45), 0.36 + 0.06 * cos(time * 0.35));
    float d = length((uv - center) * float2(1.0, size.y / max(size.x, 1.0)));

    float aura = exp(-d * 3.1) * (0.18 + 0.07 * sin(time * 1.4 - d * 5.0));
    half3 goldTint = half3(0.95h, 0.80h, 0.48h);
    half3 blended = clamp(currentColor.rgb + goldTint * half(aura * intensity), 0.0h, 1.0h);

    return half4(blended, currentColor.a);
}

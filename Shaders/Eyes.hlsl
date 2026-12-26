#ifndef EYES_INCLUDED
#define EYES_INCLUDED

float2 ParallaxOffset_K(float height, float parallaxScale, float3 view)
{
    float2 offset = height * view.xy;
    return parallaxScale * offset;
}

// Physically based Snell's law refraction direction into cornea (eta = n_air / n_cornea ~= 1.0 / 1.376)
float3 GetEyeRefractDir(float eta, float3 normal, float3 view)
{
    float NoV = saturate(dot(normal, view));
    float sin2T = eta * eta * (1.0 - NoV * NoV);
    float cosT = sqrt(max(1.0 - sin2T, 1e-4));
    float3 refractDirWS = -eta * view + (eta * NoV - cosT) * normal;
    return normalize(refractDirWS);
}

float CircleSDF(float2 uv, float2 center, float radius)
{
    return saturate(length(uv - center) - radius);
}

float2 ParallaxOffset_PhysicallyBased(float3 frontNormalWS, float3 normalWS, float3 viewWS, float height, float3x3 m_worldToTangent, float corneaIOR)
{
    float eta = 1.0 / max(corneaIOR, 1.01);
    float3 refractDirWS = GetEyeRefractDir(eta, normalWS, viewWS);
    float cosAlpha = max(dot(frontNormalWS, -refractDirWS), 0.25);
    float dist = height / cosAlpha;
    float3 offsetWS = dist * refractDirWS;
    float2 offsetTS = mul(m_worldToTangent, offsetWS).xy;
    return clamp(offsetTS, -0.045, 0.045);
}

// Legacy overload kept for compatibility with K_ShadingSurface.hlsl
float2 ParallaxOffset_PhysicallyBased(float3 frontNormalWS, float3 normalWS, float3 viewWS, float height, float3x3 m_worldToTangent)
{
    return ParallaxOffset_PhysicallyBased(frontNormalWS, normalWS, viewWS, height, m_worldToTangent, 1.376);
}

float GetEyeHeight(float2 uv, float2 center)
{
    float sdf = CircleSDF(uv, center, 0);
    return smoothstep(0.5, 0.0, sdf);
}

// mask.r - pupil
// mask.g - iris
// mask.b - limbus
// mask.a - sclera
float4 ComputeEyeMask(float2 uv, float eyeScale, float2 center, float pupilScale, float pupilSmooth, float limbusSmooth)
{
    uv = (uv - center) * eyeScale + center;
    float sdf = CircleSDF(uv, center, 0);
    float pupil = smoothstep(pupilScale, max(pupilScale - pupilSmooth * 0.5, 1e-4), sdf);
    float iris = smoothstep(0.5 + limbusSmooth * 2.0, pupilScale, sdf);
    float limbus = smoothstep(0.5 + limbusSmooth, 0.5, sdf) - smoothstep(0.5, max(0.5 - limbusSmooth, 1e-4), sdf);
    float sclera = 1.0 - smoothstep(0.5 + limbusSmooth, 0.5, sdf);

    return float4(pupil, iris, saturate(limbus), saturate(sclera));
}

float3 GetIrisTint(float3 irisColor_inner, float3 irisColor_outer, float3 limbusColor, float4 eyeMask)
{
    float3 iris_tint = lerp(irisColor_outer, irisColor_inner, eyeMask.g);
    iris_tint = lerp(iris_tint, limbusColor, eyeMask.b);
    iris_tint *= 1.0 - eyeMask.r;
    return iris_tint;
}

float ComputeCaustic(float3 concaveNormalWS, float3 lightDir, float intensity, float contrast)
{
    float ndl = saturate(dot(concaveNormalWS, lightDir));
    return intensity * pow(ndl, max(contrast, 0.5));
}

float3 EvaluateScleraSSS(float NoL, float3 wrapRGB, float n)
{
    float3 val = saturate((NoL + wrapRGB) / (1.0 + wrapRGB));
    return pow(val, n) * (n + 1.0) / (2.0 * (1.0 + wrapRGB));
}

#endif

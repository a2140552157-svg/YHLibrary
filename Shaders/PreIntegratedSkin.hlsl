#ifndef PRE_INTEGRATED_SKIN_INCLUDED
#define PRE_INTEGRATED_SKIN_INCLUDED

#include "K_BxDF.hlsl"

#define F0_SKIN 0.028

float Vis_SchlickSmith_NvFaceWorks(float specPower, float NdotL, float NdotV)
{
	float schlickSmithFactor = rsqrt(specPower * (3.14159265359 * 0.25) + (3.14159265359 * 0.5));
	float visibilityFn = 0.25 / (lerp(schlickSmithFactor, 1, NdotL) * lerp(schlickSmithFactor, 1, NdotV));
	return visibilityFn;
}

float NDF_Blinn_NvFaceWorks(float specPower, float NoH)
{
    return pow(NoH, specPower) * (specPower + 2) * 0.5;
}

float3 SkinSSS(
        float curvature, 
        float3 NoLRGB,
        Texture2D texDiffuseLUT,
        SamplerState ss)
{
    float3 sss;
    sss.r = texDiffuseLUT.Sample(ss, float2(NoLRGB.r, curvature)).r;
    sss.g = texDiffuseLUT.Sample(ss, float2(NoLRGB.g, curvature)).g;
    sss.b = texDiffuseLUT.Sample(ss, float2(NoLRGB.b, curvature)).b;
    
    return sss;
}


float3 EvaluateSSSDirectLight(
        float3 normalHigh,
        float3 normalLow,
        float3 baseColor,
        float3 lightDir,
        float3 lightColor,
        float3 wrap,
        float curvature,
        Texture2D texDiffuseLUT,
        SamplerState ss,
        float shadow,
        float shadowSoftness)
{
    float NoLBlurredUnclamped = dot(normalLow, lightDir);
    
    float3 normalSmoothFactor = saturate(1.0 - NoLBlurredUnclamped);
    normalSmoothFactor *= normalSmoothFactor;
    float3 normalG = normalize(lerp(normalHigh, normalLow, 0.35 + 0.65 * normalSmoothFactor));
    float3 normalB = normalize(lerp(normalHigh, normalLow, normalSmoothFactor));
    float NoLGUnclamped = dot(normalG, lightDir);
    float NoLBUnclamped = dot(normalB, lightDir);
    float3 NoLRGB = float3(NoLBlurredUnclamped, NoLGUnclamped, NoLBUnclamped);

    NoLRGB = saturate((NoLRGB + wrap) / (1.0 + wrap));

    // Soft subsurface shadow bleed: warm peach scatter gently bridges harsh nose/eye shadow edges
    float3 sssShadow = float3(
        lerp(shadowSoftness * 0.95, 1.0, shadow),
        lerp(shadowSoftness * 0.65, 1.0, shadow),
        lerp(shadowSoftness * 0.55, 1.0, shadow)
    );
    NoLRGB *= sssShadow;

    // Sample pre-integrated skin LUT with clean clamped curvature so cheeks stay porcelain-soft, not sunburnt red
    float3 lutSSS = SkinSSS(saturate(curvature), NoLRGB, texDiffuseLUT, ss);
    // Keep neutral-warm skin luminance balance (prevents over-saturated brick-red shadow bands)
    float3 lambertSoft = saturate(NoLRGB);
    float3 balancedSSS = lerp(lambertSoft, lutSSS, 0.72);
    
    return balancedSSS * baseColor * lightColor;
}

float3 EvaluateSpecularDirectLight(
        float3 n_high,
        float3 v,
        float3 l,
        float3 lightColor,
        float roughness, 
        float NoLBias, 
        float shadow)
{
    float specPower = exp2((1-roughness) * 13); // remap to be more linear

    float3 h = normalize(v + l);
    float NoH = saturate(dot(n_high, h));
    // remap irradiance in case that specular shows up in the shadow 
    //float NoL = saturate(dot(n_high, l) - NoLBias);
    float NoL = saturate((dot(n_high, l) - NoLBias) / (1 - NoLBias));
    float NoV = saturate(dot(n_high, v));
    float LoH = dot(l, h);
    float a = roughness * roughness;

    // epidermis layer
    float specPower0 = specPower;
    float D0 = NDF_Blinn_NvFaceWorks(specPower0, NoH);
    float V0 = Vis_SchlickSmith_NvFaceWorks(specPower0, NoV, NoL);

    // oil layer
    float specPower1 = specPower * specPower;
    float D1 = NDF_Blinn_NvFaceWorks(specPower1, NoH);
    float V1 = Vis_SchlickSmith_NvFaceWorks(specPower1, NoV, NoL);

    float3 F = Fresnel_Schlick(0.028, LoH);
    
    float3 brdf = lerp(D0*V0, D1*V1, 0.15) * F;
    float3 irradiance = NoL * lightColor * shadow;
    
    //return V0 * D0 * F * irradiance;
    return brdf * irradiance;
}

float3 EvaluateTransmittanceDirectLight_Precomputed(
        float3 transColor,
        float3 normal,
        float3 lightDir,
        float3 viewDir,
        float3 lightColor,
        float thinness,
        float3 transLutT,
        float strength,
        float distortion,
        float power,
        float diffuseSpread)
{
    float NoL = dot(normal, lightDir);
    float E = saturate(0.25 - NoL);
    float3 lutTrans = transLutT * lightColor * transColor * E * thinness * 0.45;

    float3 backSum = lightDir + normal * distortion;
    float3 backDir = backSum * rsqrt(max(dot(backSum, backSum), 1e-6));
    float backScatter = pow(saturate(dot(viewDir, -backDir)), max(power, 1.0));

    // Physically based isotropic multiple-scattering diffuse transmission:
    // Photons passing through thin cartilage/skin scatter many times and exit broadly,
    // staying visible from 60-90 deg side angles whenever the back side is lit (0 keeps legacy behavior).
    float backIrradiance = saturate((-NoL + 0.35) / 1.35);
    float frontSuppress = 1.0 - smoothstep(0.15, 0.75, NoL);
    float diffuseBack = backIrradiance * frontSuppress;

    float isoWeight = saturate(diffuseSpread);
    float combinedScatter = backScatter * (1.0 - 0.30 * isoWeight) + diffuseBack * (0.75 * isoWeight);
    float3 viewTrans = transColor * lightColor * thinness * combinedScatter * strength;

    return lutTrans + viewTrans;
}

float3 EvaluateTransmittanceDirectLight(
        float3 transColor, 
        float3 normal,
        float3 lightDir,
        float3 viewDir,
        float3 lightColor,
        float thicknessRaw,
        float thicknessForLut,
        Texture2D texTransLUT,
        SamplerState ss,
        float strength,
        float distortion,
        float power,
        float maskPower)
{
    // Strictly confine translucency to genuinely thin areas (ears, nostrils, eyelids) so cheeks never glow red
    float thinness = pow(saturate(1.0 - thicknessRaw), max(maskPower, 1.0));
    float3 T = texTransLUT.Sample(ss, float2(saturate(thicknessForLut), 0)).rgb;
    return EvaluateTransmittanceDirectLight_Precomputed(transColor, normal, lightDir, viewDir, lightColor, thinness, T, strength, distortion, power, 0.0);
}

float3 EvaluateTransmittanceEnv(
        float3 transColor, 
        float thicknessRaw,
        float thickness,
        float maskPower,
        float3 irradiance_SH,
        Texture2D texTransLUT,
        SamplerState ss)
{
    float thinness = pow(saturate(1.0 - thicknessRaw), max(maskPower, 1.0));
    float3 T = texTransLUT.Sample(ss, float2(saturate(thickness), 0)).rgb;
    return T * transColor * irradiance_SH * thinness;
}

// Physically energy-conserving Dual-Lobe GGX Skin Specular:
// Primary lobe = soft powdery epidermis satin; Secondary lobe = subtle pore/nose-tip oil micro-glint
float3 EvaluateDualLobeDirectionalSpecular(float3 N, float3 L, float3 V, float roughness, float oilWeight, float3 lightColor, float shadow)
{
    float3 H = normalize(V + L);
    float NoH = saturate(dot(N, H));
    float NoV = max(saturate(dot(N, V)), 1e-4);
    float NoL = saturate(dot(N, L));
    float VoH = saturate(dot(V, H));

    if (NoL <= 0.0)
        return 0;

    // Lobe 0: Soft velvety epidermis (broad matte sheen, never waxy!)
    float rough0 = clamp(roughness * 1.15, 0.36, 0.94);
    float a0 = rough0 * rough0;
    float a0_2 = a0 * a0;
    float D0 = NDF_GGX(a0_2, NoH);
    float V0 = Vis_SmithJointApprox(a0_2, NoV, NoL);

    // Lobe 1: Delicate pore/sebum micro-highlight (controlled crispness on nose tip, philtrum, lips)
    float rough1 = clamp(roughness * 0.46, 0.16, 0.52);
    float a1 = rough1 * rough1;
    float a1_2 = a1 * a1;
    float D1 = NDF_GGX(a1_2, NoH);
    float V1 = Vis_SmithJointApprox(a1_2, NoV, NoL);

    float3 F = Fresnel_Schlick(F0_SKIN, VoH);

    float3 brdf = lerp(D0 * V0, D1 * V1, saturate(oilWeight)) * F;
    float3 irradiance = NoL * lightColor * shadow;

    return brdf * irradiance;
}

// Soft Peach-Fuzz Velvet Sheen (gives young human skin its powdery lifelike softness at grazing angles)
float3 EvaluateSkinPeachFuzz(float3 N, float3 V, float3 L, float3 lightColor, float3 fuzzColor, float fuzzStrength, float shadow)
{
    float NoV = saturate(dot(N, V));
    float NoL = saturate(dot(N, L) * 0.65 + 0.35);
    // Charlie-inspired grazing velvet profile (smoothly peaks near silhouette without glowing on flat center)
    float grazing = pow(1.0 - NoV, 3.2);
    return fuzzColor * lightColor * (grazing * NoL * fuzzStrength * lerp(0.25, 1.0, shadow));
}

#endif 
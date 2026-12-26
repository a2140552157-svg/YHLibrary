#ifndef PRC_HAIR_INCLUDED
#define PRC_HAIR_INCLUDED

    #include "FastMathThirdParty.hlsl"
    #include "K_Utilities.hlsl"
    
    // ----------------------------------------------------
    // Kajiya-Kay Hair Model
    // GDC 2004 - ATI Research - Hair Rendering and Shading 
    // ----------------------------------------------------

    float3 ShiftTangent_PRC (float3 t, float3 n, float shift)
    {
        float3 shiftedT = t + shift * n;
        return normalize(shiftedT);
    }

    float StrandSpecular (float3 t, float3 h, float exp)
    {
        float ToH = dot(t, h);
        float sinTH = sqrt(1.0 - ToH * ToH);
        float dirAtten = smoothstep(-1.0, 0.0, ToH);

        return dirAtten * pow(sinTH, exp);
    }

    float3 KajiyaKaySpecular (float shift1, float shift2, float3 tangent, float3 normal, float3 h, float3 specCol_R, float3 specCol_TRT, float gloss1, float gloss2, float lerpFac)
    {
        float3 t1 = ShiftTangent_PRC(tangent, normal, shift1);
        float3 t2 = ShiftTangent_PRC(tangent, normal, shift2);

        float3 specular_R = specCol_R * StrandSpecular(t1, h, gloss1);
        float3 specular_TRT = specCol_TRT * StrandSpecular(t2, h, gloss2);

        return lerp(specular_R, specular_TRT, lerpFac);
    }

    float3 BacklitScatter(float cosThetaV, float cosThetaL, float scatterPower, float3 V, float3 L, float lightScale)
    {   
        float scatterFresnel = pow(1-cosThetaV, scatterPower);
        float scatterLight = pow(saturate(dot(V, -L)), scatterPower) * (1-cosThetaV) * (1.0 - cosThetaL);
        float transAmount = scatterFresnel + lightScale * scatterLight;
        return transAmount;
    }

    float HairShadow(float wrap, float3 L, float3 N, float3 baseColor, float shadowLuminance)
    {   
        float hairShadow = (abs(dot(L, N) + wrap)) / ((1+wrap) * (1+wrap));
        float aperture = hairShadow  * lerp(0.5, 1.0, dot(baseColor, shadowLuminance));
        hairShadow = saturate(hairShadow - (1.0 - aperture));

        return hairShadow;
    }

    // ----------------------------------------------------
    // Marschner Hair Shading Model 
    // ----------------------------------------------------

    // Fit longitudinal scattering with gaussian function (compile-time 1/sqrt(2*PI) = 0.3989422804)
    // M term
    float Hair_g(float B, float Theta)
    {
        float invB = rcp(B);
        float t = Theta * invB;
        return exp(-0.5 * t * t) * (0.3989422804f * invB);
    }

    float Hair_F(float CosTheta)
    {
	    const float n = 1.55;
	    const float F0 = Pow2((1 - n) / (1 + n));
	    return F0 + (1 - F0) * Pow5(1 - CosTheta);
    }

    float3 GetHairAnisotropicNormal(float3 hairTangent, float3 V, float3 geomNormal, float blendGeom)
    {
        float3 anisoBitangent = cross(hairTangent, V);
        float lenSq = dot(anisoBitangent, anisoBitangent);
        float3 anisoNormal = lenSq > 1e-5 ? normalize(cross(anisoBitangent * rsqrt(lenSq), hairTangent)) : geomNormal;
        return normalize(lerp(anisoNormal, geomNormal, blendGeom));
    }

    float3 MultiScattering_Empirical_Precomputed(
        float3 baseColor, float3 sqrtBaseColor, float scatterStrength,
        float3 L, float3 V, float3 T, float ToL, float ToV, float shadow)
    {
        float KajiyaDiffuse = 1.0 - abs(ToL);

        float3 fakeNVec = V - T * ToV;
        float fakeNLenSq = dot(fakeNVec, fakeNVec);
        float3 fakeNormal = fakeNLenSq > 1e-5 ? fakeNVec * rsqrt(fakeNLenSq) : V;

        float NoL = saturate((dot(fakeNormal, L) + 1.0) * 0.5);
        float DiffuseScatter = lerp(NoL, KajiyaDiffuse, 0.38) * scatterStrength;

        float luma = Luminance_K(baseColor);
        float3 baseOverLuma = clamp(baseColor / max(luma, 0.01), 0.35, 2.2);
        float3 scatterTint = shadow < 1.0 ? pow(baseOverLuma, (1.0 - shadow) * 0.65) : 1.0;

        return sqrtBaseColor * DiffuseScatter * scatterTint;
    }

    float3 MultiScattering_Empirical(float3 baseColor, float scatterStrength, float3 L, float3 V, float3 T, float shadow)
    {
        float3 safeColor = max(abs(baseColor), 1e-4);
        return MultiScattering_Empirical_Precomputed(
            safeColor, sqrt(safeColor), scatterStrength,
            L, V, T, dot(T, L), dot(V, T), shadow);
    }

#endif 
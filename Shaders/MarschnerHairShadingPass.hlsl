#ifndef MARSCHNER_HAIR_SHADING_PASS_INCLUDED
#define MARSCHNER_HAIR_SHADING_PASS_INCLUDED

    #include "FastMathThirdParty.hlsl"
    #include "PRC_Hair.hlsl"

    struct Attributes
    {
        float4 posOS : POSITION;
        float3 normalOS : NORMAL;
        float4 tangentOS : TANGENT;
        float2 uv : TEXCOORD0;
    };

    struct Varyings
    {
        float2 uv : TEXCOORD0;
        float3 posWS : TEXCOORD1;
        float3 normalWS : NORMAL;
        float4 tangentWS : TANGENT;
        float4 pos : SV_POSITION;
    };

    float4 _T_DetailNormal_ST;

    TEXTURE2D(_T_Shift);
    float4 _T_Shift_ST;
    TEXTURE2D(_T_AO);

    float _AlphaSoftness;
    float _DarkLift;
    float _RootDarken;
    float _HairDesaturate;
    float4 _ScatterTint;

    float _ShiftStrength;
    float _RoughnessMin;
    float _SpecularIntensity;
    float _StrandGlintStrength;
    float4 _SpecularRColor;
    float4 _SpecularTRTColor;
    float _MultiScatterStrength;
    float _BacklitStrength;
    float _EnvReflectionStrength;
    float _EnvDiffuseStrength;
    float _ShadowFloor;
    float _StrandAOContrast;

    float4 _Test;
    float _Transparency;

    Varyings vert (Attributes IN)
    {
        Varyings OUT;
        OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
        OUT.posWS = TransformObjectToWorld(IN.posOS.xyz);
        OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS.xyz);
        OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.rgb), IN.tangentOS.w);
        OUT.uv = IN.uv;
        return OUT;
    }

    float3 SoftClampHDR(float3 c, float knee)
    {
        return c / (1.0 + c * knee);
    }

    float3 EvaluateMarschnerHairLight(
        float3 L,
        float3 V,
        float3 hairTangent,
        float3 normalHigh,
        float3 normalGeom,
        float3 safeBaseColor,
        float3 sqrtBaseColor,
        float Shift,
        float hairRough,
        float rmomRoughRaw,
        float rawShadow,
        float softShadow,
        float ao)
    {
        const float VoL = dot(V, L);
        const float SinThetaL = clamp(dot(hairTangent, L), -0.999f, 0.999f);
        const float SinThetaV = clamp(dot(hairTangent, V), -0.999f, 0.999f);

        float CosThetaD = max(cos(0.5 * (asinFast(SinThetaV) - asinFast(SinThetaL))), 0.15f);

        const float3 Lp = L - SinThetaL * hairTangent;
        const float3 Vp = V - SinThetaV * hairTangent;
        const float CosPhi = clamp(dot(Lp, Vp) * rsqrt(dot(Lp, Lp) * dot(Vp, Vp) + 1e-4), -1.0f, 1.0f);
        const float CosHalfPhi = sqrt(saturate(0.5 + 0.5 * CosPhi));

        // Macro facing factor: clear 3D lit-to-shadow falloff across head volume & braids
        float NoL_geom = dot(normalGeom, L);
        float NoL_high = dot(normalHigh, L);
        float frontLitMask = saturate(lerp(NoL_geom, NoL_high, 0.55) * 0.85 + 0.35);
        float NoV_geom = saturate(dot(normalGeom, V));
        float silhouetteMask = pow(1.0 - NoV_geom, 2.0);

        // Separate shadows: soften harsh 8K self-shadow cut lines across overlapping hair cards
        // (blonde translucent strands scatter light softly instead of hard brick-wall shadow cutoffs)
        float smoothSelfShadow = smoothstep(0.0, 1.0, rawShadow);
        float directShadow = lerp(saturate(_ShadowFloor * 0.72), 1.0, smoothSelfShadow);
        float ttShadow = lerp(saturate(_ShadowFloor * 0.55), 1.0, smoothSelfShadow) * lerp(0.22, 1.0, silhouetteMask);

        float n_prime = 1.19 / CosThetaD + 0.36 * CosThetaD;

        float Alpha0 = -Shift * 2.0;
        float Alpha1 =  Shift;
        float Alpha2 =  Shift * 3.5;

        // Longitudinal Gaussian standard deviation in radians (smooth silky ribbons)
        float B0 = clamp(hairRough * 0.50f, 0.11f, 0.42f); // R: crisp silk highlight ribbon
        float B1 = clamp(hairRough * 0.46f, 0.10f, 0.34f); // TT: controlled backlit glow
        float B2 = clamp(hairRough * 1.10f, 0.22f, 0.62f); // TRT: broad warm champagne secondary sheen

        float3 specDirect = 0;
        float3 transDirect = 0;

        // 1) Marschner R (Primary silk surface reflection)
        #if defined(HAIR_SINGLE_SCATTERING_R)
            float sa, ca;
            sincos(Alpha0, sa, ca);
            float ShiftR = 2.0 * sa * (ca * CosHalfPhi * sqrt(saturate(1.0 - SinThetaV * SinThetaV)) + sa * SinThetaV);
            float M_R = Hair_g(B0, SinThetaL + SinThetaV - ShiftR);
            float N_R = 0.25 * CosHalfPhi;
            float rawF_R = Hair_F(sqrt(saturate(0.5 + 0.5 * VoL)));
            float F_R = lerp(0.18, 0.45, saturate((rawF_R - 0.046) / 0.55));
            specDirect += (M_R * N_R * F_R * 2.3) * _SpecularRColor.rgb * frontLitMask;
        #endif

        // 2) Micro-Strand Silk Glints (4K Normal Map + RMOM per-strand sculpted highlights — Marmoset realism!)
        {
            float3 H = normalize(L + V);
            float ToH = dot(hairTangent, H);
            float sinTH = sqrt(saturate(1.0 - ToH * ToH));
            float NoH_strand = saturate(dot(normalHigh, H));

            // Smooth individual strands from RMOM.r catch crisp sparkling silk glints; gaps remain matte
            float strandSmooth = saturate(1.0 - rmomRoughRaw);
            float anisoRing = pow(sinTH, lerp(16.0, 56.0, strandSmooth));
            float ridgeSharp = pow(NoH_strand, lerp(18.0, 96.0, strandSmooth * strandSmooth));
            float strandPop = smoothstep(0.22, 0.78, strandSmooth) * (0.4 + 0.6 * saturate(Luminance_K(safeBaseColor) * 1.8));
            float microGlint = anisoRing * (0.25 + 2.2 * ridgeSharp) * strandPop * frontLitMask;

            specDirect += microGlint * (_StrandGlintStrength * 0.95) * _SpecularRColor.rgb;
        }

        // 3) Marschner TRT (Secondary warm champagne-gold internal reflection)
        #if defined(HAIR_SINGLE_SCATTERING_TRT)
            float M_TRT = Hair_g(B2, SinThetaL + SinThetaV - Alpha2);
            float f_TRT = Hair_F(CosThetaD * 0.5);
            float F_TRT = Pow2(1.0 - f_TRT) * f_TRT;

            float3 T_TRT = pow(safeBaseColor, 0.72 / CosThetaD);
            float N_TRT = exp(6.5 * CosPhi - 6.35);

            specDirect += (M_TRT * N_TRT * F_TRT * T_TRT * 2.2) * _SpecularTRTColor.rgb * frontLitMask;
        #endif

        // 4) Marschner TT (Backlit transmission — gated by skull shadow + silhouette)
        #if defined(HAIR_SINGLE_SCATTERING_TT)
            float M_TT = Hair_g(B1, SinThetaL + SinThetaV - Alpha1);
            float a = 1.0 / n_prime;
            float h = CosHalfPhi * (1.0 + a * (0.6 - 0.8 * CosPhi));

            float f_TT = Hair_F(CosThetaD * sqrt(saturate(1.0 - h * h)));
            float F_TT = Pow2(1.0 - f_TT);
            float3 T_TT = pow(safeBaseColor, 0.45 * sqrt(saturate(1.0 - Pow2(h * a))) / CosThetaD);

            float D_TT = exp(-3.65 * CosPhi - 3.98);
            float3 N_TT = D_TT * F_TT * T_TT;
            transDirect += (M_TT * N_TT * 0.26) * lerp(float3(1, 1, 1), _ScatterTint.rgb, 0.45) * (0.5 + _BacklitStrength * 0.6);
        #endif

        // Crisp translucent rim glow strictly on real lit edges & flyaways
        float backGlow = pow(saturate(dot(V, -L)), 4.0) * (0.3 + 0.7 * (1.0 - abs(SinThetaV)));
        transDirect += backGlow * _BacklitStrength * 0.25 * sqrtBaseColor * _ScatterTint.rgb;

        specDirect = min(specDirect, 3.6);
        transDirect = min(transDirect, 2.0);

        // 5) Multi-Scattering with macro 3D head/braid volume shading
        #if defined(HAIR_MULTIPLE_SCATTERING)
            float3 MS = MultiScattering_Empirical_Precomputed(
                safeBaseColor, sqrtBaseColor, _MultiScatterStrength * 0.44,
                L, V, hairTangent, SinThetaL, SinThetaV, softShadow);
            float macroWrap = saturate((lerp(NoL_geom, NoL_high, 0.35) + _WrapLighting) / (1.0 + _WrapLighting));
            MS *= lerp(0.38, 1.18, macroWrap) * lerp(float3(1.0, 1.0, 1.0), _ScatterTint.rgb, 0.22);
        #else
            float3 MS = 0;
        #endif

        float aoSpec = lerp(1.0, ao, 0.85);
        float aoDiff = lerp(1.0, ao, 0.90);

        return (specDirect * _SpecularIntensity * directShadow * aoSpec)
             + (transDirect * ttShadow * aoSpec)
             + (MS * softShadow * aoDiff);
    }

    half4 frag (Varyings IN, FRONT_FACE_TYPE isFrontFace : FRONT_FACE_SEMANTIC) : SV_Target
    {
        // Early alpha test BEFORE sampling Normal / RMOM / AO / Shift or building TBN:
        // transparent card margins discard immediately after 1 texture lookup!
        float2 uv = IN.uv * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
        float4 baseSample = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uv);
        float alpha = baseSample.a * _S_Opacity;

        // Alpha handling:
        // - HAIR_DITHER_CLIP (ZWrite On): Temporal IGN dithered cutout -> 100% exact per-pixel Z-sorting across 200+ overlapping cards!
        // - HAIR_SOFT_ALPHA (Transparent): Soft alpha blend (kept for thin eyelashes).
        #if defined(HAIR_DITHER_CLIP)
            clip(alpha - 0.015);
            float ditherUpper = max(_CutOffThreshold, 0.15);
            float coverage = saturate(smoothstep(0.015, ditherUpper, alpha));
            coverage = pow(coverage, max(_AlphaSoftness, 0.2));

            // Temporal rotation when TAA is active (Game view -> silky smooth blend); static IGN when TAA off (Scene view -> zero flicker)
            float taaFrame = (_TaaFrameInfo.w > 0.5) ? fmod(_TaaFrameInfo.z, 64.0) : 0.0;
            float2 ignPos = IN.pos.xy + taaFrame * 5.588238;
            float dither = frac(52.9829189 * frac(dot(ignPos, float2(0.06711056, 0.00583715))));

            if (coverage < 0.96)
            {
                clip(coverage - dither);
            }
            float outAlpha = 1.0;
        #elif defined(HAIR_SOFT_ALPHA)
            clip(alpha - 0.02);
            float coreThreshold = max(_CutOffThreshold, 0.08);
            float outAlpha = saturate(smoothstep(0.02, coreThreshold, alpha));
            outAlpha = pow(outAlpha, max(_AlphaSoftness, 0.1));
        #else
            clip(alpha - _CutOffThreshold);
            float outAlpha = 1.0;
        #endif

        float3 normalWS_in = normalize(IN.normalWS);
        float4 tangentWS_in = float4(normalize(IN.tangentWS.xyz), IN.tangentWS.w);
        float3 bitangentWS_geom = cross(normalWS_in, tangentWS_in.xyz) * tangentWS_in.w;

        // Flip geometric normal for backfaces while keeping tangent-space strand relief orientation intact
        float signFace = IS_FRONT_VFACE(isFrontFace, 1.0, -1.0);
        float3 normalWS_geom = normalWS_in * signFace;
        float3 normalTS = UnpackNormal_K(_T_Normal, SamplerState_Linear_Repeat, uv, _S_Normal);
        float3 normalWS_high = normalize(tangentWS_in.xyz * normalTS.x + bitangentWS_geom * normalTS.y + normalWS_geom * normalTS.z);

        float rmomR = SAMPLE_TEXTURE2D(_T_Rmom, SamplerState_Linear_Repeat, uv).r;
        float rmomRoughRaw = saturate(lerp(0.01, 0.99, rmomR * _S_Roughness));

        float2 posSS = IN.pos.xy / _ScreenParams.xy;
        float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);

        // Amplified per-strand cavity AO (breaks flat card look into thousands of separated hairs!)
        float aoRaw = SAMPLE_TEXTURE2D(_T_AO, SamplerState_Linear_Repeat, IN.uv).r;
        float aoCavity = pow(saturate(aoRaw), max(_StrandAOContrast, 1.0));
        float ao = lerp(1.0, aoCavity, saturate(_S_AO));

        // Cuticle shift noise + subtle normal-guided strand tangent variation
        float shiftNoise = SAMPLE_TEXTURE2D(_T_Shift, SamplerState_Linear_Repeat, IN.uv * _T_Shift_ST.x).r - 0.5;
        float Shift = 0.05 + shiftNoise * _ShiftStrength;

        float3 baseTangent = normalize(bitangentWS_geom);
        float3 hairTangent = ShiftTangent_PRC(baseTangent, normalWS_high, shiftNoise * _ShiftStrength * 2.6);

        // Preserve raw RMOM roughness for micro-strand glints; clamp floor for broad Marschner lobes
        float hairRough = clamp(max(rmomRoughRaw, _RoughnessMin), 0.15f, 0.92f);

        // Photorealistic hair base color: root-to-tip depth gradient + ash-blonde tone control + anti-black safety floor
        float3 baseCol = max(baseSample.rgb * _BaseColor.rgb, 1e-4);
        float rootGradient = lerp(1.0, 1.0 - _RootDarken, smoothstep(0.52, 1.0, IN.uv.y));
        baseCol *= rootGradient;

        float baseLuma = Luminance_K(baseCol);
        baseCol = lerp(baseCol, baseLuma.xxx, saturate(_HairDesaturate));

        float darkMask = 1.0 - smoothstep(0.025, 0.24, baseLuma);
        baseCol = lerp(baseCol, max(baseCol, _ScatterTint.rgb * 0.28), darkMask * _DarkLift);
        float3 safeBaseColor = max(baseCol, 1e-4);
        float3 sqrtBaseColor = sqrt(safeBaseColor);

        // Direct Lighting (Directional Lights + Punctual Point/Spot Lights)
        HDShadowContext shadowContext = InitShadowContext();
        float3 directLighting = 0;

        uint dirCount = min(_DirectionalLightCount, 4u);
        for (uint dl = 0; dl < dirCount; ++dl)
        {
            DirectionalLightData lightData = _DirectionalLightDatas[dl];
            float3 L = -lightData.forward;

            float shadow = 1.0;
            #if defined(RECEIVE_DIRECTIONAL_SHADOW)
                if (lightData.shadowIndex >= 0)
                {
                    float3 shadowNormal = normalize(lerp(normalWS_geom, L, 0.30));
                    shadow = GetDirectionalShadowAttenuation(shadowContext,
                        IN.pos.xy, IN.posWS, shadowNormal,
                        lightData.shadowIndex, L);
                }
            #endif
            float softShadow = lerp(_ShadowFloor, 1.0, smoothstep(0.0, 1.0, shadow));

            float3 lightCol = lightData.color.rgb * lightData.lightDimmer;
            directLighting += EvaluateMarschnerHairLight(L, V, hairTangent, normalWS_high, normalWS_geom, safeBaseColor, sqrtBaseColor, Shift, hairRough, rmomRoughRaw, shadow, softShadow, ao) * lightCol;
        }

        // Punctual lights (Point & Spot lights, softly scaled)
        uint pCount = min(_PunctualLightCount, 8u);
        for (uint pl = 0; pl < pCount; ++pl)
        {
            LightData pLight = _LightDatas[pl];
            if (pLight.lightType != GPULIGHTTYPE_POINT && pLight.lightType != GPULIGHTTYPE_SPOT)
                continue;

            float3 lightToSample = IN.posWS - pLight.positionRWS;
            float distSq = max(dot(lightToSample, lightToSample), 0.04);
            float distRcp = rsqrt(distSq);
            float dist = distSq * distRcp;
            float distProj = dot(lightToSample, pLight.forward);

            float atten = PunctualLightAttenuation(float4(dist, distSq, distRcp, distProj),
                pLight.rangeAttenuationScale, pLight.rangeAttenuationBias,
                pLight.angleScale, pLight.angleOffset);

            if (atten > 1e-4)
            {
                float3 L = -lightToSample * distRcp;
                float3 lightCol = SoftClampHDR(pLight.color.rgb * (pLight.lightDimmer * atten * 0.25), 0.25);
                float pShadow = saturate(dot(normalWS_geom, L) * 0.5 + 0.5);
                directLighting += EvaluateMarschnerHairLight(L, V, hairTangent, normalWS_high, normalWS_geom, safeBaseColor, sqrtBaseColor, Shift, hairRough, rmomRoughRaw, pShadow, lerp(_ShadowFloor, 1.0, pShadow), ao) * lightCol;
            }
        }

        // Realistic Environment Lighting (stronger 3D cavity/hemisphere contrast + crisp per-strand silk sky sheen!)
        float3 hairEnvNormal = GetHairAnisotropicNormal(hairTangent, V, normalWS_high, 0.55);
        float3 envDiffuseNormal = normalize(lerp(normalWS_geom, normalWS_high, 0.45));

        float3 irradiance_SH = max(EvaluateLightProbe(envDiffuseNormal), 0.0);
        // Subtle upward/downward hemisphere shading gives natural crown-to-underlayer depth
        float hemiContrast = lerp(0.72, 1.08, saturate(normalWS_geom.y * 0.5 + 0.5));
        float3 diffuse_env = irradiance_SH * safeBaseColor * hemiContrast * lerp(1.0, ao, 0.90) * _EnvDiffuseStrength;

        float NoV_hair = saturate(dot(hairEnvNormal, V));
        float freEnv = Fresnel_Schlick(0.046, NoV_hair);

        // Soft broad sky reflection (HDR clamped so sun spot never blows into a solid lamp)
        float3 reflectR = reflect(-V, normalize(hairEnvNormal + hairTangent * (shiftNoise * _ShiftStrength - 0.03)));
        float3 skyR = SoftClampHDR(SampleSkyTexture(reflectR, PerceptualRoughnessToMipmapLevel(saturate(hairRough * 1.15)), 0).rgb, 0.45);

        float3 reflectTRT = reflect(-V, normalize(hairEnvNormal + hairTangent * (shiftNoise * _ShiftStrength + 0.07)));
        float3 skyTRT = SoftClampHDR(SampleSkyTexture(reflectTRT, PerceptualRoughnessToMipmapLevel(saturate(hairRough * 1.85)), 0).rgb, 0.45);

        // Per-strand sculpted silk sheen from 4K normal map & RMOM smoothness (breaks matte look in ambient light!)
        float3 reflectStrand = reflect(-V, normalWS_high);
        float3 skyStrand = SoftClampHDR(SampleSkyTexture(reflectStrand, PerceptualRoughnessToMipmapLevel(lerp(0.16, 0.44, rmomRoughRaw)), 0).rgb, 0.35);
        float strandSkyMask = smoothstep(0.32, 0.82, 1.0 - rmomRoughRaw) * (0.28 + 0.72 * freEnv);

        float3 spec_env = (skyR * _SpecularRColor.rgb * (0.10 + 0.18 * freEnv)
                         + skyTRT * safeBaseColor * _SpecularTRTColor.rgb * 0.22
                         + skyStrand * _SpecularRColor.rgb * strandSkyMask * (0.48 * _StrandGlintStrength))
                         * _EnvReflectionStrength * lerp(1.0, ao, 0.85);

        float3 col = directLighting + diffuse_env + spec_env;
        return half4(col, outAlpha);
    }

#endif

#ifndef SKIN_SHADING_PASS_INCLUDED
#define SKIN_SHADING_PASS_INCLUDED

    #define LIGHT_FAR_PLANE 30.0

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

    TEXTURE2D(_T_Thickness);
    TEXTURE2D(_T_Curvature);

    TEXTURE2D(_T_LUT_Diffuse);
    TEXTURE2D(_T_LUT_Trans);

    float _SkinFairness;
    float _SpecularScale;
    float _OilLobeWeight;
    float _FuzzStrength;
    float4 _FuzzColor;
    float _EnvDiffuseStrength;
    float _EnvSpecularStrength;
    float _ShadowSoftness;

    float _LowNormalSmoothness;
    float _CurvatureScale;
    float _ThicknessScale;
    float3 _TransmittanceTint;
    float _TransmittanceStrength;
    float _TransmittanceDistortion;
    float _TransmittancePower;
    float _TransmittanceDiffuse;
    float _TransmittanceMaskPower;
    float _TransmittanceEnvStrength;
    float _MinThicknessNormalized;
    float _EnvLodBias;

    float3 _WrapLightingRGB;
    float4 _Test;

    Varyings vert (Attributes IN)
    {
        Varyings OUT;
        OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
        OUT.posWS = TransformObjectToWorld(IN.posOS.xyz);
        OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
        OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.xyz).xyz, IN.tangentOS.w);
        OUT.uv = IN.uv;
        return OUT;
    }

    float3 SoftClampSkinHDR(float3 c, float knee)
    {
        return c / (1.0 + c * knee);
    }

    half4 frag (Varyings IN) : SV_Target
    {
        // Fix: IN.posWS in HDRP is already Camera-Relative World Space (RWS), so true cam distance is length(IN.posWS)!
        float distanceFromFragToCam = length(IN.posWS);
        float3 normalWS_in = normalize(IN.normalWS);
        float4 tangentWS_in = float4(normalize(IN.tangentWS.xyz), IN.tangentWS.w);

        // Keep skin roughness velvety matte with subtle distance softening (never broken by wrong RWS distance!)
        float distFade = saturate(distanceFromFragToCam / max(_DetailVisibleDistance, 0.5));
        float effectiveRoughScale = lerp(_S_Roughness, min(_S_Roughness * 1.15, 1.0), distFade);

        ShadingSurface surf = GetShadingSurface(_BaseColorMap, _BaseColorTint, _S_Opacity, _T_Rmom, float3(effectiveRoughScale, _S_Metallic, _S_AO), _T_Normal, _S_Normal, normalWS_in, _T_DetailNormal, _S_DetailNormal, _DetailNormalTiling, _DetailVisibleDistance, distanceFromFragToCam, tangentWS_in, SamplerState_Linear_Repeat, IN.uv);

        // Opaque skin mesh: no clip() so GPU hardware Early-Z remains enabled!
        float2 posSS = IN.pos.xy / _ScreenParams.xy;

        surf.normalWS_high = normalize(surf.normalWS_high);
        surf.normalWS_detail = normalize(surf.normalWS_detail);
        surf.normalWS_geom = normalWS_in;
        float3 normalWS_low = normalize(lerp(surf.normalWS_high, surf.normalWS_geom, saturate(_LowNormalSmoothness)));

        // Porcelain fair skin calibration: lifts muddy brownish-orange skin into clean fair ivory-peach while preserving lip & blush hue!
        float3 skinBase = max(surf.baseColor, 1e-4);
        float skinLuma = Luminance_K(skinBase);
        // Protect deeply saturated lip/lash pixels while lifting pale skin smoothly toward cool-fair porcelain
        float chroma = max(skinBase.r, max(skinBase.g, skinBase.b)) - min(skinBase.r, min(skinBase.g, skinBase.b));
        float lipProtect = 1.0 - smoothstep(0.18, 0.36, chroma / max(skinLuma, 0.08));
        float3 fairTarget = lerp(skinBase, pow(skinBase, 0.78) * float3(1.02, 1.04, 1.07), _SkinFairness * (0.45 + 0.55 * lipProtect));
        surf.baseColor = saturate(fairTarget);

        // Skin Subsurface Maps (precompute thinness & 1D transmittance LUT once instead of per light + env!)
        float thicknessRaw = SAMPLE_TEXTURE2D(_T_Thickness, SamplerState_Linear_Repeat, IN.uv).r;
        float thickness = saturate(WrapLighting(thicknessRaw, _ThicknessScale));
        half3 transmittanceColor = surf.baseColor * _TransmittanceTint;
        float thinness = pow(saturate(1.0 - thicknessRaw), max(_TransmittanceMaskPower, 1.0));
        float3 transLutT = 0;
        [branch]
        if (thinness > 1e-4)
        {
            transLutT = SAMPLE_TEXTURE2D_LOD(_T_LUT_Trans, SamplerState_Linear_Clamp, float2(thickness, 0.0), 0).rgb;
        }

        // Clean curvature scaling (avoids over-saturating flat cheeks into brick-red sunburn!)
        float curvatureRaw = SAMPLE_TEXTURE2D(_T_Curvature, SamplerState_Linear_Repeat, IN.uv).r;
        float curvature = saturate(curvatureRaw * _CurvatureScale);

        float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);
        float skinRough = clamp(surf.roughness, 0.28, 0.92);
        float aoSkin = lerp(1.0, saturate(surf.ao), 0.75);

        HDShadowContext shadowContext = InitShadowContext();
        float3 lighting_DL = 0;

        // 1) Directional Lights Loop
        uint dirCount = min(_DirectionalLightCount, 4u);
        for (uint dl = 0; dl < dirCount; ++dl)
        {
            DirectionalLightData lightData = _DirectionalLightDatas[dl];
            float3 L = -lightData.forward;
            float3 lightCol = lightData.color.rgb * lightData.lightDimmer;

            float shadow = 1.0;
            #if defined(RECEIVE_DIRECTIONAL_SHADOW)
                if (lightData.shadowIndex >= 0)
                {
                    shadow = GetDirectionalShadowAttenuation(shadowContext,
                        IN.pos.xy, IN.posWS, surf.normalWS_geom,
                        lightData.shadowIndex, L);
                }
            #endif

            float3 diffuse_DL = EvaluateSSSDirectLight(surf.normalWS_high, normalWS_low, surf.baseColor, L, lightCol, _WrapLightingRGB, curvature, _T_LUT_Diffuse, SamplerState_Linear_Clamp, shadow, _ShadowSoftness);
            float3 specular_DL = EvaluateDualLobeDirectionalSpecular(surf.normalWS_detail, L, V, skinRough, _OilLobeWeight, lightCol, shadow) * _SpecularScale;
            float3 transmittance_DL = 0;
            if (thinness > 1e-4)
            {
                transmittance_DL = EvaluateTransmittanceDirectLight_Precomputed(transmittanceColor, normalWS_low, L, V, lightCol, thinness, transLutT, _TransmittanceStrength, _TransmittanceDistortion, _TransmittancePower, _TransmittanceDiffuse);
            }
            float3 fuzz_DL = EvaluateSkinPeachFuzz(normalWS_low, V, L, lightCol, _FuzzColor.rgb, _FuzzStrength, shadow);

            lighting_DL += diffuse_DL + specular_DL + transmittance_DL + fuzz_DL;
        }

        // 2) Punctual Lights Loop (Point & Spot lights — matches Marmoset multi-light portrait setup!)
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
                float3 lightCol = SoftClampSkinHDR(pLight.color.rgb * (pLight.lightDimmer * atten * 0.22), 0.3);

                float3 diffuse_P = EvaluateSSSDirectLight(surf.normalWS_high, normalWS_low, surf.baseColor, L, lightCol, _WrapLightingRGB, curvature, _T_LUT_Diffuse, SamplerState_Linear_Clamp, 1.0, _ShadowSoftness);
                float3 specular_P = EvaluateDualLobeDirectionalSpecular(surf.normalWS_detail, L, V, skinRough, _OilLobeWeight, lightCol, 1.0) * _SpecularScale;
                float3 transmittance_P = 0;
                if (thinness > 1e-4)
                {
                    transmittance_P = EvaluateTransmittanceDirectLight_Precomputed(transmittanceColor, normalWS_low, L, V, lightCol, thinness, transLutT, _TransmittanceStrength * 0.6, _TransmittanceDistortion, _TransmittancePower, _TransmittanceDiffuse);
                }
                float3 fuzz_P = EvaluateSkinPeachFuzz(normalWS_low, V, L, lightCol, _FuzzColor.rgb, _FuzzStrength, 1.0);

                lighting_DL += diffuse_P + specular_P + transmittance_P + fuzz_P;
            }
        }

        // 3) Environment Lighting (soft porcelain ambient + velvet sky sheen, zero greasy HDRI plastic glare!)
        float NoV_low = saturate(dot(normalWS_low, V));
        float3 F_env = Fresnel_Schlick_Roughness(F0_SKIN, NoV_low, skinRough);
        float3 irradiance_SH = max(EvaluateLightProbe(normalWS_low), 0.0);
        float3 irradiance_Up = max(EvaluateLightProbe(float3(0.0, 1.0, 0.0)), 0.0);

        // Soft subsurface indirect fill keeps lower jaw & under-nose shadows clean instead of muddy dark brown
        float3 skinSH = lerp(irradiance_SH, irradiance_Up, 0.18);
        // Subtle warm bounce inside skin AO cavities (real skin AO is warm peach, never gray-black!)
        float3 aoColored = lerp(float3(1.0, 0.86, 0.80) * aoSkin, float3(1.0, 1.0, 1.0), aoSkin);
        float3 diffuse_env = skinSH * surf.baseColor * (1.0 - F_env) * aoColored * _EnvDiffuseStrength;

        // Thin-area-only environmental translucency (reuses precomputed thinness & transLutT!)
        float3 transmittance_env = (transLutT * transmittanceColor * irradiance_SH * thinness) * _TransmittanceEnvStrength;

        // Proper perceptual roughness mip level (fixes overly sharp wet-plastic sky reflection!)
        float NoV_detail = saturate(dot(surf.normalWS_detail, V));
        float3 brdf_specular_env = EnvBRDF(F0_SKIN, skinRough, NoV_detail);
        float3 reflectDir = reflect(-V, surf.normalWS_detail);
        float envMip = PerceptualRoughnessToMipmapLevel(skinRough) + _EnvLodBias;
        float3 irradiance_IBL = SoftClampSkinHDR(SampleSkyTexture(reflectDir, envMip, 0).rgb, 0.45);
        float3 specular_env = brdf_specular_env * irradiance_IBL * aoSkin * _EnvSpecularStrength;

        // Ambient peach-fuzz softness along cheek/jaw silhouette
        float3 fuzz_env = skinSH * _FuzzColor.rgb * pow(1.0 - NoV_low, 3.5) * (_FuzzStrength * 0.42) * aoSkin;

        float3 lighting_env = diffuse_env + transmittance_env + specular_env + fuzz_env;
        float3 col = lighting_DL + lighting_env;
        return half4(col, 1.0);
    }

#endif

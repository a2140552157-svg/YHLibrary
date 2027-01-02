Shader "PRC/Scarlet_OutfitMetal"
{
    // 备份并升级自薇尔莉特 S_PRC_VioletMetal.shader，专为剑星红莲（服装丝绸、编织斗笠、鎏金铠甲与锻造太刀）打造：
    // - 金属区域（MaskMap.R）：保留薇尔莉特同款高对比棚拍灯箱反光、各向异性拉丝高光、锐利倒角精抛高光与深缝 AO；
    // - 非金属布料/丝绸/皮革/竹笠区域（1 - MaskMap.R）：升级为真实丝绒掠射光泽（Charlie Sheen）、柔和布料折痕包裹漫反射、真实双面受光与细腻皮革清漆反光。
    Properties
    {
        [Header(Textures HDRP MaskMap)]
        [Space(8)]
        _BaseColorMap ("Base Color (RGB) / Cutout (A)", 2D) = "white" {}
        _BaseColor ("Global Tint", Color) = (1, 1, 1, 1)
        _T_MaskMap ("Mask Map (R:Met G:AO A:Smooth)", 2D) = "white" {}
        _T_NormalMap ("Normal Map (OpenGL)", 2D) = "bump" {}
        _NormalStrength ("Normal Scale", Range(0, 3)) = 1.05

        [Space(14)]
        [Header(Anisotropic Studio Metal)]
        _MetalRoughMin ("Metal Roughness Min (Polished)", Range(0.02, 0.45)) = 0.08
        _MetalRoughMax ("Metal Roughness Max (Brushed)", Range(0.12, 0.85)) = 0.34
        _Anisotropy ("Metal Brushed Anisotropy", Range(-0.85, 0.85)) = 0.40
        _EdgePolishStrength ("Metal Bevel Polish Lobe", Range(0, 2.5)) = 0.90
        _EdgePolishRough ("Metal Bevel Roughness", Range(0.015, 0.18)) = 0.04
        _MetalF0Boost ("Metal Reflectance Boost", Range(0.5, 1.5)) = 1.06
        _MetalSatBoost ("Gold / Metal Color Richness", Range(0.8, 1.4)) = 1.08

        [Space(14)]
        [Header(Silk Fabric Leather and Bamboo)]
        _ClothRoughMin ("Cloth / Leather Rough Min", Range(0.08, 0.7)) = 0.18
        _ClothRoughMax ("Cloth Rough Max (Matte)", Range(0.35, 0.98)) = 0.88
        _ClothWrap ("Cloth Fold Soft Wrap", Range(0, 0.45)) = 0.16
        _ClothSheenStrength ("Silk / Velvet Grazing Sheen", Range(0, 1.5)) = 0.42
        _ClothSheenRoughness ("Silk Sheen Broadness", Range(0.15, 1.0)) = 0.48
        _ClothSheenColor ("Silk Sheen Tint", Color) = (1.0, 0.97, 0.96, 1)
        _ClothSpecStrength ("Cloth / Leather Specular", Range(0, 2.0)) = 0.95
        _ClothEnvDiffuse ("Cloth Env Diffuse Lift", Range(0.4, 2.0)) = 1.05

        [Space(14)]
        [Header(Crevice AO and Studio Lighting)]
        _AOStrength ("Crevice AO Strength", Range(0, 1.5)) = 0.95
        _AOContrast ("Crevice AO Contrast", Range(1.0, 3.5)) = 1.65
        _StudioBlend ("Metal Studio Lightbox Blend", Range(0, 1)) = 0.74
        _StudioIntensity ("Metal Studio Intensity", Range(0, 3)) = 1.38
        _StudioContrast ("Metal Sky Contrast Curve", Range(0.8, 3.0)) = 1.85
        _StudioRotation ("Studio Lightbox Rotation", Range(0, 6.283)) = 0.65
        _EnvSkyStrength ("Real Sky Reflection Weight", Range(0, 2.5)) = 0.88
        _DirectSpecStrength ("Direct Light Specular", Range(0, 3)) = 1.32
        _ShadowFloor ("Shadow Ambient Floor", Range(0, 0.6)) = 0.16

        [Space(12)]
        [Header(Cutout and Shadows)]
        [Toggle(_ALPHATEST_ON)] _AlphaClipEnable ("Enable Alpha Cutout", Float) = 0
        _ClipThreshold ("Alpha Cutout Threshold", Range(0.01, 0.95)) = 0.45
        [HideInInspector] _AlphaCutoffEnable ("Alpha Cutoff Enable", Float) = 0
        [HideInInspector] _AlphaCutoff ("Alpha Cutoff", Range(0.01, 0.95)) = 0.45
        [HideInInspector] _AlphaCutoffShadow ("Alpha Cutoff Shadow", Range(0.01, 0.95)) = 0.45
        [Toggle(RECEIVE_DIRECTIONAL_SHADOW)] _ReceiveDirectionalShadow ("Receive Directional Shadow", Float) = 1
    }

    HLSLINCLUDE

    #pragma target 4.5
    #define PREFER_HALF 0

    #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/FragInputs.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/ShaderPass.cs.hlsl"
    #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/LitProperties.hlsl"

    ENDHLSL

    SubShader
    {
        Tags
        {
            "RenderPipeline" = "HDRenderPipeline"
            "Queue" = "Geometry"
            "RenderType" = "Opaque"
        }
        LOD 100

        Pass
        {
            Name "ShadowCaster"
            Tags { "LightMode" = "ShadowCaster" }

            Cull Off
            ZClip [_ZClip]
            ZWrite On
            ZTest LEqual
            ColorMask 0

            HLSLPROGRAM
            #pragma only_renderers d3d11 playstation xboxone xboxseries vulkan metal switch
            #pragma multi_compile_instancing
            #pragma instancing_options renderinglayer
            #pragma multi_compile _ DOTS_INSTANCING_ON
            #pragma multi_compile _ LOD_FADE_CROSSFADE
            #pragma shader_feature_local _ALPHATEST_ON

            #define SHADERPASS SHADERPASS_SHADOWS
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Material.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/Lit.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/ShaderPass/LitDepthPass.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/LitData.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/ShaderPassDepthOnly.hlsl"

            #pragma vertex Vert
            #pragma fragment Frag
            ENDHLSL
        }

        Pass
        {
            Name "ForwardOnly"
            Tags { "LightMode" = "ForwardOnly" }

            Cull Off
            ZWrite On
            ZTest LEqual

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #pragma multi_compile_fragment DIRECTIONAL_SHADOW_LOW DIRECTIONAL_SHADOW_MEDIUM DIRECTIONAL_SHADOW_HIGH
            #pragma multi_compile_fragment RECEIVE_DIRECTIONAL_SHADOW _
            #pragma shader_feature_local _ALPHATEST_ON

            #define PUNCTUAL_SHADOW_LOW
            #define AREA_SHADOW_MEDIUM

            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Packing.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/EntityLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Lighting/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/BuiltinGIUtilities.hlsl"
            #include "K_Utilities.hlsl"

            TEXTURE2D(_T_MaskMap);
            TEXTURE2D(_T_NormalMap);
            float _NormalStrength;

            // _BaseColorMap, _BaseColor, _Anisotropy already declared in LitProperties.hlsl
            float _MetalRoughMin;
            float _MetalRoughMax;
            float _EdgePolishStrength;
            float _EdgePolishRough;
            float _MetalF0Boost;
            float _MetalSatBoost;

            float _ClothRoughMin;
            float _ClothRoughMax;
            float _ClothWrap;
            float _ClothSheenStrength;
            float _ClothSheenRoughness;
            float4 _ClothSheenColor;
            float _ClothSpecStrength;
            float _ClothEnvDiffuse;

            float _AOStrength;
            float _AOContrast;
            float _StudioBlend;
            float _StudioIntensity;
            float _StudioContrast;
            float _StudioRotation;
            float _EnvSkyStrength;
            float _DirectSpecStrength;
            float _ShadowFloor;
            float _ClipThreshold;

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

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
                OUT.posWS = TransformObjectToWorld(IN.posOS.xyz);
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS.xyz);
                OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.xyz), IN.tangentOS.w);
                OUT.uv = IN.uv;
                return OUT;
            }

            float3 SO_FresnelSchlick(float3 F0, float cosTheta)
            {
                float f = pow(saturate(1.0 - cosTheta), 5.0);
                return F0 + (1.0 - F0) * f;
            }

            float3 SO_FresnelSchlickRoughness(float3 F0, float cosTheta, float rough)
            {
                float f = pow(saturate(1.0 - cosTheta), 5.0);
                return F0 + (max((1.0 - rough).xxx, F0) - F0) * f;
            }

            float SO_D_GGX(float a2, float NoH)
            {
                float d = (NoH * a2 - NoH) * NoH + 1.0;
                return a2 / max(PI * d * d, 1e-6);
            }

            float SO_D_GGX_Aniso(float ax, float ay, float NoH, float XoH, float YoH)
            {
                float d = (XoH * XoH) / (ax * ax) + (YoH * YoH) / (ay * ay) + NoH * NoH;
                return 1.0 / max(PI * ax * ay * d * d, 1e-6);
            }

            float SO_Vis_SmithJointApprox(float a, float NoV, float NoL)
            {
                float visV = NoL * (NoV * (1.0 - a) + a);
                float visL = NoV * (NoL * (1.0 - a) + a);
                return 0.5 / max(visV + visL, 1e-5);
            }

            // Charlie velvet/silk micro-fiber sheen NDF (Estevez & Kulla 2017)
            float SO_D_Charlie(float rough, float NoH)
            {
                float invR = 1.0 / max(rough * rough, 0.02);
                float cos2h = NoH * NoH;
                float sin2h = max(1.0 - cos2h, 0.0078125);
                return (2.0 + invR) * pow(sin2h, invR * 0.5) / (2.0 * PI);
            }

            // Procedural Marmoset-grade high-contrast studio lightbox + deep black flags environment (for Metallic parts)
            // Real chrome/forged steel gets its unmistakable metallic weight from razor-sharp dark flags right next to bright studio strips!
            float3 EvaluateStudioMetalEnv(float3 R, float rough, float rotSin, float rotCos)
            {
                float3 r = float3(R.x * rotCos - R.z * rotSin, R.y, R.x * rotSin + R.z * rotCos);

                // Deep dark-steel horizon flag + vertical side negative fill creates unmistakable dark-vs-gleam metallic rolls
                float horizonBand = exp(-pow((r.y + 0.06) / lerp(0.14, 0.46, rough), 2.0));
                float sideDarkFlag = exp(-pow((r.x - 0.18) / lerp(0.22, 0.52, rough), 2.0)) * saturate(1.0 - abs(r.y) * 1.15);
                float3 roomDark = lerp(float3(0.045, 0.055, 0.075), float3(0.19, 0.22, 0.27), saturate(r.y * 0.5 + 0.5));
                roomDark *= lerp(1.0, 0.12, horizonBand * (1.0 - rough * 0.45));
                roomDark *= lerp(1.0, 0.28, sideDarkFlag * (1.0 - rough * 0.5));

                // Softbox 1: Key overhead-left razor-crisp studio strip
                float3 l1Dir = normalize(float3(-0.52, 0.66, 0.54));
                float d1 = dot(r, l1Dir);
                float w1 = lerp(0.045, 0.34, rough);
                float strip1 = smoothstep(0.84 - w1, 0.965, d1);
                float core1 = pow(saturate(d1), lerp(56.0, 4.5, rough));

                // Softbox 2: Secondary cool-steel vertical rim strip (iconic blade & gauntlet cylindrical specular roll!)
                float3 l2Dir = normalize(float3(0.74, 0.28, -0.61));
                float d2 = dot(r, l2Dir);
                float strip2 = smoothstep(0.78 - w1, 0.95, d2);
                float core2 = pow(saturate(d2), lerp(44.0, 4.0, rough));

                // Softbox 3: Front-lower crisp accent bar (catches sword scabbard, waist ring & underside bevels)
                float3 l3Dir = normalize(float3(0.28, -0.32, 0.90));
                float d3 = dot(r, l3Dir);
                float strip3 = smoothstep(0.84 - w1, 0.965, d3);

                // Softbox 4: Cool sky top fill panel + controlled ground bounce
                float topPanel = smoothstep(0.42 - rough * 0.28, 0.88, r.y);
                float bottomBounce = smoothstep(-0.28, -0.88, r.y) * 0.22;

                return roomDark
                    + float3(3.45, 3.50, 3.65) * (strip1 * 1.05 + core1 * 0.95)
                    + float3(1.95, 2.12, 2.45) * (strip2 * 0.85 + core2 * 0.45)
                    + float3(1.55, 1.62, 1.75) * (strip3 * 0.65)
                    + float3(0.58, 0.68, 0.86) * (topPanel * 0.48)
                    + float3(0.26, 0.30, 0.36) * bottomBounce;
            }

            float3 EvaluateOutfitDirectLight(
                float3 L, float3 V, float3 N, float3 T, float3 B,
                float3 diffAlbedo, float3 F0, float rough, float metallic, float aniso,
                float clothMask, float3 sheenCol, float shadow)
            {
                float NoL_raw = dot(N, L);
                float NoL = saturate(NoL_raw);
                float softWrap = _ClothWrap * clothMask;
                float NoL_diff = saturate((NoL_raw + softWrap) / (1.0 + softWrap));

                if (NoL_diff <= 1e-4 && NoL <= 1e-4)
                    return 0;

                float NoV = max(dot(N, V), 1e-4);
                float3 H = normalize(V + L);
                float NoH = saturate(dot(N, H));
                float VoH = saturate(dot(V, H));
                float XoH = dot(T, H);
                float YoH = dot(B, H);

                // 1) Primary GGX (anisotropic on metallic brushed armor/blade, isotropic on silk/leather)
                float a = max(rough * rough, 0.002);
                float effAniso = aniso * metallic;
                float aspect = sqrt(1.0 - abs(effAniso) * 0.85);
                float ax = max(effAniso >= 0 ? a / aspect : a * aspect, 0.002);
                float ay = max(effAniso >= 0 ? a * aspect : a / aspect, 0.002);

                float D_main = SO_D_GGX_Aniso(ax, ay, NoH, XoH, YoH);
                float Vis_main = SO_Vis_SmithJointApprox(a, NoV, max(NoL, 1e-4));
                float3 F_main = SO_FresnelSchlick(F0, VoH);
                float specGain = lerp(_ClothSpecStrength, _DirectSpecStrength, metallic);
                float3 specMain = D_main * Vis_main * F_main * specGain;

                // 2) Secondary crisp bevel polish lobe (metallic blades & gilded armor trims only)
                float3 specEdge = 0;
                float edgeWeight = _EdgePolishStrength * 0.25 * metallic;
                if (edgeWeight > 1e-4 && NoL > 1e-4)
                {
                    float aEdge = max(_EdgePolishRough * _EdgePolishRough, 0.0004);
                    float D_edge = SO_D_GGX(aEdge * aEdge, NoH);
                    float Vis_edge = SO_Vis_SmithJointApprox(aEdge, NoV, NoL);
                    specEdge = D_edge * Vis_edge * F_main * edgeWeight * _DirectSpecStrength;
                }

                // 3) Silk / Velvet Charlie Micro-Fiber Sheen (non-metallic matte/satin cloth folds only!)
                float3 sheenTerm = 0;
                float clothRoughWeight = clothMask * smoothstep(0.24, 0.65, rough);
                if (clothRoughWeight > 1e-4 && _ClothSheenStrength > 1e-4 && NoL_diff > 1e-4)
                {
                    float D_sheen = SO_D_Charlie(_ClothSheenRoughness, NoH);
                    float Vis_sheen = 1.0 / max(4.0 * (NoL_diff + NoV - NoL_diff * NoV), 0.15);
                    sheenTerm = sheenCol * (D_sheen * Vis_sheen * _ClothSheenStrength * 0.35 * clothRoughWeight) * NoL_diff;
                }

                float3 diff = (diffAlbedo / PI) * (1.0 - F_main) * NoL_diff;
                float softShadow = lerp(_ShadowFloor, 1.0, shadow);

                return diff * softShadow + (min(specMain + specEdge, 10.0) * NoL + min(sheenTerm, 2.5)) * shadow;
            }

            half4 frag (Varyings IN, bool isFrontFace : SV_IsFrontFace) : SV_Target
            {
                float2 uv = IN.uv * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
                float4 baseSample = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uv);

                #ifdef _ALPHATEST_ON
                    clip(baseSample.a - _ClipThreshold);
                #endif

                float3 N_geom = normalize(IN.normalWS);
                if (!isFrontFace)
                    N_geom = -N_geom;

                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);
                float3 safeT = tanLenSq > 1e-6
                    ? (IN.tangentWS.xyz * rsqrt(tanLenSq))
                    : normalize(abs(N_geom.y) < 0.99 ? cross(float3(0, 1, 0), N_geom) : cross(float3(1, 0, 0), N_geom));
                float4 T_ws = float4(safeT, IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                float3x3 m_tangentToWorld = GetTangentToWorldMatrix(N_geom, T_ws);

                float4 maskMap = SAMPLE_TEXTURE2D(_T_MaskMap, SamplerState_Linear_Repeat, uv);
                float3 normalTS = UnpackNormal_K(_T_NormalMap, SamplerState_Linear_Repeat, uv, _NormalStrength);
                float3 N = normalize(mul(m_tangentToWorld, normalTS));

                float3 T = normalize(T_ws.xyz - N * dot(T_ws.xyz, N));
                float3 B = cross(N, T) * T_ws.w;
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);

                float rawMet = saturate(maskMap.r);
                // Crisp up semi-metallic armor plates (>0.32) so painted/anodized metal reads unmistakably metallic instead of gray plastic,
                // while leaving pure silk/cloth/bamboo (<0.30) completely untouched!
                float metallic = rawMet > 0.30 ? lerp(rawMet, smoothstep(0.24, 0.72, rawMet), 0.82) : rawMet;
                float clothMask = 1.0 - metallic;
                float aoRaw = saturate(maskMap.g);
                float ao = lerp(1.0, pow(aoRaw, _AOContrast), saturate(_AOStrength));
                float smoothRaw = saturate(maskMap.a);

                // Separate physical roughness calibration for polished/brushed metal vs silk/leather/bamboo
                float metalRough = lerp(_MetalRoughMax, _MetalRoughMin, smoothRaw);
                float clothRough = lerp(_ClothRoughMax, _ClothRoughMin, smoothRaw);
                float rough = lerp(clothRough, metalRough, metallic);

                // Rich color fidelity: full true fabric color on cloth, enriched metallic F0 & gold chroma on metal
                float3 rawBase = baseSample.rgb * _BaseColor.rgb;
                float baseLuma = Luminance_K(rawBase);
                float3 richMetal = lerp(baseLuma.xxx, rawBase, _MetalSatBoost) * _MetalF0Boost;
                // Ensure bare steel/silver never looks overly dull dark gray under high-contrast studio flags
                richMetal = lerp(richMetal, pow(max(richMetal, 1e-4), 0.92), 0.35);
                float3 albedo = saturate(lerp(rawBase, richMetal, metallic));

                float3 diffAlbedo = albedo * clothMask;
                float3 F0 = lerp(float3(0.04, 0.04, 0.04), albedo, metallic);
                // Silk sheen inherits subtle fabric base hue blended with sheen tint (never chalky white on dark cloth!)
                float3 sheenCol = lerp(rawBase * 0.65 + 0.35, float3(1, 1, 1), 0.45) * _ClothSheenColor.rgb;

                // 1) Direct Lighting (Multi-Directional + Punctual Lights)
                float2 posSS = IN.pos.xy / _ScreenParams.xy;
                HDShadowContext shadowContext = InitShadowContext();
                float3 directCol = 0;

                uint dirCount = min(_DirectionalLightCount, 4u);
                for (uint dl = 0; dl < dirCount; ++dl)
                {
                    DirectionalLightData lightData = _DirectionalLightDatas[dl];
                    float3 L = -lightData.forward;

                    float shadow = 1.0;
                    #if defined(RECEIVE_DIRECTIONAL_SHADOW)
                        if (lightData.shadowIndex >= 0)
                        {
                            shadow = GetDirectionalShadowAttenuation(shadowContext,
                                IN.pos.xy, IN.posWS, N_geom,
                                lightData.shadowIndex, L);
                        }
                    #endif
                    float3 lightCol = lightData.color.rgb * lightData.lightDimmer;
                    directCol += EvaluateOutfitDirectLight(
                        L, V, N, T, B, diffAlbedo, F0, rough, metallic, _Anisotropy,
                        clothMask, sheenCol, shadow) * lightCol;
                }

                uint pCount = min(_PunctualLightCount, 8u);
                for (uint pl = 0; pl < pCount; ++pl)
                {
                    LightData pLight = _LightDatas[pl];
                    if (pLight.lightType != GPULIGHTTYPE_POINT && pLight.lightType != GPULIGHTTYPE_SPOT)
                        continue;

                    float3 lightToSample = IN.posWS - pLight.positionRWS;
                    float distSq = max(dot(lightToSample, lightToSample), 0.02);
                    float distRcp = rsqrt(distSq);
                    float dist = distSq * distRcp;
                    float distProj = dot(lightToSample, pLight.forward);

                    float atten = PunctualLightAttenuation(float4(dist, distSq, distRcp, distProj),
                        pLight.rangeAttenuationScale, pLight.rangeAttenuationBias,
                        pLight.angleScale, pLight.angleOffset);

                    if (atten > 1e-4)
                    {
                        float3 L = -lightToSample * distRcp;
                        float3 lightCol = pLight.color.rgb * (pLight.lightDimmer * atten * 0.25);
                        lightCol = lightCol / (1.0 + lightCol * 0.2);
                        directCol += EvaluateOutfitDirectLight(
                            L, V, N, T, B, diffAlbedo, F0, rough, metallic, _Anisotropy,
                            clothMask, sheenCol, 1.0) * lightCol;
                    }
                }

                // 2) Environment Reflection:
                //    - Metallic pixels get contrasted Sky + Studio Chrome/Gold Lightbox + Sharp Bevel Glint
                //    - Cloth/Leather pixels get natural physically accurate Sky IBL + soft silk grazing rim sheen
                float3 anisoDir = _Anisotropy >= 0 ? B : T;
                float3 anisoT = cross(anisoDir, V);
                float3 anisoN = normalize(cross(anisoT, anisoDir));
                float3 bentN = normalize(lerp(N, anisoN, abs(_Anisotropy) * 0.45 * metallic));
                float3 R = reflect(-V, bentN);

                float envMip = PerceptualRoughnessToMipmapLevel(rough);
                float3 skyRaw = SampleSkyTexture(R, envMip, 0).rgb * _EnvSkyStrength;

                // Contrast-shape sky + blend studio lightbox strictly on metallic areas (so cloth never turns glossy!)
                float3 envIrradiance = skyRaw;
                if (metallic > 1e-4)
                {
                    float skyLuma = max(Luminance_K(skyRaw), 1e-4);
                    float contrastedLuma = pow(skyLuma, _StudioContrast) * lerp(1.0, 1.45, saturate(skyLuma));
                    float3 skyContrasted = skyRaw * (contrastedLuma / skyLuma);

                    float studioSin, studioCos;
                    sincos(_StudioRotation, studioSin, studioCos);
                    float3 studioEnv = EvaluateStudioMetalEnv(R, rough, studioSin, studioCos) * _StudioIntensity;
                    float3 metalEnv = lerp(skyContrasted, studioEnv, _StudioBlend);

                    float envEdgeWeight = _EdgePolishStrength * 0.28 * metallic;
                    if (envEdgeWeight > 1e-4)
                    {
                        float3 R_sharp = reflect(-V, N);
                        metalEnv += EvaluateStudioMetalEnv(R_sharp, _EdgePolishRough, studioSin, studioCos) * (_StudioIntensity * envEdgeWeight);
                    }
                    envIrradiance = lerp(skyRaw, metalEnv, metallic);
                }

                float NoV = saturate(dot(N, V));
                // Full sharp metallic Fresnel on steel/gold (crisp cold edge glint!) + roughness-attenuated Fresnel on cloth
                float3 envF_cloth = SO_FresnelSchlickRoughness(F0, NoV, rough);
                float3 envF_metal = SO_FresnelSchlick(F0, NoV);
                float3 envF = lerp(envF_cloth, envF_metal, metallic);
                float specAO = saturate(pow(NoV + ao, exp2(-16.0 * rough - 1.0)) - 1.0 + ao);
                float3 envSpec = envIrradiance * envF * lerp(ao, specAO, lerp(0.60, 0.80, metallic)) * lerp(_ClothSpecStrength, 1.0, metallic);

                // Diffuse SH + Ambient Silk Grazing Rim Sheen for non-metallic cloth & bamboo
                float3 irradianceSH = max(EvaluateLightProbe(N), 0.0);
                float3 envDiff = irradianceSH * diffAlbedo * ao * _ClothEnvDiffuse;

                float clothRoughWeight = clothMask * smoothstep(0.24, 0.65, rough);
                float grazing = pow(1.0 - NoV, 3.4);
                float3 envSheen = irradianceSH * sheenCol * (grazing * _ClothSheenStrength * 0.38 * clothRoughWeight) * ao;

                float3 col = directCol * lerp(1.0, ao, 0.72) + envSpec + envDiff + envSheen;
                return half4(col, 1.0);
            }

            ENDHLSL
        }
    }
}

Shader "PRC/Violet_TopGem"
{
    Properties
    {
        [Header(Textures HDRP MaskMap)]
        [Space(8)]
        _BaseColorMap ("Base Color (RGBA)", 2D) = "white" {}
        _BaseColor ("Global Tint", Color) = (1, 1, 1, 1)
        _T_MaskMap ("Mask Map (R:Met G:AO A:Smooth)", 2D) = "white" {}
        _T_NormalMap ("Normal Map", 2D) = "bump" {}
        _NormalStrength ("Normal Scale", Range(0, 3)) = 1.1
        _AlphaCutoff ("Lace Alpha Cutoff", Range(0, 1)) = 0.35

        [Space(14)]
        [Header(Emerald Brooch Gem Cubemap Optics)]
        [NoScaleOffset] _T_GemCubeMap ("Gem / Gold Reflection Cubemap", CUBE) = "" {}
        [Toggle(USE_GEM_CUBEMAP)] _UseGemCubeMap ("Use Custom Cubemap (Else Scene Sky)", Float) = 1
        _CubeRotation ("Cubemap Rotation", Range(0, 6.283)) = 1.25
        _CubeExposure ("Cubemap Exposure", Range(0.1, 4.0)) = 1.45
        _GemDeepColor ("Emerald Deep Abyss", Color) = (0.001, 0.015, 0.004, 1)
        _GemCoreColor ("Emerald Transmission Tint", Color) = (0.0, 0.85, 0.12, 1)
        _GemFireColor ("Emerald TIR Caustic Tint", Color) = (0.02, 1.0, 0.16, 1)
        _GemIOR ("Emerald IOR", Range(1.3, 2.1)) = 1.68
        _GemAbsorption ("Emerald Optical Density", Range(0.5, 8.0)) = 3.2
        _GemDepth ("Internal Parallax Depth", Range(0.0, 0.25)) = 0.095
        _GemCausticStrength ("Internal TIR Bounce Strength", Range(0, 4)) = 1.85
        _GemRoughness ("Gem Surface Mirror Roughness", Range(0.005, 0.08)) = 0.012
        _GemSpecStrength ("Gem Pinpoint Catchlight", Range(0, 6)) = 3.2
        _GemStudioReflect ("Gem Outer Glass Cubemap Reflect", Range(0, 3)) = 1.35

        [Space(14)]
        [Header(Antique 24K Gold Brooch Frame and Leaves)]
        _GoldTint ("Gold Color Richness", Color) = (1.15, 0.92, 0.56, 1)
        _GoldRoughMin ("Gold Polished Roughness Min", Range(0.04, 0.35)) = 0.11
        _GoldRoughMax ("Gold Satin Roughness Max", Range(0.15, 0.6)) = 0.28
        _GoldStudioBlend ("Gold Studio Lightbox Blend", Range(0, 1)) = 0.72
        _GoldStudioIntensity ("Gold Reflection Intensity", Range(0, 3)) = 1.45
        _StudioRotation ("Studio Reflection Rotation", Range(0, 6.283)) = 0.65

        [Space(14)]
        [Header(Velvet Coat and Baroque Lace Cloth)]
        _ClothRoughness ("Cloth Matte Roughness", Range(0.45, 0.98)) = 0.84
        _ClothSheenStrength ("Velvet Rim Sheen", Range(0, 1.5)) = 0.38
        _ClothSheenColor ("Velvet Sheen Tint", Color) = (0.68, 0.76, 0.92, 1)
        _AOStrength ("Fold AO Strength", Range(0, 1.5)) = 0.95
        _EnvDiffuseStrength ("Env Diffuse Strength", Range(0, 2.5)) = 1.05
        _ShadowFloor ("Soft Cloth Shadow Floor", Range(0, 0.6)) = 0.22

        [Space(12)]
        [Toggle(RECEIVE_DIRECTIONAL_SHADOW)] _ReceiveDirectionalShadow ("Receive Directional Shadow", Float) = 1

        // Alpha Clip Shadow support for HDRP ShadowCaster
        [HideInInspector] _AlphaRemapMin ("AlphaRemapMin", Float) = 0.0
        [HideInInspector] _AlphaRemapMax ("AlphaRemapMax", Float) = 1.0
        [HideInInspector] _UseShadowThreshold ("_UseShadowThreshold", Float) = 1.0
        [HideInInspector] _UVMappingMask ("_UVMappingMask", Color) = (1, 0, 0, 0)
        _AlphaCutoffShadow ("Shadow Alpha Cutoff", Range(0, 1)) = 0.45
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
            "Queue" = "AlphaTest"
            "RenderType" = "TransparentCutout"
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

            #define _ALPHATEST_ON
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
            #pragma multi_compile_fragment USE_GEM_CUBEMAP _

            // Punctual/Area shadows are not sampled in this shader; single defaults eliminate 6x unused variants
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
            TEXTURECUBE(_T_GemCubeMap);
            float _NormalStrength;

            float _CubeRotation;
            float _CubeExposure;
            float4 _GemDeepColor;
            float4 _GemCoreColor;
            float4 _GemFireColor;
            float _GemIOR;
            float _GemAbsorption;
            float _GemDepth;
            float _GemCausticStrength;
            float _GemRoughness;
            float _GemSpecStrength;
            float _GemStudioReflect;

            float4 _GoldTint;
            float _GoldRoughMin;
            float _GoldRoughMax;
            float _GoldStudioBlend;
            float _GoldStudioIntensity;
            float _StudioRotation;

            float _ClothRoughness;
            float _ClothSheenStrength;
            float4 _ClothSheenColor;
            float _AOStrength;
            float _EnvDiffuseStrength;
            float _ShadowFloor;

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

            float3 VT_FresnelSchlick(float3 F0, float cosTheta)
            {
                float f = pow(saturate(1.0 - cosTheta), 5.0);
                return F0 + (1.0 - F0) * f;
            }

            float VT_D_GGX(float a2, float NoH)
            {
                float d = (NoH * a2 - NoH) * NoH + 1.0;
                return a2 / max(PI * d * d, 1e-6);
            }

            float VT_Vis_SmithJointApprox(float a, float NoV, float NoL)
            {
                float visV = NoL * (NoV * (1.0 - a) + a);
                float visL = NoV * (NoL * (1.0 - a) + a);
                return 0.5 / max(visV + visL, 1e-5);
            }

            float3 RotateDirY(float3 d, float rot)
            {
                float s, c;
                sincos(rot, s, c);
                return float3(d.x * c - d.z * s, d.y, d.x * s + d.z * c);
            }

            float3 SampleGemEnvironment(float3 dir, float mip, float rot)
            {
                float3 r = RotateDirY(normalize(dir), rot);
                #ifdef USE_GEM_CUBEMAP
                    return SAMPLE_TEXTURECUBE_LOD(_T_GemCubeMap, SamplerState_Linear_Clamp, r, mip).rgb * _CubeExposure;
                #else
                    return SampleSkyTexture(r, mip, 0).rgb * _CubeExposure;
                #endif
            }

            // High-contrast studio environment strips for polished 24K gold & mirror-sharp emerald catchlights
            float3 EvaluateStudioReflect(float3 R, float rough, float rot)
            {
                float s, c;
                sincos(rot, s, c);
                float3 r = float3(R.x * c - R.z * s, R.y, R.x * s + R.z * c);

                float horizonDark = exp(-pow((r.y + 0.03) / lerp(0.16, 0.50, rough), 2.0));
                float3 baseRoom = lerp(float3(0.08, 0.09, 0.11), float3(0.24, 0.27, 0.32), saturate(r.y * 0.5 + 0.5));
                baseRoom *= lerp(1.0, 0.22, horizonDark * (1.0 - rough * 0.5));

                float w = lerp(0.035, 0.35, rough);
                // Primary bright studio window highlight
                float3 l1 = normalize(float3(-0.52, 0.66, 0.54));
                float d1 = dot(r, l1);
                float box1 = smoothstep(0.86 - w, 0.965, d1);
                float core1 = pow(saturate(d1), lerp(72.0, 5.0, rough));

                // Secondary sharp studio rim strip
                float3 l2 = normalize(float3(0.68, 0.38, -0.62));
                float d2 = dot(r, l2);
                float box2 = smoothstep(0.82 - w, 0.955, d2);

                // Subtle fill panel above
                float topGlow = smoothstep(0.42 - rough * 0.25, 0.88, r.y);

                return baseRoom
                    + float3(3.2, 3.2, 3.25) * (box1 + core1 * 0.9)
                    + float3(1.8, 1.9, 2.1) * (box2 * 0.75)
                    + float3(0.55, 0.65, 0.80) * (topGlow * 0.45);
            }

            // Smooth value noise for organic emerald internal crystal veins & refracted caustic ribbons
            float VT_Hash21(float2 p)
            {
                p = frac(p * float2(123.34, 456.21));
                p += dot(p, p + 45.32);
                return frac(p.x * p.y);
            }

            float VT_Noise2D(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                f = f * f * (3.0 - 2.0 * f);
                float a = VT_Hash21(i);
                float b = VT_Hash21(i + float2(1.0, 0.0));
                float c = VT_Hash21(i + float2(0.0, 1.0));
                float d = VT_Hash21(i + float2(1.0, 1.0));
                return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
            }

            float VT_EmeraldVeins(float2 uv)
            {
                float2 p = uv * 42.0;
                float n1 = VT_Noise2D(p);
                float n2 = VT_Noise2D(p * 2.15 + float2(n1 * 2.4, -n1 * 1.9));
                float n3 = VT_Noise2D(p * 4.5 + float2(-n2 * 1.8, n2 * 2.2));
                // Ridged swirling crystalline emerald filaments (matches Marmoset internal glass caustics!)
                float ridge = 1.0 - abs(n2 * 2.0 - 1.0);
                return saturate(pow(ridge, 2.2) * 0.72 + n3 * 0.38);
            }

            // Deep dark-pool cabochon emerald optics: dark abyssal core + crisp concentric TIR emerald ribbons!
            float3 EvaluateEmeraldCabochonDirect(
                float2 uvDeep, float2 uvMid, float3 refractDirWS, float3 N_geom, float3 V, float3 L,
                float NoV, float veinsDeep, float veinsMid, float innerBright)
            {
                // Total Internal Reflection (TIR) crescent along sloped cabochon wall (dark in center & far shadow!)
                float outerSlope = smoothstep(0.18, 0.50, 1.0 - NoV) * smoothstep(0.95, 0.58, 1.0 - NoV);
                // Directional light refraction sweeps bright emerald crescent across the opposite/side inner wall
                float3 refrBounce = reflect(refractDirWS, -N_geom);
                float causticSweep = pow(saturate(dot(refrBounce, L) * 0.55 + 0.45), 3.2);
                float sideSweep = pow(saturate(dot(normalize(-V + N_geom * 1.5), L) * 0.5 + 0.5), 2.4);

                // Concentric inner ring (double internal bounce around dark abyssal center)
                float innerRing = exp(-pow((NoV - 0.80) / 0.11, 2.0)) * (0.35 + 0.65 * veinsDeep);
                // Crisp swirling ribbon along the curved wall
                float outerRibbon = outerSlope * (0.28 + 0.95 * veinsMid) * (0.25 + 0.95 * causticSweep);

                // Keep deep center dark emerald-black; only light up crisp ribbons & focal spot!
                float focalSpot = pow(saturate(dot(normalize(N_geom * 0.6 - refractDirWS), L)), 7.0) * (0.4 + 0.6 * innerBright);

                float3 midGlow = _GemCoreColor.rgb * (outerSlope * 0.45 + innerRing * 0.75) * (0.35 + 0.65 * sideSweep);
                float3 sharpFire = _GemFireColor.rgb * (outerRibbon * 0.58 + innerRing * 0.42 + focalSpot * 0.75) * _GemCausticStrength;

                // Soft-clamp saturated emerald BEFORE ACES so it stays jewel-pure emerald and NEVER washes into mint milk!
                float3 totalInternal = midGlow + sharpFire;
                return totalInternal / (1.0 + totalInternal * 0.75);
            }

            half4 frag (Varyings IN, FRONT_FACE_TYPE isFrontFace : FRONT_FACE_SEMANTIC) : SV_Target
            {
                float2 uv = IN.uv * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;
                float4 baseSample = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uv);
                clip(baseSample.a - _AlphaCutoff);

                float3 rawAlbedo = baseSample.rgb * _BaseColor.rgb;
                float4 maskMap = SAMPLE_TEXTURE2D(_T_MaskMap, SamplerState_Linear_Repeat, uv);
                float maskMet = saturate(maskMap.r);
                float maskAO = saturate(maskMap.g);
                float maskSm = saturate(maskMap.a);
                float ao = lerp(1.0, maskAO, saturate(_AOStrength));

                // Double-sided safe normal + tangent basis
                float signFace = IS_FRONT_VFACE(isFrontFace, 1.0, -1.0);
                float3 N_geom = normalize(IN.normalWS) * signFace;
                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);
                float3 safeT = tanLenSq > 1e-6
                    ? (IN.tangentWS.xyz * rsqrt(tanLenSq))
                    : normalize(abs(N_geom.y) < 0.99 ? cross(float3(0, 1, 0), N_geom) : cross(float3(1, 0, 0), N_geom));
                float4 T_ws = float4(safeT, IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                float3x3 m_tangentToWorld = GetTangentToWorldMatrix(N_geom, T_ws);
                float3x3 m_worldToTangent = transpose(m_tangentToWorld);

                float3 normalTS = UnpackNormal_K(_T_NormalMap, SamplerState_Linear_Repeat, uv, _NormalStrength);
                float3 N = normalize(mul(m_tangentToWorld, normalTS));
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);
                float NoV = saturate(dot(N, V));

                // =========================================================================
                // 1) Pixel-accurate 3-Material Partition (Emerald Gem / 24K Gold / Cloth)
                // =========================================================================
                // Emerald Gem: uniquely characterized in T_Violet_Top by high MaskMap.A (>0.65) + teal-green hue (G > R)
                float gemHue = smoothstep(0.005, 0.055, rawAlbedo.g - rawAlbedo.r) * smoothstep(0.015, 0.06, rawAlbedo.b);
                float gemMask = smoothstep(0.60, 0.78, maskSm) * gemHue;

                // Antique Gold (brooch frame, lapel laurel leaf, golden buttons): warm metallic non-gem pixels
                float goldHue = smoothstep(0.03, 0.12, rawAlbedo.r - rawAlbedo.b) * smoothstep(0.01, 0.06, rawAlbedo.g - rawAlbedo.b);
                float goldMask = saturate(smoothstep(0.32, 0.65, maskMet) * goldHue * (1.0 - gemMask));

                // Red ribbon silk & subtle metallic fabric accents (non-gold, non-gem)
                float clothMask = saturate(1.0 - gemMask - goldMask);

                // =========================================================================
                // 2) Prepare per-material physical parameters
                // =========================================================================
                // Cloth / Ribbon / Lace
                float clothMetallic = saturate(maskMet * 0.25); // keep red ribbon softly silky, never harsh metal
                float clothRough = clamp(lerp(_ClothRoughness, max(_ClothRoughness - 0.35, 0.35), maskSm), 0.32, 0.98);
                float3 clothDiff = rawAlbedo * (1.0 - clothMetallic);
                float3 clothF0 = lerp(float3(0.035, 0.035, 0.038), rawAlbedo, clothMetallic);

                // Antique 24K Gold (overrides broken sandpaper MaskMap.A=4 on brooch frame!)
                float goldRough = lerp(_GoldRoughMax, _GoldRoughMin, saturate(maskSm * 0.65 + 0.35));
                float3 goldF0 = saturate(max(rawAlbedo, float3(0.55, 0.38, 0.14)) * _GoldTint.rgb);

                // Emerald Gem (strips broken MaskMap.R=255 metallic flag -> pure high-IOR dielectric crystal!)
                float gemRough = clamp(_GemRoughness, 0.006, 0.08);
                float iorF0 = pow((_GemIOR - 1.0) / (_GemIOR + 1.0), 2.0);
                float3 gemF0 = iorF0.xxx; // Pure white glass Fresnel (~0.064 at normal incidence)

                // Precompute UV derivatives outside branch for artifact-free mip filtering on gem bezel boundary
                float2 uvDdx = ddx(uv);
                float2 uvDdy = ddy(uv);

                // Dual-layer Snell refraction parallax & secondary 4K lookup: skip completely on non-gem pixels (~95%+ of coat!)
                float3 refractDirWS = 0;
                float2 uvGemMid = uv;
                float2 uvGemDeep = uv;
                float innerBright = 0.0;
                float veinsMid = 0.0;
                float veinsDeep = 0.0;
                float3 gemBodyBase = 0;
                [branch]
                if (gemMask > 0.001)
                {
                    float eta = 1.0 / max(_GemIOR, 1.05);
                    float sin2T = eta * eta * (1.0 - NoV * NoV);
                    float cosT = sqrt(max(1.0 - sin2T, 1e-4));
                    refractDirWS = normalize(-eta * V + (eta * NoV - cosT) * N_geom);
                    float3 refractDirTS = mul(m_worldToTangent, refractDirWS);
                    float2 gemStepUV = (refractDirTS.xy / max(-refractDirTS.z, 0.28)) * _GemDepth;
                    uvGemMid = uv + clamp(gemStepUV * 0.55, -0.04, 0.04);
                    uvGemDeep = uv + clamp(gemStepUV * 1.25, -0.075, 0.075);

                    float3 innerTex = SAMPLE_TEXTURE2D_GRAD(_BaseColorMap, SamplerState_Linear_Repeat, uvGemMid, uvDdx, uvDdy).rgb;
                    innerBright = saturate(Luminance_K(innerTex) * 2.0);
                    veinsMid = VT_EmeraldVeins(uvGemMid);
                    veinsDeep = VT_EmeraldVeins(uvGemDeep + float2(0.17, 0.31));

                    // Deep dark forest-black abyssal emerald base (70% of jewel stays rich dark glass so green ribbons POP!)
                    gemBodyBase = _GemDeepColor.rgb * (0.65 + 0.35 * innerBright);
                }

                // =========================================================================
                // 3) Direct Lighting Loop (Multi-Directional + Point/Spot Lights)
                // =========================================================================
                float2 posSS = IN.pos.xy / _ScreenParams.xy;
                HDShadowContext shadowContext = InitShadowContext();

                float3 clothDirect = 0;
                float3 goldDirect = 0;
                float3 gemDirect = 0;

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
                    float softShadow = lerp(_ShadowFloor, 1.0, shadow);

                    float NoL = saturate(dot(N, L));
                    float3 H = normalize(V + L);
                    float NoH = saturate(dot(N, H));
                    float VoH = saturate(dot(V, H));

                    // --- A) Cloth Direct (Wrap Diffuse + Soft Spec + Velvet Sheen) ---
                    if (clothMask > 0.001)
                    {
                        float wrapNoL = saturate((dot(N, L) + 0.25) / 1.25);
                        float aC = clothRough * clothRough;
                        float D_c = VT_D_GGX(aC * aC, NoH);
                        float Vis_c = VT_Vis_SmithJointApprox(aC, max(NoV, 1e-4), max(NoL, 1e-4));
                        float3 F_c = VT_FresnelSchlick(clothF0, VoH);
                        float3 specC = D_c * Vis_c * F_c * NoL * shadow;

                        // Velvet grazing fabric sheen
                        float sheenTerm = pow(1.0 - NoV, 3.5) * wrapNoL * _ClothSheenStrength * 0.35;
                        float3 sheenCol = lerp(_ClothSheenColor.rgb, rawAlbedo * 1.35 + 0.1, 0.55);

                        clothDirect += ((clothDiff / PI) * wrapNoL * softShadow + specC + sheenCol * sheenTerm * softShadow) * lightCol;
                    }

                    // --- B) 24K Gold Direct (Dual-Lobe Polished Gold GGX) ---
                    if (goldMask > 0.001 && NoL > 1e-4)
                    {
                        float aG = max(goldRough * goldRough, 0.004);
                        float D_g = VT_D_GGX(aG * aG, NoH);
                        float Vis_g = VT_Vis_SmithJointApprox(aG, max(NoV, 1e-4), NoL);
                        float3 F_g = VT_FresnelSchlick(goldF0, VoH);

                        float aG2 = 0.003;
                        float D_g2 = VT_D_GGX(aG2 * aG2, NoH);
                        float Vis_g2 = VT_Vis_SmithJointApprox(aG2, max(NoV, 1e-4), NoL);

                        float3 specG = (D_g * Vis_g + D_g2 * Vis_g2 * 0.22) * F_g * NoL;
                        goldDirect += min(specG * 1.4, 12.0) * lightCol * lerp(0.18, 1.0, shadow);
                    }

                    // --- C) Emerald Gem Direct (Dark Abyss + Crisp Internal Emerald Ribbons + Diamond-Sharp White Catchlight!) ---
                    if (gemMask > 0.001)
                    {
                        float3 internalCaustic = EvaluateEmeraldCabochonDirect(
                            uvGemDeep, uvGemMid, refractDirWS, N_geom, V, L, NoV, veinsDeep, veinsMid, innerBright);

                        // Razor-sharp pure white crystal catchlight on outer convex dome
                        float aGem = max(gemRough * gemRough, 0.00008);
                        float D_gem = VT_D_GGX(aGem * aGem, NoH);
                        float Vis_gem = VT_Vis_SmithJointApprox(aGem, max(NoV, 1e-4), max(NoL, 1e-4));
                        float3 F_gem = VT_FresnelSchlick(gemF0, VoH);
                        float3 surfCatchlight = min(D_gem * Vis_gem * F_gem * NoL * _GemSpecStrength, 14.0) * lerp(0.45, 1.0, shadow);

                        // Scale lightCol gently on internal body so it never clips into pale mint-white
                        float3 softLight = lightCol / (1.0 + lightCol * 0.65);
                        gemDirect += (internalCaustic * softLight * lerp(0.5, 1.0, shadow)) + surfCatchlight * lightCol;
                    }
                }

                // Punctual Lights (Point / Spot)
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
                        lightCol = lightCol / (1.0 + lightCol * 0.22);

                        float NoL = saturate(dot(N, L));
                        float3 H = normalize(V + L);
                        float NoH = saturate(dot(N, H));
                        float VoH = saturate(dot(V, H));

                        if (clothMask > 0.001)
                        {
                            float wrapNoL = saturate((dot(N, L) + 0.25) / 1.25);
                            clothDirect += (clothDiff / PI) * wrapNoL * lightCol;
                        }
                        if (goldMask > 0.001 && NoL > 1e-4)
                        {
                            float aG = max(goldRough * goldRough, 0.004);
                            float3 specG = VT_D_GGX(aG * aG, NoH) * VT_Vis_SmithJointApprox(aG, max(NoV, 1e-4), NoL) * VT_FresnelSchlick(goldF0, VoH) * NoL;
                            goldDirect += min(specG * 1.3, 8.0) * lightCol;
                        }
                        if (gemMask > 0.001)
                        {
                            float3 internalCaustic = EvaluateEmeraldCabochonDirect(
                                uvGemDeep, uvGemMid, refractDirWS, N_geom, V, L, NoV, veinsDeep, veinsMid, innerBright);
                            float aGem = max(gemRough * gemRough, 0.00008);
                            float3 surfCatch = min(VT_D_GGX(aGem * aGem, NoH) * VT_Vis_SmithJointApprox(aGem, max(NoV, 1e-4), max(NoL, 1e-4)) * VT_FresnelSchlick(gemF0, VoH) * NoL * _GemSpecStrength, 10.0);
                            gemDirect += (internalCaustic * 0.5 + surfCatch) * lightCol;
                        }
                    }
                }

                // =========================================================================
                // 4) Environment Lighting (Per-Material IBL + Studio Reflections, branched per mask!)
                // =========================================================================
                float3 R = reflect(-V, N);

                // Cloth Env
                float3 clothFinal = 0;
                [branch]
                if (clothMask > 1e-4)
                {
                    float3 irradianceSH = max(EvaluateLightProbe(N), 0.0);
                    float3 clothEnvDiff = irradianceSH * clothDiff * ao * _EnvDiffuseStrength;
                    float3 clothSky = SampleSkyTexture(R, PerceptualRoughnessToMipmapLevel(clothRough), 0).rgb;
                    float3 clothEnvSpec = clothSky * VT_FresnelSchlick(clothF0, NoV) * (1.0 - clothRough) * ao * 0.65;
                    float3 clothSheenEnv = irradianceSH * lerp(_ClothSheenColor.rgb, rawAlbedo * 1.4, 0.5) * pow(1.0 - NoV, 4.0) * _ClothSheenStrength * 0.25 * ao;
                    clothFinal = clothDirect * lerp(1.0, ao, 0.8) + clothEnvDiff + clothEnvSpec + clothSheenEnv;
                }

                // Antique 24K Gold Env (High-contrast Studio Lightbox + Contrasted Sky!)
                float3 goldFinal = 0;
                [branch]
                if (goldMask > 1e-4)
                {
                    float3 goldSkyRaw = SampleSkyTexture(R, PerceptualRoughnessToMipmapLevel(goldRough), 0).rgb;
                    float gLuma = max(Luminance_K(goldSkyRaw), 1e-4);
                    float3 goldSky = goldSkyRaw * (pow(gLuma, 1.75) / gLuma);
                    float3 goldStudio = EvaluateStudioReflect(R, goldRough, _StudioRotation) * _GoldStudioIntensity;
                    float3 goldEnvIrr = lerp(goldSky, goldStudio, _GoldStudioBlend);
                    float goldAO = pow(ao, 1.6);
                    goldFinal = goldDirect * lerp(1.0, goldAO, 0.7) + goldEnvIrr * VT_FresnelSchlick(goldF0, NoV) * goldAO;
                }

                // Emerald Gem Env (TRUE 3-Ray Cubemap Crystal Optics — skipped entirely for ~98% non-gem coat pixels!)
                float3 gemFinal = 0;
                [branch]
                if (gemMask > 0.001)
                {
                    float3 R_geom = reflect(-V, N_geom);

                    // 1) Subtle crystal micro-distortion inside the emerald for organic jewel facets
                    float3 backNormalPerturb = normalize(N_geom + (T_ws.xyz * (veinsMid - 0.5) + cross(N_geom, T_ws.xyz) * (veinsDeep - 0.5)) * 0.22);

                    // Ray A: Deep refracted transmission through crystal body (Beer-Lambert exponential absorption turns bright spots pure emerald & shadows abyssal black!)
                    float3 cubeRefractRaw = SampleGemEnvironment(refractDirWS, 0.55, _CubeRotation);
                    float crLuma = max(Luminance_K(cubeRefractRaw), 1e-4);
                    // High-contrast jewel curve: dark forest/shadows drop to deep black pool, bright sky gaps glow pure emerald!
                    float3 cubeRefract = cubeRefractRaw * (pow(crLuma, 1.65) / crLuma);
                    float pathThickness = lerp(0.55, 1.35, saturate(NoV * 0.85 + 0.15));
                    float3 beerTransmit = exp(-float3(3.6, 0.32, 2.8) * (_GemAbsorption * pathThickness * 0.45));
                    float3 refractedBody = cubeRefract * beerTransmit * _GemCoreColor.rgb * (0.45 + 0.85 * veinsMid);

                    // Ray B: Internal Total Internal Reflection (TIR) off the curved back-cup of the cabochon!
                    float3 innerBounceDir = reflect(refractDirWS, -backNormalPerturb);
                    float3 cubeTIRRaw = SampleGemEnvironment(innerBounceDir, 0.25, _CubeRotation);
                    float tirLuma = max(Luminance_K(cubeTIRRaw), 1e-4);
                    float3 cubeTIR = cubeTIRRaw * (pow(tirLuma, 1.95) / tirLuma);
                    float slopeWallMask = smoothstep(0.14, 0.52, 1.0 - NoV) * smoothstep(0.98, 0.60, 1.0 - NoV);
                    float innerRingMask = exp(-pow((NoV - 0.78) / 0.11, 2.0));
                    float3 beerTIR = exp(-float3(3.0, 0.18, 2.2) * (_GemAbsorption * 0.35));
                    float3 tirCaustic = cubeTIR * beerTIR * _GemFireColor.rgb * (0.28 + 0.95 * slopeWallMask + 0.65 * innerRingMask) * (0.5 + 0.7 * veinsDeep) * _GemCausticStrength;

                    // Combine interior & soft-clamp BEFORE ACES so emerald never bleaches into pale mint-white
                    float3 gemInteriorRaw = gemBodyBase + refractedBody + tirCaustic;
                    float3 gemInteriorEnv = gemInteriorRaw / (1.0 + gemInteriorRaw * 0.80);

                    // Ray C: Razor-sharp Mip-0 outer crystal glass reflection (real Cubemap mirror reflection over dark emerald abyss!)
                    float3 cubeOuterRaw = SampleGemEnvironment(R_geom, 0.0, _CubeRotation);
                    float coLuma = max(Luminance_K(cubeOuterRaw), 1e-4);
                    float3 cubeOuterSharp = cubeOuterRaw * (pow(coLuma, 1.75) / coLuma);
                    float3 gemStudioRefl = EvaluateStudioReflect(R_geom, gemRough, _StudioRotation);
                    float3 outerGlassSrc = max(lerp(cubeOuterSharp, gemStudioRefl, 0.30) - 0.08, 0.0);
                    float glassFre = gemF0.r + (1.0 - gemF0.r) * pow(1.0 - NoV, 4.2);
                    float3 gemOuterRefl = outerGlassSrc * glassFre * _GemStudioReflect;

                    // Subtle icy glass dome rim catch right inside gold bezel
                    float3 gemEdgeRim = lerp(float3(0.42, 0.80, 0.92), cubeOuterSharp + 0.2, 0.5) * pow(1.0 - NoV, 5.0) * 0.45;
                    gemFinal = gemDirect * 0.45 + gemInteriorEnv * (1.0 - glassFre * 0.65) + gemOuterRefl + gemEdgeRim;
                }

                // Combine the 3 seamlessly masked materials
                float3 col = clothFinal * clothMask + goldFinal * goldMask + gemFinal * gemMask;
                return half4(col, 1.0);
            }

            ENDHLSL
        }
    }
}

Shader "PRC/Violet_Metal"
{
    Properties
    {
        [Header(Textures HDRP MaskMap)]
        [Space(8)]
        _BaseColorMap ("Base Color", 2D) = "white" {}
        _BaseColor ("Metal Tint", Color) = (0.98, 0.99, 1.02, 1)
        _T_MaskMap ("Mask Map (R:Met G:AO A:Smooth)", 2D) = "white" {}
        _T_NormalMap ("Normal Map", 2D) = "bump" {}
        _NormalStrength ("Normal Scale", Range(0, 3)) = 1.1

        [Space(14)]
        [Header(Brushed Chrome Steel Optics)]
        _MetalRoughMin ("Polished Roughness Min", Range(0.02, 0.4)) = 0.09
        _MetalRoughMax ("Brushed Roughness Max", Range(0.15, 0.8)) = 0.34
        _Anisotropy ("Brushed Anisotropy", Range(-0.85, 0.85)) = 0.42
        _EdgePolishStrength ("Sharp Edge Polish Lobe", Range(0, 2.5)) = 0.85
        _EdgePolishRough ("Edge Polish Roughness", Range(0.015, 0.18)) = 0.045
        _MetalF0Boost ("Chrome Reflectance Boost", Range(0.5, 1.5)) = 1.05
        _AOStrength ("Crevice AO Strength", Range(0, 1.5)) = 1.05
        _AOContrast ("Crevice AO Contrast", Range(1.0, 4.0)) = 2.1

        [Space(14)]
        [Header(Dark Mechanical Joints)]
        _JointTint ("Joint Gunmetal Tint", Color) = (0.18, 0.19, 0.21, 1)
        _JointRoughness ("Joint Satin Roughness", Range(0.15, 0.85)) = 0.36

        [Space(14)]
        [Header(High Contrast Studio Reflection)]
        _StudioBlend ("Studio Lightbox Blend", Range(0, 1)) = 0.72
        _StudioIntensity ("Studio Reflection Intensity", Range(0, 3)) = 1.35
        _StudioContrast ("Metal Contrast Curve", Range(0.8, 3.0)) = 1.85
        _StudioRotation ("Studio Lightbox Rotation", Range(0, 6.283)) = 0.65
        _EnvSkyStrength ("Real Sky Reflection Weight", Range(0, 2.5)) = 0.85
        _DirectSpecStrength ("Direct Light Specular", Range(0, 3)) = 1.35
        _ShadowFloor ("Shadow Ambient Floor", Range(0, 0.6)) = 0.12

        [Space(12)]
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

            Cull Back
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

            Cull Back
            ZWrite On
            ZTest LEqual

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #pragma multi_compile_fragment DIRECTIONAL_SHADOW_LOW DIRECTIONAL_SHADOW_MEDIUM DIRECTIONAL_SHADOW_HIGH
            #pragma multi_compile_fragment RECEIVE_DIRECTIONAL_SHADOW _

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
            float _NormalStrength;

            // _Anisotropy is already declared in HDRP LitProperties.hlsl
            float _MetalRoughMin;
            float _MetalRoughMax;
            float _EdgePolishStrength;
            float _EdgePolishRough;
            float _MetalF0Boost;
            float _AOStrength;
            float _AOContrast;

            float4 _JointTint;
            float _JointRoughness;

            float _StudioBlend;
            float _StudioIntensity;
            float _StudioContrast;
            float _StudioRotation;
            float _EnvSkyStrength;
            float _DirectSpecStrength;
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

            float3 VM_FresnelSchlick(float3 F0, float cosTheta)
            {
                float f = pow(saturate(1.0 - cosTheta), 5.0);
                return F0 + (1.0 - F0) * f;
            }

            float VM_D_GGX(float a2, float NoH)
            {
                float d = (NoH * a2 - NoH) * NoH + 1.0;
                return a2 / max(PI * d * d, 1e-6);
            }

            float VM_D_GGX_Aniso(float ax, float ay, float NoH, float XoH, float YoH)
            {
                float d = (XoH * XoH) / (ax * ax) + (YoH * YoH) / (ay * ay) + NoH * NoH;
                return 1.0 / max(PI * ax * ay * d * d, 1e-6);
            }

            float VM_Vis_SmithJointApprox(float a, float NoV, float NoL)
            {
                float visV = NoL * (NoV * (1.0 - a) + a);
                float visL = NoV * (NoL * (1.0 - a) + a);
                return 0.5 / max(visV + visL, 1e-5);
            }

            // Procedural Marmoset-grade high-contrast studio lightbox + dark flags environment
            // Accepts precomputed sin/cos of rotation to avoid redundant sincos calls per pixel
            float3 EvaluateStudioMetalEnv(float3 R, float rough, float rotSin, float rotCos)
            {
                float3 r = float3(R.x * rotCos - R.z * rotSin, R.y, R.x * rotSin + R.z * rotCos);

                // Base dark steel room gradient (deep dark horizon flag creates bold metallic silhouette!)
                float horizonBand = exp(-pow((r.y + 0.04) / lerp(0.18, 0.55, rough), 2.0));
                float3 roomDark = lerp(float3(0.10, 0.12, 0.15), float3(0.28, 0.31, 0.36), saturate(r.y * 0.5 + 0.5));
                roomDark *= lerp(1.0, 0.24, horizonBand * (1.0 - rough * 0.5));

                // Softbox 1: Key overhead-left crisp studio strip
                float3 l1Dir = normalize(float3(-0.55, 0.68, 0.48));
                float d1 = dot(r, l1Dir);
                float w1 = lerp(0.06, 0.38, rough);
                float strip1 = smoothstep(0.82 - w1, 0.96, d1);
                float core1 = pow(saturate(d1), lerp(42.0, 4.0, rough));

                // Softbox 2: Secondary rim vertical light strip (creates iconic Marmoset chrome gleam!)
                float3 l2Dir = normalize(float3(0.72, 0.32, -0.60));
                float d2 = dot(r, l2Dir);
                float strip2 = smoothstep(0.76 - w1, 0.94, d2);

                // Softbox 3: Cool sky top fill panel
                float topPanel = smoothstep(0.35 - rough * 0.3, 0.85, r.y);

                // Soft ground bounce fill from below (prevents underside from turning pure black)
                float bottomBounce = smoothstep(-0.2, -0.85, r.y) * 0.28;

                float3 col = roomDark
                    + float3(2.8, 2.85, 2.95) * (strip1 * 0.95 + core1 * 0.85)
                    + float3(1.65, 1.78, 2.05) * (strip2 * 0.78)
                    + float3(0.65, 0.76, 0.92) * (topPanel * 0.55)
                    + float3(0.36, 0.40, 0.48) * bottomBounce;

                return col;
            }

            float3 EvaluateMetalDirectLight(
                float3 L, float3 V, float3 N, float3 T, float3 B,
                float3 diffAlbedo, float3 F0, float rough, float metallic, float aniso, float shadow)
            {
                float NoL = saturate(dot(N, L));
                if (NoL <= 1e-4)
                    return 0;

                float NoV = max(dot(N, V), 1e-4);
                float3 H = normalize(V + L);
                float NoH = saturate(dot(N, H));
                float VoH = saturate(dot(V, H));
                float XoH = dot(T, H);
                float YoH = dot(B, H);

                // Primary anisotropic brushed lobe
                float a = max(rough * rough, 0.002);
                float aspect = sqrt(1.0 - abs(aniso) * 0.85);
                float ax = max(aniso >= 0 ? a / aspect : a * aspect, 0.002);
                float ay = max(aniso >= 0 ? a * aspect : a / aspect, 0.002);

                float D_main = VM_D_GGX_Aniso(ax, ay, NoH, XoH, YoH);
                float Vis_main = VM_Vis_SmithJointApprox(a, NoV, NoL);
                float3 F_main = VM_FresnelSchlick(F0, VoH);
                float3 specMain = D_main * Vis_main * F_main;

                // Secondary crisp chrome polish lobe (sharp gleam on bevels & rivets; skipped on non-metallic joints)
                float3 specEdge = 0;
                float edgeWeight = _EdgePolishStrength * 0.25 * metallic;
                if (edgeWeight > 1e-4)
                {
                    float aEdge = max(_EdgePolishRough * _EdgePolishRough, 0.0004);
                    float D_edge = VM_D_GGX(aEdge * aEdge, NoH);
                    float Vis_edge = VM_Vis_SmithJointApprox(aEdge, NoV, NoL);
                    specEdge = D_edge * Vis_edge * F_main * edgeWeight;
                }

                float3 diff = (diffAlbedo / PI) * (1.0 - F_main);
                float softShadow = lerp(_ShadowFloor, 1.0, shadow);

                return (diff * softShadow + min((specMain + specEdge) * _DirectSpecStrength, 10.0) * shadow) * NoL;
            }

            half4 frag (Varyings IN) : SV_Target
            {
                float2 uv = IN.uv * _BaseColorMap_ST.xy + _BaseColorMap_ST.zw;

                float3 N_geom = normalize(IN.normalWS);
                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);
                float3 safeT = tanLenSq > 1e-6
                    ? (IN.tangentWS.xyz * rsqrt(tanLenSq))
                    : normalize(abs(N_geom.y) < 0.99 ? cross(float3(0, 1, 0), N_geom) : cross(float3(1, 0, 0), N_geom));
                float4 T_ws = float4(safeT, IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                float3x3 m_tangentToWorld = GetTangentToWorldMatrix(N_geom, T_ws);

                float3 rawBase = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uv).rgb;
                float4 maskMap = SAMPLE_TEXTURE2D(_T_MaskMap, SamplerState_Linear_Repeat, uv);
                float3 normalTS = UnpackNormal_K(_T_NormalMap, SamplerState_Linear_Repeat, uv, _NormalStrength);
                float3 N = normalize(mul(m_tangentToWorld, normalTS));

                // Re-orthogonalize tangent frame to perturbed normal for brushed anisotropy (N & T are unit orthogonal -> no normalize needed on B)
                float3 T = normalize(T_ws.xyz - N * dot(T_ws.xyz, N));
                float3 B = cross(N, T) * T_ws.w;
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);

                float metallic = saturate(maskMap.r);
                float aoRaw = saturate(maskMap.g);
                float ao = lerp(1.0, pow(aoRaw, _AOContrast), saturate(_AOStrength));
                float smoothRaw = saturate(maskMap.a);

                // Separate polished brushed chrome armor from dark satin mechanical joints
                float metalRough = lerp(_MetalRoughMax, _MetalRoughMin, smoothRaw);
                float rough = lerp(_JointRoughness, metalRough, metallic);
                float3 armorCol = saturate(rawBase * _BaseColor.rgb * _MetalF0Boost);
                float3 jointCol = rawBase * _JointTint.rgb * 1.4;
                float3 albedo = lerp(jointCol, armorCol, metallic);

                float3 diffAlbedo = albedo * (1.0 - metallic);
                float3 F0 = lerp(float3(0.045, 0.045, 0.048), albedo, metallic);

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
                                posSS, IN.posWS, N_geom,
                                lightData.shadowIndex, L);
                        }
                    #endif
                    float3 lightCol = lightData.color.rgb * lightData.lightDimmer;
                    directCol += EvaluateMetalDirectLight(L, V, N, T, B, diffAlbedo, F0, rough, metallic, _Anisotropy * metallic, shadow) * lightCol;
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
                        directCol += EvaluateMetalDirectLight(L, V, N, T, B, diffAlbedo, F0, rough, metallic, _Anisotropy * metallic, 1.0) * lightCol;
                    }
                }

                // 2) Environment Reflection (Real Sky contrasted + Procedural Studio Chrome Lightbox!)
                // Bend reflection slightly along brushed tangent for anisotropic stretched env reflections
                float3 anisoDir = _Anisotropy >= 0 ? B : T;
                float3 anisoT = cross(anisoDir, V);
                float3 anisoN = normalize(cross(anisoT, anisoDir));
                float3 bentN = normalize(lerp(N, anisoN, abs(_Anisotropy) * 0.45 * metallic));
                float3 R = reflect(-V, bentN);

                float envMip = PerceptualRoughnessToMipmapLevel(rough);
                float3 skyRaw = SampleSkyTexture(R, envMip, 0).rgb * _EnvSkyStrength;
                // Contrast-shape flat sky reflections so metal gains deep dark iron vs crisp silver contrast!
                float skyLuma = max(Luminance_K(skyRaw), 1e-4);
                float contrastedLuma = pow(skyLuma, _StudioContrast) * lerp(1.0, 1.45, saturate(skyLuma));
                float3 skyContrasted = skyRaw * (contrastedLuma / skyLuma);

                float studioSin, studioCos;
                sincos(_StudioRotation, studioSin, studioCos);
                float3 studioEnv = EvaluateStudioMetalEnv(R, rough, studioSin, studioCos) * _StudioIntensity;

                float3 envIrradiance = lerp(skyContrasted, studioEnv, _StudioBlend);
                // Add crisp bevel clear-steel glint (skip completely on dark non-metallic joints!)
                float envEdgeWeight = _EdgePolishStrength * 0.22 * metallic;
                [branch]
                if (envEdgeWeight > 1e-4)
                {
                    float3 R_sharp = reflect(-V, N);
                    float3 studioSharp = EvaluateStudioMetalEnv(R_sharp, _EdgePolishRough, studioSin, studioCos) * _StudioIntensity;
                    envIrradiance += studioSharp * envEdgeWeight;
                }

                float NoV = saturate(dot(N, V));
                float3 envF = VM_FresnelSchlick(F0, NoV);
                // Specular occlusion preserves crisp dark crevices between fingers & knuckles
                float specAO = saturate(pow(NoV + ao, exp2(-16.0 * rough - 1.0)) - 1.0 + ao);
                float3 envSpec = envIrradiance * envF * lerp(ao, specAO, 0.65);

                // Diffuse SH for dark non-metallic joints
                float3 irradianceSH = max(EvaluateLightProbe(N), 0.0);
                float3 envDiff = irradianceSH * diffAlbedo * ao;

                float3 col = directCol * lerp(1.0, ao, 0.75) + envSpec + envDiff;
                return half4(col, 1.0);
            }

            ENDHLSL
        }
    }
}

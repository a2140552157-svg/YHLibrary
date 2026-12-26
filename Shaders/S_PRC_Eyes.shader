Shader "PRC/Eyes"
{
    Properties
    {
        [Header(Surface_Inner)]
        [Space(10)]
        _BaseColorMap ("Eye Base Color", 2D) = "white" {}
        _BaseColorTint ("Global Tint", Color) = (1,1,1,1)
        _S_Opacity ("Opacity", Range(0, 1)) = 1
        _CutOffThreshold ("CutOff Threshold", Range(0, 1)) = 0.33

        [Space(10)]
        _T_Normal ("Iris / Sclera Normal Map", 2D) = "bump" {}
        _S_Normal ("Inner Normal Scale", Range(0, 5)) = 0.85

        [Space(10)]
        _T_Rmom ("RMOM", 2D) = "white" {}
        _S_Roughness ("Inner Roughness Scale", Range(0, 5)) = 1
        _S_Metallic ("Inner Metallic Scale", Range(0, 1)) = 0
        _S_AO ("AO Scale", Range(0, 1.5)) = 1

        [Space(10)]
        _T_Height ("Iris Height Map", 2D) = "white" {}
        _S_Height ("Iris Parallax Depth", Range(-0.2, 0.2)) = 0.072
        _CorneaIOR ("Cornea Refraction IOR", Range(1.05, 1.65)) = 1.376
        _T_IrisSpecular ("Iris Specular / Fiber Glow Map", 2D) = "black" {}

        [Space(16)]
        [Header(Iris and Sclera Lookdev)]
        _IrisTint ("Iris Color Tint", Color) = (0.76, 0.96, 1.24, 1)
        _IrisBrightness ("Iris Brightness", Range(0.2, 3.0)) = 1.25
        _IrisGlowColor ("Iris Fiber Scatter Color", Color) = (0.48, 0.78, 1.0, 1)
        _IrisGlowStrength ("Iris Fiber Scatter Strength", Range(0, 2.0)) = 0.45
        _PupilDarken ("Pupil Depth Darken", Range(0, 1)) = 0.78
        _ScleraTint ("Sclera Tint", Color) = (0.98, 0.95, 0.95, 1)
        _ScleraBrightness ("Sclera Brightness", Range(0.2, 2.0)) = 0.76
        _ScleraSSSStrength ("Sclera Soft SSS", Range(0, 1.5)) = 0.55
        _UpperEyelidShadow ("Upper Eyelid Shadow", Range(0, 0.85)) = 0.52
        _SocketShadow ("Eye Corner Socket AO", Range(0, 0.75)) = 0.30

        [Space(16)]
        [Header(Eye Mask)]
        _EyeScale ("Eye Scale", Range(0.5, 8)) = 4.35
        _PupilScale ("Pupil Scale", Range(0.02, 0.5)) = 0.15
        _PupilSmooth ("Pupil Smooth", Range(0.01, 0.5)) = 0.08
        _LimbusSmooth ("Limbus Smooth", Range(0.01, 0.5)) = 0.12

        [HideInInspector] _BaseColorMap_Outer ("Texture", 2D) = "white" {}
        [HideInInspector] _BaseColorTint_Outer ("Tint", Color) = (1,1,1,1)
        [HideInInspector] _S_Opacity_Outer ("Opacity", Range(0, 1)) = 1

        [Header(Limbus)]
        _LimbusColor ("Limbus Color", Color) = (0.28, 0.34, 0.46, 1)
        _LimbusDarken ("Limbus Ring Strength", Range(0, 1)) = 0.35

        [Space(16)]
        [Header(Surface_Outer Cornea)]
        _T_Normal_Outer ("Cornea Normal Map", 2D) = "bump" {}
        _S_Normal_Outer ("Cornea Normal Scale", Range(0, 5)) = 0.45

        [HideInInspector] _T_Rmom_Outer ("RMOM", 2D) = "white" {}
        _S_Roughness_Outer ("Cornea Roughness", Range(0.01, 0.5)) = 0.055
        _S_Metallic_Outer ("Cornea F0 Boost", Range(0, 0.2)) = 0.03
        _S_AO_Outer ("Outer AO Scale", Range(0, 1.5)) = 1.0
        _CorneaReflectStrength ("Cornea Env Reflection", Range(0, 3)) = 0.55
        _CatchlightStrength ("Cornea Catchlight Specular", Range(0, 4)) = 0.65
        _EnvDiffuseStrength ("Env Diffuse Lift", Range(0, 3)) = 1.15
        _EyeShadowFloor ("Eye Socket Shadow Floor", Range(0, 1)) = 0.55
        _WrapLighting ("Wrap Lighting", Range(0, 3)) = 0.65
        _CamOffsetY ("Camera Offset Y", Range(-5, 5)) = 0

        [Space(16)]
        [Header(Caustic)]
        _CausticIntensity ("Caustic Intensity", Range(0, 10)) = 2.4
        _CausticContrast ("Caustic Contrast", Range(0.5, 10)) = 2.6

        [Space(10)]
        _T_DetailNormal ("Detail Normal Map", 2D) = "bump" {}
        _S_DetailNormal ("Detail Normal Scale", Range(0, 10)) = 0.5
        _DetailNormalTiling ("Detail Normal Tiling", Float) = 1
        _DetailVisibleDistance ("Detail Visible Distance", Range(0.1, 100)) = 5

        [Space(16)]
        [Header(Rendering Feature)]
        [Toggle(RECEIVE_DIRECTIONAL_SHADOW)] _ReceiveDirectionalShadow ("Receive Directional Shadow", Float) = 1
        [Toggle(DETAIL_NORMAL_K)] _DetailNormal_K ("Enable Detail Normal", Float) = 0
        [Toggle(SCLERA_SSS)] _ScleraSSS ("Enable Sclera SSS", Float) = 1
        [Toggle(IRIS_PARALLAX)] _IrisParallax ("Enable Iris Parallax", Float) = 1
        [Toggle(USE_EYE_HEIGHT_MAP)] _UseHeightMap ("Use Height Map For Iris", Float) = 1
        [Toggle(IRIS_CAUSTIC)] _IrisCaustic ("Enable Iris Caustic", Float) = 1
        [Toggle(PROCEDURAL_LIMBUS)] _ProceduralLimbus ("Enable Procedural Limbus", Float) = 1

        [Space(10)]
        _Test ("Test", Vector) = (1,1,1,1)
    }

    HLSLINCLUDE

    #pragma target 4.5

    #pragma shader_feature_local _DEPTHOFFSET_ON
    #pragma shader_feature_local _DOUBLESIDED_ON
    #pragma shader_feature_local _ _VERTEX_DISPLACEMENT _PIXEL_DISPLACEMENT
    #pragma shader_feature_local_vertex _VERTEX_DISPLACEMENT_LOCK_OBJECT_SCALE
    #pragma shader_feature_local _DISPLACEMENT_LOCK_TILING_SCALE
    #pragma shader_feature_local_fragment _PIXEL_DISPLACEMENT_LOCK_OBJECT_SCALE
    #pragma shader_feature_local_raytracing _ _REFRACTION_PLANE _REFRACTION_SPHERE _REFRACTION_THIN

    #pragma shader_feature_local_fragment _ _EMISSIVE_MAPPING_PLANAR _EMISSIVE_MAPPING_TRIPLANAR _EMISSIVE_MAPPING_BASE
    #pragma shader_feature_local _ _MAPPING_PLANAR _MAPPING_TRIPLANAR
    #pragma shader_feature_local_raytracing _ _EMISSIVE_MAPPING_PLANAR _EMISSIVE_MAPPING_TRIPLANAR _EMISSIVE_MAPPING_BASE
    #pragma shader_feature_local_raytracing _NORMALMAP_TANGENT_SPACE

    #pragma shader_feature_local _ _REQUIRE_UV2 _REQUIRE_UV3

    #pragma shader_feature_local_raytracing _MASKMAP
    #pragma shader_feature_local_raytracing _BENTNORMALMAP
    #pragma shader_feature_local_raytracing _EMISSIVE_COLOR_MAP

    #pragma shader_feature_local_fragment _ENABLESPECULAROCCLUSION
    #pragma shader_feature_local_fragment _ _SPECULAR_OCCLUSION_NONE _SPECULAR_OCCLUSION_FROM_BENT_NORMAL_MAP
    #pragma shader_feature_local_raytracing _ENABLESPECULAROCCLUSION
    #pragma shader_feature_local_raytracing _ _SPECULAR_OCCLUSION_NONE _SPECULAR_OCCLUSION_FROM_BENT_NORMAL_MAP

    #ifdef _ENABLESPECULAROCCLUSION
    #define _SPECULAR_OCCLUSION_FROM_BENT_NORMAL_MAP
    #endif

    #pragma shader_feature_local _HEIGHTMAP
    #pragma shader_feature_local_raytracing _TANGENTMAP
    #pragma shader_feature_local_raytracing _ANISOTROPYMAP
    #pragma shader_feature_local_raytracing _DETAIL_MAP
    #pragma shader_feature_local_raytracing _SUBSURFACE_MASK_MAP
    #pragma shader_feature_local_raytracing _THICKNESSMAP
    #pragma shader_feature_local_raytracing _IRIDESCENCE_THICKNESSMAP
    #pragma shader_feature_local_raytracing _SPECULARCOLORMAP
    #pragma shader_feature_local_raytracing _TRANSMITTANCECOLORMAP
    #pragma shader_feature_local_raytracing _DISABLE_SSR

    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_SUBSURFACE_SCATTERING
    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_TRANSMISSION
    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_ANISOTROPY
    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_CLEAR_COAT
    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_IRIDESCENCE
    #pragma shader_feature_local_raytracing _MATERIAL_FEATURE_SPECULAR_COLOR

    #define SUPPORT_GLOBAL_MIP_BIAS
    #define HAVE_RECURSIVE_RENDERING
    #define HAVE_VERTEX_MODIFICATION
    #define SUPPORT_BLENDMODE_PRESERVE_SPECULAR_LIGHTING

    #if defined(_MATERIAL_FEATURE_SUBSURFACE_SCATTERING) && !defined(_SURFACE_TYPE_TRANSPARENT)
    #define OUTPUT_SPLIT_LIGHTING
    #endif

    #if (defined(_TRANSPARENT_WRITES_MOTION_VEC) || defined(_TRANSPARENT_REFRACTIVE_SORT)) && defined(_SURFACE_TYPE_TRANSPARENT)
    #define _WRITE_TRANSPARENT_MOTION_VECTOR
    #endif

    #ifndef _SURFACE_TYPE_TRANSPARENT
    #define _DEFERRED_CAPABLE_MATERIAL
    #endif

    #ifdef _HEIGHTMAP
    #define _CONSERVATIVE_DEPTH_OFFSET
    #endif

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
            "RenderPipeline"="HDRenderPipeline"
            "Queue"="Geometry"
        }
        LOD 100

        Pass
        {
            Name "ShadowCaster"
            Tags{ "LightMode" = "ShadowCaster" }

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
            Tags
            {
                "LightMode" = "ForwardOnly"
            }

            Cull Back
            ZWrite On
            ZTest LEqual

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #pragma multi_compile_fragment DIRECTIONAL_SHADOW_LOW DIRECTIONAL_SHADOW_MEDIUM DIRECTIONAL_SHADOW_HIGH
            #pragma multi_compile_fragment RECEIVE_DIRECTIONAL_SHADOW _
            #pragma multi_compile_fragment DETAIL_NORMAL_K _
            #pragma multi_compile_fragment SCLERA_SSS _
            #pragma multi_compile_fragment IRIS_PARALLAX _
            #pragma multi_compile_fragment USE_EYE_HEIGHT_MAP _
            #pragma multi_compile_fragment _DISABLE_SSR _
            #pragma multi_compile_fragment IRIS_CAUSTIC _
            #pragma multi_compile_fragment PROCEDURAL_LIMBUS _

            // Punctual/Area shadows are not sampled in this shader; single defaults eliminate 6x unused variants
            #define PUNCTUAL_SHADOW_LOW
            #define AREA_SHADOW_MEDIUM

            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Packing.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/EntityLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Lighting/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/BuiltinGIUtilities.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/ParallaxMapping.hlsl"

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

            TEXTURE2D(_BaseColorMap_Outer);
            half3 _BaseColorTint_Outer;
            float _S_Opacity_Outer;

            TEXTURE2D(_T_Rmom_Outer);
            float _S_Roughness_Outer;
            float _S_Metallic_Outer;
            float _S_AO_Outer;

            TEXTURE2D(_T_Normal_Outer);
            float _S_Normal_Outer;

            TEXTURE2D(_T_Height);
            TEXTURE2D(_T_IrisSpecular);

            float _CorneaIOR;
            float4 _IrisTint;
            float _IrisBrightness;
            float4 _IrisGlowColor;
            float _IrisGlowStrength;
            float _PupilDarken;
            float4 _ScleraTint;
            float _ScleraBrightness;
            float _ScleraSSSStrength;
            float _UpperEyelidShadow;
            float _SocketShadow;
            float _LimbusDarken;

            float _CorneaReflectStrength;
            float _CatchlightStrength;
            float _EnvDiffuseStrength;
            float _EyeShadowFloor;
            float _CamOffsetY;

            float _EyeScale;
            float _PupilScale;
            float _PupilSmooth;
            float _LimbusSmooth;

            float _CausticIntensity;
            float _CausticContrast;

            float4 _LimbusColor;
            float4 _Test;

            #include "K_Utilities.hlsl"
            #include "K_ShadingInputs.hlsl"
            #include "K_ShadingSurface.hlsl"
            #include "K_Lighting.hlsl"
            #include "Eyes.hlsl"

            Varyings vert (Attributes IN)
            {
                Varyings OUT;
                OUT.pos = TransformObjectToHClip(IN.posOS.xyz);
                OUT.posWS = TransformObjectToWorld(IN.posOS.xyz).xyz;
                OUT.normalWS = TransformObjectToWorldNormal(IN.normalOS);
                OUT.tangentWS = float4(TransformObjectToWorldDir(IN.tangentOS.xyz).xyz, IN.tangentOS.w);
                OUT.uv = IN.uv;
                return OUT;
            }

            float3 EyeSoftClampHDR(float3 c, float knee)
            {
                return c / (1.0 + c * knee);
            }

            float3 EvaluateEyeLight(
                float3 L,
                float3 V,
                float3 V_cornea,
                float3 N_geom,
                float3 N_iris,
                float3 N_cornea,
                float3 causticNormalWS,
                float3 albedo,
                float3 irisFiberCol,
                float irisMask,
                float scleraMask,
                float corneaA2,
                float3 corneaF0,
                float rawShadow,
                float softShadow)
            {
                float NoL_geom = dot(N_geom, L);
                float NoL_iris = dot(N_iris, L);

                // 1) Inner diffuse: Sclera gets soft warm wrap SSS; Iris gets crisp sculpted fibrous shading
                #ifdef SCLERA_SSS
                    float3 wrapRGB = lerp(float3(0.18, 0.16, 0.16), float3(0.55, 0.30, 0.22), saturate(_ScleraSSSStrength));
                    float3 scleraDiff = EvaluateScleraSSS(NoL_geom, wrapRGB, 1.35);
                #else
                    float3 scleraDiff = saturate((NoL_geom + _WrapLighting) / (1.0 + _WrapLighting)).xxx;
                #endif

                float irisWrap = saturate((lerp(NoL_geom, NoL_iris, 0.55) + _WrapLighting * 0.45) / (1.0 + _WrapLighting * 0.45));
                float3 diffuseTerm = lerp(irisWrap.xxx, scleraDiff, scleraMask) * albedo * softShadow;

                // 2) Physically oriented concave iris caustic + subtle fiber scatter (skip on sclera pixels!)
                float3 causticTerm = 0;
                #ifdef IRIS_CAUSTIC
                    if (irisMask > 1e-4)
                    {
                        float causticFactor = ComputeCaustic(causticNormalWS, L, _CausticIntensity, _CausticContrast);
                        float fiberBoost = 0.25 + 1.8 * Luminance_K(irisFiberCol);
                        float3 causticColor = lerp(albedo, irisFiberCol * _IrisGlowColor.rgb + albedo * 0.65, 0.45);
                        causticTerm = min(causticColor * causticFactor * fiberBoost, 0.45) * irisMask * softShadow;
                    }
                #endif

                // 3) Outer cornea GGX catchlight specular (crisp pinpoint catchlight)
                float3 H = normalize(V_cornea + L);
                float NoL_c = saturate(dot(N_cornea, L));
                float NoV_c = max(dot(N_cornea, V_cornea), 1e-4);
                float NoH_c = saturate(dot(N_cornea, H));
                float VoH_c = saturate(dot(V_cornea, H));

                float D = NDF_GGX(corneaA2, NoH_c);
                float3 F = Fresnel_Schlick(corneaF0, VoH_c);
                float Vis = Vis_SmithJointApprox(corneaA2, NoV_c, NoL_c);
                float specShadow = lerp(0.45, 1.0, rawShadow);
                float3 specTerm = min(D * F * Vis * NoL_c * _CatchlightStrength, 5.0) * specShadow;

                return diffuseTerm + causticTerm + specTerm;
            }

            half4 frag (Varyings IN) : SV_Target
            {
                float3 N_geom = normalize(IN.normalWS);
                float tanLenSq = dot(IN.tangentWS.xyz, IN.tangentWS.xyz);
                float3 safeT = tanLenSq > 1e-6 ? (IN.tangentWS.xyz * rsqrt(tanLenSq)) : normalize(abs(N_geom.y) < 0.99 ? cross(float3(0, 1, 0), N_geom) : cross(float3(1, 0, 0), N_geom));
                float4 T_ws = float4(safeT, IN.tangentWS.w == 0 ? 1.0 : IN.tangentWS.w);
                float3x3 m_worldToTangent = GetWorldToTangentMatrix(N_geom, T_ws);
                float3x3 m_tangentToWorld = transpose(m_worldToTangent);

                // HDRP camera-relative world space (RWS): camera is at origin
                float distanceFromFragToCam = length(IN.posWS);
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);
                float3 V_cornea = normalize(V + float3(0, _CamOffsetY * 0.1, 0));

                // 1) Cornea normal (un-refracted outer shell)
                float3 corneaNormalTS = UnpackNormal_K(_T_Normal_Outer, SamplerState_Linear_Repeat, IN.uv, _S_Normal_Outer);
                float3 N_cornea = normalize(mul(m_tangentToWorld, corneaNormalTS));

                // 2) Iris height & 12-step Snell's-law refraction raymarching (true 3D deep cornea dome parallax!)
                #ifdef USE_EYE_HEIGHT_MAP
                    float heightTex = SAMPLE_TEXTURE2D(_T_Height, SamplerState_Linear_Clamp, IN.uv).r;
                    float irisDepth = saturate(1.0 - heightTex);
                #else
                    float4 procMask = ComputeEyeMask(IN.uv, _EyeScale, float2(0.5, 0.5), _PupilScale, _PupilSmooth, _LimbusSmooth);
                    float irisDepth = GetEyeHeight(IN.uv, float2(0.5, 0.5)) * procMask.g;
                #endif

                float2 uvIris = IN.uv;
                #ifdef IRIS_PARALLAX
                    if (irisDepth > 0.003 && abs(_S_Height) > 1e-4)
                    {
                        float eta = 1.0 / max(_CorneaIOR, 1.01);
                        float3 refractDirWS = GetEyeRefractDir(eta, N_cornea, V);
                        float3 refractDirTS = mul(m_worldToTangent, refractDirWS);
                        float denom = max(-refractDirTS.z, 0.22);
                        float2 totalOffset = (refractDirTS.xy / denom) * _S_Height;
                        float offsetLen = length(totalOffset);
                        if (offsetLen > 0.14)
                            totalOffset *= (0.14 / offsetLen);

                        const int NUM_STEPS = 12;
                        float stepLayer = 1.0 / (float)NUM_STEPS;
                        float2 stepUV = totalOffset * stepLayer;

                        float currLayer = 0.0;
                        float2 currUV = IN.uv;
                        float currDepth = irisDepth;

                        float prevLayer = 0.0;
                        float2 prevUV = IN.uv;
                        float prevDepth = irisDepth;

                        [unroll]
                        for (int i = 0; i < NUM_STEPS; ++i)
                        {
                            if (currLayer >= currDepth)
                                break;
                            prevLayer = currLayer;
                            prevUV = currUV;
                            prevDepth = currDepth;

                            currLayer += stepLayer;
                            currUV += stepUV;
                            #ifdef USE_EYE_HEIGHT_MAP
                                currDepth = saturate(1.0 - SAMPLE_TEXTURE2D_LOD(_T_Height, SamplerState_Linear_Clamp, currUV, 0).r);
                            #else
                                float4 stepMask = ComputeEyeMask(currUV, _EyeScale, float2(0.5, 0.5), _PupilScale, _PupilSmooth, _LimbusSmooth);
                                currDepth = GetEyeHeight(currUV, float2(0.5, 0.5)) * stepMask.g;
                            #endif
                        }

                        // Linear intersection refinement eliminates height-layer banding at grazing angles
                        float afterDiff = currLayer - currDepth;
                        float beforeDiff = prevDepth - prevLayer;
                        float weight = saturate(afterDiff / max(afterDiff + beforeDiff, 1e-5));
                        uvIris = lerp(currUV, prevUV, weight);
                    }
                #endif

                // Re-evaluate masks at refracted iris UV for crisp region isolation
                float pupilMask, irisMask, limbusMask, scleraMask;
                #ifdef USE_EYE_HEIGHT_MAP
                    float heightRefract = SAMPLE_TEXTURE2D(_T_Height, SamplerState_Linear_Clamp, uvIris).r;
                    pupilMask = smoothstep(0.24, 0.05, heightRefract);
                    scleraMask = smoothstep(0.76, 0.97, heightRefract);
                    irisMask = saturate((1.0 - scleraMask) * (1.0 - pupilMask));
                    limbusMask = smoothstep(0.68, 0.85, heightRefract) * smoothstep(0.99, 0.86, heightRefract);
                #else
                    float4 eyeMask = ComputeEyeMask(uvIris, _EyeScale, float2(0.5, 0.5), _PupilScale, _PupilSmooth, _LimbusSmooth);
                    pupilMask = eyeMask.r;
                    irisMask = saturate(eyeMask.g * (1.0 - pupilMask));
                    limbusMask = eyeMask.b;
                    scleraMask = eyeMask.a;
                #endif

                // 3) Sample inner eye textures using refracted UV
                float3 rawBase = SAMPLE_TEXTURE2D(_BaseColorMap, SamplerState_Linear_Repeat, uvIris).rgb * _BaseColorTint.rgb;
                // Convert sRGB-authored iris specular fiber texture into proper linear energy (skipped on pure sclera!)
                float2 uvIrisDdx = ddx(uvIris);
                float2 uvIrisDdy = ddy(uvIris);
                float3 irisFiberTex = 0;
                [branch]
                if (scleraMask < 0.999)
                {
                    float3 irisFiberRaw = SAMPLE_TEXTURE2D_GRAD(_T_IrisSpecular, SamplerState_Linear_Repeat, uvIris, uvIrisDdx, uvIrisDdy).rgb;
                    irisFiberTex = pow(max(irisFiberRaw, 0.0), 2.2);
                }
                float4 rmom = SAMPLE_TEXTURE2D(_T_Rmom, SamplerState_Linear_Repeat, uvIris);
                float ao = lerp(1.0, saturate(rmom.b), saturate(_S_AO));

                float3 innerNormalTS = UnpackNormal_K(_T_Normal, SamplerState_Linear_Repeat, uvIris, _S_Normal);
                #ifdef DETAIL_NORMAL_K
                    float3 detailTS = UnpackNormal(SAMPLE_TEXTURE2D(_T_DetailNormal, SamplerState_Linear_Repeat, uvIris * _DetailNormalTiling));
                    float detailFade = lerp(_S_DetailNormal, 0.0, saturate(distanceFromFragToCam / max(_DetailVisibleDistance, 0.001)));
                    detailTS = ScaleNormalTS(detailTS, detailFade);
                    innerNormalTS = BlendNormal_RNM(innerNormalTS * 0.5 + 0.5, detailTS * 0.5 + 0.5);
                #endif
                float3 N_iris = normalize(mul(m_tangentToWorld, innerNormalTS));

                // 4) Soft cinematic periwinkle/sapphire iris + velvety shadowed sclera + gentle organic pupil
                float3 scleraCol = rawBase * _ScleraTint.rgb * _ScleraBrightness;
                float3 irisCol = rawBase * _IrisTint.rgb * _IrisBrightness
                               + irisFiberTex * _IrisGlowColor.rgb * (_IrisGlowStrength * 0.24);

                float3 albedo = lerp(irisCol, scleraCol, scleraMask);

                #ifdef PROCEDURAL_LIMBUS
                    albedo = lerp(albedo, albedo * _LimbusColor.rgb, limbusMask * _LimbusDarken);
                #endif

                // Softly deepen pupil while letting gentle cornea reflection sit over it
                albedo *= lerp(1.0, 1.0 - _PupilDarken, pupilMask);

                // Cinematic upper eyelid cast occlusion + subtle eye corner socket shading (matches Marmoset depth!)
                float upperLidMask = smoothstep(0.49, 0.65, IN.uv.y);
                float lidOcclusion = lerp(1.0, 1.0 - _UpperEyelidShadow, upperLidMask);
                float cornerDist = length((IN.uv - float2(0.5, 0.5)) * float2(1.0, 1.25));
                float socketAO = lerp(1.0, 1.0 - _SocketShadow, smoothstep(0.14, 0.34, cornerDist));
                float eyeOcclusion = ao * lidOcclusion * socketAO;
                albedo *= eyeOcclusion;

                // Use the baked concave iris normal map directly for physically accurate orientation-independent caustics
                float3 causticNormalWS = normalize(lerp(N_geom, N_iris, 1.35));

                // Cornea roughness & water/cornea physical F0
                float corneaRough = clamp(_S_Roughness_Outer, 0.015, 0.45);
                float corneaA = corneaRough * corneaRough;
                float corneaA2 = max(corneaA * corneaA, 1e-5);
                float3 corneaF0 = max(_S_Metallic_Outer, 0.025).xxx;

                // 5) Direct Lighting (Multi-Directional + Punctual Point/Spot Lights)
                float2 posSS = IN.pos.xy / _ScreenParams.xy;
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
                            shadow = GetDirectionalShadowAttenuation(shadowContext,
                                posSS, IN.posWS, N_geom,
                                lightData.shadowIndex, L);
                        }
                    #endif
                    float softShadow = lerp(_EyeShadowFloor, 1.0, shadow);
                    float3 lightCol = lightData.color.rgb * lightData.lightDimmer;

                    directLighting += EvaluateEyeLight(
                        L, V, V_cornea, N_geom, N_iris, N_cornea, causticNormalWS,
                        albedo, irisFiberTex, irisMask, scleraMask,
                        corneaA2, corneaF0, shadow, softShadow) * lightCol;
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
                        float3 lightCol = EyeSoftClampHDR(pLight.color.rgb * (pLight.lightDimmer * atten * 0.25), 0.20);
                        directLighting += EvaluateEyeLight(
                            L, V, V_cornea, N_geom, N_iris, N_cornea, causticNormalWS,
                            albedo, irisFiberTex, irisMask, scleraMask,
                            corneaA2, corneaF0, 1.0, 1.0) * lightCol;
                    }
                }

                // 6) Environment Diffuse + Subtle Lower-Iris Internal Scatter + Crisp Cornea Reflection
                float3 irradianceSH = max(EvaluateLightProbe(N_geom), 0.0);
                float3 diffuseEnv = irradianceSH * albedo * _EnvDiffuseStrength;

                // Very gentle internal lower-iris sky translucency (strictly occluded by upper eyelid, never self-lit!)
                float envLuma = saturate(Luminance_K(irradianceSH));
                float lowerIrisWeight = smoothstep(0.56, 0.42, uvIris.y);
                float3 irisAmbientGlow = irisFiberTex * _IrisGlowColor.rgb * (_IrisGlowStrength * 0.14) * irisMask * envLuma * (0.25 + 0.75 * lowerIrisWeight) * lidOcclusion;

                // Crisp cornea sky reflection (wet mirror over iris & slightly softer over sclera)
                float wetRough = lerp(corneaRough, max(corneaRough * 2.2, 0.11), scleraMask);
                float envMip = PerceptualRoughnessToMipmapLevel(wetRough);
                float3 reflectDir = reflect(-V_cornea, N_cornea);
                float3 skyReflect = EyeSoftClampHDR(SampleSkyTexture(reflectDir, envMip, 0).rgb, 0.25);

                float NoV_c = saturate(dot(N_cornea, V_cornea));
                float3 envF = Fresnel_Schlick_Roughness(corneaF0, NoV_c, wetRough);
                float3 specEnv = skyReflect * envF * _CorneaReflectStrength * lerp(0.55, 1.0, lidOcclusion);

                float3 col = directLighting + diffuseEnv + irisAmbientGlow + specEnv;
                return half4(col, 1.0);
            }
            ENDHLSL
        }
    }
}

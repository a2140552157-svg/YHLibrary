Shader "PRC/Scarlet_Eyes"
{
    // 剑星红莲（Scarlet）专属 3A 写实眼球着色器（DAZ Genesis 8 双眼并排 UV + 分离虹膜/巩膜/瞳孔）
    // 核心光学特性：
    // 1. 12 步斯涅尔角膜折射深瞳视差 + 柔化房水内虹膜纤维（彻底消除干涩塑料凹凸感）
    // 2. 双侧角巩膜缘（Limbus）半透明羽化融合（消除虹膜与眼白间的硬切贴纸感）
    // 3. 3D 球面法线驱动的跨材质无缝上眼睑阴影 + 眼眶暖桃色遮蔽（完全连续无接缝）
    // 4. 凹面虹膜物理焦散 + 下半部琉璃琥珀折射辉光（逆光/环境光下依旧深邃通透）
    // 5. 清澈低粗糙度角膜全景反射 + 世界空间柔光窗眼神光 + 上眼睑/睫毛微影遮蔽
    Properties
    {
        [Header(Scarlet DAZ Eye Layout)]
        [Enum(Iris, 0, Sclera, 1, Pupil, 2)] _EyePartMode ("Eye Part Mode", Float) = 0
        _EyeUVCenterY ("Eye UV Center Y (Iris=0.2545, Sclera=0.7501)", Range(0, 1)) = 0.2545
        _EyeUVRadius ("Eye UV Radius (Iris=0.1945, Sclera=0.2352)", Range(0.05, 0.5)) = 0.1945

        [Space(12)]
        [Header(Surface_Inner)]
        _BaseColorMap ("Eye Base Color", 2D) = "white" {}
        _BaseColorTint ("Global Tint", Color) = (1,1,1,1)
        _S_Opacity ("Opacity", Range(0, 1)) = 1
        _CutOffThreshold ("CutOff Threshold", Range(0, 1)) = 0.33

        [Space(10)]
        _T_Normal ("Iris / Sclera Normal Map", 2D) = "bump" {}
        _S_Normal ("Inner Normal Scale", Range(0, 5)) = 0.35

        [Space(10)]
        _T_Rmom ("RMOM", 2D) = "white" {}
        _S_Roughness ("Inner Roughness Scale", Range(0, 5)) = 1
        _S_Metallic ("Inner Metallic Scale", Range(0, 1)) = 0
        _S_AO ("AO Scale", Range(0, 1.5)) = 1

        [Space(10)]
        _T_Height ("Iris Fiber Height Map", 2D) = "gray" {}
        _S_Height ("Iris Parallax Depth", Range(-0.2, 0.2)) = 0.056
        _CorneaIOR ("Cornea Refraction IOR", Range(1.05, 1.65)) = 1.376
        _T_IrisSpecular ("Iris Fiber Glow Map", 2D) = "black" {}

        [Space(16)]
        [Header(Iris and Sclera Lookdev)]
        _IrisTint ("Iris Color Tint", Color) = (1.08, 0.94, 0.84, 1)
        _IrisBrightness ("Iris Brightness", Range(0.2, 3.0)) = 1.22
        _IrisGlowColor ("Iris Fiber Scatter Color", Color) = (1.0, 0.58, 0.24, 1)
        _IrisGlowStrength ("Iris Fiber Scatter Strength", Range(0, 2.5)) = 0.65
        _IrisWarmCaustic ("Env Amber Caustic", Range(0, 2.0)) = 0.80
        _PupilDarken ("Pupil Depth Darken", Range(0, 1)) = 0.96
        _ScleraTint ("Sclera Tint", Color) = (0.93, 0.96, 1.03, 1)
        _ScleraBrightness ("Sclera Brightness", Range(0.2, 2.0)) = 0.90
        _ScleraSSSStrength ("Sclera Soft SSS", Range(0, 1.5)) = 0.72
        _UpperEyelidShadow ("Upper Eyelid Shadow", Range(0, 0.9)) = 0.62
        _SocketShadow ("Eye Corner Socket AO", Range(0, 0.85)) = 0.42

        [Space(16)]
        [Header(Limbus)]
        _LimbusColor ("Limbus Color", Color) = (0.12, 0.09, 0.08, 1)
        _LimbusDarken ("Limbus Ring Strength", Range(0, 1)) = 0.62
        _LimbusSmooth ("Limbus Width", Range(0.05, 0.45)) = 0.22
        _LimbusFeather ("Limbus Edge Feather", Range(0, 1)) = 0.58

        [Space(16)]
        [Header(Surface_Outer Cornea)]
        _T_Normal_Outer ("Cornea Normal Map", 2D) = "bump" {}
        _S_Normal_Outer ("Cornea Normal Scale", Range(0, 5)) = 0.0
        _S_Roughness_Outer ("Cornea Roughness", Range(0.01, 0.5)) = 0.022
        _S_Metallic_Outer ("Cornea F0 Boost", Range(0, 0.2)) = 0.036
        _CorneaReflectStrength ("Cornea Env Reflection", Range(0, 3)) = 0.78
        _CatchlightStrength ("Cornea Catchlight Specular", Range(0, 4)) = 1.35
        _WindowReflectStrength ("Cornea Softbox Reflection", Range(0, 2.5)) = 0.85
        _WindowReflectDir ("Cornea Softbox Dir (WS)", Vector) = (0.36, 0.52, 0.78, 0)
        _EnvDiffuseStrength ("Env Diffuse Lift", Range(0, 3)) = 0.96
        _EyeShadowFloor ("Eye Socket Shadow Floor", Range(0, 1)) = 0.48
        _WrapLighting ("Wrap Lighting", Range(0, 3)) = 0.58
        _CamOffsetY ("Camera Offset Y", Range(-5, 5)) = 0

        [Space(16)]
        [Header(Caustic)]
        _CausticIntensity ("Caustic Intensity", Range(0, 10)) = 1.35
        _CausticContrast ("Caustic Contrast", Range(0.5, 10)) = 2.2
        _ConcaveStrength ("Concave Bowl Curvature", Range(0, 1.5)) = 0.60

        [Space(10)]
        _T_DetailNormal ("Detail Normal Map", 2D) = "bump" {}
        _S_DetailNormal ("Detail Normal Scale", Range(0, 10)) = 0.0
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
    #pragma shader_feature_local_fragment _ _SPECULAR_OCCLUSION_NONE _SPECULAR_OCCLUSION_FROM_BENTNORMAL_MAP
    #pragma shader_feature_local_raytracing _ENABLESPECULAROCCLUSION
    #pragma shader_feature_local_raytracing _ _SPECULAR_OCCLUSION_NONE _SPECULAR_OCCLUSION_FROM_BENTNORMAL_MAP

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

            float _EyePartMode;
            float _EyeUVCenterY;
            float _EyeUVRadius;

            TEXTURE2D(_T_Normal_Outer);
            float _S_Normal_Outer;
            float _S_Roughness_Outer;
            float _S_Metallic_Outer;

            TEXTURE2D(_T_Height);
            TEXTURE2D(_T_IrisSpecular);

            float _CorneaIOR;
            float4 _IrisTint;
            float _IrisBrightness;
            float4 _IrisGlowColor;
            float _IrisGlowStrength;
            float _IrisWarmCaustic;
            float _PupilDarken;
            float4 _ScleraTint;
            float _ScleraBrightness;
            float _ScleraSSSStrength;
            float _UpperEyelidShadow;
            float _SocketShadow;
            float _LimbusDarken;
            float _LimbusSmooth;
            float _LimbusFeather;

            float _CorneaReflectStrength;
            float _CatchlightStrength;
            float _WindowReflectStrength;
            float4 _WindowReflectDir;
            float _EnvDiffuseStrength;
            float _EyeShadowFloor;
            float _CamOffsetY;

            float _CausticIntensity;
            float _CausticContrast;
            float _ConcaveStrength;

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

            // Analytical dome depth for DAZ dual-eye iris UV: 0 at outer limbus rim (seamless!), deepest inside iris
            float EvalScarletIrisDepth(float2 uvLocal, float2 eyeCenter, float eyeRadius)
            {
                float rNorm = length(uvLocal - eyeCenter) / max(eyeRadius, 1e-4);
                float dome = saturate(1.0 - rNorm * rNorm);
                #ifdef USE_EYE_HEIGHT_MAP
                    float fiberH = SAMPLE_TEXTURE2D_LOD(_T_Height, SamplerState_Linear_Clamp, uvLocal, 0).r;
                    // Gentle organic micro-fiber relief beneath smooth anterior aqueous chamber
                    return saturate(dome * (0.82 + 0.18 * (1.0 - fiberH)));
                #else
                    return dome;
                #endif
            }

            // Physically oriented world-space studio softbox + subtle fill glint reflected on curved wet cornea
            float3 EvaluateCorneaWindowReflection(float3 reflectDirWS, float3 winDirWS, float wetRough)
            {
                float3 wFwd = normalize(winDirWS);
                float3 upRef = abs(wFwd.y) < 0.96 ? float3(0, 1, 0) : float3(1, 0, 0);
                float3 wRight = normalize(cross(upRef, wFwd));
                float3 wUp = cross(wFwd, wRight);

                float fwdDot = dot(reflectDirWS, wFwd);
                float3 res = 0;
                if (fwdDot > 0.25)
                {
                    // Project reflection ray onto softbox plane for realistic curved-glass rectangular window highlight
                    float2 p = float2(dot(reflectDirWS, wRight), dot(reflectDirWS, wUp)) / max(fwdDot, 0.35);
                    float2 halfSize = float2(0.135, 0.175);
                    float2 q = abs(p) - halfSize;
                    float boxSdf = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.032;
                    float edgeBlur = lerp(0.032, 0.14, saturate(wetRough * 3.5));
                    float mainWindow = 1.0 - smoothstep(-0.01, edgeBlur, boxSdf);
                    // Subtle softbox brightness gradient (slightly brighter toward upper pane)
                    float paneGrad = saturate(0.84 + 0.24 * (p.y / 0.20));
                    // Delicate soft halo around main catchlight mimicking aqueous tear film scatter
                    float softHalo = exp(-dot(p, p) * 14.0) * 0.22;
                    res += float3(1.0, 0.985, 0.97) * (mainWindow * paneGrad * 1.15 + softHalo);
                }

                // Tiny crisp secondary bounce glint on opposite lower side (portrait reflector fill)
                float3 secDir = normalize(float3(-wFwd.x * 0.82, -0.22, wFwd.z * 0.88));
                float secDot = saturate(dot(reflectDirWS, secDir));
                float secSpec = pow(secDot, lerp(110.0, 26.0, saturate(wetRough * 4.0)));
                res += float3(0.95, 0.97, 1.0) * (secSpec * 0.24);

                return res;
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
                float softShadow,
                float corneaLidOcc)
            {
                float NoL_geom = dot(N_geom, L);
                float NoL_iris = dot(N_iris, L);

                // 1) Inner diffuse: Sclera gets warm organic SSS; Iris gets silky submerged-in-aqueous shading
                #ifdef SCLERA_SSS
                    float3 wrapRGB = lerp(float3(0.20, 0.18, 0.18), float3(0.62, 0.34, 0.26), saturate(_ScleraSSSStrength));
                    float3 scleraDiff = EvaluateScleraSSS(NoL_geom, wrapRGB, 1.30);
                #else
                    float3 scleraDiff = saturate((NoL_geom + _WrapLighting) / (1.0 + _WrapLighting)).xxx;
                #endif

                // Keep iris fibers soft and velvety under water (avoid harsh rocky normal shading)
                float irisWrap = saturate((lerp(NoL_geom, NoL_iris, 0.35) + _WrapLighting * 0.55) / (1.0 + _WrapLighting * 0.55));
                float3 diffuseTerm = lerp(irisWrap.xxx, scleraDiff, scleraMask) * albedo * softShadow;

                // 2) Physically oriented concave iris caustic + warm radial fiber scatter glow
                float3 causticTerm = 0;
                #ifdef IRIS_CAUSTIC
                    if (irisMask > 1e-4)
                    {
                        float causticFactor = ComputeCaustic(causticNormalWS, L, _CausticIntensity, _CausticContrast);
                        float fiberBoost = 0.28 + 1.45 * Luminance_K(irisFiberCol);
                        float3 causticColor = lerp(albedo, irisFiberCol * _IrisGlowColor.rgb + albedo * 0.68, 0.50);
                        causticTerm = min(causticColor * causticFactor * fiberBoost, 0.52) * irisMask * softShadow;
                    }
                #endif

                // 3) Outer cornea GGX catchlight specular (strictly on smooth cornea dome, never on rough iris!)
                float3 H = normalize(V_cornea + L);
                float NoL_c = saturate(dot(N_cornea, L));
                float NoV_c = max(dot(N_cornea, V_cornea), 1e-4);
                float NoH_c = saturate(dot(N_cornea, H));
                float VoH_c = saturate(dot(V_cornea, H));

                float D = NDF_GGX(corneaA2, NoH_c);
                float3 F = Fresnel_Schlick(corneaF0, VoH_c);
                float Vis = Vis_SmithJointApprox(corneaA2, NoV_c, NoL_c);
                float specShadow = lerp(0.40, 1.0, rawShadow) * corneaLidOcc;
                float3 specTerm = min(D * F * Vis * NoL_c * _CatchlightStrength, 5.5) * specShadow;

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

                float distanceFromFragToCam = length(IN.posWS);
                float3 V = GetWorldSpaceNormalizeViewDir(IN.posWS);
                float3 V_cornea = normalize(V + float3(0, _CamOffsetY * 0.1, 0));

                // DAZ Genesis 8 UDIM Tile 5 -> local [0,1] UV with side-by-side Right(U~0.25) / Left(U~0.75) eyes
                float2 uvLocal = frac(IN.uv);
                float eyeCenterX = uvLocal.x < 0.5 ? 0.2500 : 0.7490;
                float2 eyeCenter = float2(eyeCenterX, _EyeUVCenterY);
                float eyeRadius = max(_EyeUVRadius, 0.05);

                // Part classification: 0 = Iris, 1 = Sclera, 2 = Pupil
                float isSclera = step(0.5, _EyePartMode) * (1.0 - step(1.5, _EyePartMode));
                float isPupil  = step(1.5, _EyePartMode);
                float isIris   = (1.0 - isSclera) * (1.0 - isPupil);

                // 1) Cornea normal (smooth continuous spherical outer dome)
                float3 corneaNormalTS = (_S_Normal_Outer > 1e-4)
                    ? UnpackNormal_K(_T_Normal_Outer, SamplerState_Linear_Repeat, uvLocal, _S_Normal_Outer)
                    : float3(0, 0, 1);
                float3 N_cornea = normalize(mul(m_tangentToWorld, corneaNormalTS));

                // 2) 12-Step Snell's Law Cornea Refraction Raymarching (Iris mode only)
                float2 uvIris = uvLocal;
                #ifdef IRIS_PARALLAX
                    if (isIris > 0.5 && abs(_S_Height) > 1e-4)
                    {
                        float irisDepth = EvalScarletIrisDepth(uvLocal, eyeCenter, eyeRadius);
                        if (irisDepth > 0.002)
                        {
                            float eta = 1.0 / max(_CorneaIOR, 1.01);
                            float3 refractDirWS = GetEyeRefractDir(eta, N_cornea, V);
                            float3 refractDirTS = mul(m_worldToTangent, refractDirWS);
                            float denom = max(-refractDirTS.z, 0.26);
                            float2 totalOffset = (refractDirTS.xy / denom) * (_S_Height * eyeRadius * 2.1);
                            float maxOff = eyeRadius * 0.34;
                            float offsetLen = length(totalOffset);
                            if (offsetLen > maxOff)
                                totalOffset *= (maxOff / offsetLen);

                            const int NUM_STEPS = 12;
                            float stepLayer = 1.0 / (float)NUM_STEPS;
                            float2 stepUV = totalOffset * stepLayer;

                            float currLayer = 0.0;
                            float2 currUV = uvLocal;
                            float currDepth = irisDepth;

                            float prevLayer = 0.0;
                            float2 prevUV = uvLocal;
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
                                currDepth = EvalScarletIrisDepth(currUV, eyeCenter, eyeRadius);
                            }

                            float afterDiff = currLayer - currDepth;
                            float beforeDiff = prevDepth - prevLayer;
                            float weight = saturate(afterDiff / max(afterDiff + beforeDiff, 1e-5));
                            uvIris = lerp(currUV, prevUV, weight);

                            float2 dRef = uvIris - eyeCenter;
                            float dLen = length(dRef);
                            float maxR = eyeRadius * 0.965;
                            if (dLen > maxR)
                                uvIris = eyeCenter + dRef * (maxR / dLen);
                        }
                    }
                #endif

                float2 eyeRel = (uvLocal - eyeCenter) / eyeRadius;
                float2 eyeRelRef = (uvIris - eyeCenter) / eyeRadius;
                float rNormRef = length(eyeRelRef);
                float rNormOrig = length(eyeRel);

                // Calibrated to actual DAZ Brown Eyes.png pupil inner edge (~rNorm 0.38) & iris outer edge (~rNorm 1.0)
                float pupilFeather = isIris * smoothstep(0.47, 0.36, rNormRef);
                float pupilMask = saturate(isPupil + pupilFeather);
                float scleraMask = isSclera;
                float irisMask = saturate(isIris * (1.0 - isPupil));
                float limbusMask = isIris * smoothstep(1.0 - _LimbusSmooth, 0.96, rNormRef);

                // 3) Sample inner eye textures using refracted UV
                float2 uvDdx = ddx(IN.uv);
                float2 uvDdy = ddy(IN.uv);
                float3 rawBase = SAMPLE_TEXTURE2D_GRAD(_BaseColorMap, SamplerState_Linear_Repeat, uvIris, uvDdx, uvDdy).rgb * _BaseColorTint.rgb;

                float3 irisFiberTex = 0;
                [branch]
                if (irisMask > 1e-4)
                {
                    float3 irisFiberRaw = SAMPLE_TEXTURE2D_GRAD(_T_IrisSpecular, SamplerState_Linear_Repeat, uvIris, uvDdx, uvDdy).rgb;
                    irisFiberTex = pow(max(irisFiberRaw, 0.0), 1.9);
                }

                float4 rmom = SAMPLE_TEXTURE2D_GRAD(_T_Rmom, SamplerState_Linear_Repeat, uvIris, uvDdx, uvDdy);
                float ao = lerp(1.0, saturate(rmom.b), saturate(_S_AO));

                // Gentle aqueous-softened iris fiber normal (avoids harsh dry stone relief)
                float3 innerNormalTS = (_S_Normal > 1e-4 && isIris > 0.5)
                    ? UnpackNormal_K(_T_Normal, SamplerState_Linear_Repeat, uvIris, _S_Normal)
                    : float3(0, 0, 1);

                #ifdef DETAIL_NORMAL_K
                    if (_S_DetailNormal > 1e-4)
                    {
                        float3 detailTS = UnpackNormal(SAMPLE_TEXTURE2D(_T_DetailNormal, SamplerState_Linear_Repeat, uvIris * _DetailNormalTiling));
                        float detailFade = lerp(_S_DetailNormal, 0.0, saturate(distanceFromFragToCam / max(_DetailVisibleDistance, 0.001)));
                        detailTS = ScaleNormalTS(detailTS, detailFade);
                        innerNormalTS = BlendNormal_RNM(innerNormalTS * 0.5 + 0.5, detailTS * 0.5 + 0.5);
                    }
                #endif
                float3 N_iris = normalize(mul(m_tangentToWorld, innerNormalTS));

                // 4) Lifelike Color Calibration:
                // Sclera: neutralize yellowed cast into healthy translucent ivory while keeping organic pink veins at corners
                float3 scleraBase = rawBase * _ScleraTint.rgb * _ScleraBrightness;
                float scleraCornerPink = smoothstep(0.28, 0.65, rNormOrig);
                scleraBase *= lerp(float3(1.0, 1.0, 1.0), float3(1.03, 0.94, 0.92), scleraCornerPink * 0.35);

                // Bilateral Limbus Feathering:
                // - On sclera side (right outside iris rim rNorm ~0.19..0.29): soft translucent blue-gray limbal refraction shadow
                float scleraLimbusRim = scleraMask * smoothstep(0.28, 0.19, rNormOrig);
                scleraBase = lerp(scleraBase, scleraBase * float3(0.68, 0.72, 0.78), scleraLimbusRim * _LimbusFeather * 0.65);

                // Iris: deep warm chestnut-amber silk fibers with soft collarette warmth
                float3 irisCol = rawBase * _IrisTint.rgb * _IrisBrightness
                               + irisFiberTex * _IrisGlowColor.rgb * (_IrisGlowStrength * 0.22);

                float3 albedo = lerp(irisCol, scleraBase, scleraMask);

                #ifdef PROCEDURAL_LIMBUS
                    // Deep dark limbus ring + ultra-thin semi-translucent outer collagen veil right at rNorm 0.93..1.0
                    albedo = lerp(albedo, albedo * _LimbusColor.rgb, limbusMask * _LimbusDarken);
                    float outerCollagenVeil = isIris * smoothstep(0.91, 1.00, rNormOrig);
                    albedo = lerp(albedo, float3(0.24, 0.25, 0.27), outerCollagenVeil * _LimbusFeather * 0.32);
                #endif

                // Deep optical black pupil aperture + velvety inner iris sphincter feathering
                albedo = lerp(albedo, float3(0.0028, 0.0024, 0.0024), isPupil);
                albedo *= lerp(1.0, 1.0 - _PupilDarken * 0.72, pupilFeather);

                // 5) Seamless 3D World-Normal Upper/Lower Eyelid Shadows & Eye-Corner Socket AO
                // Using N_geom.y makes the cast shadow 100% continuous across Iris / Pupil / Sclera mesh seams!
                float upperLidMask = smoothstep(0.05, 0.44, N_geom.y);
                float3 lidShadowCol = lerp(float3(1.0, 1.0, 1.0), float3(0.95, 0.85, 0.82) * (1.0 - _UpperEyelidShadow), upperLidMask);
                float lowerLidMask = smoothstep(-0.22, -0.48, N_geom.y);
                float lowerLidOcc = lerp(1.0, 0.86, lowerLidMask);

                // Warm orbital socket AO around outer sclera edges & deep corners
                float cornerMask = scleraMask * smoothstep(0.30, 0.76, rNormOrig);
                float3 socketAO = lerp(float3(1.0, 1.0, 1.0), float3(1.0, 0.86, 0.83) * (1.0 - _SocketShadow), saturate(cornerMask));

                albedo *= ao * lidShadowCol * lowerLidOcc * socketAO;

                // Cornea reflection occlusion from upper eyelid & subtle upper eyelash shadow fringe
                float lashWave = 0.5 + 0.5 * sin(N_geom.x * 78.0 + N_geom.z * 24.0);
                float lashFringe = smoothstep(0.10, 0.34, N_geom.y) * (1.0 - smoothstep(0.30, 0.46, N_geom.y));
                float corneaLidOcc = lerp(1.0, 1.0 - _UpperEyelidShadow * 0.82, upperLidMask);
                corneaLidOcc *= (1.0 - lashFringe * lashWave * 0.16);

                // Physically oriented concave iris bowl normal for refraction caustics
                float3 concaveBowlTS = normalize(float3(-eyeRelRef.x * _ConcaveStrength, -eyeRelRef.y * _ConcaveStrength, 1.0));
                float3 N_bowlWS = normalize(mul(m_tangentToWorld, concaveBowlTS));
                float3 causticNormalWS = normalize(lerp(N_bowlWS, N_iris, 0.30));

                // Outer cornea roughness & F0
                float corneaRough = clamp(_S_Roughness_Outer, 0.014, 0.45);
                float corneaA = corneaRough * corneaRough;
                float corneaA2 = max(corneaA * corneaA, 1e-5);
                float3 corneaF0 = max(_S_Metallic_Outer, 0.028).xxx;

                // 6) Direct Lighting (Multi-Directional + Punctual Point/Spot Lights)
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
                        corneaA2, corneaF0, shadow, softShadow, corneaLidOcc) * lightCol;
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
                            corneaA2, corneaF0, 1.0, 1.0, corneaLidOcc) * lightCol;
                    }
                }

                // 7) Environment Diffuse + Lower-Iris Amber Refraction Caustic + Crystal-Clear Cornea Reflection
                float3 irradianceSH = max(EvaluateLightProbe(N_geom), 0.0);
                float3 diffuseEnv = irradianceSH * albedo * _EnvDiffuseStrength;

                // Lower-iris translucent amber refraction caustic driven by sky irradiance (strictly shadowed under upper lid)
                float envLuma = saturate(Luminance_K(irradianceSH));
                float lowerIrisArc = smoothstep(0.18, -0.58, eyeRelRef.y) * smoothstep(0.95, 0.55, rNormRef) * smoothstep(0.36, 0.50, rNormRef);
                float3 irisAmbientCaustic = (albedo * 0.45 + irisFiberTex * _IrisGlowColor.rgb * 1.15)
                                          * (_IrisWarmCaustic * 0.34) * irisMask * envLuma * (0.12 + 0.88 * lowerIrisArc) * (1.0 - upperLidMask * 0.85);

                // Crisp wet cornea reflection (HDRI Sky + World-Space Studio Softbox Catchlight)
                float wetRough = lerp(corneaRough, max(corneaRough * 3.0, 0.085), scleraMask);
                float envMip = PerceptualRoughnessToMipmapLevel(wetRough);
                float3 reflectDir = reflect(-V_cornea, N_cornea);
                float3 skyReflect = EyeSoftClampHDR(SampleSkyTexture(reflectDir, envMip, 0).rgb, 0.22);

                float3 windowReflect = 0;
                if (_WindowReflectStrength > 1e-4)
                {
                    float3 winDir = dot(_WindowReflectDir.xyz, _WindowReflectDir.xyz) > 1e-4
                        ? _WindowReflectDir.xyz
                        : float3(0.36, 0.52, 0.78);
                    // Scale softly by environment brightness so it stays physically grounded in dark scenes
                    float winEnvScale = lerp(0.30, 1.15, saturate(envLuma * 1.35));
                    // Clearer over smooth corneal dome (iris/pupil), softer over conjunctiva (sclera)
                    float domeSharpness = lerp(1.0, 0.42, scleraMask);
                    windowReflect = EvaluateCorneaWindowReflection(reflectDir, winDir, wetRough)
                                  * (_WindowReflectStrength * winEnvScale * domeSharpness);
                }

                float NoV_c = saturate(dot(N_cornea, V_cornea));
                float3 envF = Fresnel_Schlick_Roughness(corneaF0, NoV_c, wetRough);
                // Natural cornea reflectance: sky IBL attenuated by Fresnel + crisp window catchlight
                float3 specEnv = (skyReflect * envF * _CorneaReflectStrength + windowReflect * lerp(0.55, 1.05, saturate(envF.r * 3.0))) * corneaLidOcc;

                float3 col = directLighting + diffuseEnv + irisAmbientCaustic + specEnv;
                return half4(col, 1.0);
            }
            ENDHLSL
        }
    }
}

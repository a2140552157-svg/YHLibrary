Shader "PRC/Hair_Marschner_Dither"
{
    Properties
    {
        [Header(Surface)]
        [Space(10)]
        _BaseColorMap ("Texture", 2D) = "white" {}
        _BaseColor ("Base Color Tint", Color) = (1,1,1,1)
        _S_Opacity ("Opacity", Range(0, 2)) = 1.1
        _CutOffThreshold ("Solid Core Threshold (Dither Upper)", Range(0.15, 1.0)) = 0.72
        _AlphaSoftness ("Edge Transition Gamma", Range(0.2, 2.5)) = 0.85
        _DarkLift ("Shadow Color Lift (Anti-Black)", Range(0, 1)) = 0.12
        _RootDarken ("Root Depth Darken", Range(0, 0.7)) = 0.18
        _HairDesaturate ("Ash Blonde Desaturate", Range(0, 0.5)) = 0.14
        _ScatterTint ("Blonde Scatter Tint", Color) = (0.98, 0.91, 0.75, 1.0)

        [Space(10)]
        _T_Normal ("Normal Map", 2D) = "bump" {}
        _S_Normal ("Normal Scale", Range(0,5)) = 2
        _LowNormalSmoothness ("Low Normal Smoothness", Range(0,1)) = 0.6

        [Space(10)]
        _T_Rmom ("RMO", 2D) = "white" {}
        _S_Roughness ("Roughness Scale", Range(0, 5)) = 0.45
        _S_Metallic ("Metallic Scale", Range(0, 1)) = 0
        _S_AO ("AO Scale", Range(0, 1.5)) = 1

        [Space(10)]
        _T_DetailNormal ("Detail Normal Map", 2D) = "bump" {}
        _S_DetailNormal ("Detail Normal Scale", Range(0,10)) = 1
        _DetailNormalTiling ("Detail Normal Tiling", Float) = 1
        _DetailVisibleDistance ("Detail Visible Distance", Range(0.1, 100)) = 5
        [Space(20)]

        [Header(Specular)]
        [Space(10)]
        _T_Shift ("Shift Noise", 2D) = "white" {}
        _ShiftStrength ("Shift Noise Strength", Range(0, 0.2)) = 0.155
        _RoughnessMin ("Min Roughness (Anti-Sparkle)", Range(0.08, 0.6)) = 0.6
        _SpecularIntensity ("Specular Intensity", Range(0, 4)) = 1
        _StrandGlintStrength ("Strand Silk Glints", Range(0, 4)) = 1.75
        _SpecularRColor ("Primary Silk Highlight (R)", Color) = (1.0, 0.98, 0.94, 1.0)
        _SpecularTRTColor ("Secondary Gold Sheen (TRT)", Color) = (0.96, 0.87, 0.68, 1.0)
        _MultiScatterStrength ("Multi Scatter Strength", Range(0, 4)) = 1
        _BacklitStrength ("Backlit Translucency", Range(0, 3)) = 0.65
        _EnvReflectionStrength ("Env Silk Reflection", Range(0, 3)) = 0.72
        _EnvDiffuseStrength ("Env Diffuse Lift", Range(0, 3)) = 0.75
        _ShadowFloor ("Soft Shadow Floor", Range(0, 1)) = 0.52
        _T_AO ("AO Map", 2D) = "white" {}
        _StrandAOContrast ("Strand Cavity AO Contrast", Range(1, 6)) = 3.2
        _WrapLighting ("Wrap Lighting", Range(0, 5)) = 0.65

        [Space(20)]
        [Toggle(HAIR_SINGLE_SCATTERING_R)] _HairSingleScatteringR ("Hair Single Scattering R", Float) = 1
        [Toggle(HAIR_SINGLE_SCATTERING_TT)] _HairSingleScatteringTT ("Hair Single Scattering TT", Float) = 1
        [Toggle(HAIR_SINGLE_SCATTERING_TRT)] _HairSingleScatteringTRT ("Hair Single Scattering TRT", Float) = 1
        [Toggle(HAIR_MULTIPLE_SCATTERING)] _HairMultipleScattering ("Hair Multiple Scattering", Float) = 1

        [Space(20)]
        [Toggle(RECEIVE_DIRECTIONAL_SHADOW)] _ReceiveDirectionalShadow ("Receive Directional Shadow", Float) = 1

        // Alpha Clip Shadow
        [HideInInspector] _AlphaRemapMin("AlphaRemapMin", Float) = 0.0
        [HideInInspector] _AlphaRemapMax("AlphaRemapMax", Float) = 1.0
        [HideInInspector] _UseShadowThreshold("_UseShadowThreshold", Float) = 1.0
        [HideInInspector] _UVMappingMask("_UVMappingMask", Color) = (1, 0, 0, 0)
        _AlphaCutoffShadow("_AlphaCutoffShadow", Range(0.0, 1.0)) = 0.68

        [Space(20)]
        _Test ("Test", Vector) = (0,0,0,0)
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
            Name "META"
            Tags { "LightMode" = "META" }

            Cull Off

            HLSLPROGRAM
            #pragma only_renderers d3d11 playstation xboxone xboxseries vulkan metal switch
            #pragma multi_compile_instancing
            #pragma instancing_options renderinglayer
            #pragma shader_feature EDITOR_VISUALIZATION
            #pragma multi_compile _ DOTS_INSTANCING_ON
            #pragma multi_compile _ LOD_FADE_CROSSFADE

            #define SHADERPASS SHADERPASS_LIGHT_TRANSPORT
            #define SCENEPICKINGPASS
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/PickingSpaceTransforms.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Material.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/Lit.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/ShaderPass/LitSharePass.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/Lit/LitData.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/RenderPipeline/ShaderPass/ShaderPassLightTransport.hlsl"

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

            #pragma multi_compile_fragment HAIR_SINGLE_SCATTERING_R _
            #pragma multi_compile_fragment HAIR_SINGLE_SCATTERING_TT _
            #pragma multi_compile_fragment HAIR_SINGLE_SCATTERING_TRT _
            #pragma multi_compile_fragment HAIR_MULTIPLE_SCATTERING _

            // Punctual/Area shadows are not sampled in this shader; single defaults eliminate 6x unused variants
            #define PUNCTUAL_SHADOW_LOW
            #define AREA_SHADOW_MEDIUM

            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Common.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/ShaderLibrary/ShaderVariables.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/Packing.hlsl"
            #include "Packages/com.unity.render-pipelines.core/ShaderLibrary/EntityLighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Lighting/Lighting.hlsl"
            #include "Packages/com.unity.render-pipelines.high-definition/Runtime/Material/BuiltinGIUtilities.hlsl"

            #define HAIR_DITHER_CLIP

            #include "K_Utilities.hlsl"
            #include "K_ShadingInputs.hlsl"
            #include "K_ShadingSurface.hlsl"
            #include "K_Lighting.hlsl"
            #include "PRC_Hair.hlsl"

            #include "MarschnerHairShadingPass.hlsl"

            ENDHLSL
        }
    }
}

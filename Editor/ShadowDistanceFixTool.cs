using UnityEditor;
using UnityEditorInternal;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;
using YHLibrary.Showcase;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 修复 HDRP 角色展示场景拉远后阴影消失的问题：
    /// 1. 立即同步内存中 QualitySettings.shadowDistance / shadowNearPlaneOffset（防止 HDRP LightLoop 在 15m 处静默截断）；
    /// 2. 同步全局 Volume 的 HDShadowSettings（60m 覆盖 + 4 级均衡级联）；
    /// 3. 优化主方向光的偏移与视锥剔除（不破坏未保存场景改动，可 Ctrl+Z 撤销）。
    /// </summary>
    [InitializeOnLoad]
    public static class ShadowDistanceFixTool
    {
        private const float TargetQualityShadowDistance = 120f;
        private const float TargetNearPlaneOffset = 10f;
        private const float TargetVolumeMaxShadowDistance = 100f;

        static ShadowDistanceFixTool()
        {
            EditorApplication.delayCall += SyncInMemoryQualityShadowSettings;
        }

        private static void SyncInMemoryQualityShadowSettings()
        {
            bool changed = false;
            if (QualitySettings.shadowDistance < TargetQualityShadowDistance - 0.5f)
            {
                QualitySettings.shadowDistance = TargetQualityShadowDistance;
                changed = true;
            }
            if (QualitySettings.shadowNearPlaneOffset < TargetNearPlaneOffset - 0.5f)
            {
                QualitySettings.shadowNearPlaneOffset = TargetNearPlaneOffset;
                changed = true;
            }

            if (changed)
            {
                SceneView.RepaintAll();
                InternalEditorUtility.RepaintAllViews();
                Debug.Log($"[ShadowDistanceFixTool] 已自动同步当前编辑器阴影距离上限：{QualitySettings.shadowDistance:F0}m，NearPlaneOffset={QualitySettings.shadowNearPlaneOffset:F0}m。");
            }
        }

        [MenuItem("Tools/YHLibrary/一键修复远距离阴影（薇尔莉特 & 红莲）")]
        public static void FixAllDistanceShadows()
        {
            // 1) 同步内存中的 QualitySettings（立即可见，无需重启 Unity）
            QualitySettings.shadowDistance = TargetQualityShadowDistance;
            QualitySettings.shadowNearPlaneOffset = TargetNearPlaneOffset;

            // 2) 同步场景全局 Volume 中的 HDShadowSettings
            int volumeUpdated = 0;
            Volume[] volumes = Object.FindObjectsByType<Volume>(FindObjectsInactive.Include, FindObjectsSortMode.None);
            foreach (Volume vol in volumes)
            {
                if (vol == null || vol.sharedProfile == null)
                    continue;

                if (vol.sharedProfile.TryGet(out HDShadowSettings shadowSettings))
                {
                    Undo.RecordObject(shadowSettings, "修复远距离阴影配置");
                    shadowSettings.active = true;
                    shadowSettings.maxShadowDistance.overrideState = true;
                    shadowSettings.maxShadowDistance.value = TargetVolumeMaxShadowDistance;
                    shadowSettings.cascadeShadowSplitCount.overrideState = true;
                    shadowSettings.cascadeShadowSplitCount.value = 4;
                    shadowSettings.cascadeShadowSplit0.overrideState = true;
                    shadowSettings.cascadeShadowSplit0.value = 0.05f;
                    shadowSettings.cascadeShadowSplit1.overrideState = true;
                    shadowSettings.cascadeShadowSplit1.value = 0.18f;
                    shadowSettings.cascadeShadowSplit2.overrideState = true;
                    shadowSettings.cascadeShadowSplit2.value = 0.50f;
                    shadowSettings.cascadeShadowBorder0.overrideState = true;
                    shadowSettings.cascadeShadowBorder0.value = 0.08f;
                    shadowSettings.cascadeShadowBorder1.overrideState = true;
                    shadowSettings.cascadeShadowBorder1.value = 0.08f;
                    shadowSettings.cascadeShadowBorder2.overrideState = true;
                    shadowSettings.cascadeShadowBorder2.value = 0.10f;
                    shadowSettings.cascadeShadowBorder3.overrideState = true;
                    shadowSettings.cascadeShadowBorder3.value = 0.35f;

                    EditorUtility.SetDirty(shadowSettings);
                    EditorUtility.SetDirty(vol.sharedProfile);
                    volumeUpdated++;
                }
            }

            // 3) 优化活动场景中的方向光参数（用 SerializedObject 安全写入并支持 Undo）
            int dirLightUpdated = 0;
            Light[] lights = Object.FindObjectsByType<Light>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (Light l in lights)
            {
                if (l == null || l.type != LightType.Directional)
                    continue;

                SerializedObject lightSO = new SerializedObject(l);
                SerializedProperty cullProp = lightSO.FindProperty("m_UseViewFrustumForShadowCasterCull");
                if (cullProp != null)
                {
                    cullProp.boolValue = false;
                }
                lightSO.ApplyModifiedProperties();

                HDAdditionalLightData hdLight = l.GetComponent<HDAdditionalLightData>();
                if (hdLight != null)
                {
                    SerializedObject hdSO = new SerializedObject(hdLight);
                    SerializedProperty normalBias = hdSO.FindProperty("m_NormalBias");
                    if (normalBias != null) normalBias.floatValue = 0.22f;
                    SerializedProperty slopeBias = hdSO.FindProperty("m_SlopeBias");
                    if (slopeBias != null) slopeBias.floatValue = 0.22f;
                    SerializedProperty useOverride = hdSO.FindProperty("m_ShadowResolution.m_UseOverride");
                    if (useOverride != null) useOverride.boolValue = true;
                    SerializedProperty resOverride = hdSO.FindProperty("m_ShadowResolution.m_Override");
                    if (resOverride != null) resOverride.intValue = 4096;
                    hdSO.ApplyModifiedProperties();
                }

                EditorUtility.SetDirty(l);
                dirLightUpdated++;
            }

            AssetDatabase.SaveAssets();
            SceneView.RepaintAll();
            InternalEditorUtility.RepaintAllViews();

            // 4) 输出当前视距与 FOV 诊断信息，方便核对
            string camInfo = "未检测到 SceneView";
            SceneView sv = SceneView.lastActiveSceneView;
            if (sv != null && sv.camera != null)
            {
                float fov = sv.camera.fieldOfView;
                string distText = "";
                GameObject violet = GameObject.Find("Violet Evergarden");
                if (violet != null)
                {
                    float d = Vector3.Distance(sv.camera.transform.position, violet.transform.position + Vector3.up * 1.5f);
                    distText += $"，距薇尔莉特 {d:F2}m";
                }
                GameObject scarlet = GameObject.Find("Nikke_Scarlet");
                if (scarlet != null)
                {
                    float d = Vector3.Distance(sv.camera.transform.position, scarlet.transform.position + Vector3.up * 1.5f);
                    distText += $"，距红莲 {d:F2}m";
                }
                camInfo = $"SceneView FOV={fov:F1}°{distText}";
            }

            Debug.Log($"[ShadowDistanceFixTool] 修复完成！Quality={QualitySettings.names[QualitySettings.GetQualityLevel()]}，QualityShadowDist={QualitySettings.shadowDistance:F0}m，Volume更新={volumeUpdated}，方向光更新={dirLightUpdated}，{camInfo}。");
        }

        [MenuItem("Tools/YHLibrary/一键开启智能远近自适应阴影（近景发丝 + 远景100m）")]
        public static void AttachAdaptiveShadowComponent()
        {
            FixAllDistanceShadows();

            HDRPAdaptiveShadowDistance existing = Object.FindFirstObjectByType<HDRPAdaptiveShadowDistance>();
            if (existing != null)
            {
                existing.enableAdaptiveShadows = true;
                EditorUtility.SetDirty(existing);
                Selection.activeGameObject = existing.gameObject;
                SceneView.RepaintAll();
                Debug.Log($"[ShadowDistanceFixTool] 已启用「{existing.gameObject.name}」上的 HDRPAdaptiveShadowDistance！微距自动保发丝，拉远自动扩到 100m。");
                return;
            }

            GameObject host = GameObject.Find("Sky and Fog Global Volume");
            if (host == null)
            {
                Volume vol = Object.FindFirstObjectByType<Volume>();
                host = vol != null ? vol.gameObject : new GameObject("AdaptiveShadowController");
            }

            HDRPAdaptiveShadowDistance comp = Undo.AddComponent<HDRPAdaptiveShadowDistance>(host);
            comp.enableAdaptiveShadows = true;
            EditorUtility.SetDirty(host);
            Selection.activeGameObject = host;
            SceneView.RepaintAll();
            InternalEditorUtility.RepaintAllViews();
            Debug.Log($"[ShadowDistanceFixTool] 已挂载 HDRPAdaptiveShadowDistance 到「{host.name}」！微距自动保发丝，拉远自动扩到 100m。");
        }
    }
}

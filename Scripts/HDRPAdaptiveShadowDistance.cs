using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;

namespace YHLibrary.Showcase
{
    /// <summary>
    /// 相机距离自适应 HDRP 阴影级联组件：
    /// - 近景/微距特写（如眼睛、刘海发丝）：自动收缩 MaxShadowDistance 与 Cascade 0，保证 0.1mm 级发丝/睫毛投影清晰锐利；
    /// - 中景/全身/远景拉远（最远支持 100m）：按相机到当前可见角色的距离动态扩展阴影范围，绝不出现拉远阴影消失；
    /// - 通过运行时临时高优先级 Volume 生效，不修改、不污染磁盘上的 Volume Profile 资产。
    /// </summary>
    [ExecuteAlways]
    [DisallowMultipleComponent]
    public class HDRPAdaptiveShadowDistance : MonoBehaviour
    {
        [Header("总开关")]
        [Tooltip("开启后，每帧自动按镜头与角色的距离动态缩放阴影距离与级联，兼顾微距发丝阴影和远景不丢影。")]
        public bool enableAdaptiveShadows = true;

        [Header("追踪目标（留空则自动查找 Violet Evergarden 与 Nikke_Scarlet）")]
        public List<Transform> characterRoots = new List<Transform>();

        [Header("距离与范围参数")]
        [Tooltip("微距特写时的最小阴影覆盖距离（米），越小发丝和睫毛阴影越锐利。")]
        [Range(0.8f, 3.0f)]
        public float minShadowDistance = 1.4f;

        [Tooltip("远景时的最大阴影覆盖距离（米）。")]
        [Range(30f, 150f)]
        public float maxShadowDistanceLimit = 100f;

        [Tooltip("50m 内保持高精度不衰减，超过该距离后末端渐变柔和。")]
        [Range(20f, 80f)]
        public float highPrecisionRange = 50f;

        [Tooltip("角色背后多留出的阴影安全余量（米），防止角色背面/大帽檐/武器被裁掉。")]
        [Range(0.5f, 6.0f)]
        public float behindCharacterMargin = 2.2f;

        [Header("只读调试信息")]
        [SerializeField] private float lastCameraDistance;
        [SerializeField] private float lastAppliedMaxDistance;

        private GameObject _runtimeVolumeGo;
        private Volume _runtimeVolume;
        private VolumeProfile _runtimeProfile;
        private HDShadowSettings _runtimeShadows;

        private readonly List<Transform> _autoTargets = new List<Transform>(4);
        private float _nextAutoScanTime;

        private void OnEnable()
        {
            EnsureRuntimeVolume();
            RenderPipelineManager.beginContextRendering -= OnBeginContextRendering;
            RenderPipelineManager.beginContextRendering += OnBeginContextRendering;
        }

        private void OnDisable()
        {
            RenderPipelineManager.beginContextRendering -= OnBeginContextRendering;
            DestroyRuntimeVolume();
        }

        private void OnDestroy()
        {
            RenderPipelineManager.beginContextRendering -= OnBeginContextRendering;
            DestroyRuntimeVolume();
        }

        private void EnsureRuntimeVolume()
        {
            if (_runtimeShadows != null && _runtimeVolume != null)
                return;

            DestroyRuntimeVolume();

            _runtimeVolumeGo = new GameObject("_RuntimeAdaptiveShadowVolume");
            _runtimeVolumeGo.hideFlags = HideFlags.HideAndDontSave;

            _runtimeVolume = _runtimeVolumeGo.AddComponent<Volume>();
            _runtimeVolume.isGlobal = true;
            _runtimeVolume.priority = 9999f;
            _runtimeVolume.weight = 1f;

            _runtimeProfile = ScriptableObject.CreateInstance<VolumeProfile>();
            _runtimeProfile.hideFlags = HideFlags.HideAndDontSave;

            _runtimeShadows = _runtimeProfile.Add<HDShadowSettings>(overrides: true);
            _runtimeShadows.active = true;
            _runtimeShadows.cascadeShadowSplitCount.overrideState = true;
            _runtimeShadows.cascadeShadowSplitCount.value = 4;

            _runtimeVolume.sharedProfile = _runtimeProfile;
        }

        private void DestroyRuntimeVolume()
        {
            if (_runtimeProfile != null)
            {
                if (Application.isPlaying) Destroy(_runtimeProfile);
                else DestroyImmediate(_runtimeProfile);
                _runtimeProfile = null;
                _runtimeShadows = null;
            }

            if (_runtimeVolumeGo != null)
            {
                if (Application.isPlaying) Destroy(_runtimeVolumeGo);
                else DestroyImmediate(_runtimeVolumeGo);
                _runtimeVolumeGo = null;
                _runtimeVolume = null;
            }
        }

        private void RefreshTargetsIfNeeded()
        {
            if (characterRoots != null && characterRoots.Count > 0)
            {
                bool hasValid = false;
                for (int i = 0; i < characterRoots.Count; i++)
                {
                    if (characterRoots[i] != null)
                    {
                        hasValid = true;
                        break;
                    }
                }
                if (hasValid)
                    return;
            }

            if (_autoTargets.Count > 0 && Time.realtimeSinceStartup < _nextAutoScanTime)
            {
                bool allAlive = true;
                for (int i = 0; i < _autoTargets.Count; i++)
                {
                    if (_autoTargets[i] == null) { allAlive = false; break; }
                }
                if (allAlive)
                    return;
            }

            _nextAutoScanTime = Time.realtimeSinceStartup + 2.0f;
            _autoTargets.Clear();

            string[] knownNames = { "Violet Evergarden", "Nikke_Scarlet" };
            for (int i = 0; i < knownNames.Length; i++)
            {
                GameObject go = GameObject.Find(knownNames[i]);
                if (go != null && go.activeInHierarchy)
                {
                    _autoTargets.Add(go.transform);
                }
            }
        }

        private void OnBeginContextRendering(ScriptableRenderContext context, List<Camera> cameras)
        {
            if (!enableAdaptiveShadows || cameras == null || cameras.Count == 0)
            {
                if (_runtimeVolume != null) _runtimeVolume.enabled = false;
                return;
            }

            Camera activeCam = null;
            for (int i = 0; i < cameras.Count; i++)
            {
                Camera c = cameras[i];
                if (c != null && (c.cameraType == CameraType.SceneView || c.cameraType == CameraType.Game))
                {
                    activeCam = c;
                    break;
                }
            }

            if (activeCam == null)
                return;

            EnsureRuntimeVolume();
            _runtimeVolume.enabled = true;

            RefreshTargetsIfNeeded();
            List<Transform> targets = (characterRoots != null && characterRoots.Count > 0) ? characterRoots : _autoTargets;

            // 确保 QualitySettings 不会把动态距离截断
            if (QualitySettings.shadowDistance < maxShadowDistanceLimit + 10f)
            {
                QualitySettings.shadowDistance = maxShadowDistanceLimit + 20f;
            }

            float nearestDist = float.MaxValue;
            float farthestInViewDist = 0f;
            float fallbackNearest = float.MaxValue;

            Vector3 camPos = activeCam.transform.position;
            Vector3 camFwd = activeCam.transform.forward;
            float cosHalfCone = Mathf.Cos(Mathf.Clamp(activeCam.fieldOfView * 0.85f + 12f, 18f, 80f) * Mathf.Deg2Rad);

            // 在每个角色脚/胸/头三个高度采样，精确拿到镜头实际对准部位的距离
            float[] sampleHeights = { 0.35f, 1.35f, 2.20f };

            for (int t = 0; t < targets.Count; t++)
            {
                Transform root = targets[t];
                if (root == null || !root.gameObject.activeInHierarchy)
                    continue;

                float charMinDist = float.MaxValue;
                float charMaxDist = 0f;
                bool inView = false;

                for (int h = 0; h < sampleHeights.Length; h++)
                {
                    Vector3 samplePos = root.TransformPoint(new Vector3(0f, sampleHeights[h], 0f));
                    Vector3 toPt = samplePos - camPos;
                    float dist = toPt.magnitude;
                    if (dist < fallbackNearest) fallbackNearest = dist;

                    if (dist > 0.001f)
                    {
                        float dot = Vector3.Dot(toPt / dist, camFwd);
                        // 近距 1.5m 内无论角度都算可见，远距看是否落入视野锥
                        if (dist < 1.5f || dot >= cosHalfCone)
                        {
                            inView = true;
                            if (dist < charMinDist) charMinDist = dist;
                            if (dist > charMaxDist) charMaxDist = dist;
                        }
                    }
                }

                if (inView)
                {
                    if (charMinDist < nearestDist) nearestDist = charMinDist;
                    if (charMaxDist > farthestInViewDist) farthestInViewDist = charMaxDist;
                }
            }

            if (nearestDist > 1e5f)
            {
                nearestDist = (fallbackNearest < 1e5f) ? fallbackNearest : 5f;
                farthestInViewDist = nearestDist;
            }

            // 计算动态 MaxShadowDistance：
            // 微距(0.3m) -> ~1.4m，半身(3m) -> ~6m，全身(10m) -> ~15m，50m -> ~60m，最远 100m
            float margin = Mathf.Lerp(0.9f, behindCharacterMargin + 2.5f, Mathf.InverseLerp(0.5f, 20f, farthestInViewDist));
            float targetMaxDist = Mathf.Clamp(farthestInViewDist * 1.18f + margin, minShadowDistance, maxShadowDistanceLimit);

            // 动态分配 4 级级联，让近景发丝永远落在超高密度级联内
            float split0, split1, split2, border3;
            if (targetMaxDist <= 2.8f)
            {
                // 微距特写模式（眼睛/发丝/睫毛极致清晰）
                split0 = 0.20f;
                split1 = 0.42f;
                split2 = 0.72f;
                border3 = 0.15f;
            }
            else if (targetMaxDist <= highPrecisionRange)
            {
                // 中远景高精度模式（紧贴角色距离分布，不浪费前段级联）
                float nearFocus = Mathf.Max(0.25f, nearestDist - 0.35f);
                split0 = Mathf.Clamp((nearFocus + 0.65f) / targetMaxDist, 0.06f, 0.32f);
                split1 = Mathf.Clamp((nearestDist + 1.80f) / targetMaxDist, split0 + 0.10f, 0.62f);
                split2 = Mathf.Clamp((farthestInViewDist + 2.20f) / targetMaxDist, split1 + 0.12f, 0.86f);
                border3 = 0.12f;
            }
            else
            {
                // 50~100m 远景模式：前 3 级保 50m 内清晰，第 4 级柔和过渡至 100m
                split0 = 0.06f;
                split1 = 0.22f;
                split2 = Mathf.Clamp(highPrecisionRange / targetMaxDist, 0.45f, 0.72f);
                border3 = 0.32f;
            }

            _runtimeShadows.maxShadowDistance.overrideState = true;
            _runtimeShadows.maxShadowDistance.value = targetMaxDist;
            _runtimeShadows.cascadeShadowSplit0.overrideState = true;
            _runtimeShadows.cascadeShadowSplit0.value = split0;
            _runtimeShadows.cascadeShadowSplit1.overrideState = true;
            _runtimeShadows.cascadeShadowSplit1.value = split1;
            _runtimeShadows.cascadeShadowSplit2.overrideState = true;
            _runtimeShadows.cascadeShadowSplit2.value = split2;
            _runtimeShadows.cascadeShadowBorder0.overrideState = true;
            _runtimeShadows.cascadeShadowBorder0.value = 0.08f;
            _runtimeShadows.cascadeShadowBorder1.overrideState = true;
            _runtimeShadows.cascadeShadowBorder1.value = 0.08f;
            _runtimeShadows.cascadeShadowBorder2.overrideState = true;
            _runtimeShadows.cascadeShadowBorder2.value = 0.10f;
            _runtimeShadows.cascadeShadowBorder3.overrideState = true;
            _runtimeShadows.cascadeShadowBorder3.value = border3;

            lastCameraDistance = nearestDist;
            lastAppliedMaxDistance = targetMaxDist;
        }
    }
}

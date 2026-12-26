using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;

namespace YHLibrary.Showcase
{
    /// <summary>
    /// 区分 Scene 视图与 Game 视图（特别是 4K 高分屏）的 HDRP Bloom 自适应组件。
    /// 通过 RenderPipelineManager.beginCameraRendering 直接写入每台相机独立的 HDCamera.volumeStack：
    /// - 不修改、不污染磁盘上的 Volume Profile 资产；
    /// - Scene 视图与 Game 视图同屏并排显示时互不干扰、零闪屏；
    /// - 编辑器模式与运行（Play）模式全程生效。
    /// </summary>
    [ExecuteAlways]
    [DisallowMultipleComponent]
    public class HDRPBloomViewAdapter : MonoBehaviour
    {
        public enum GameAdaptMode
        {
            [InspectorName("自动按分辨率适配（推荐）")]
            AutoByResolution = 0,

            [InspectorName("手动固定 Game 视图参数")]
            ManualGameOverride = 1
        }

        [Header("总开关")]
        [Tooltip("勾选后，自动区分 Scene 与 Game 视图的 Bloom；取消勾选可立刻对比原版效果。")]
        public bool enableAdapter = true;

        [Tooltip("Game 视图的 Bloom 适配模式。")]
        public GameAdaptMode gameAdaptMode = GameAdaptMode.AutoByResolution;

        [Header("Game 视图 4K / 高分屏参数（Scene 视图不受影响）")]
        [Tooltip("当 Game 画面长边大于等于该像素值时（如 4K=3840），启用下方的高分屏 Quarter Bloom 与扩散补偿。")]
        [Min(1280)]
        public int highResThresholdPx = 2200;

        [Tooltip("参考的 Scene 窗口标准长边像素（用于 1080p~2K 之间的平滑过渡）。")]
        [Min(640)]
        public int referenceWidthPx = 1280;

        [Tooltip("高分屏 Game 视图使用的 Bloom 分辨率（官方推荐 4K 用 Quarter 避免光晕半径缩水）。")]
        public BloomResolution gameHighResResolution = BloomResolution.Quarter;

        [Tooltip("高分屏（4K）Game 视图的目标 Scatter 扩散度（默认 0.46 对齐原版 Scene 奶油柔光）。")]
        [Range(0f, 1f)]
        public float gameHighResScatter = 0.46f;

        [Tooltip("高分屏（4K）Game 视图的 Bloom 强度倍率（1.0 = 沿用 Volume 原强度）。")]
        [Range(0f, 2f)]
        public float gameIntensityMultiplier = 1.0f;

        [Tooltip("仅在「手动固定 Game 视图参数」模式下使用的绝对强度值。")]
        [Range(0f, 1f)]
        public float manualGameIntensity = 0.60f;

        [Tooltip("是否同时允许覆盖 Game 视图的 Bloom 阈值（默认关闭，沿用 Volume 原阈值）。")]
        public bool overrideGameThreshold = false;

        [Min(0f)]
        public float gameThreshold = 0.45f;

        [Header("Scene 视图（默认完全保留 Volume 原配置）")]
        [Tooltip("关闭时，Scene 视图原汁原味使用全局 Volume 配置；开启后可单独微调 Scene 视图 Bloom。")]
        public bool overrideSceneView = false;

        public BloomResolution sceneResolution = BloomResolution.Half;

        [Range(0f, 1f)]
        public float sceneScatter = 0.279f;

        [Range(0f, 1f)]
        public float sceneIntensity = 0.60f;

        private void OnEnable()
        {
            RenderPipelineManager.beginCameraRendering -= OnBeginCameraRendering;
            RenderPipelineManager.beginCameraRendering += OnBeginCameraRendering;
        }

        private void OnDisable()
        {
            RenderPipelineManager.beginCameraRendering -= OnBeginCameraRendering;
        }

#if UNITY_EDITOR
        private void OnValidate()
        {
            UnityEditorInternal.InternalEditorUtility.RepaintAllViews();
        }
#endif

        private void OnBeginCameraRendering(ScriptableRenderContext context, Camera camera)
        {
            if (!enableAdapter || camera == null)
                return;

            CameraType camType = camera.cameraType;
            if (camType != CameraType.Game && camType != CameraType.SceneView)
                return;

            HDCamera hdCamera = HDCamera.GetOrCreate(camera);
            if (hdCamera == null || hdCamera.volumeStack == null)
                return;

            Bloom bloom = hdCamera.volumeStack.GetComponent<Bloom>();
            if (bloom == null || !bloom.active)
                return;

            if (camType == CameraType.SceneView)
            {
                if (overrideSceneView)
                {
                    ApplyCustomBloom(bloom, sceneResolution, sceneScatter, sceneIntensity, overrideThreshold: false, threshold: 0f);
                }
                return;
            }

            // CameraType.Game 专属处理
            if (gameAdaptMode == GameAdaptMode.ManualGameOverride)
            {
                ApplyCustomBloom(
                    bloom,
                    gameHighResResolution,
                    gameHighResScatter,
                    manualGameIntensity,
                    overrideGameThreshold,
                    gameThreshold);
                return;
            }

            // AutoByResolution：根据实际渲染像素尺寸自动补偿 HDRP Bloom 的 Mip 半径塌陷
            int maxDim = Mathf.Max(camera.pixelWidth, camera.pixelHeight);
            float baseScatter = bloom.scatter.value;
            float baseIntensity = bloom.intensity.value;

            if (maxDim >= highResThresholdPx)
            {
                float targetIntensity = Mathf.Clamp01(baseIntensity * gameIntensityMultiplier);
                ApplyCustomBloom(
                    bloom,
                    gameHighResResolution,
                    gameHighResScatter,
                    targetIntensity,
                    overrideGameThreshold,
                    gameThreshold);
            }
            else if (maxDim > referenceWidthPx)
            {
                // 1080p ~ 2K 中等分辨率下：维持 Half 分辨率并温和提升 Scatter，确保各分辨率观感连贯
                float t = Mathf.InverseLerp(referenceWidthPx, highResThresholdPx, maxDim);
                float midScatter = Mathf.Lerp(baseScatter, Mathf.Min(gameHighResScatter, baseScatter + 0.14f), t);
                float midIntensity = Mathf.Clamp01(baseIntensity * Mathf.Lerp(1f, gameIntensityMultiplier, t));
                ApplyCustomBloom(
                    bloom,
                    BloomResolution.Half,
                    midScatter,
                    midIntensity,
                    overrideGameThreshold,
                    gameThreshold);
            }
        }

        private static void ApplyCustomBloom(
            Bloom bloom,
            BloomResolution resolution,
            float scatter,
            float intensity,
            bool overrideThreshold,
            float threshold)
        {
            // 开启 Custom 覆盖，让 Bloom.resolution 读取我们的自定义分辨率并保留高质量滤波防闪烁
            bloom.quality.overrideState = true;
            bloom.quality.levelAndOverride = ((int)ScalableSettingLevelParameter.Level.High, true);

            bloom.resolution = resolution;
            bloom.highQualityPrefiltering = true;
            bloom.highQualityFiltering = true;

            bloom.scatter.overrideState = true;
            bloom.scatter.value = Mathf.Clamp01(scatter);

            bloom.intensity.overrideState = true;
            bloom.intensity.value = Mathf.Clamp01(intensity);

            if (overrideThreshold)
            {
                bloom.threshold.overrideState = true;
                bloom.threshold.value = Mathf.Max(0f, threshold);
            }
        }
    }
}

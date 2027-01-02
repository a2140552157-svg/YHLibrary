using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;
using UnityEngine.UI;

namespace YHLibrary.Showcase
{
    /// <summary>
    /// 滑块按压状态监听器：用户手动拖动太阳角度滑块时暂时让出自动旋转控制权，松手后从新角度继续平滑转动。
    /// </summary>
    public class SunSliderDragWatcher : MonoBehaviour, IPointerDownHandler, IPointerUpHandler
    {
        public bool IsDragging { get; private set; }
        public Action<bool> OnDragStateChanged;

        public void OnPointerDown(PointerEventData eventData)
        {
            IsDragging = true;
            OnDragStateChanged?.Invoke(true);
        }

        public void OnPointerUp(PointerEventData eventData)
        {
            IsDragging = false;
            OnDragStateChanged?.Invoke(false);
        }

        private void OnDisable()
        {
            IsDragging = false;
        }
    }

    /// <summary>
    /// 太阳绕世界 Y 轴转动 UGUI 控制器：
    /// - 支持滑动条手动 0°~360° 精准调节太阳水平方向（Yaw），可选微调俯仰角（Pitch）；
    /// - 支持自动绕 Y 轴匀速转动、暂停/继续、正/反转方向切换、自由调速滑块与 0.5x/1x/2x/4x 快捷挡位；
    /// - 可选同步旋转 HDRI 天空盒（退出 Play 模式自动还原天空资产，不污染磁盘文件）；
    /// - 支持一键折叠面板，以及按 L 键显隐、按 R 键开关自动旋转。
    /// </summary>
    [ExecuteAlways]
    [DisallowMultipleComponent]
    public class SunYawControlUI : MonoBehaviour
    {
        [Header("目标灯光与天空")]
        [Tooltip("要旋转的太阳方向光（留空自动查找场景中主 Directional Light）。")]
        public Light sunLight;

        [Tooltip("是否将 HDRI 天空盒随太阳 Y 轴一起旋转（退出播放时自动恢复原值）。")]
        public bool syncHdriSkyRotation = false;

        [Header("旋转与调速参数")]
        [Tooltip("是否开启太阳绕 Y 轴自动转动。")]
        public bool autoRotate = false;

        [Tooltip("自动转动速度（度/秒）。")]
        [Range(1f, 180f)]
        public float rotationSpeed = 30f;

        [Tooltip("反转旋转方向（逆时针）。")]
        public bool reverseDirection = false;

        [Tooltip("是否在 Play 模式响应快捷键（L 显隐面板，R 开关自动转动）。")]
        public bool enableHotkeys = true;

        [Header("面板显示大小（支持 4K 高分屏随时实时缩放）")]
        [Tooltip("整体面板缩放倍率，觉得太大或太小可直接拖这个滑块实时改大小。")]
        [Range(0.6f, 2.5f)]
        public float uiScale = 1.30f;

        [Header("UGUI 控件引用（由生成工具自动绑定，也可手动调整外观）")]
        public GameObject panelRoot;
        public GameObject bodyContent;
        public Text collapseButtonText;

        public Slider yawSlider;
        public Text yawValueText;

        public Slider pitchSlider;
        public Text pitchValueText;

        public Button autoRotateButton;
        public Image autoRotateButtonBg;
        public Text autoRotateButtonText;

        public Button directionButton;
        public Text directionButtonText;

        public Button resetButton;

        public Slider speedSlider;
        public Text speedValueText;

        public Button speedPreset05Button;
        public Button speedPreset10Button;
        public Button speedPreset20Button;
        public Button speedPreset40Button;

        public Toggle syncSkyToggle;
        public Button collapseButton;

        private float _initialYaw;
        private float _initialPitch;
        private float _initialRoll;
        private float _currentYaw;
        private float _currentPitch;
        private bool _capturedInitialLight;

        private HDRISky _hdriSky;
        private float _initialSkyRotation;
        private bool _capturedInitialSky;

        private bool _suppressUiEvents;
        private bool _isCollapsed;
        private SunSliderDragWatcher _yawDragWatcher;

        // 运行时动态字体与圆角精灵（不序列化进场景，避免保存重开后出现 Missing 引用）
        private static Font _cachedCjkFont;
        private static Sprite _cachedRoundedRectSprite;
        private static Sprite _cachedCircleSprite;

        private static readonly Color ColPanelBg        = new Color(0.07f, 0.085f, 0.115f, 0.84f);
        private static readonly Color ColHeaderBg       = new Color(0.11f, 0.135f, 0.185f, 0.92f);
        private static readonly Color ColCardBg         = new Color(0.12f, 0.145f, 0.195f, 0.72f);
        private static readonly Color ColButtonIdle     = new Color(0.20f, 0.235f, 0.30f, 0.95f);
        private static readonly Color ColSunGold        = new Color(0.95f, 0.72f, 0.24f, 1.0f);
        private static readonly Color ColSunGoldActive  = new Color(0.88f, 0.56f, 0.14f, 1.0f);
        private static readonly Color ColSpeedBlue      = new Color(0.36f, 0.72f, 0.98f, 1.0f);
        private static readonly Color ColSliderTrack    = new Color(0.18f, 0.21f, 0.27f, 0.95f);
        private static readonly Color ColTextMain       = new Color(0.95f, 0.96f, 0.98f, 1.0f);
        private static readonly Color ColTextSub        = new Color(0.72f, 0.76f, 0.84f, 1.0f);

        private void OnEnable()
        {
            AutoFindSunLightIfNeeded();
            ApplyRuntimeVisualResources();
            ApplyPanelScale();

            if (Application.isPlaying)
            {
                CaptureInitialStates();
                BindUiListeners();
                RefreshUiFromState();
            }
        }

        private void OnValidate()
        {
            ApplyPanelScale();
        }

        public void ApplyPanelScale()
        {
            if (panelRoot != null)
            {
                float s = Mathf.Clamp(uiScale, 0.6f, 2.5f);
                panelRoot.transform.localScale = new Vector3(s, s, 1f);
                RectTransform rt = panelRoot.GetComponent<RectTransform>();
                if (rt != null)
                {
                    LayoutRebuilder.ForceRebuildLayoutImmediate(rt);
                }
            }
        }

        private void Start()
        {
            AutoFindSunLightIfNeeded();
            ApplyRuntimeVisualResources();

            if (Application.isPlaying)
            {
                if (panelRoot == null)
                {
                    BuildDefaultUguiInto(gameObject, this);
                    ApplyRuntimeVisualResources();
                }

                CaptureInitialStates();
                BindUiListeners();
                RefreshUiFromState();
            }
        }

        private void OnDisable()
        {
            UnbindUiListeners();
            RestoreSkyIfNeeded();
        }

        private void OnDestroy()
        {
            UnbindUiListeners();
            RestoreSkyIfNeeded();
        }

        private void Update()
        {
            if (!Application.isPlaying)
                return;

            if (enableHotkeys)
            {
                if (Input.GetKeyDown(KeyCode.L) && panelRoot != null)
                {
                    panelRoot.SetActive(!panelRoot.activeSelf);
                }
                else if (Input.GetKeyDown(KeyCode.R))
                {
                    ToggleAutoRotate();
                }
            }

            if (sunLight == null)
            {
                AutoFindSunLightIfNeeded();
                if (sunLight == null) return;
                CaptureInitialStates();
            }

            bool userDraggingYaw = (_yawDragWatcher != null && _yawDragWatcher.IsDragging);
            if (autoRotate && !userDraggingYaw)
            {
                float dir = reverseDirection ? -1f : 1f;
                _currentYaw = Mathf.Repeat(_currentYaw + dir * rotationSpeed * Time.deltaTime, 360f);
                ApplySunAnglesToScene();
                RefreshAngleUiOnly();
            }
        }

        public void AutoFindSunLightIfNeeded()
        {
            if (sunLight != null)
                return;

            // 优先查找场景中已开启的 Directional Light
            Light[] lights = FindObjectsByType<Light>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            for (int i = 0; i < lights.Length; i++)
            {
                if (lights[i] != null && lights[i].type == LightType.Directional && lights[i].enabled)
                {
                    sunLight = lights[i];
                    return;
                }
            }

            // 兜底查找禁用或任意方向光
            lights = FindObjectsByType<Light>(FindObjectsInactive.Include, FindObjectsSortMode.None);
            for (int i = 0; i < lights.Length; i++)
            {
                if (lights[i] != null && lights[i].type == LightType.Directional)
                {
                    sunLight = lights[i];
                    return;
                }
            }
        }

        private void CaptureInitialStates()
        {
            if (!_capturedInitialLight && sunLight != null)
            {
                Vector3 euler = sunLight.transform.eulerAngles;
                _initialPitch = NormalizePitch(euler.x);
                _initialYaw = Mathf.Repeat(euler.y, 360f);
                _initialRoll = euler.z;
                _currentYaw = _initialYaw;
                _currentPitch = _initialPitch;
                _capturedInitialLight = true;

                // 避免与场景旧的 AutoRotation 脚本抢控制权
                AutoRotation legacy = sunLight.GetComponent<AutoRotation>();
                if (legacy != null && legacy.isRotate)
                {
                    legacy.isRotate = false;
                }
            }

            if (!_capturedInitialSky)
            {
                Volume[] volumes = FindObjectsByType<Volume>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
                for (int i = 0; i < volumes.Length; i++)
                {
                    Volume vol = volumes[i];
                    if (vol != null && vol.isGlobal && vol.sharedProfile != null && vol.sharedProfile.TryGet(out HDRISky sky))
                    {
                        _hdriSky = sky;
                        _initialSkyRotation = sky.rotation.value;
                        _capturedInitialSky = true;
                        break;
                    }
                }
            }
        }

        private void RestoreSkyIfNeeded()
        {
            if (Application.isPlaying && _capturedInitialSky && _hdriSky != null)
            {
                _hdriSky.rotation.value = _initialSkyRotation;
            }
        }

        private static float NormalizePitch(float rawEulerX)
        {
            float p = Mathf.Repeat(rawEulerX + 180f, 360f) - 180f;
            return Mathf.Clamp(p, -20f, 85f);
        }

        private void ApplySunAnglesToScene()
        {
            if (sunLight == null)
                return;

            sunLight.transform.rotation = Quaternion.Euler(_currentPitch, _currentYaw, _initialRoll);

            if (syncHdriSkyRotation && _hdriSky != null && _capturedInitialSky)
            {
                float deltaYaw = _currentYaw - _initialYaw;
                _hdriSky.rotation.overrideState = true;
                _hdriSky.rotation.value = Mathf.Repeat(_initialSkyRotation + deltaYaw, 360f);
            }
        }

        private void BindUiListeners()
        {
            UnbindUiListeners();

            if (yawSlider != null)
            {
                yawSlider.minValue = 0f;
                yawSlider.maxValue = 360f;
                yawSlider.onValueChanged.AddListener(OnYawSliderChanged);
                _yawDragWatcher = yawSlider.GetComponent<SunSliderDragWatcher>();
                if (_yawDragWatcher == null)
                    _yawDragWatcher = yawSlider.gameObject.AddComponent<SunSliderDragWatcher>();
            }

            if (pitchSlider != null)
            {
                pitchSlider.minValue = -20f;
                pitchSlider.maxValue = 85f;
                pitchSlider.onValueChanged.AddListener(OnPitchSliderChanged);
            }

            if (speedSlider != null)
            {
                speedSlider.minValue = 1f;
                speedSlider.maxValue = 180f;
                speedSlider.onValueChanged.AddListener(OnSpeedSliderChanged);
            }

            if (autoRotateButton != null) autoRotateButton.onClick.AddListener(ToggleAutoRotate);
            if (directionButton != null) directionButton.onClick.AddListener(ToggleDirection);
            if (resetButton != null) resetButton.onClick.AddListener(ResetSunTransform);
            if (collapseButton != null) collapseButton.onClick.AddListener(ToggleCollapse);

            if (speedPreset05Button != null) speedPreset05Button.onClick.AddListener(() => SetSpeedPreset(15f));
            if (speedPreset10Button != null) speedPreset10Button.onClick.AddListener(() => SetSpeedPreset(30f));
            if (speedPreset20Button != null) speedPreset20Button.onClick.AddListener(() => SetSpeedPreset(60f));
            if (speedPreset40Button != null) speedPreset40Button.onClick.AddListener(() => SetSpeedPreset(120f));

            if (syncSkyToggle != null) syncSkyToggle.onValueChanged.AddListener(OnSyncSkyToggled);
        }

        private void UnbindUiListeners()
        {
            if (yawSlider != null) yawSlider.onValueChanged.RemoveListener(OnYawSliderChanged);
            if (pitchSlider != null) pitchSlider.onValueChanged.RemoveListener(OnPitchSliderChanged);
            if (speedSlider != null) speedSlider.onValueChanged.RemoveListener(OnSpeedSliderChanged);

            if (autoRotateButton != null) autoRotateButton.onClick.RemoveListener(ToggleAutoRotate);
            if (directionButton != null) directionButton.onClick.RemoveListener(ToggleDirection);
            if (resetButton != null) resetButton.onClick.RemoveListener(ResetSunTransform);
            if (collapseButton != null) collapseButton.onClick.RemoveListener(ToggleCollapse);

            if (speedPreset05Button != null) speedPreset05Button.onClick.RemoveAllListeners();
            if (speedPreset10Button != null) speedPreset10Button.onClick.RemoveAllListeners();
            if (speedPreset20Button != null) speedPreset20Button.onClick.RemoveAllListeners();
            if (speedPreset40Button != null) speedPreset40Button.onClick.RemoveAllListeners();

            if (syncSkyToggle != null) syncSkyToggle.onValueChanged.RemoveListener(OnSyncSkyToggled);
        }

        private void OnYawSliderChanged(float value)
        {
            if (_suppressUiEvents) return;
            _currentYaw = Mathf.Repeat(value, 360f);
            ApplySunAnglesToScene();
            if (yawValueText != null) yawValueText.text = $"{_currentYaw:F1}°";
        }

        private void OnPitchSliderChanged(float value)
        {
            if (_suppressUiEvents) return;
            _currentPitch = Mathf.Clamp(value, -20f, 85f);
            ApplySunAnglesToScene();
            if (pitchValueText != null) pitchValueText.text = $"{_currentPitch:F1}°";
        }

        private void OnSpeedSliderChanged(float value)
        {
            if (_suppressUiEvents) return;
            rotationSpeed = Mathf.Clamp(value, 1f, 180f);
            if (speedValueText != null) speedValueText.text = $"{rotationSpeed:F0}°/s";
        }

        private void OnSyncSkyToggled(bool isOn)
        {
            if (_suppressUiEvents) return;
            syncHdriSkyRotation = isOn;
            if (!syncHdriSkyRotation && _hdriSky != null && _capturedInitialSky)
            {
                _hdriSky.rotation.value = _initialSkyRotation;
            }
            else
            {
                ApplySunAnglesToScene();
            }
        }

        public void ToggleAutoRotate()
        {
            autoRotate = !autoRotate;
            RefreshControlButtonsUi();
        }

        public void ToggleDirection()
        {
            reverseDirection = !reverseDirection;
            RefreshControlButtonsUi();
        }

        public void SetSpeedPreset(float degPerSec)
        {
            rotationSpeed = Mathf.Clamp(degPerSec, 1f, 180f);
            _suppressUiEvents = true;
            if (speedSlider != null) speedSlider.value = rotationSpeed;
            if (speedValueText != null) speedValueText.text = $"{rotationSpeed:F0}°/s";
            _suppressUiEvents = false;
        }

        public void ResetSunTransform()
        {
            autoRotate = false;
            _currentYaw = _initialYaw;
            _currentPitch = _initialPitch;
            ApplySunAnglesToScene();
            if (_hdriSky != null && _capturedInitialSky)
            {
                _hdriSky.rotation.value = _initialSkyRotation;
            }
            RefreshUiFromState();
        }

        public void ToggleCollapse()
        {
            _isCollapsed = !_isCollapsed;
            if (bodyContent != null) bodyContent.SetActive(!_isCollapsed);
            if (collapseButtonText != null) collapseButtonText.text = _isCollapsed ? "展开" : "收起";
        }

        private void RefreshAngleUiOnly()
        {
            _suppressUiEvents = true;
            if (yawSlider != null) yawSlider.SetValueWithoutNotify(_currentYaw);
            if (yawValueText != null) yawValueText.text = $"{_currentYaw:F1}°";
            _suppressUiEvents = false;
        }

        private void RefreshControlButtonsUi()
        {
            if (autoRotateButtonText != null)
                autoRotateButtonText.text = autoRotate ? "⏸ 暂停转动" : "▶ 自动转动";

            if (autoRotateButtonBg != null)
                autoRotateButtonBg.color = autoRotate ? ColSunGoldActive : ColButtonIdle;

            if (directionButtonText != null)
                directionButtonText.text = reverseDirection ? "↺ 反转" : "↻ 正转";
        }

        public void RefreshUiFromState()
        {
            _suppressUiEvents = true;
            if (yawSlider != null) yawSlider.SetValueWithoutNotify(_currentYaw);
            if (yawValueText != null) yawValueText.text = $"{_currentYaw:F1}°";

            if (pitchSlider != null) pitchSlider.SetValueWithoutNotify(_currentPitch);
            if (pitchValueText != null) pitchValueText.text = $"{_currentPitch:F1}°";

            if (speedSlider != null) speedSlider.SetValueWithoutNotify(rotationSpeed);
            if (speedValueText != null) speedValueText.text = $"{rotationSpeed:F0}°/s";

            if (syncSkyToggle != null) syncSkyToggle.SetIsOnWithoutNotify(syncHdriSkyRotation);
            _suppressUiEvents = false;

            RefreshControlButtonsUi();
        }

        // =========================================================================
        // 运行时动态中文字体与圆角贴图生成（避免序列化丢失或 TMP 缺中文字库）
        // =========================================================================

        public static Font GetCrispChineseFont()
        {
            if (_cachedCjkFont != null)
                return _cachedCjkFont;

            try
            {
                _cachedCjkFont = Font.CreateDynamicFontFromOSFont(
                    new[] { "Microsoft YaHei UI", "Microsoft YaHei", "PingFang SC", "SimHei", "Arial" }, 18);
                if (_cachedCjkFont != null)
                    _cachedCjkFont.hideFlags = HideFlags.DontSave;
            }
            catch
            {
                _cachedCjkFont = null;
            }

            if (_cachedCjkFont == null)
            {
                _cachedCjkFont = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            }
            return _cachedCjkFont;
        }

        public static Sprite GetRoundedRectSprite()
        {
            if (_cachedRoundedRectSprite != null)
                return _cachedRoundedRectSprite;

            const int size = 32;
            const float radius = 8f;
            Texture2D tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = "_RuntimeRoundedRect",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear,
                hideFlags = HideFlags.DontSave
            };

            Color32[] pixels = new Color32[size * size];
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float px = x + 0.5f;
                    float py = y + 0.5f;
                    float dx = Mathf.Max(0f, Mathf.Max(radius - px, px - (size - radius)));
                    float dy = Mathf.Max(0f, Mathf.Max(radius - py, py - (size - radius)));
                    float dist = Mathf.Sqrt(dx * dx + dy * dy);
                    float alpha = Mathf.Clamp01(radius - dist + 0.5f);
                    pixels[y * size + x] = new Color32(255, 255, 255, (byte)Mathf.RoundToInt(alpha * 255f));
                }
            }
            tex.SetPixels32(pixels);
            tex.Apply();

            _cachedRoundedRectSprite = Sprite.Create(
                tex,
                new Rect(0, 0, size, size),
                new Vector2(0.5f, 0.5f),
                100f,
                0,
                SpriteMeshType.FullRect,
                new Vector4(radius, radius, radius, radius));
            _cachedRoundedRectSprite.hideFlags = HideFlags.DontSave;
            return _cachedRoundedRectSprite;
        }

        public static Sprite GetCircleSprite()
        {
            if (_cachedCircleSprite != null)
                return _cachedCircleSprite;

            const int size = 32;
            float half = size * 0.5f;
            Texture2D tex = new Texture2D(size, size, TextureFormat.RGBA32, false)
            {
                name = "_RuntimeCircle",
                wrapMode = TextureWrapMode.Clamp,
                filterMode = FilterMode.Bilinear,
                hideFlags = HideFlags.DontSave
            };

            Color32[] pixels = new Color32[size * size];
            for (int y = 0; y < size; y++)
            {
                for (int x = 0; x < size; x++)
                {
                    float dx = (x + 0.5f) - half;
                    float dy = (y + 0.5f) - half;
                    float dist = Mathf.Sqrt(dx * dx + dy * dy);
                    float alpha = Mathf.Clamp01((half - 1.0f) - dist + 0.75f);
                    pixels[y * size + x] = new Color32(255, 255, 255, (byte)Mathf.RoundToInt(alpha * 255f));
                }
            }
            tex.SetPixels32(pixels);
            tex.Apply();

            _cachedCircleSprite = Sprite.Create(tex, new Rect(0, 0, size, size), new Vector2(0.5f, 0.5f), 100f);
            _cachedCircleSprite.hideFlags = HideFlags.DontSave;
            return _cachedCircleSprite;
        }

        public void ApplyRuntimeVisualResources()
        {
            Font font = GetCrispChineseFont();
            Sprite rounded = GetRoundedRectSprite();
            Sprite circle = GetCircleSprite();

            Text[] texts = GetComponentsInChildren<Text>(includeInactive: true);
            for (int i = 0; i < texts.Length; i++)
            {
                if (texts[i] != null && font != null)
                    texts[i].font = font;
            }

            Image[] images = GetComponentsInChildren<Image>(includeInactive: true);
            for (int i = 0; i < images.Length; i++)
            {
                Image img = images[i];
                if (img == null) continue;
                if (img.gameObject.name.IndexOf("Handle", StringComparison.OrdinalIgnoreCase) >= 0)
                {
                    img.sprite = circle;
                    img.type = Image.Type.Simple;
                }
                else
                {
                    img.sprite = rounded;
                    img.type = Image.Type.Sliced;
                }
            }
        }

        // =========================================================================
        // 一键生成整套可编辑 UGUI 层级（供 Editor 工具与运行时自建共同调用）
        // =========================================================================

        public static void BuildDefaultUguiInto(GameObject canvasRoot, SunYawControlUI ctrl)
        {
            // 清空旧面板子节点（若重新生成）
            List<GameObject> toRemove = new List<GameObject>();
            for (int i = 0; i < canvasRoot.transform.childCount; i++)
            {
                toRemove.Add(canvasRoot.transform.GetChild(i).gameObject);
            }
            for (int i = 0; i < toRemove.Count; i++)
            {
                if (Application.isPlaying) Destroy(toRemove[i]);
                else DestroyImmediate(toRemove[i]);
            }

            // 配置 Canvas（1920x1080 响应式缩放，4K / 1080p 均清晰）
            Canvas canvas = canvasRoot.GetComponent<Canvas>();
            if (canvas == null) canvas = canvasRoot.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 50;

            CanvasScaler scaler = canvasRoot.GetComponent<CanvasScaler>();
            if (scaler == null) scaler = canvasRoot.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920f, 1080f);
            scaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
            scaler.matchWidthOrHeight = 0.5f;

            if (canvasRoot.GetComponent<GraphicRaycaster>() == null)
                canvasRoot.AddComponent<GraphicRaycaster>();

            // 确保场景中存在可用的 EventSystem
            if (FindFirstObjectByType<EventSystem>() == null)
            {
                GameObject esGo = new GameObject("EventSystem");
                esGo.AddComponent<EventSystem>();
                esGo.AddComponent<StandaloneInputModule>();
            }

            // 主悬浮卡片（停靠在右下角，避开左上角相机提示，加大尺寸适配 4K 清晰易点）
            GameObject panelGo = CreateUiObject("SunControlPanel", canvasRoot.transform);
            RectTransform panelRt = panelGo.GetComponent<RectTransform>();
            panelRt.anchorMin = new Vector2(1f, 0f);
            panelRt.anchorMax = new Vector2(1f, 0f);
            panelRt.pivot = new Vector2(1f, 0f);
            panelRt.anchoredPosition = new Vector2(-28f, 28f);
            panelRt.sizeDelta = new Vector2(440f, 0f);

            Image panelImg = panelGo.AddComponent<Image>();
            panelImg.color = ColPanelBg;

            VerticalLayoutGroup panelVlg = panelGo.AddComponent<VerticalLayoutGroup>();
            panelVlg.padding = new RectOffset(16, 16, 14, 14);
            panelVlg.spacing = 12f;
            panelVlg.childControlWidth = true;
            panelVlg.childControlHeight = true;
            panelVlg.childForceExpandWidth = true;
            panelVlg.childForceExpandHeight = false;

            ContentSizeFitter panelFitter = panelGo.AddComponent<ContentSizeFitter>();
            panelFitter.verticalFit = ContentSizeFitter.FitMode.PreferredSize;

            ctrl.panelRoot = panelGo;

            // --- 顶栏：标题 + 收起按钮 ---
            GameObject headerGo = CreateUiObject("Header", panelGo.transform);
            Image headerBg = headerGo.AddComponent<Image>();
            headerBg.color = ColHeaderBg;
            AddLayoutElement(headerGo, minHeight: 46f, prefHeight: 46f);

            HorizontalLayoutGroup headerHlg = headerGo.AddComponent<HorizontalLayoutGroup>();
            headerHlg.padding = new RectOffset(14, 10, 6, 6);
            headerHlg.spacing = 8f;
            headerHlg.childAlignment = TextAnchor.MiddleLeft;
            headerHlg.childControlWidth = true;
            headerHlg.childControlHeight = true;
            headerHlg.childForceExpandWidth = false;

            Text titleTxt = CreateText("TitleText", headerGo.transform, "☀  太阳旋转控制 (绕 Y 轴)", 20, FontStyle.Bold, ColSunGold, TextAnchor.MiddleLeft);
            AddLayoutElement(titleTxt.gameObject, flexibleWidth: 1f);

            Button collapseBtn = CreateButton("CollapseButton", headerGo.transform, "收起", ColButtonIdle, 15, out Text collapseTxt, out _);
            AddLayoutElement(collapseBtn.gameObject, minWidth: 68f, prefWidth: 68f, minHeight: 32f, prefHeight: 32f);
            ctrl.collapseButton = collapseBtn;
            ctrl.collapseButtonText = collapseTxt;

            // --- 内容体容器（可一键折叠）---
            GameObject bodyGo = CreateUiObject("BodyContent", panelGo.transform);
            VerticalLayoutGroup bodyVlg = bodyGo.AddComponent<VerticalLayoutGroup>();
            bodyVlg.spacing = 11f;
            bodyVlg.childControlWidth = true;
            bodyVlg.childControlHeight = true;
            bodyVlg.childForceExpandWidth = true;
            bodyVlg.childForceExpandHeight = false;
            ctrl.bodyContent = bodyGo;

            // 1) 太阳水平角 Y 轴滑块
            ctrl.yawSlider = CreateSliderBlock(
                "YawSliderBlock", bodyGo.transform,
                "水平角度 (Y 轴)", "0.0°", 0f, 360f, 0f, ColSunGold,
                out ctrl.yawValueText);

            // 2) 自动转动 / 方向 / 重置 三键栏
            GameObject btnRow = CreateHorizontalRow("ControlButtonRow", bodyGo.transform, 44f, 8f);
            ctrl.autoRotateButton = CreateButton("AutoRotateButton", btnRow.transform, "▶ 自动转动", ColButtonIdle, 17, out ctrl.autoRotateButtonText, out ctrl.autoRotateButtonBg);
            AddLayoutElement(ctrl.autoRotateButton.gameObject, flexibleWidth: 1.5f, minHeight: 42f, prefHeight: 42f);

            ctrl.directionButton = CreateButton("DirectionButton", btnRow.transform, "↻ 正转", ColButtonIdle, 16, out ctrl.directionButtonText, out _);
            AddLayoutElement(ctrl.directionButton.gameObject, flexibleWidth: 0.9f, minHeight: 42f, prefHeight: 42f);

            ctrl.resetButton = CreateButton("ResetButton", btnRow.transform, "重置", ColButtonIdle, 16, out _, out _);
            AddLayoutElement(ctrl.resetButton.gameObject, flexibleWidth: 0.75f, minHeight: 42f, prefHeight: 42f);

            // 3) 自动转动速度滑块 + 4 档快捷倍速
            ctrl.speedSlider = CreateSliderBlock(
                "SpeedSliderBlock", bodyGo.transform,
                "转动速度", "30°/s", 1f, 180f, 30f, ColSpeedBlue,
                out ctrl.speedValueText);

            GameObject presetRow = CreateHorizontalRow("SpeedPresetRow", bodyGo.transform, 34f, 6f);
            ctrl.speedPreset05Button = CreatePresetButton("Speed05Btn", presetRow.transform, "0.5x 慢速");
            ctrl.speedPreset10Button = CreatePresetButton("Speed10Btn", presetRow.transform, "1x 标准");
            ctrl.speedPreset20Button = CreatePresetButton("Speed20Btn", presetRow.transform, "2x 快速");
            ctrl.speedPreset40Button = CreatePresetButton("Speed40Btn", presetRow.transform, "4x 极速");

            // 4) 辅助太阳俯仰角滑块（可选顺手调高低光）
            ctrl.pitchSlider = CreateSliderBlock(
                "PitchSliderBlock", bodyGo.transform,
                "太阳高度角 (俯仰)", "25.0°", -20f, 85f, 25f, new Color(0.95f, 0.56f, 0.34f, 1f),
                out ctrl.pitchValueText);

            // 5) 同步旋转 HDRI 天空盒选项
            ctrl.syncSkyToggle = CreateToggleRow("SyncSkyToggle", bodyGo.transform, "同步旋转天空盒环境光 (HDRI)");

            // 6) 底部极简快捷键提示
            Text hintTxt = CreateText("HotkeyHint", bodyGo.transform, "快捷键：按 R 开关自动转动  |  按 L 隐藏/显示此面板", 14, FontStyle.Normal, ColTextSub, TextAnchor.MiddleCenter);
            AddLayoutElement(hintTxt.gameObject, minHeight: 22f, prefHeight: 22f);

            ctrl.AutoFindSunLightIfNeeded();
            if (ctrl.sunLight != null)
            {
                Vector3 e = ctrl.sunLight.transform.eulerAngles;
                float y = Mathf.Repeat(e.y, 360f);
                float p = NormalizePitch(e.x);
                ctrl.yawSlider.SetValueWithoutNotify(y);
                ctrl.yawValueText.text = $"{y:F1}°";
                ctrl.pitchSlider.SetValueWithoutNotify(p);
                ctrl.pitchValueText.text = $"{p:F1}°";
            }

            ctrl.ApplyRuntimeVisualResources();
            ctrl.ApplyPanelScale();
        }

        private static GameObject CreateUiObject(string name, Transform parent)
        {
            GameObject go = new GameObject(name, typeof(RectTransform));
            go.transform.SetParent(parent, false);
            return go;
        }

        private static LayoutElement AddLayoutElement(GameObject go, float minWidth = -1f, float prefWidth = -1f, float minHeight = -1f, float prefHeight = -1f, float flexibleWidth = -1f)
        {
            LayoutElement le = go.GetComponent<LayoutElement>();
            if (le == null) le = go.AddComponent<LayoutElement>();
            if (minWidth >= 0f) le.minWidth = minWidth;
            if (prefWidth >= 0f) le.preferredWidth = prefWidth;
            if (minHeight >= 0f) le.minHeight = minHeight;
            if (prefHeight >= 0f) le.preferredHeight = prefHeight;
            if (flexibleWidth >= 0f) le.flexibleWidth = flexibleWidth;
            return le;
        }

        private static GameObject CreateHorizontalRow(string name, Transform parent, float height, float spacing)
        {
            GameObject row = CreateUiObject(name, parent);
            AddLayoutElement(row, minHeight: height, prefHeight: height);
            HorizontalLayoutGroup hlg = row.AddComponent<HorizontalLayoutGroup>();
            hlg.spacing = spacing;
            hlg.childControlWidth = true;
            hlg.childControlHeight = true;
            hlg.childForceExpandWidth = true;
            hlg.childForceExpandHeight = true;
            return row;
        }

        private static Text CreateText(string name, Transform parent, string content, int fontSize, FontStyle style, Color color, TextAnchor alignment)
        {
            GameObject go = CreateUiObject(name, parent);
            Text txt = go.AddComponent<Text>();
            txt.text = content;
            txt.fontSize = fontSize;
            txt.fontStyle = style;
            txt.color = color;
            txt.alignment = alignment;
            txt.horizontalOverflow = HorizontalWrapMode.Overflow;
            txt.verticalOverflow = VerticalWrapMode.Overflow;
            txt.raycastTarget = false;
            return txt;
        }

        private static Button CreateButton(string name, Transform parent, string label, Color bgColor, int fontSize, out Text labelTxt, out Image bgImg)
        {
            GameObject go = CreateUiObject(name, parent);
            bgImg = go.AddComponent<Image>();
            bgImg.color = bgColor;

            Button btn = go.AddComponent<Button>();
            btn.targetGraphic = bgImg;
            ColorBlock cb = btn.colors;
            cb.normalColor = Color.white;
            cb.highlightedColor = new Color(1.12f, 1.12f, 1.12f, 1f);
            cb.pressedColor = new Color(0.85f, 0.85f, 0.85f, 1f);
            cb.fadeDuration = 0.08f;
            btn.colors = cb;

            labelTxt = CreateText("Label", go.transform, label, fontSize, FontStyle.Bold, ColTextMain, TextAnchor.MiddleCenter);
            RectTransform rt = labelTxt.GetComponent<RectTransform>();
            rt.anchorMin = Vector2.zero;
            rt.anchorMax = Vector2.one;
            rt.offsetMin = Vector2.zero;
            rt.offsetMax = Vector2.zero;

            return btn;
        }

        private static Button CreatePresetButton(string name, Transform parent, string label)
        {
            Button btn = CreateButton(name, parent, label, new Color(0.16f, 0.19f, 0.25f, 0.92f), 14, out _, out _);
            AddLayoutElement(btn.gameObject, flexibleWidth: 1f, minHeight: 32f, prefHeight: 32f);
            return btn;
        }

        private static Slider CreateSliderBlock(
            string name, Transform parent, string title, string initialValText,
            float minVal, float maxVal, float defaultVal, Color fillColor,
            out Text valueText)
        {
            GameObject card = CreateUiObject(name, parent);
            Image cardBg = card.AddComponent<Image>();
            cardBg.color = ColCardBg;

            VerticalLayoutGroup vlg = card.AddComponent<VerticalLayoutGroup>();
            vlg.padding = new RectOffset(12, 12, 9, 10);
            vlg.spacing = 8f;
            vlg.childControlWidth = true;
            vlg.childControlHeight = true;
            vlg.childForceExpandWidth = true;
            vlg.childForceExpandHeight = false;

            GameObject labelRow = CreateHorizontalRow("LabelRow", card.transform, 24f, 6f);
            Text labelTxt = CreateText("Title", labelRow.transform, title, 16, FontStyle.Normal, ColTextMain, TextAnchor.MiddleLeft);
            AddLayoutElement(labelTxt.gameObject, flexibleWidth: 1f);
            valueText = CreateText("Value", labelRow.transform, initialValText, 16, FontStyle.Bold, fillColor, TextAnchor.MiddleRight);
            AddLayoutElement(valueText.gameObject, minWidth: 82f, prefWidth: 82f);

            // Slider 主体
            GameObject sliderGo = CreateUiObject("Slider", card.transform);
            AddLayoutElement(sliderGo, minHeight: 28f, prefHeight: 28f);
            Slider slider = sliderGo.AddComponent<Slider>();
            slider.direction = Slider.Direction.LeftToRight;
            slider.minValue = minVal;
            slider.maxValue = maxVal;
            slider.value = defaultVal;

            // 轨道背景
            GameObject bgGo = CreateUiObject("Background", sliderGo.transform);
            RectTransform bgRt = bgGo.GetComponent<RectTransform>();
            bgRt.anchorMin = new Vector2(0f, 0.5f);
            bgRt.anchorMax = new Vector2(1f, 0.5f);
            bgRt.sizeDelta = new Vector2(0f, 11f);
            Image bgImg = bgGo.AddComponent<Image>();
            bgImg.color = ColSliderTrack;

            // 填充区
            GameObject fillArea = CreateUiObject("Fill Area", sliderGo.transform);
            RectTransform fillAreaRt = fillArea.GetComponent<RectTransform>();
            fillAreaRt.anchorMin = new Vector2(0f, 0.5f);
            fillAreaRt.anchorMax = new Vector2(1f, 0.5f);
            fillAreaRt.offsetMin = new Vector2(5f, -5.5f);
            fillAreaRt.offsetMax = new Vector2(-5f, 5.5f);

            GameObject fillGo = CreateUiObject("Fill", fillArea.transform);
            RectTransform fillRt = fillGo.GetComponent<RectTransform>();
            fillRt.anchorMin = Vector2.zero;
            fillRt.anchorMax = Vector2.one;
            fillRt.sizeDelta = Vector2.zero;
            Image fillImg = fillGo.AddComponent<Image>();
            fillImg.color = fillColor;

            // 拖拽圆形滑块
            GameObject handleArea = CreateUiObject("Handle Slide Area", sliderGo.transform);
            RectTransform handleAreaRt = handleArea.GetComponent<RectTransform>();
            handleAreaRt.anchorMin = Vector2.zero;
            handleAreaRt.anchorMax = Vector2.one;
            handleAreaRt.offsetMin = new Vector2(12f, 0f);
            handleAreaRt.offsetMax = new Vector2(-12f, 0f);

            GameObject handleGo = CreateUiObject("Handle", handleArea.transform);
            RectTransform handleRt = handleGo.GetComponent<RectTransform>();
            handleRt.sizeDelta = new Vector2(24f, 24f);
            Image handleImg = handleGo.AddComponent<Image>();
            handleImg.color = Color.white;

            slider.fillRect = fillRt;
            slider.handleRect = handleRt;
            slider.targetGraphic = handleImg;

            return slider;
        }

        private static Toggle CreateToggleRow(string name, Transform parent, string label)
        {
            GameObject row = CreateUiObject(name, parent);
            Image rowBg = row.AddComponent<Image>();
            rowBg.color = ColCardBg;
            AddLayoutElement(row, minHeight: 38f, prefHeight: 38f);

            HorizontalLayoutGroup hlg = row.AddComponent<HorizontalLayoutGroup>();
            hlg.padding = new RectOffset(12, 12, 6, 6);
            hlg.spacing = 12f;
            hlg.childAlignment = TextAnchor.MiddleLeft;
            hlg.childControlWidth = false;
            hlg.childControlHeight = false;
            hlg.childForceExpandWidth = false;

            GameObject boxGo = CreateUiObject("CheckBox", row.transform);
            RectTransform boxRt = boxGo.GetComponent<RectTransform>();
            boxRt.sizeDelta = new Vector2(24f, 24f);
            Image boxImg = boxGo.AddComponent<Image>();
            boxImg.color = ColSliderTrack;

            GameObject markGo = CreateUiObject("CheckMark", boxGo.transform);
            RectTransform markRt = markGo.GetComponent<RectTransform>();
            markRt.anchorMin = new Vector2(0.18f, 0.18f);
            markRt.anchorMax = new Vector2(0.82f, 0.82f);
            markRt.offsetMin = Vector2.zero;
            markRt.offsetMax = Vector2.zero;
            Image markImg = markGo.AddComponent<Image>();
            markImg.color = ColSunGold;

            Text labelTxt = CreateText("Label", row.transform, label, 16, FontStyle.Normal, ColTextMain, TextAnchor.MiddleLeft);
            RectTransform lblRt = labelTxt.GetComponent<RectTransform>();
            lblRt.sizeDelta = new Vector2(320f, 26f);

            Toggle toggle = row.AddComponent<Toggle>();
            toggle.targetGraphic = boxImg;
            toggle.graphic = markImg;
            toggle.isOn = false;

            return toggle;
        }
    }
}

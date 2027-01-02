using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEditorInternal;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.HighDefinition;
using UnityEngine.SceneManagement;
using YHLibrary.Showcase;

namespace YHLibrary.EditorTools
{
    /// <summary>
    /// 角色特写相机统一工作台（单窗口双标签页）：
    /// 仅在界面层将「薇尔莉特 (Violet)」与「剑星红莲 (Scarlet)」合并为同一窗口下的两个独立标签栏，
    /// 两位角色的相机组、预设、测距逻辑与参数保持完全独立互不干扰。
    /// </summary>
    public class CharacterShowcaseCameraWorkbench : EditorWindow
    {
        private static readonly string[] TabLabels =
        {
            "薇尔莉特 (Violet)",
            "剑星红莲 (Scarlet)"
        };

        [SerializeField] private int _activeTab = 0;

        private readonly VioletCameraPanel _violetPanel = new VioletCameraPanel();
        private readonly ScarletCameraPanel _scarletPanel = new ScarletCameraPanel();

        [MenuItem("Tools/YHLibrary/角色特写相机工作台（薇尔莉特 | 红莲）", false, 10)]
        public static void OpenWindow()
        {
            OpenTab(0);
        }

        public static CharacterShowcaseCameraWorkbench OpenTab(int tabIndex)
        {
            CharacterShowcaseCameraWorkbench window = GetWindow<CharacterShowcaseCameraWorkbench>("角色特写相机");
            window.minSize = new Vector2(460f, 580f);
            window._activeTab = Mathf.Clamp(tabIndex, 0, TabLabels.Length - 1);
            window.EnsureBound();
            window.Show();
            window.Repaint();
            return window;
        }

        [MenuItem("Tools/YHLibrary/一键生成 6 个 Violet 特写相机", false, 20)]
        public static void QuickGenerateViolet()
        {
            CharacterShowcaseCameraWorkbench window = OpenTab(0);
            window._violetPanel.GenerateOrResetCameras(showDialog: false, window.Repaint);
        }

        [MenuItem("Tools/YHLibrary/一键生成 7 个红莲 (Scarlet) 特写相机", false, 21)]
        public static void QuickGenerateScarlet()
        {
            CharacterShowcaseCameraWorkbench window = OpenTab(1);
            window._scarletPanel.GenerateOrResetCameras(showDialog: false, window.Repaint);
        }

        [MenuItem("Tools/YHLibrary/一键挂载 Scene & Game 辉光区分脚本", false, 30)]
        public static void QuickAttachBloomAdapter()
        {
            HDRPBloomViewAdapter adapter = EnsureBloomAdapterAttached();
            if (adapter != null)
            {
                Selection.activeGameObject = adapter.gameObject;
                EditorGUIUtility.PingObject(adapter.gameObject);
                InternalEditorUtility.RepaintAllViews();
                Debug.Log($"[CharacterShowcaseCameraWorkbench] 已挂载 HDRPBloomViewAdapter 到「{adapter.gameObject.name}」，Scene 保持原版柔光，4K Game 自动补偿。");
            }
        }

        private void OnEnable()
        {
            EnsureBound();
        }

        private void EnsureBound()
        {
            _violetPanel.AutoBindCharacterIfNeeded();
            _scarletPanel.AutoBindCharacterIfNeeded();
        }

        private void OnGUI()
        {
            EditorGUILayout.Space(6);

            // 顶部独立标签切换栏（只切换不同角色页，各自功能与相机组完全独立）
            using (new EditorGUILayout.HorizontalScope())
            {
                Color prevBg = GUI.backgroundColor;
                for (int i = 0; i < TabLabels.Length; i++)
                {
                    bool selected = (_activeTab == i);
                    GUI.backgroundColor = selected
                        ? (i == 0 ? new Color(0.48f, 0.78f, 1.0f) : new Color(0.82f, 0.58f, 1.0f))
                        : new Color(0.75f, 0.75f, 0.75f);

                    GUIStyle tabStyle = new GUIStyle(GUI.skin.button)
                    {
                        fontStyle = selected ? FontStyle.Bold : FontStyle.Normal,
                        fontSize = 12
                    };

                    if (GUILayout.Button(selected ? $"● {TabLabels[i]}" : TabLabels[i], tabStyle, GUILayout.Height(30f)))
                    {
                        _activeTab = i;
                        EnsureBound();
                    }
                }
                GUI.backgroundColor = prevBg;
            }

            EditorGUILayout.Space(2);

            if (_activeTab == 0)
            {
                _violetPanel.DrawGUI(Repaint);
            }
            else
            {
                _scarletPanel.DrawGUI(Repaint);
            }

            EditorGUILayout.Space(4);
            DrawSharedSceneTools();
        }

        private static void DrawSharedSceneTools()
        {
            EditorGUILayout.LabelField("场景通用画质与演示开关（两角色共用）", EditorStyles.miniBoldLabel);
            DrawSunUguiQuickControl();
            DrawAdaptiveShadowControl();
            DrawBloomViewAdapterControl();
            DrawGlobalDofControl();
        }

        private static void DrawSunUguiQuickControl()
        {
            SunYawControlUI sunUi = Object.FindFirstObjectByType<SunYawControlUI>();
            using (new EditorGUILayout.HorizontalScope(EditorStyles.helpBox))
            {
                if (sunUi == null)
                {
                    EditorGUILayout.LabelField("太阳绕 Y 转动 UGUI：未添加到场景", EditorStyles.miniLabel);
                    if (GUILayout.Button("一键生成", GUILayout.Width(80f), GUILayout.Height(20f)))
                    {
                        SunYawControlUITool.CreateOrSelectSunControlUI();
                    }
                }
                else
                {
                    EditorGUILayout.LabelField($"太阳绕 Y 转动 UGUI：已就绪（{(sunUi.sunLight != null ? sunUi.sunLight.name : "待绑定方向光")}）", EditorStyles.miniLabel);
                    if (GUILayout.Button("选中", GUILayout.Width(52f), GUILayout.Height(20f)))
                    {
                        Selection.activeGameObject = sunUi.gameObject;
                        EditorGUIUtility.PingObject(sunUi.gameObject);
                    }
                }
            }
        }

        private static void DrawAdaptiveShadowControl()
        {
            HDRPAdaptiveShadowDistance adaptive = Object.FindFirstObjectByType<HDRPAdaptiveShadowDistance>();
            using (new EditorGUILayout.HorizontalScope(EditorStyles.helpBox))
            {
                if (adaptive == null)
                {
                    EditorGUILayout.LabelField("远近自适应阴影：未挂载（微距保发丝 + 远景 100m）", EditorStyles.miniLabel);
                    if (GUILayout.Button("一键开启", GUILayout.Width(80f), GUILayout.Height(20f)))
                    {
                        ShadowDistanceFixTool.AttachAdaptiveShadowComponent();
                    }
                }
                else
                {
                    EditorGUI.BeginChangeCheck();
                    bool on = EditorGUILayout.ToggleLeft("远近自适应阴影（微距自动保发丝 + 远景 100m）", adaptive.enableAdaptiveShadows, EditorStyles.miniBoldLabel);
                    if (EditorGUI.EndChangeCheck())
                    {
                        Undo.RecordObject(adaptive, "切换自适应阴影");
                        adaptive.enableAdaptiveShadows = on;
                        EditorUtility.SetDirty(adaptive);
                        SceneView.RepaintAll();
                        InternalEditorUtility.RepaintAllViews();
                    }
                }
            }
        }

        private static void DrawBloomViewAdapterControl()
        {
            HDRPBloomViewAdapter adapter = Object.FindFirstObjectByType<HDRPBloomViewAdapter>();
            using (new EditorGUILayout.VerticalScope(EditorStyles.helpBox))
            {
                if (adapter == null)
                {
                    using (new EditorGUILayout.HorizontalScope())
                    {
                        EditorGUILayout.LabelField("Scene / Game 辉光区分：未挂载", EditorStyles.miniBoldLabel);
                        GUI.backgroundColor = new Color(0.55f, 0.88f, 0.72f);
                        if (GUILayout.Button("一键挂载 4K 适配脚本", GUILayout.Width(150f), GUILayout.Height(22f)))
                        {
                            QuickAttachBloomAdapter();
                        }
                        GUI.backgroundColor = Color.white;
                    }
                    EditorGUILayout.LabelField("挂上后 Scene 保持原版清透柔光不炸白，4K Game 自动补偿光晕半径。", EditorStyles.wordWrappedMiniLabel);
                    return;
                }

                using (new EditorGUILayout.HorizontalScope())
                {
                    EditorGUI.BeginChangeCheck();
                    bool enabled = EditorGUILayout.ToggleLeft("Scene / Game 辉光区分（4K Game 自动补偿）", adapter.enableAdapter, EditorStyles.miniBoldLabel);
                    if (EditorGUI.EndChangeCheck())
                    {
                        Undo.RecordObject(adapter, "切换辉光适配开关");
                        adapter.enableAdapter = enabled;
                        EditorUtility.SetDirty(adapter);
                        EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
                        InternalEditorUtility.RepaintAllViews();
                    }

                    if (GUILayout.Button("选中", GUILayout.Width(48f), GUILayout.Height(18f)))
                    {
                        Selection.activeGameObject = adapter.gameObject;
                        EditorGUIUtility.PingObject(adapter.gameObject);
                    }
                }

                if (adapter.enableAdapter)
                {
                    EditorGUI.BeginChangeCheck();
                    float scatter = EditorGUILayout.Slider(new GUIContent("4K Game 扩散度 (Scatter)", "仅影响高分屏 Game 视图，Scene 视图纹丝不动"), adapter.gameHighResScatter, 0.25f, 0.80f);
                    float mult = EditorGUILayout.Slider(new GUIContent("4K Game 强度倍率", "1.0 为沿用 Volume 原强度"), adapter.gameIntensityMultiplier, 0.4f, 1.6f);
                    if (EditorGUI.EndChangeCheck())
                    {
                        Undo.RecordObject(adapter, "调整 4K Game 辉光参数");
                        adapter.gameHighResScatter = scatter;
                        adapter.gameIntensityMultiplier = mult;
                        EditorUtility.SetDirty(adapter);
                        EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
                        InternalEditorUtility.RepaintAllViews();
                    }
                }
            }
        }

        private static HDRPBloomViewAdapter EnsureBloomAdapterAttached()
        {
            HDRPBloomViewAdapter existing = Object.FindFirstObjectByType<HDRPBloomViewAdapter>();
            if (existing != null)
                return existing;

            GameObject host = null;
            Volume[] volumes = Object.FindObjectsByType<Volume>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            foreach (Volume vol in volumes)
            {
                if (vol != null && vol.isGlobal)
                {
                    host = vol.gameObject;
                    break;
                }
            }

            if (host == null)
            {
                host = new GameObject("HDRP_BloomViewAdapter");
                Undo.RegisterCreatedObjectUndo(host, "创建辉光区分节点");
            }

            HDRPBloomViewAdapter added = Undo.AddComponent<HDRPBloomViewAdapter>(host);
            EditorUtility.SetDirty(added);
            EditorSceneManager.MarkSceneDirty(SceneManager.GetActiveScene());
            return added;
        }

        private static void DrawGlobalDofControl()
        {
            Volume[] volumes = Object.FindObjectsByType<Volume>(FindObjectsInactive.Exclude, FindObjectsSortMode.None);
            DepthOfField dof = null;
            VolumeProfile profile = null;
            foreach (Volume vol in volumes)
            {
                if (vol != null && vol.isGlobal && vol.sharedProfile != null && vol.sharedProfile.TryGet(out DepthOfField found))
                {
                    dof = found;
                    profile = vol.sharedProfile;
                    break;
                }
            }

            if (dof == null)
                return;

            bool isDofOn = dof.active && dof.focusMode.value != DepthOfFieldMode.Off;
            using (new EditorGUILayout.HorizontalScope(EditorStyles.helpBox))
            {
                EditorGUILayout.LabelField(
                    isDofOn ? $"全局景深：开启（{dof.focusMode.value}）" : "全局景深：已关闭（画面锐利清晰）",
                    EditorStyles.miniLabel);

                if (GUILayout.Button(isDofOn ? "关闭景深" : "开启物理相机景深", GUILayout.Width(130f), GUILayout.Height(20f)))
                {
                    Undo.RecordObject(dof, "切换全局景深");
                    if (isDofOn)
                    {
                        dof.active = false;
                    }
                    else
                    {
                        dof.active = true;
                        dof.focusMode.overrideState = true;
                        dof.focusMode.value = DepthOfFieldMode.UsePhysicalCamera;
                        dof.focusDistanceMode.overrideState = true;
                        dof.focusDistanceMode.value = FocusDistanceMode.Camera;
                    }
                    EditorUtility.SetDirty(dof);
                    EditorUtility.SetDirty(profile);
                    AssetDatabase.SaveAssets();
                    InternalEditorUtility.RepaintAllViews();
                }
            }
        }
    }
}

using UnityEngine;

namespace YHLibrary.Showcase
{
    /// <summary>
    /// Violet 特写相机切换器：
    /// - 编辑器模式下由 VioletCameraRigTool 调用切换当前激活机位；
    /// - 运行（Play）模式下支持按数字键 1~6、左右方向键切换机位，按 H 显隐左上角提示。
    /// </summary>
    [DisallowMultipleComponent]
    public class VioletCameraSwitcher : MonoBehaviour
    {
        [Tooltip("按顺序排列的特写相机列表（对应按键 1~6）。")]
        public Camera[] cameras = new Camera[0];

        [Tooltip("当前激活的相机索引。")]
        public int activeIndex = 0;

        [Tooltip("Play 模式下是否在左上角显示极简机位切换提示（按 H 可随时隐藏）。")]
        public bool showOnScreenHint = true;

        [Tooltip("左上角提示框的整体缩放倍率（已自动适配 4K 分辨率，也可按喜好再微调）。")]
        [Range(0.6f, 2.5f)]
        public float hudScale = 1.25f;

        private GUIStyle _boxStyle;
        private GUIStyle _labelStyle;
        private int _lastFontSize = -1;

        private void OnEnable()
        {
            if (cameras != null && cameras.Length > 0)
            {
                ActivateCamera(Mathf.Clamp(activeIndex, 0, cameras.Length - 1));
            }
        }

        private void Update()
        {
            if (cameras == null || cameras.Length == 0)
                return;

            for (int i = 0; i < cameras.Length && i < 9; i++)
            {
                if (Input.GetKeyDown(KeyCode.Alpha1 + i) || Input.GetKeyDown(KeyCode.Keypad1 + i))
                {
                    ActivateCamera(i);
                    return;
                }
            }

            if (Input.GetKeyDown(KeyCode.RightArrow))
            {
                ActivateCamera((activeIndex + 1) % cameras.Length);
            }
            else if (Input.GetKeyDown(KeyCode.LeftArrow))
            {
                ActivateCamera((activeIndex - 1 + cameras.Length) % cameras.Length);
            }
            else if (Input.GetKeyDown(KeyCode.H))
            {
                showOnScreenHint = !showOnScreenHint;
            }
        }

        /// <summary>
        /// 仅启用指定索引的特写相机（保持高 depth 输出到 Display 1），其余特写相机自动停用。
        /// </summary>
        public void ActivateCamera(int index)
        {
            if (cameras == null || cameras.Length == 0)
                return;

            index = Mathf.Clamp(index, 0, cameras.Length - 1);
            activeIndex = index;

            for (int i = 0; i < cameras.Length; i++)
            {
                Camera cam = cameras[i];
                if (cam == null)
                    continue;

                bool isTarget = (i == index);
                cam.enabled = isTarget;
                if (isTarget)
                {
                    cam.targetDisplay = 0;
                    if (cam.depth < 10f)
                        cam.depth = 10f;
                }
            }
        }

        private void OnGUI()
        {
            if (!Application.isPlaying || !showOnScreenHint || cameras == null || cameras.Length == 0)
                return;

            float dpiScale = Mathf.Max(1f, Screen.height / 1080f) * Mathf.Clamp(hudScale, 0.6f, 2.5f);
            int fontSize = Mathf.RoundToInt(17f * dpiScale);

            if (_boxStyle == null || _lastFontSize != fontSize)
            {
                int padH = Mathf.RoundToInt(14f * dpiScale);
                int padV = Mathf.RoundToInt(10f * dpiScale);
                _boxStyle = new GUIStyle(GUI.skin.box)
                {
                    alignment = TextAnchor.UpperLeft,
                    padding = new RectOffset(padH, padH, padV, padV)
                };

                _labelStyle = new GUIStyle(GUI.skin.label)
                {
                    fontSize = fontSize,
                    richText = true
                };
                _labelStyle.normal.textColor = Color.white;
                _lastFontSize = fontSize;
            }

            string currentName = (activeIndex >= 0 && activeIndex < cameras.Length && cameras[activeIndex] != null)
                ? cameras[activeIndex].name
                : "无";

            float margin = 20f * dpiScale;
            float boxW = 500f * dpiScale;
            float boxH = 88f * dpiScale;

            GUILayout.BeginArea(new Rect(margin, margin, boxW, boxH), _boxStyle);
            GUILayout.Label($"<b>当前机位 [{activeIndex + 1}/{cameras.Length}]</b>：{currentName}", _labelStyle);
            GUILayout.Label($"按 <b>1~{cameras.Length}</b> 或 <b>← / →</b> 切换特写机位  |  按 <b>H</b> 隐藏此提示", _labelStyle);
            GUILayout.EndArea();
        }
    }
}

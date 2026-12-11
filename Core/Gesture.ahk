#Requires AutoHotkey v2.0
#Warn All, Off

; === Core/Gesture.ahk - 鼠标手势子系统主入口 ===
; 纯粹导入各独立模块与状态定义，无任何冗余转发兼容层

#Include Gesture\Recognizer.ahk
#Include Gesture\Registry.ahk
#Include Gesture\Hook.ahk
#Include Gesture\Engine.ahk

global g_Gesture := Map(
    "enable", 0,
    "trigger", "RButton",
    "boundTrigger", "",
    ; 起手阈值: 低于此位移视为普通点击 (2026-11 审查: 6px 会让右键手抖变手势, 提到 12)
    "threshold", 12,
    "segment", 6,
    ; 轮询默认 20ms (8-30ms 档; 按下才起 timer, 松开即停, 详见 Hook.ahk)
    "poll", 20,
    "cancelDelay", 1500,
    "showOSD", 1,
    "noMatch", "swallow",
    "ignoreKey", "",
    "onlyDefined", 0,
    "trail", 1,
    "trailColor", "45ABFF",
    "trailWidth", 5,
    "ignoreNext", 0,
    "down", 0,
    "gesturing", 0,
    "cancelled", 0,
    "startX", 0, "startY", 0,
    "downTick", 0,
    "lastMoveTick", 0,
    "points", [],
    "dirs", [],
    "gesture", "",
    "recording", 0,
    "recordCb", "",
    "recorded", "",
    "tplRecording", 0,
    "tplRecordCb", "",
    "tryMode", 0,
    "comboUntil", 0,
    "comboKind", "",
    "trailX", -1, "trailY", -1,
    "downMods", "",
    "startHwnd", 0,
    "startContext", "",
    "forwardDown", 0,
    "leftCombo", 0,
    "volLatch", 1,
    "volMode", 0,
    "volUsed", 0,
    "candidate", "",
    "candidateList", [],
    ; 轮询路径解析缓存 (链+上下文未变就复用, 见 Engine.ResolveStrokeCached)
    "resolveKey", "",
    "resolveRes", "",
    ; 显式状态机 (Stage1): idle → pending(按下) → capturing(超阈值位移) → resolving/matched/cancelled/combo/recording;
    ; 只做观测 (tryMode 提示 + 探针断言), 不参与分支逻辑, 新分支禁另起状态名
    "phase", "idle"
)

; 单次手势采样点数上限: 超过则隔点抽稀 (保形, 半化 RDP 成本). 4px 步长下 600 点≈2400px 行程
GestureMaxPoints() => 600
; 方向通道门槛: 85=精确链 / 80=等长匹配 / 68=包含关系. 68 必须低于此值 (包含关系不自动触发).
; 与 TemplateThreshold 解耦: 形状阈值只约束模板, 否则 >85 会把方向手势一并废掉 (2026-11 审查)
GestureDirMinScore() => 70

global g_GestureMap := Map()       ; 全局层: 手势串 -> 动作串
global g_GestureApps := []         ; 应用层: [{name, exe, cls, map}]
global g_GestureBlacklist := []    ; 黑名单
global g_GestureAppPrefix := "GestureApp:"
global g_GestureDefs := Map()
global g_GestureDisabled := Map()  ; 禁用集: id -> 1
global g_GestureHookBefore := ""
global g_GestureHookAfter := ""

; === 手势节名/层名常量 (改名只改此处; 模板 ini / 引擎 / 持久化三方同源, 禁止各处手写字面量) ===
GestureSec_Defs() => "GestureDefinitions"
GestureSec_Gestures() => "Gestures"
GestureSec_Blacklist() => "GestureBlacklist"
GestureSec_Templates() => "GestureTemplates"
GestureSec_Disabled() => "GestureDisabled"
GestureSec_Desc() => "GestureDesc"
GestureLayer_Global() => "全局" ; i18n:protocol (全局层 ID, ini 存储 + 引擎比对)
GestureLayer_Template() => "模板" ; i18n:protocol (禁用集 ID 前缀)
GestureLayer_Blacklist() => "黑名单" ; i18n:protocol (禁用集 ID 前缀)
GestureLayer_App() => "应用层" ; i18n:protocol (禁用集 ID 前缀)

#Requires AutoHotkey v2.0
#Warn All, Off

; 回归锁: 最小化必须走 WM_SYSCOMMAND / SC_MINIMIZE, 而不是裸 ShowWindow(WinMinimize).
; 背景: Delphi/VCL (MainFormOnTaskbar=0) 的主窗体是 TApplication 的 owned window,
; 没有任务栏按钮; ShowWindow(SW_MINIMIZE) 绕过 VCL 的 SC_MINIMIZE 处理, 主窗只会
; 缩成屏幕左下角一条 160x28 的标题条 (2026-12 伽卡他卡教师端实测). 负向对照证明
; 老路径确实不产生 SC_MINIMIZE.

#Include ..\Core\Window.ahk

global g_SC := 0
OnMessage(0x112, SCSeen)
SCSeen(wParam, lParam, msg, hwnd) {
    global g_SC
    if (wParam = 0xF020)
        g_SC := 1
    return 0
}

global g_Fails := 0
Check(name, cond) {
    global g_Fails
    if (!cond) {
        g_Fails++
        FileAppend("FAIL: " . name . "`n", "*")
    }
}

; 吞掉 SC_MINIMIZE 的窗口: 模拟"消息投递成功但应用不处理"的自绘/无响应窗口,
; 断言兜底 ShowWindow 仍能把窗口最小化 (否则 Minimize 会静默失败).
global g_IgnoreHwnd := 0
OnMessage(0x112, IgnoreSC)
IgnoreSC(wParam, lParam, msg, hwnd) {
    global g_IgnoreHwnd
    if (g_IgnoreHwnd && hwnd = g_IgnoreHwnd && wParam = 0xF020)
        return 1
    return 0
}

g1 := Gui("+AlwaysOnTop", "probe-wm-min")
g1.Show("w180 h80")
h1 := g1.Hwnd
Sleep(150)
g_SC := 0
ok := RimWindow.Minimize(h1)
Sleep(250)
Check("sc-return", ok = true)
Check("sc-message-seen", g_SC = 1)
Check("sc-iconic", DllCall("IsIconic", "Ptr", h1, "Int") = 1)
g1.Destroy()

; 负向对照: 老路径不走 WM_SYSCOMMAND, Delphi 类应用正是在这里缩成小条
g2 := Gui("+AlwaysOnTop", "probe-wm-min-old")
g2.Show("w180 h80")
h2 := g2.Hwnd
Sleep(150)
g_SC := 0
try WinMinimize("ahk_id " . h2)
Sleep(150)
Check("old-path-no-sc", g_SC = 0)
g2.Destroy()

Check("bad-target", RimWindow.Minimize(0) = false)

; 字符串目标 ("ahk_id <hwnd>") 与整数等价
g3 := Gui("+AlwaysOnTop", "probe-wm-min-str")
g3.Show("w180 h80")
h3 := g3.Hwnd
Sleep(150)
Check("string-target", RimWindow.Minimize("ahk_id " . h3) = true)
Sleep(150)
Check("string-target-iconic", RimWindow.IsMinimized(h3) = true)
g3.Destroy()

; 已最小化的窗口再最小化: 幂等, 不报错
g4 := Gui("+AlwaysOnTop", "probe-wm-min-idem")
g4.Show("w180 h80")
h4 := g4.Hwnd
Sleep(150)
RimWindow.Minimize(h4)
Sleep(150)
Check("idempotent", RimWindow.Minimize(h4) = true)
Check("idempotent-iconic", RimWindow.IsMinimized(h4) = true)
g4.Destroy()

; 吞消息窗口: 兜底必须生效
g5 := Gui("+AlwaysOnTop", "probe-wm-min-ignore")
g5.Show("w180 h80")
h5 := g5.Hwnd
Sleep(150)
g_IgnoreHwnd := h5
g_SC := 0
Check("ignored-return", RimWindow.Minimize(h5) = true)
Sleep(150)
Check("ignored-message-seen", g_SC = 1)          ; 确实收到了消息 (被吞掉)
Check("ignored-fallback-iconic", RimWindow.IsMinimized(h5) = true)
g_IgnoreHwnd := 0
g5.Destroy()

if (g_Fails)
    ExitApp(1)
FileAppend("PASS wm-min sc`n", "*")
ExitApp(0)

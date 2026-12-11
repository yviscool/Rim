#Requires AutoHotkey v2.0
#Warn All, Off

; === GestureTrail - 手势轨迹线 (自绘透明覆盖窗, XOR 兜底) ===
; 主路径: 一个覆盖整个虚拟屏幕的 layered 窗 (WS_EX_LAYERED + 色键透明 + 点击穿透),
;   线画在自己的窗口 DC 上, 收尾直接隐藏窗口 -> 不存在"重画即擦除"被别家重绘打乱的残影.
; 兜底: 建窗失败时退回屏幕 DC + R2_XORPEN 反色画笔 (旧行为).
; 宽度取 [Gesture] TrailWidth, Trail=0 则全部 no-op.
; 坐标: 窗口按 SM_*VIRTUALSCREEN 摆放, 绘制前减去虚拟屏原点 (MouseGetPos 给的是绝对屏幕坐标).

global g_GestureTrail := Map("active", 0, "segs", [], "width", 5
    , "gui", 0, "hwnd", 0, "hdc", 0, "pen", 0, "oldPen", 0
    , "vx", 0, "vy", 0, "vw", 0, "vh", 0, "keyColor", 0xFF00FF)

GestureTrail_Show() {
    global g_Gesture, g_GestureTrail
    try {
        if (!g_Gesture["enable"] || !g_Gesture["trail"])
            return
        g_GestureTrail["active"] := 1
        g_GestureTrail["segs"] := []
        g_GestureTrail["width"] := g_Gesture["trailWidth"] + 0 > 0 ? g_Gesture["trailWidth"] + 0 : 5
        GestureTrail_OpenSurface()
    } catch {
    }
}

GestureTrail_Line(x1, y1, x2, y2) {
    global g_GestureTrail
    try {
        if (!g_GestureTrail["active"])
            return
        if (g_GestureTrail["hdc"]) {
            vx := g_GestureTrail["vx"]
            vy := g_GestureTrail["vy"]
            hdc := g_GestureTrail["hdc"]
            DllCall("MoveToEx", "Ptr", hdc, "Int", x1 - vx, "Int", y1 - vy, "Ptr", 0)
            DllCall("LineTo", "Ptr", hdc, "Int", x2 - vx, "Int", y2 - vy)
        } else {
            GestureTrail_DrawXor(x1, y1, x2, y2, g_GestureTrail["width"])
        }
        segs := g_GestureTrail["segs"]
        segs.Push([x1, y1, x2, y2])
        if (segs.Length > 2000)
            segs.RemoveAt(1)
    } catch {
    }
}

GestureTrail_Hide() {
    global g_GestureTrail
    try {
        if (!g_GestureTrail["active"])
            return
        g_GestureTrail["active"] := 0
        if (g_GestureTrail["hdc"]) {
            GestureTrail_CloseSurface()
        } else {
            w := g_GestureTrail["width"]
            for i, s in g_GestureTrail["segs"]
                GestureTrail_DrawXor(s[1], s[2], s[3], s[4], w)
        }
        g_GestureTrail["segs"] := []
    } catch {
    }
}

; ---- 覆盖窗: 建一次复用; 失败返回 false 走 XOR 兜底 ----
GestureTrail_EnsureWindow() {
    global g_GestureTrail
    hwnd := g_GestureTrail["hwnd"]
    if (hwnd && DllCall("IsWindow", "Ptr", hwnd))
        return true
    g_GestureTrail["hwnd"] := 0
    g_GestureTrail["gui"] := 0
    try {
        vx := DllCall("GetSystemMetrics", "Int", 76, "Int")   ; SM_XVIRTUALSCREEN
        vy := DllCall("GetSystemMetrics", "Int", 77, "Int")   ; SM_YVIRTUALSCREEN
        vw := DllCall("GetSystemMetrics", "Int", 78, "Int")   ; SM_CXVIRTUALSCREEN
        vh := DllCall("GetSystemMetrics", "Int", 79, "Int")   ; SM_CYVIRTUALSCREEN
        if (vw < 16 || vh < 16)
            return false
        ; -DPIScale: 窗口尺寸/坐标按原始像素给, 才能与 MouseGetPos(Screen) 对齐
        g := Gui("-DPIScale +AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x20 +E0x08000000")
        g.BackColor := "FF00FF"
        g.Show("Hide x" . vx . " y" . vy . " w" . vw . " h" . vh . " NoActivate")
        ; 只设色键, 不带透明度数值 (带数值会把整窗一起变透明)
        WinSetTransColor("FF00FF", "ahk_id " . g.Hwnd)
        g_GestureTrail["gui"] := g
        g_GestureTrail["hwnd"] := g.Hwnd
        g_GestureTrail["vx"] := vx
        g_GestureTrail["vy"] := vy
        g_GestureTrail["vw"] := vw
        g_GestureTrail["vh"] := vh
        return true
    } catch {
        g_GestureTrail["hwnd"] := 0
        return false
    }
}

; ---- 开场: 清屏 -> 显示 -> 取 DC/画笔 (整场只做一次, 旧实现每段都建销 GDI 对象) ----
GestureTrail_OpenSurface() {
    global g_GestureTrail
    if (!GestureTrail_EnsureWindow())
        return
    try {
        g := g_GestureTrail["gui"]
        GestureTrail_ClearSurface()
        g.Show("NoActivate")
        hdc := DllCall("GetDC", "Ptr", g_GestureTrail["hwnd"], "Ptr")
        if (!hdc)
            return
        color := GestureTrail_Color()
        if (color = g_GestureTrail["keyColor"])   ; 与色键撞色则退白, 否则整条线隐形
            color := 0xFFFFFF
        pen := DllCall("CreatePen", "Int", 0, "Int", g_GestureTrail["width"], "UInt", color, "Ptr")
        oldPen := DllCall("SelectObject", "Ptr", hdc, "Ptr", pen, "Ptr")
        DllCall("SetROP2", "Ptr", hdc, "Int", 13)   ; R2_COPYPEN
        g_GestureTrail["hdc"] := hdc
        g_GestureTrail["pen"] := pen
        g_GestureTrail["oldPen"] := oldPen
    } catch {
        GestureTrail_CloseSurface()
    }
}

GestureTrail_CloseSurface() {
    global g_GestureTrail
    hdc := g_GestureTrail["hdc"]
    try {
        if (hdc) {
            DllCall("SelectObject", "Ptr", hdc, "Ptr", g_GestureTrail["oldPen"])
            DllCall("DeleteObject", "Ptr", g_GestureTrail["pen"])
            DllCall("ReleaseDC", "Ptr", g_GestureTrail["hwnd"], "Ptr", hdc)
        }
    } catch {
    }
    g_GestureTrail["hdc"] := 0
    g_GestureTrail["pen"] := 0
    g_GestureTrail["oldPen"] := 0
    try g_GestureTrail["gui"].Hide()
    catch {
    }
}

; ---- 用色键色填满客户区 (下次开场即干净画布) ----
GestureTrail_ClearSurface() {
    global g_GestureTrail
    hwnd := g_GestureTrail["hwnd"]
    if (!hwnd)
        return
    hdc := DllCall("GetDC", "Ptr", hwnd, "Ptr")
    if (!hdc)
        return
    try {
        br := DllCall("CreateSolidBrush", "UInt", g_GestureTrail["keyColor"], "Ptr")
        rect := Buffer(16, 0)
        NumPut("Int", 0, rect, 0)
        NumPut("Int", 0, rect, 4)
        NumPut("Int", g_GestureTrail["vw"], rect, 8)
        NumPut("Int", g_GestureTrail["vh"], rect, 12)
        DllCall("FillRect", "Ptr", hdc, "Ptr", rect, "Ptr", br)
        DllCall("DeleteObject", "Ptr", br)
    } catch {
    }
    DllCall("ReleaseDC", "Ptr", hwnd, "Ptr", hdc)
}

; ---- TrailColor 解析 ("45ABFF"/"#45ABFF" RRGGBB -> COLORREF 0xBBGGRR, 失败回退白) ----
GestureTrail_Color() {
    global g_Gesture
    c := "45ABFF"
    try c := Trim(g_Gesture["trailColor"])
    catch {
    }
    c := StrReplace(c, "#", "")
    c := StrReplace(c, "0x", "")
    if (StrLen(c) != 6)
        return 0xFFFFFF
    try {
        r := Integer("0x" . SubStr(c, 1, 2))
        g := Integer("0x" . SubStr(c, 3, 2))
        b := Integer("0x" . SubStr(c, 5, 2))
        return (b << 16) | (g << 8) | r
    } catch {
        return 0xFFFFFF
    }
}

; ---- 兜底: 屏幕 DC + XOR 反色画笔 (画两遍=擦除; 有被别家重绘打乱的风险) ----
GestureTrail_DrawXor(x1, y1, x2, y2, width) {
    hdc := DllCall("GetDC", "Ptr", 0, "Ptr")
    if (!hdc)
        return
    try {
        pen := DllCall("CreatePen", "Int", 0, "Int", width, "UInt", GestureTrail_Color(), "Ptr")
        oldPen := DllCall("SelectObject", "Ptr", hdc, "Ptr", pen, "Ptr")
        DllCall("SetROP2", "Ptr", hdc, "Int", 7)
        DllCall("MoveToEx", "Ptr", hdc, "Int", x1, "Int", y1, "Ptr", 0)
        DllCall("LineTo", "Ptr", hdc, "Int", x2, "Int", y2)
        DllCall("SelectObject", "Ptr", hdc, "Ptr", oldPen)
        DllCall("DeleteObject", "Ptr", pen)
    }
    DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdc)
}

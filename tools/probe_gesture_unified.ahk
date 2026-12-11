#Requires AutoHotkey v2.0
#Warn All, Off

T(key, *) {
    return key
}

#Include ..\Lib\EasyIni.ahk
#Include ..\Core\ConfigSchema.ahk
#Include ..\Core\Gesture.ahk
#Include ..\Core\GestureTemplate.ahk
#Include ..\Core\GestureSPData.ahk
#Include ..\Core\GestureIni.ahk

global g_ConfFile := A_Temp . "\rim-gesture-unified-" . A_TickCount . ".ini"
global g_Conf := ""
global failures := 0

Check(label, condition) {
    global failures
    if !condition {
        FileAppend("FAIL " . label . "`n", "*")
        failures++
    }
}

try {
    FileAppend("[Gesture]`nTemplateThreshold=75`n[GestureDefinitions]`nV=template`nDR_UR=direction`nD_R=direction`nU_D=direction`n"
        . "[Gestures]`nV=key|global-v`nDR_UR=key|direction`nD_R=key|direction-dr`nU_D=key|f5`n"
        . "[GestureApp:Browser]`nset_file=browser.exe`nV=key|browser-v`n"
        . "[GestureApp:Music]`nset_file=music.exe`nV=key|music-v`n"
        . "[GestureApp:Locked]`nset_file=locked.exe`nnoglobal=1`n", g_ConfFile, "UTF-8")
    g_Conf := EasyIni(g_ConfFile)
    Tpl_LoadAll()
    GestureEngine.ReloadLayers()
    vPts := []
    for _, xy in Tpl_BuiltinDefs()["V"][2]
        vPts.Push(Tpl_Pt(xy[1], xy[2]))
    Check("browser V", GestureEngine.ResolveStroke("DR_UR", vPts, "browser.exe", "Browser", "")[1] = "key|browser-v")
    Check("music V", GestureEngine.ResolveStroke("DR_UR", vPts, "music.exe", "Player", "")[1] = "key|music-v")
    Check("global V", GestureEngine.ResolveStroke("DR_UR", vPts, "other.exe", "Other", "")[1] = "key|global-v")
    Check("noglobal", GestureEngine.ResolveStroke("DR_UR", vPts, "locked.exe", "Locked", "")[1] = "")
    Check("direction only", GestureEngine.ResolveStroke("D_R", [{x: 0, y: 0}, {x: 0, y: 20}, {x: 20, y: 20}], "other.exe", "Other", "")[1] = "key|direction-dr")
    Check("candidate name", IsObject(g_Gesture["candidate"]) && g_Gesture["candidate"].name = "D_R")

    ; --- 2026-11 审查回归 ---
    ; 1) chevron 形状 (Λ/V) 的旧名未绑定时必须回落到规范两段名, 否则默认 U_D 永远画不出来
    lamPts := []
    for _, xy in Tpl_BuiltinDefs()["InvV"][2]
        lamPts.Push(Tpl_Pt(xy[1], xy[2]))
    lamChain := GestureRecognizer.DirectionChain(lamPts, 6)
    Check("chevron chain name", lamChain = "UR_DR" || lamChain = "UL_DL")
    Check("chevron alias to U_D", GestureEngine.ResolveStroke(lamChain, lamPts, "other.exe", "Other", "")[1] = "key|f5")
    g_GestureMap["UR_DR"] := "key|legacy"
    GestureEngine.DefinitionEnsure("UR_DR", "direction")
    Check("chevron legacy binding wins", GestureEngine.ResolveStroke("UR_DR", lamPts, "other.exe", "Other", "")[1] = "key|legacy")
    g_GestureMap.Delete("UR_DR")
    g_GestureDefs.Delete("UR_DR")

    ; 2) 形状阈值只约束模板: 高分方向链不得被 TemplateThreshold 废掉, 低分子串匹配仍须拒识
    g_Gesture["tplThreshold"] := 90
    Check("dir survives high tpl threshold", IsObject(GestureEngine.SelectCandidate(
        [{name: "D_R", method: "direction", score: 85.0, sample: 0}], "other.exe", "Other", "").selected))
    Check("dir substring still rejected", !IsObject(GestureEngine.SelectCandidate(
        [{name: "D_R", method: "direction", score: 68.0, sample: 0}], "other.exe", "Other", "").selected))
    Check("tpl gated by threshold", !IsObject(GestureEngine.SelectCandidate(
        [{name: "V", method: "template", score: 85.0, sample: 1}], "other.exe", "Other", "").selected))
    g_Gesture["tplThreshold"] := 75
    Check("tpl passes at 75", IsObject(GestureEngine.SelectCandidate(
        [{name: "V", method: "template", score: 85.0, sample: 1}], "other.exe", "Other", "").selected))

    ; 3) 黑名单/应用匹配通配: 只认 * ?, 精确等值语义不得退化成子串
    g_GestureBlacklist := ["chrome*"]
    Check("blacklist wildcard hit", GestureEngine.IsBlacklisted("chrome.exe", "", ""))
    Check("blacklist wildcard miss", !GestureEngine.IsBlacklisted("msedge.exe", "", ""))
    g_GestureBlacklist := []
    Check("glob star", GestureEngine.MatchList("chrome.exe", "chrome*|msedge*"))
    Check("glob no substring", !GestureEngine.MatchList("chrome.exe", "chrome"))
    Check("glob exact", GestureEngine.MatchList("Chrome.exe", "chrome.exe"))

    ; 负样本语料 (随手轨迹必须零触发; 确定性序列, 禁 Random, 防误触回归)
    negPts := [{x: 0, y: 0}, {x: 7, y: 3}, {x: 2, y: 9}, {x: 11, y: 5}, {x: 4, y: 12}, {x: 9, y: 2}]
    Check("negative scribble unbound", GestureEngine.ResolveStroke("D_R", negPts, "other.exe", "Other", "")[1] = "")
    Check("degenerate single point unbound", GestureEngine.ResolveStroke("D_R", [{x: 5, y: 5}], "other.exe", "Other", "")[1] = "")

    ; 语料文件批量断言 (tools/gesture_negatives.txt, 50 条真实尺度涂鸦)
    ; 与生产同径: 方向链由点集实算, 不再硬塞 "D_R" —— 否则测的是查表而非识别.
    ; 模板分只做观测输出: 未绑定名字 (如 E) 高分不等于会触发, 触发判定只看 ResolveStroke.
    negPath := A_ScriptDir . "\gesture_negatives.txt"
    negText := FileRead(negPath, "UTF-8")
    negCount := 0
    negBad := 0
    negMaxTpl := 0.0
    negMaxName := ""
    Loop Parse, negText, "`n", "`r" {
        negLine := Trim(A_LoopField)
        if (negLine = "" || SubStr(negLine, 1, 1) = ";")
            continue
        cPts := []
        for _, tok in StrSplit(negLine, " ") {
            xy := StrSplit(Trim(tok), ",")
            if (xy.Length >= 2)
                cPts.Push(Tpl_Pt(xy[1] + 0.0, xy[2] + 0.0))
        }
        if (cPts.Length < 3)
            continue
        negCount++
        negChain := GestureRecognizer.DirectionChain(cPts, 6)
        if (GestureEngine.ResolveStroke(negChain, cPts, "other.exe", "Other", "")[1] != "")
            negBad++
        for _, mcand in Tpl_Candidates(cPts, 20) {
            if (mcand.score > negMaxTpl) {
                negMaxTpl := mcand.score
                negMaxName := mcand.name
            }
        }
    }
    Check("negatives loaded", negCount >= 50)
    Check("negatives zero-fire", negBad = 0)
    FileAppend("negatives max-template " . Round(negMaxTpl, 1) . " (" . negMaxName . ")`n", "*")
    Check("no prefix", GestureRecognizer.Normalize("V") = "V" && GestureRecognizer.Normalize("DR_UR") = "DR_UR")

    enc := "v2:" . Tpl_Encode(Tpl_Prepare(vPts))
    Check("save samples", GestureStore_SetTemplateSamples("V", [enc, enc]))
    Check("samples have no action", SubStr(g_Conf.Get("GestureTemplates", "V"), 1, 3) = "v2:")
    Check("delete sample", Tpl_RemoveSample("V", 2) && Tpl_Get("V").samples.Length = 1)
    Check("definition save", GestureStore_SetDefinition("V", "template")
        && g_Conf.Get("GestureDefinitions", "V") = "template")
    pkg := g_ConfFile . ".export.ini"
    Check("export", GesturePkg_Export(pkg))
    Check("definition export", InStr(FileRead(pkg, "UTF-8"), "[GestureDefinitions]"))

    ; unified edit transaction: rename across layers preserves description and disabled state
    Check("seed editable gesture", GestureStore_SaveGesture("global", "TEMP", "key|temp", "temporary"))
    Check("seed disabled", GestureStore_SetDisabled("global:TEMP", true))
    Check("move gesture", GestureStore_MoveGesture("global", "TEMP", "Browser", "TEMP2", "key|temp2", "renamed"))
    Check("old gesture removed", g_Conf.Get("Gestures", "TEMP", "") = "")
    Check("new gesture present", g_Conf.Get("GestureApp:Browser", "TEMP2", "") = "key|temp2")
    Check("new description present", Gesture_GetGestureDesc("Browser", "TEMP2") = "renamed")
    Check("disabled migrated", GestureEngine.ChainOff("Browser", "TEMP2"))
    Check("delete gesture cleans desc", GestureStore_DelGesture("Browser", "TEMP2") && Gesture_GetGestureDesc("Browser", "TEMP2") = "")

    ; 提权旁路回归 (2026-11 线上翻车: 手势全灭)
    ; ① 行为: 自身已提权时, 任何窗口都不许因"提权"被旁路 (UAC 关闭的机器全员 High)
    ; ② 结构: TokenInformation 必须查 20=TokenElevation; 18=TokenElevationType 是 1/2/3 枚举,
    ;    NumGet 恒非 0 -> 判定恒真 -> 每个右键都直通
    hookSrc := StrReplace(FileRead(A_ScriptDir . "\..\Core\Gesture\Hook.ahk", "UTF-8"), "`r`n", "`n")
    Check("token info class 20", InStr(hookSrc, 'GetTokenInformation", "Ptr", hTok, "Int", 20'))
    Check("no token elevation type 18", !InStr(hookSrc, 'GetTokenInformation", "Ptr", hTok, "Int", 18'))
    selfElev := GestureHook.SelfElevated()
    Check("self elevation readable", selfElev = true || selfElev = false)
    Check("no elev bypass when self elevated", !(selfElev && GestureHook.NeedsElevBypass(WinExist("A"))))
} catch Error as e {
    FileAppend("ERROR " . e.Message . " line=" . e.Line . "`n", "*")
    failures++
} finally {
    try FileDelete(g_ConfFile)
    try FileDelete(g_ConfFile . ".export.ini")
}
FileAppend(failures ? "FAIL " . failures . "`n" : "PASS unified gesture`n", "*")
ExitApp(failures ? 1 : 0)

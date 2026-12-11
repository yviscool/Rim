#Requires AutoHotkey v2.0
#SingleInstance Off
Persistent(false)
#Warn All, Off

; 探针: schema 覆盖率审计
; 目的: 找出 rim.ini 里存在、但 g_CfgSchema 未声明的键。
; 未声明键的后果 (CfgScope 对未知键返回 "restart"):
;   1. 配置中心改了它 → 判定"需重启", 弹框/要求重启 (用户体感: 改个开关就要重启)
;   2. 不走 CfgValidate → 垃圾值能写进内存
;   3. 不进 CfgSubscribe → 改动不会热应用
; 手势段的键是动态的 (每加一个手势就多一键), 属正常豁免, 单独统计.

#Include ..\Core\ConfigSchema.ahk

T(k, p*) {
    return k
}

iniPath := A_ScriptDir . "\..\Conf\rim.ini"
if (!FileExist(iniPath)) {
    FileAppend("SKIP: rim.ini not found`n", "*")
    ExitApp(0)
}

; 动态键段前缀: 手势绑定/模板/定义, 键名由用户自定义, 不可能是 schema 静态键
IsDynamicSec(sec) {
    if (sec = "GestureGlobal" || sec = "GestureDefinitions" || sec = "GestureTemplates")
        return true
    if (SubStr(sec, 1, 11) = "GestureApp_")
        return true
    if (SubStr(sec, 1, 8) = "Gesture_")
        return true
    return false
}

content := FileRead(iniPath, "UTF-8")
if (SubStr(content, 1, 1) = Chr(0xFEFF))
    content := SubStr(content, 2)

sec := ""
total := 0
declared := 0
dynamicN := 0
missing := []
scopes := Map()

Loop Parse, content, "`n", "`r" {
    line := Trim(A_LoopField)
    if (line = "" || SubStr(line, 1, 1) = ";" || SubStr(line, 1, 1) = "#")
        continue
    if (SubStr(line, 1, 1) = "[" && SubStr(line, -1) = "]") {
        sec := Trim(SubStr(line, 2, StrLen(line) - 2))
        continue
    }
    pos := InStr(line, "=")
    if (!pos || sec = "")
        continue
    key := Trim(SubStr(line, 1, pos - 1))
    if (key = "")
        continue
    total++
    spec := CfgFind(sec, key)
    if (IsObject(spec)) {
        declared++
        sc := spec.Has("scope") ? spec["scope"] : "?"
        scopes[sc] := (scopes.Has(sc) ? scopes[sc] : 0) + 1
        continue
    }
    if (IsDynamicSec(sec)) {
        dynamicN++
        continue
    }
    missing.Push(sec . "/" . key)
}

FileAppend("ini-total-keys=" . total . "`n", "*")
FileAppend("declared=" . declared . "`n", "*")
FileAppend("dynamic-exempt=" . dynamicN . "`n", "*")
FileAppend("missing=" . missing.Length . "`n", "*")
out := ""
for sc, n in scopes
    out .= (out = "" ? "" : " ") . sc . "=" . n
FileAppend("scope-dist: " . out . "`n", "*")
if (missing.Length > 0) {
    FileAppend("---- missing keys (改了会要求重启/不热应用) ----`n", "*")
    i := 0
    for m in missing {
        i++
        if (i > 40) {
            FileAppend("... 另有 " . (missing.Length - 40) . " 个`n", "*")
            break
        }
        FileAppend("  " . m . "`n", "*")
    }
}
ExitApp(0)

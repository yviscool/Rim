#Requires AutoHotkey v2.0
#SingleInstance Off
Persistent(false)
#Warn All, Off

; 探针: schema 缺口审计 (源码引用 vs g_CfgSchema)
;
; 为什么要查这个: CfgScope 对"未声明的键"一律返回 "restart"。
; 于是任何一个代码里在用、却没进 schema 的键, 都同时踩三个坑:
;   1. 配置中心改了 → 判定"需重启", 弹框/重启 (用户体感: 改个开关就重启)
;   2. 不走 CfgValidate → 垃圾值可写进内存
;   3. 不进 CfgSubscribe → 改动不热应用
; 反过来, ini 里存在但代码从不引用的键 (历史遗留/手写注释) 不算缺口。

#Include ..\Core\ConfigSchema.ahk

T(k, p*) {
    return k
}

dirs := [A_ScriptDir . "\..\Core", A_ScriptDir . "\..\Gui", A_ScriptDir . "\..\Plugins"]
seen := Map()
bad := []

ScanFile(path) {
    global seen, bad
    try txt := FileRead(path, "UTF-8")
    catch {
        return
    }
    ; CfgGet("Sec","Key" / CfgSet("Sec","Key" / CfgSubscribe("Sec","Key" / CfgScope("Sec","Key"
    pos := 1
    while (pos := RegExMatch(txt, 'i)Cfg(?:Get|Set|Subscribe|Scope)\(\s*"([^"]+)"\s*,\s*"([^"]+)"', &m, pos)) {
        sec := m[1]
        key := m[2]
        sk := sec . Chr(1) . key
        pos := m.Pos + m.Len
        if (seen.Has(sk))
            continue
        seen[sk] := path
        spec := CfgFind(sec, key)
        if (!IsObject(spec))
            bad.Push(sec . "/" . key . "  <- " . RegExReplace(path, ".*\\", ""))
    }
}

for d in dirs {
    Loop Files, d . "\*.ahk", "R" {
        ScanFile(A_LoopFileFullPath)
    }
}

FileAppend("referenced-keys=" . seen.Count . "`n", "*")
FileAppend("undeclared=" . bad.Length . "`n", "*")
if (bad.Length > 0) {
    FileAppend("---- 代码在用但 schema 未声明 (改了就要求重启/不校验/不热应用) ----`n", "*")
    for b in bad
        FileAppend("  " . b . "`n", "*")
}
ExitApp(0)

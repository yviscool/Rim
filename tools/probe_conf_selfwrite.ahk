#Requires AutoHotkey v2.0
#SingleInstance Off
Persistent(false)
#Warn All, Off

; 探针: 主配置自写标记 (CfgMarkSelfWritePath)
; 回归目标: 任何对 g_ConfFile 的单键写盘都必须置 g_CfgSelfWriteTick,
; 否则 WatchUserFileList (3s 轮询 mtime) 会判成"外部改动"→ RestartRim(),
; 用户表现就是"勾个开关 Rim 就重启"(2026-11 实测)。

#Include ..\Core\GestureIni.ahk

fails := 0
Assert(cond, msg) {
    global fails
    if (cond)
        FileAppend("PASS: " . msg . "`n", "*")
    else {
        fails++
        FileAppend("FAIL: " . msg . "`n", "*")
    }
}

tmpDir := A_ScriptDir . "\_tmp_selfwrite"
try DirCreate(tmpDir)
mainIni := tmpDir . "\rim.ini"
otherIni := tmpDir . "\other.ini"
for p in [mainIni, otherIni] {
    try FileDelete(p)
    FileAppend("[StatsBall]`nLockPos=0`n`n[GestureGlobal]`nR=test`n", p, "UTF-8-RAW")
}

g_ConfFile := mainIni
g_CfgSelfWriteTick := 0

; ---- 1. 写主配置: 必须置 tick ----
GestureIni_Upsert(g_ConfFile, "StatsBall", "LockPos", "1")
Assert(g_CfgSelfWriteTick > 0, "upsert-main-sets-tick")
Assert(FileRead(mainIni, "UTF-8") ~= "LockPos=1", "upsert-main-written")

; ---- 2. 消费后清零, 写非主配置: 不得置 tick ----
g_CfgSelfWriteTick := 0
GestureIni_Upsert(otherIni, "StatsBall", "LockPos", "1")
Assert(g_CfgSelfWriteTick = 0, "upsert-other-keeps-zero")

; ---- 3. 路径归一: 大小写 + 正斜杠都应命中 ----
g_CfgSelfWriteTick := 0
Assert(CfgMarkSelfWritePath(StrUpper(mainIni)), "mark-uppercase-path")
Assert(g_CfgSelfWriteTick > 0, "uppercase-sets-tick")
g_CfgSelfWriteTick := 0
Assert(CfgMarkSelfWritePath(StrReplace(mainIni, "\", "/")), "mark-forward-slash")
Assert(g_CfgSelfWriteTick > 0, "forward-slash-sets-tick")

; ---- 4. 空/未定义路径: 安全返回 false, 不炸 ----
g_CfgSelfWriteTick := 0
Assert(!CfgMarkSelfWritePath(""), "mark-empty-safe")
Assert(g_CfgSelfWriteTick = 0, "empty-keeps-zero")

; ---- 5. Delete / 整文件重写 同样要标记 (都走同一写盘原语) ----
g_CfgSelfWriteTick := 0
GestureIni_Delete(g_ConfFile, "StatsBall", "LockPos")
Assert(g_CfgSelfWriteTick > 0, "delete-main-sets-tick")

g_CfgSelfWriteTick := 0
GestureIni_WriteText(g_ConfFile, "[StatsBall]`nLockPos=0`n")
Assert(g_CfgSelfWriteTick > 0, "writetext-main-sets-tick")

; ---- 6. 未设置 g_ConfFile 时不得误标 (探针/工具场景) ----
UnsetConfFile() {
    global g_ConfFile
    g_ConfFile := ""
}
UnsetConfFile()
g_CfgSelfWriteTick := 0
GestureIni_Upsert(mainIni, "StatsBall", "LockPos", "0")
Assert(g_CfgSelfWriteTick = 0, "no-conf-file-no-mark")

; ---- 7. 端到端: 复刻 WatchUserFileList 的核心判定, 确认"不会重启" ----
; WatchUserFileList: mtime 变了 && 不在 8s 自写窗口内 -> RestartRim()
; 这里直接按该表达式求值, 断言用户症状 (勾选即重启) 不再成立.
g_ConfFile := mainIni
g_CfgSelfWriteTick := 0
GestureIni_Upsert(g_ConfFile, "StatsBall", "LockPos", "1")
WouldRestart() {
    global g_CfgSelfWriteTick
    return !(g_CfgSelfWriteTick > 0 && A_TickCount - g_CfgSelfWriteTick < 8000)
}
Assert(!WouldRestart(), "watch-would-not-restart-after-write")

; 反证: 没有标记时该判定确实会重启 (证明判定式本身有效, 不是恒假)
g_CfgSelfWriteTick := 0
Assert(WouldRestart(), "watch-would-restart-without-mark")

try DirDelete(tmpDir, 1)

if (fails > 0) {
    FileAppend("FAILED: " . fails . "`n", "*")
    ExitApp(1)
}
FileAppend("PASS conf selfwrite`n", "*")
ExitApp(0)

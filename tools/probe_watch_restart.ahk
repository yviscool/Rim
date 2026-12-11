#Requires AutoHotkey v2.0
#SingleInstance Off
Persistent(false)
#Warn All, Off

; 探针: Watch_NeedRestart 纯判定 (主配置 mtime 变化 → 要不要重启)
; 用户症状: "勾个开关 Rim 就重启" / "选稍后重启还是被重启" / "什么都没改也重启"
; 三条豁免必须都在: 时间戳无效 / 自写窗口 / 内容未变

#Include ..\Core\ConfigSchema.ahk

T(k, p*) {
    return k
}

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

; ---- 不该重启的四种 ----
Assert(!Watch_NeedRestart("", "20260101", "a", "a", 0, 100000), "empty-new-no-restart")
Assert(!Watch_NeedRestart("20260101", "", "a", "a", 0, 100000), "empty-last-no-restart")
Assert(!Watch_NeedRestart("20260101", "20260101", "a", "b", 0, 100000), "same-mtime-no-restart")
Assert(!Watch_NeedRestart("20260102", "20260101", "a", "a", 0, 100000), "same-content-no-restart")

; ---- 自写窗口 (8s) ----
Assert(!Watch_NeedRestart("20260102", "20260101", "a", "b", 95000, 100000), "selfwrite-5s-no-restart")
Assert(Watch_NeedRestart("20260102", "20260101", "a", "b", 91000, 100000), "selfwrite-9s-restart")
Assert(!Watch_NeedRestart("20260102", "20260101", "a", "b", 100000, 100000), "selfwrite-just-now-no-restart")

; ---- 真外部改动: 必须重启 ----
Assert(Watch_NeedRestart("20260102", "20260101", "a", "b", 0, 100000), "external-change-restart")
Assert(Watch_NeedRestart("20260102", "20260101", "a", "b", 50000, 100000), "stale-selfwrite-restart")

; ---- 内容读失败 (""): 不能因为读不到就放过, 按 mtime 判定 ----
Assert(Watch_NeedRestart("20260102", "20260101", "", "b", 0, 100000), "read-fail-still-restart")

if (fails > 0) {
    FileAppend("FAILED: " . fails . "`n", "*")
    ExitApp(1)
}
FileAppend("PASS watch-need-restart`n", "*")
ExitApp(0)

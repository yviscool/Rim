#Requires -Version 5.1
<#
.SYNOPSIS
  CI 专用的 AHK 启动器: dot-source 后用 Invoke-Ahk 跑探针, 可靠拿到退出码 + stdout/stderr.

.DESCRIPTION
  为什么不能直接 `& "$env:RUNNER_TEMP\ahk\AutoHotkey64.exe" /ErrorStdOut foo.ahk`:
    AutoHotkey64.exe 是 GUI 子系统程序 (没有控制台). PowerShell 对 GUI 程序
    "不等待结束", 也不会给 $LASTEXITCODE 赋值 —— 实测调用后 $LASTEXITCODE 是空串
    ('' -ne 0 恒真), 于是 CI 里每条 `if ($LASTEXITCODE -ne 0) { exit 1 }` 都必然失败,
    marker 文件也可能还没写完 (0.4s 就判定), 日志里只剩 "Process completed with exit code 1",
    完全看不出原因 (2026-10-30 ~ 2026-12 的 smoke job 全红就是这个).

  本函数用 System.Diagnostics.Process 显式 WaitForExit 并重定向输出, 顺带:
    - 把 /ErrorStdOut 的错误文本打到日志 (而不是吞掉)
    - 超时杀掉 (默认 300s), 退出码报 124
    - 结束时把 $global:LASTEXITCODE 设成真实退出码, 老写法 `if ($LASTEXITCODE -ne 0)` 照样能用

.EXAMPLE
  . ./tools/Invoke-Ahk.ps1
  Invoke-Ahk tools/smoke_parse.ahk
  if ($LASTEXITCODE -ne 0) { exit 1 }
#>
function Get-AhkMarker {
    <#
      读探针 marker 文件并归一: 去 BOM + 去首尾空白 (Windows 换行也一并去掉).
      FileAppend(..., "UTF-8") 首次写文件会带 BOM, 直接 .Trim() 比对会因
      U+FEFF 失败 (probe_include_order 这类断言的经典坑).
    #>
    param([Parameter(Mandatory = $true, Position = 0)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return "" }
    $text = Get-Content -LiteralPath $Path -Raw
    if ($null -eq $text) { return "" }
    return ([string]$text).TrimStart([char]0xFEFF).Trim()
}

function Invoke-Ahk {
    param(
        [Parameter(Mandatory = $true, Position = 0)][string]$Script,
        [string[]]$ExtraArgs = @(),
        [int]$TimeoutSec = 300,
        [string]$Ahk = $env:AHK_EXE
    )

    if (-not $Ahk) {
        if ($env:RUNNER_TEMP) { $Ahk = Join-Path $env:RUNNER_TEMP "ahk\AutoHotkey64.exe" }
        else { $Ahk = "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" }
    }
    if (-not (Test-Path -LiteralPath $Ahk)) { throw "AutoHotkey not found: $Ahk" }

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Ahk
    $psi.Arguments = (@("/ErrorStdOut", "`"$Script`"") + $ExtraArgs) -join " "
    $psi.WorkingDirectory = (Get-Location).Path
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $proc = New-Object System.Diagnostics.Process
    $proc.StartInfo = $psi
    [void]$proc.Start()
    $stdoutTask = $proc.StandardOutput.ReadToEndAsync()
    $stderrTask = $proc.StandardError.ReadToEndAsync()

    if (-not $proc.WaitForExit($TimeoutSec * 1000)) {
        try { $proc.Kill() } catch {}
        Write-Host "Invoke-Ahk: TIMEOUT after ${TimeoutSec}s: $Script"
        $global:LASTEXITCODE = 124
        return
    }

    $out = $stdoutTask.Result
    $err = $stderrTask.Result
    if ($out -and $out.Trim()) { Write-Host $out.TrimEnd() }
    if ($err -and $err.Trim()) { Write-Host $err.TrimEnd() }

    if ($proc.ExitCode -ne 0) { Write-Host "Invoke-Ahk: exit=$($proc.ExitCode) script=$Script" }
    $global:LASTEXITCODE = $proc.ExitCode
}

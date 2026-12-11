# AutoHotkey v1 → v2 迁移指南 (坑点汇总)

基于实战迁移 VimDesktop + RunZ → VimRunZ 积累的经验。

## 一、语法变化（必知）

### 1. 字符串
- **双引号字符串中嵌入引号**：用 `""` 表示字面引号，或用单引号 `'...'` 包裹含 `"` 的字符串
- **单引号字符串中不能用 `\'` 转义**：用 `'''`（三个单引号）或字符串拼接 `"'" . var`
- **反引号 `` ` `` 是转义符**：发送字面反引号用 `{Backtick}`，不是 `` ` ``
- **自动串联必须有空格/Tab**：`"a" "b"` 合法，`"a""b"` 非法

### 2. 变量与赋值
- **删除旧式赋值**：`var = value` → `var := "value"`
- **函数和变量共享命名空间**：不能有同名的函数和变量
- **`super`、`Map` 是保留关键字**：不能作变量/函数名
- **`@`、`#`、`$` 不能出现在函数名中**
- **双重引用 `%var%()` 现在是动态调用**：等同于 `f := %var%, f()`

### 3. 表达式
- **`&&`/`||` 返回值类型变化**：`"" or "default"` 返回 `"default"` 而非 `1`
- **`!=` 总是不区分大小写**：区分大小写用 `!==`
- **`<>` 已删除**
- **`&var` 不再是取地址**：改为引用运算符（VarRef），取地址用 `StrPtr(var)`/`ObjPtr(obj)`
- **逗号后的等号不再是赋值**：`x:=y, y=z` 中 `y=z` 是比较

### 4. 控制流
- **删除 `GoSub`**：全部改为函数调用
- **`Goto`/`Break`/`Continue` 需要无引号的标签名**
- **标签不能与函数同名**
- **`return` 最多接受 1 个参数**：多值返回需用数组或对象

## 二、函数变化

### 1. 函数调用语法
- **命令全部变为函数**：`MsgBox text` → `MsgBox(text)`
- **省略括号时返回值被丢弃**
- **参数都是表达式**：文本必须加引号，逗号不需要转义
- **函数名和参数之间不能有逗号**：`WinMove(, y)` = 省略 x

### 2. 输出变量 → 返回值
- **旧命令的输出变量变为返回值**：`FileGetTime(&var, file)` → `var := FileGetTime(file)`
- **`SysGet` 直接返回值**：`SysGet(&var, 79)` → `var := SysGet(79)`
- **`FileGetTime` 不再用 `&` 输出**：`FileGetTime(file)` 直接返回时间字符串

### 3. 动态调用
- **`Func("name")` 可能失败**：对 `#Include` 的函数，直接传函数名 `FuncName` 而非 `Func("FuncName")`
- **字符串调用函数**：`cmd()` 不行，用 `%cmd%()`（双解引用）
- **`IsFunc("name")` 对不存在的函数返回 0**，不会报错

### 4. ByRef
- **声明改为 `&param`**：不再是 `ByRef param`
- **调用者必须用 `&var` 显式传引用**

### 5. 可变参数
- **最后一个参数加 `*`**：`Foo(args*)`
- **回调函数必须接受 `(*)` 参数**：Menu/Hotkey/GUI/Timer 回调

## 三、内置函数/命令变化

### 1. 重命名
| v1 | v2 | 说明 |
|---|---|---|
| `Asc()` | `Ord()` | 获取字符编码 |
| `A_LoopFileLongPath` | `A_LoopFileFullPath` | 循环中的长路径 |
| `Clipboard` | `A_Clipboard` | 剪贴板 |
| `ComSpec` | `A_ComSpec` | 命令行路径 |
| `IsLabel()` | `IsFunc()` | 检查标签/函数是否存在 |
| `ObjRawGet`/`ObjRawSet` | 不存在 | 用 `DefineProp`/`GetOwnPropDesc` |
| `NumGet`/`NumPut` | 语法变化 | 见下方 |

### 2. 语法变化
| v1 | v2 | 说明 |
|---|---|---|
| `NumPut(type, var, offset)` | `NumPut(type, value, var, offset)` | Type 为第一参数 |
| `ControlSetText ctrl,,win` | `ControlSetText(text, ctrl, win)` | 参数顺序：Text, Control, WinTitle |
| `WinMove title,x,y,w,h` | `WinMove(x,y,w,h,title)` | 标题移到最后一个参数 |
| `Gui.Show(,title)` | `Gui.Show(options)` | 标题在 `Gui()` 创建时设置 |
| `FileAppend text,file` | `FileAppend(text, file)` | 空文本需传 `""` |
| `Input` | `InputHook` | 输入命令改为函数 |
| `SetTimer label` | `SetTimer(FuncName)` | 传函数引用，非字符串 |
| `Hotkey "key", "label"` | `Hotkey("key", FuncName)` | 传函数引用 |
| `Menu.Add "text", "label"` | `Menu.Add("text", FuncName)` | 传函数引用 |

### 3. 删除的功能
- `Eval()` 不存在 → 用自定义计算函数
- `#MaxHotkeysPerInterval` 不识别 → 删除
- `Gui.Focused` 不存在 → 用其他方式获取焦点控件
- `*`（deref 运算符）删除 → 用 `NumGet`

## 四、对象/数据结构变化

### 1. Map
- **不支持点语法**：`map.key` → `map["key"]`
- **不存在的键会报错**：用 `map.Has(key)` 检查，或 `map.Get(key, default)`
- **字符串键区分大小写**
- **`for k, v in map` 遍历键值对**

### 2. Array
- **索引从 1 开始**：`arr[0]` 无效
- **越界访问会报错**：必须检查 `index >= 1 && index <= arr.Length`
- **负索引**：`arr[-1]` 返回最后一个元素

### 3. SubStr
- **`SubStr(str, 0)` 返回空字符串**（v1 返回最后一个字符）
- **取最后一个字符用 `SubStr(str, -1)`**
- **`SubStr(str, 2, -2)` 在 v2 中删除最后 2 个字符**（v1 删除 1 个）
- **正确写法**：`SubStr(str, 2, StrLen(str) - 2)` 删除最后一个字符

### 4. 对象语法
- **删除 `new` 关键字**：`new MyClass()` → `MyClass()`
- **`base.Method()` → `super.Method()`**
- **属性和方法分开**：`obj.prop` 是属性，`obj.method()` 是方法
- **不存在的属性访问会报错**

## 五、GUI 变化

### 1. 创建语法
- **删除字符串语法**：`Gui, Add, Edit, ...` → `guiObj := Gui(options, title)`
- **`guiObj.Add("Edit", options)`**
- **`guiObj.Show(options)`** — 标题在 `Gui()` 创建时设置
- **删除 `-Caption` 的替代方案**：仍用 `"-Caption"` 选项

### 2. 事件
- **删除 `g` 前缀回调**：`g_InputEdit := guiObj.Add("Edit", "gMyFunc")` → `guiObj.OnEvent("Change", MyFunc)`
- **GUI 控件事件**：用 `.OnEvent("EventName", FuncName)`
- **`Gui` 不支持 `HasProperty` 和 `CtrlDown` 事件**
- **`Edit` 控件不支持 `Click`/`MouseMove`/`LButtonUp`**：用 `OnMessage` 处理

### 3. 控件
- **`ControlSetText` 参数顺序**：`ControlSetText(Text, Control, WinTitle)` — **Text 是第一个参数！**
- **`ControlGetText` 同理**
- **`ControlFocus` 需要窗口存在**

## 六、热键变化

### 1. 注册语法
- **删除标签语法**：`^a::MyLabel` → `^a::MyFunc`
- **`HotIfWinActive` 必须在注册热键之前调用**
- **函数名直接传递**：`Hotkey("key", FuncName)` — 不用 `Func("FuncName")`

### 2. 回调函数
- **必须接受 `(*)` 参数**：`MyFunc(*) { ... }`
- **`A_ThisHotkey` 包含修饰符**：`!a` 的 `A_ThisHotkey` 是 `"!a"`
- **取最后字符用 `SubStr(A_ThisHotkey, -1)`**，不是 `SubStr(A_ThisHotkey, 0, 1)`

### 3. 窗口匹配
- **`HotIfWinActive(title)` 必须精确匹配窗口标题**
- **窗口创建后热键才生效**

## 七、文件/路径

### 1. 编码
- **`FileEncoding "UTF-8"` 放在脚本开头**
- **`Loop Read` 正确处理 LF/CRLF**

### 2. 路径
- **`#Include` 默认相对路径**：`#Include Lib\EasyIni.ahk`
- **不能用 `A_ScriptDir` 拼接 `#Include` 路径**
- **`Loop Files` 用 `A_LoopFileFullPath`**（不是 `A_LoopFileLongPath`）

### 3. 文件操作
- **`FileGetTime(file)` 直接返回值**，不用 `&` 输出变量
- **`FileAppend` 需要 2 个参数**：`FileAppend(text, file)`
- **`FileExist` 检查文件是否存在**

## 八、错误处理

### 1. try/catch
- **`catch as e` 合法**（未类型化捕获，2026-09-27 实测可用；`catch Error as e` 为类型化版本，推荐后者以便读 `e.Message`）
- **`catch e`（无 `as`）无效**
- **`try` 包裹可能失败的调用**

### 2. Map 访问
- **访问不存在的键抛异常**：用 `map.Has(key)` 检查
- **或用 `map.Get(key, default)` 提供默认值**
- **批量设置默认值**：
```ahk
defaults := Map("key1", "val1", "key2", "val2")
for k, v in defaults
    if !map.Has(k)
        map[k] := v
```

### 3. 数组访问
- **越界访问抛异常**：必须检查索引范围
- **`arr.Length` 获取数组长度**

## 九、#Warn 和调试

### 1. `#Warn All, Off`
- 放在每个 `.ahk` 文件开头可抑制误报警告
- **但不抑制运行时错误**
- 某些内置函数在 `#Warn` 下可能产生意外警告

### 2. 调试技巧
- **`FileAppend` 写调试输出到文件**
- **`Type(value)` 检查值类型**
- **`StrLen(string)` 获取字符串长度**
- **`A_IsCompiled` 检查是否编译**

## 十、常见错误模式

### 错误 1：`SubStr(str, 0)` 返回空
```ahk
; ❌ v1 写法
lastChar := SubStr(str, 0)
; ✅ v2 写法
lastChar := SubStr(str, -1)
```

### 错误 2：`ControlSetText` 参数顺序反了
```ahk
; ❌ 错误（Control 在前）
ControlSetText(g_DisplayArea, text, g_WindowName)
; ✅ 正确（Text 在前）
ControlSetText(text, g_DisplayArea, g_WindowName)
```

### 错误 3：`FileGetTime` 用 `&` 输出
```ahk
; ❌ v1 写法
FileGetTime(&time, file)
; ✅ v2 写法
time := FileGetTime(file)
```

### 错误 4：Map 用点语法访问
```ahk
; ❌ 错误
val := map.key
; ✅ 正确
val := map["key"]
```

### 错误 5：访问 Map 不存在的键
```ahk
; ❌ 抛异常
val := map["nonexistent"]
; ✅ 先检查
if map.Has("nonexistent")
    val := map["nonexistent"]
; ✅ 或用默认值
val := map.Get("nonexistent", "")
```

### 错误 6：数组索引 0
```ahk
; ❌ 数组从 1 开始
val := arr[0]
; ✅ 从 1 开始
val := arr[1]
```

### 错误 7：字符串调用函数
```ahk
; ❌ v2 不支持
cmd()
; ✅ 用双解引用
%cmd%()
```

### 错误 8：`GoSub` 已删除
```ahk
; ❌ 删除
GoSub MyLabel
; ✅ 直接调用函数
MyFunc()
```

### 错误 9：`SetTimer`/`Hotkey` 传字符串
```ahk
; ❌ v1 写法
SetTimer, MyLabel, 1000
Hotkey, ^a, MyLabel
; ✅ v2 写法
SetTimer(MyFunc, 1000)
Hotkey("^a", MyFunc)
```

### 错误 10：`catch` 语法（2026-09-27 勘误：`catch as e` 合法，勿批量“修复”正常代码）
```ahk
; ❌ 无效（缺 as）
catch e
; ✅ 正确（三选一：未类型化 / 类型化 / 裸捕获）
catch as e {
catch Error as e {
catch {
```

### 错误 11：`NumPut` 参数顺序
```ahk
; ❌ v1
NumPut(text, LE)
; ✅ v2（Type 为第一参数）
NumPut("UShort", text, LE, 0)
```

### 错误 12：`WinMove` 参数顺序
```ahk
; ❌ v1（标题在前）
WinMove title, x, y, w, h
; ✅ v2（标题在后）
WinMove(x, y, w, h, title)
```

### 错误 13：`A_LoopFileLongPath` 不存在
```ahk
; ❌ v1
A_LoopFileLongPath
; ✅ v2
A_LoopFileFullPath
```

### 错误 14：`IsFunc` 检查不存在的函数
```ahk
; ❌ 实测证伪 (2026-09-28)：本构建 IsFunc("Type") 直接抛
;   "This global variable has not been assigned a value"，IsFunc 根本不存在，
;   不存在"返回 0"一说。以下四处已批量改掉：VimCfg_Save.ahk:11、
;   Execution.ahk:371、Gesture/Engine.ahk:409、ActionProtocol.ahk:131
; ✅ 静态已知名的存在性检查
if IsSet(MyFunc) {
; ✅ 动态字符串名字的存在性检查（双解引用取 Func 对象）
try {
    ref := %fn%
    ok := Type(ref) = "Func"
} catch {
    ok := false
}
```

### 错误 15：回调函数参数不匹配
```ahk
; ❌ Menu/Hotkey/GUI/Timer 回调必须接受参数
MyFunc() { ... }
; ✅ 用 (*) 接受任意参数
MyFunc(*) { ... }
MyFunc(params*) { ... }
```

### 错误 16：无 BOM 的 UTF-8 文件用 `Loop read` 会吞换行
```ahk
; ❌ 实测: 行尾是 CJK 的无 BOM 文件, 381 行只读出 349 行
; 注释行与下一键行被粘成一行当注释丢弃, 配置键无声蒸发,
; 且残缺 Map 读缺失键可能 hang 住 (AddCommand/LoadFiles 全卡死)
Loop read, filePath {
    line := A_LoopReadLine
}
; ✅ 显式 UTF-8 + 去 BOM + Loop Parse
content := FileRead(filePath, "UTF-8")
if (SubStr(content, 1, 1) = Chr(0xFEFF))
    content := SubStr(content, 2)
Loop Parse, content, "`n", "`r" {
    line := Trim(A_LoopField)
}
; 见 Core/Common.ahk: ReadTextFile()/ReadFileLines(), Lib/EasyIni.ahk: Load()
```

### 错误 17：字面量与函数调用不能隐式串联
```ahk
; ❌ "LEAK:" Func() / Chr(x) Chr(y) —— 加载错或静默异常
out .= "LEAK:" TryEvalInput(x)
; ✅ 用 . 或中间变量
out .= "LEAK:" . TryEvalInput(x)
tmp := TryEvalInput(x)
out .= "LEAK:" . tmp
```

### 错误 18：`#Include` 文件的顶层 `global X := ...` 会清空早前已赋值

```ahk
; ❌ 实测翻车 (i18n 托盘显示 raw key)：主入口 15 行调 I18nBoot() 填好语言表，
;   163 行 #Include Core\I18n.ahk 的顶层 global g_I18nStrings := Map() 又把它清空
; ✅ 只在未赋值时初始化
global g_I18nLang, g_I18nStrings
if !IsSet(g_I18nLang)
    g_I18nLang := "zh-CN"
if !IsSet(g_I18nStrings)
    g_I18nStrings := Map()
```
; 原理：`#Include` 文件的顶层语句按 auto-execute 顺序在 include 行位置执行，
; 不是“先于一切”——凡是在 include 行之前就运行的代码（如启动早期的 Boot），
; 其写入的全局量都会被后执行的顶层 `:=` 覆盖。见 Core/I18n.ahk 顶层守卫。

### 错误 19：库文件用 `A_ScriptDir` 定位资源，换目录运行就失联

```ahk
; ❌ 实测翻车 (tools/ 下跑冒烟探针, Lang/ 读不到, 静默空表全员 raw key)：
path := A_ScriptDir . "\Lang\" . lang . ".ini"
; ✅ 相对模块自身定位 (A_LineFile 在函数体内即本文件)：
I18nRoot() {
    SplitPath(A_LineFile, , &dir)
    return dir . "\.."
}
```
; 探针/测试脚本常放在子目录，`A_ScriptDir` 只对主入口可靠；
; 库自带资源一律相对模块路径解析，并给探针加“语言表为空直接失败”的金丝雀。

### 错误 20：函数内局部变量名与内置类同名（大小写不敏感），构造调用被遮蔽

```ahk
; ❌ 实测翻车 (TC 下 i/m/d/n/c-q 全灭, 日志 VIMKEY-ERR "local variable ... global declaration ...",
;   extra=menu)：函数作用域内局部量 menu 建好后, 同名 Menu() 解析到未赋值的局部量, 不再是全局类
MyFunc() {
    menu := Menu()
}
; ✅ 改名避让 (mm/regMenu/setMarkMenu 等非全等名不受影响; Gui/Map/Array/Buffer 同理)
MyFunc() {
    mm := Menu()
}
```
; AHK 大小写不敏感：`menu` 与类 `Menu` 视为同名。全局作用域 `m1 := Menu()` 没事，
; 一进函数就翻车。同坑：`map := Map()`（Lib/JSON.ahk 已改 `m`）、`gui := Gui()`。
; 排查特征：错误行就是构造行，extra= 变量名。见 Plugins/TotalCommander.ahk 6 处批量改名。
;
; 同族连环坑：循环变量 `t` 会遮蔽全局函数 `T()`（i18n 取词函数）——凡调 `T()` 的函数，
; 循环量一律用 `tp`/`tmpl`/`r` 等（实测：`for t in tpls` + `T("...")` 同函数即炸，extra=t）。
; 另：`TryEvalInput` 等含 `T` 开头的倒没事，只有全等名（无视大小写）才遮蔽。

### 错误 21：v2 `Menu()` 弹的是 `Xaml_WindowedPopupClass`，不是 `#32768`

```ahk
; ❌ 实测翻车 (TC 下 i 菜单 F/S/上下/回车/Esc 全死)：
;   BeforeActionDo 里只认 WinExist("ahk_class #32768") 做"菜单开着就透传"，
;   v2 自家菜单是 XAML 岛窗口，检查永远为假，钩子把按键全吞了，菜单变死菜单
if WinExist("ahk_class #32768") && g_TCLastCmd != 572
    return true
; ✅ 两个类都认 (WinExist 返回 HWND 数字，注意 || 与 && 的优先级，加括号)：
menuOpen := WinExist("ahk_class #32768") || WinExist("ahk_class Xaml_WindowedPopupClass")
if (menuOpen && g_TCLastCmd != 572)
    return true
```
; 取证法：`Menu.Show()` 后枚举 `WinGetList()` 找新增窗口类（注意 `WinGetTitle()` 可能在个别窗口上 hang，
; 探针只取类名；另 `Menu.Show()` 是非阻塞的，配合 `SetTimer(-ms)` 快照）。
; 附带：顶层 `LOG := "..."` 这类全大写命名也可能撞内置 `Log()`（探针报 "This Func cannot be used
; as output variable"），临时探针变量用小写路径名。
;
; 同错下半场：`BeforeActionDo` 的菜单透传只覆盖"动作键"，`F/S` 这类多键前缀在 KeyHandler 里
; 先被 `KeyTemp` 吞掉，根本走不到 BeforeActionDo —— 菜单开着时 F/S 照样死。
; 修法：在 KeyHandler 取到 win/mode 后、全局回退之前，对 TTOTAL_CMD 提前判一次菜单透传
; （见 Core/Engine.ahk "菜单开着： 全键提前透传"）。
;
; 下半场翻盘：v2 XAML 弹出菜单不抢键盘焦点，按键落在原窗，透传 Send 也进错窗——
; 需要键盘交互的菜单一律用可聚焦 Gui+ListBox 自造（见 TC_PopupMenu：原生字母跳转/上下，
; 屏外 1px Default 按钮接回车，Escape 事件接 Esc，双击确认，失焦定时自关，+Owner 回 TC），
; 不要再跟钩子斗法。
;
; Gui 菜单三件套（都是血泪）：① 打开瞬间可能还没抢到前台，此时按键走 TC 钩子——
; KeyHandler 对 TTOTAL_CMD 要先判自家 "TCMenu ahk_class AutoHotkeyGUI" 存在但未激活，
; 则先 WinActivate 再透传（偶发 fc/fa 提示框即此竞态）；② Gui 抢过激活，关闭必须把焦点
; 送回打开前记录的 TC 控件（`g_TCMenuFocusHwnd`，用户切走则不动），否则下次定位全走回退；
; ③ `Gui.Show(x,y)` 坐标即屏幕坐标（探针量过 asked=实际），`GetWindowRect` 直给即可。
;
; 附带两则：① 图标列表用 ListView + ImageList（`IL_Create/IL_Add` 正常，
; 但**全局 `LV_*` 函数在 headless 探针环境会 hang**，一律用控件方法
; `lv.ModifyCol/GetCount/GetNext/Modify/Delete`，imagelist 挂载用原生
; `SendMessage(LVM_SETIMAGELIST=0x1003)`；真机桌面上全局版一般正常，但方法版双环境都通）；
; ② ListBox/ListView 的字母跳转/上下是原生行为，探针里 `Send` 过去可能因会话无前台而丢失，
; 测交互逻辑用程序设值 + 直调 `TC_MenuConfirm/TC_MenuBackOrClose`，别跟输入路由较劲
; （`ControlSend` 同理可能 hang）。

### 错误 22：`Send("f")` 触发不了 `$f` 热键 —— 菜单竞态兜底不能经 Send

```ahk
; ❌ 实测翻车 (TC 下 i,f 快速连按必须停顿, 快了就出 fa/ff 提示框)：
;   KeyHandler 里菜单开但未激活时 WinActivate + Sleep(50) + Send("f")，
;   $ 前缀的本意就是"Send 不触发"，于是 TC_MenuLetterJump 永远收不到，
;   f 反而落进 TC 变成 fa/ff 的 KeyTemp 前缀
; ✅ 菜单开着时 KeyHandler 直接调 TC_MenuRouteKey(vimKey)（直调字母跳转/回车/Esc/上下，
;   注意大写字母归一后形如 <S-F> 要拆包），与焦点无关，免回车才跟手。
;   只有路由不消费的键才 WinActivate + Send。见 Core/Engine.ahk + TC_MenuRouteKey。
```

### 错误 23：Gui 子菜单/二级对话框别跟一级挤在列表左上 —— 贴到父菜单右侧

```ahk
; ❌ TC_MenuSetItems 同窗 drill-in 不搬家 + TC_NewFileDialog 无坐标 Show，
;   二级永远跟一级挤在 TC_MenuPos (焦点控件左上)，跟原版原生子菜单向右展开脱节
; ✅ 关弹/进二级前记矩形 g_TCMenuLastX/Y/W/H，进 sub 即 TC_MenuCascadeRight()
;   (父宽 +4 右移，屏边钳制)，新建文件对话框 Show("x" lastX+lastW+8 " y" lastY)，
;   右边不够才翻到左侧。另 TC_PopupMenu 里 `try lb.Focus()` 的 lb 根本不存在，
;   ListView 从没拿到过焦点 —— 已改 lv.Focus()。
```

### 错误 24：v2 plain Object 不支持数字索引 —— 跨进程结构体一律用 Map 装

```ahk
; ❌ 实测翻车 (StatsBall 内存全 0, SystemState 同病)：Core/Common.ahk 的
;   GlobalMemoryStatusEx() 返回 {2: total, 3: avail} plain Object，
;   st[2]/st["2"] 全抛 "has no property named __Item__"，且不可枚举
; ✅ 改返回 Map(2, total, 3, avail, ...)；凡数字键容器一律 Map，不要 Object 字面量
```

### 错误 25：Win32 结构体偏移禁止手算 —— 上机标定 (Python+ctypes 对 MSVC 对齐)

```ahk
; ❌ 实测翻车三连 (StatsBall 网速 7GB/s 野值 / Top进程全空 / ping 零涨幅)：
;   MIB_IF_ROW2 手算 rowSize=848/tableOff=4/inOff=1040/outOff=1056 全错；
;   真值 (GetIfTable2, 37 口机标定)：tableOff=8 (NumEntries 后 4 字节对齐填充),
;   rowSize=1352, Type@1128, OperStatus@1156 (1=up), InOctets@1208, OutOctets@1280
;   (旧值 @1312 系 OutDiscards/Errors 恒零区 —— 上行永远 0 的根因, 2026-09 本机
;   31 口双向激励复测锤实: @1280/+14064 与包计数 @1288/+108 同步涨, @1312 纹丝不动；
;   @1256/@1320 为单播镜像, 靠 (rx,tx) 去重消除)。PROCESSENTRY32W: cb=568
;   (pcPriClassBase 占 8 字节!), pid@8, exe@40+4=44, cb 不对即 A_LastError=24。
;   PROCESS_MEMORY_COUNTERS x64 下 72 字节 (不是 48)，cb 写小则 GetProcessMemoryInfo
;   全员失败，workingset 全 0。
; ✅ 新结构体先写 calib_*.py (ctypes.Structure 照抄 SDK 字段顺序, 让编译器算偏移)，
;   再用“回环 ping 定量流量看哪个 u64 涨”定位计数器；网卡求和要按 (rx,tx) 去重
;   (QoS/WFP/虚拟交换机镜像同一物理计数器, 否则网速 ×N)，回环 Type=24 排除，
;   速率>10Gbps 视为异常重建基线。见 Plugins/StatsBall.ahk StatsBall_NetRate。
```

### 错误 26：Git Bash 会吞掉 AHK 的 `/` 开关 —— `/ErrorStdOut` 变脚本路径

```ahk
; ❌ 实测翻车 (探针超时 120s, 用户截图 "Script file not found C:/Program Files/Git/ErrorStdOut")：
;   MSYS 把 /ErrorStdOut 当路径重写，AHK 弹错框 forever 等待
; ✅ 调 AHK 一律加 MSYS_NO_PATHCONV=1 前缀：
;   MSYS_NO_PATHCONV=1 "/c/Program Files/AutoHotkey/v2/AutoHotkey64.exe" /ErrorStdOut foo.ahk
; ✅ 另：探针桩函数别写单行 `Foo() {}` (报 Unexpected "{")，必须展开多行。
```

### 错误 27：GDI+ 结构体尺寸手算必翻 + layered 窗回落要 unhide 控件

```ahk
; ❌ 实测翻车 (同一脚本三连 1/0/1, 薛定谔 false)：GdiplusStartupInput x64 下 24 字节
;   (version+对齐填充+回调指针+2×BOOL)，给了 16 字节堆越界读，成功率看脸
; ✅ 新结构体一律先过 Python+ctypes 标定 sizeof (见错误 25)，Buffer 按真尺寸开
; ❌ 连环坑：fancy 自绘成功后藏了原生 Text 控件，某帧渲染失败回落扁平时球直接隐身
;   (layered 空窗 + 控件 Hide = 全透明)
; ✅ fancy true→false 时必须 lblMain/lblSub.Visible := true；回落路径探针常驻断言
;   (probe_ui.ahk: fancy=1)。另：WinSetRegion 必须在首次可见 Show 之后调，
;   对 Hide 窗报 "Target window not found" (GetWindowRgn 回 0 即没裁上，3 才对)；
;   UpdateLayeredWindow 后边缘真抗锯齿，region 仅作点击裁剪保留。
```

### 错误 28：悬浮窗拖拽跟随写在秒级 Tick 里 + 窗外松手收不到 LUp —— 球被甩丢 + 状态卡死

```ahk
; ❌ 实测翻车 (拖快了松手球不见, 其实是停在 1 秒前的路径上；窗外松手 0x202 到不了自家窗口，
;   downTick/dragging 卡死)：PollDrag 跟随放在 1s Tick 里，拖拽延迟整整一帧 tick
; ✅ 按住移动走 OnMessage(0x200) 即时跟随，首超 6px 即 SetCapture(ballHwnd)，
;   capture 下窗外移动/松手都路由到本窗，OnLUp 先 ReleaseCapture 再结算；
;   PollDrag 只留作 LUp 丢失时的兜底 (键已松且 dragging → SnapAndSave 提交, 否则清 downTick)；
;   Hide/Destroy/RecreateWidget 统一 ReleaseCapture + 清拖拽态。见 Plugins/StatsBall.ahk。
```

### 错误 29：线程级 OnMessage 里无条件 ReleaseCapture —— 全进程按钮静默死亡，唯独列表正常

```ahk
; ❌ 实测翻车 (配置中心保存/编辑器/勾选全死、左列表正常、零日志零报错)：
;   StatsBall.OnLUp 是 OnMessage(0x202) 线程级监听, 每次左键松开都进, 与焦点/窗口无关;
;   开头无条件 ReleaseCapture() → 抢掉正在按下的别家按钮的隐式 capture →
;   WM_CAPTURECHANGED 取消按压 → BN_CLICKED 永不产生。列表是按下(0x201)即选中，
;   所以唯独列表活着；键盘空格/BM_CLICK 不走 capture，照样能点；
;   手动隐藏球清不掉监听 (RemoveMsg 是空桩), 只有重启+不自启能好 —— 极易误判成"悬浮窗遮挡"
; ✅ 松开只释放自己持有的 capture: if (this.dragging) ReleaseCapture；
;   诊断法：OnMessage(0x201/0x202) 记 hwnd, WM_COMMAND(0x111) 看 BN_CLICKED 出没出，
;   按下松开同句柄却无 BN_CLICKED 即此坑。见 Plugins/StatsBall.ahk OnLUp。
```

### 错误 30：临时变量撞内建函数名（大小写不敏感）—— `ln` 撞 `Ln()` 对数函数

```ahk
; ❌ 实测翻车 (probe_gesture_unified 新增语料段, 加载错 "This Func cannot be used as output variable",
;   extra 指向赋值行)：Loop Parse 里写 ln := Trim(A_LoopField)，ln 与内建 Ln() 同名，
;   解析器把 ln 当函数，赋值即炸。同族：LOG(撞 Log())、t(撞 T())、menu(撞 Menu()) 见错误 20
; ✅ 循环/临时变量一律用完整小写名 (negLine/codeLine/value)，绝不用两三字母缩写
; 勘误 2026-09-27：仅当同一函数作用域内又调用 `Ln()` 时才炸（局部 ln 遮蔽内建），
; 无调用则无害（Misc.Net.ahk:269 的 `for ln` 循环实测正常）。`t` 撞 `T()` 同理按函数作用域判，
; 文件级同存不算（Gui/GestureUI.ahk 4 函数同函双存是真凶，已改 `tpl`；其余 5 文件是误报）。
```

### 错误 31：分发不变量 —— 无类窗禁止注册全局钩子（"终端 3" 定案）

```ahk
; ❌ 实测翻车 (WT 输入框按 3 完全没反应, 退出 Rim 恢复)：
;   General 窗 SetWin("General","","") 空类空文件, CheckWin 两轮都跳过它 (映射永死),
;   但 BindHotkey 空条件 HotIfWinActive() 全局注册 $3/$j/... —— 未接管程序的每个按键
;   都要进 KeyHandler 再 Send 回去。数字再被 Count 分支吞作前缀 (KeyHandler 491-503),
;   IME 数字选词同死；提权 UIPI 下 Send 投递失败则全灭。另 Win+W 在 WT 按类名建影子窗，
;   CheckWin 永远命中不上，开关提示与行为脱节。
; ✅ 不变量 (Core/Engine.ahk BindHotkey 首行守卫)：无类+无文件且名非 __global__ 者，
;   纯数据窗 (动作/浏览/注释保留)，一律不钩键；全局钩子只属于 __global__
;   (用户 [global] 节显式配置)。未命中窗原生输入零经过 Rim。
; ✅ WT 另有 Terminal 插件给确定性身份 (CASCADIA_HOSTING_WINDOW_CLASS, 零映射透传，
;   Win+W 合并目标)。新窗凡无类无文件，一律走此规，不得加全局钩。
; ✅ 回归探针：无类窗 MapKey 后脚本必须秒退 (钩子会常驻，有钩即 hang，即错)。
```

### 错误 32：Win+W 开关状态必须跟窗走 —— 全局单 bool 跨窗口互翻

```ahk
; ❌ 实测翻车 (记事本开着 Vim, 到终端按 Win+W 想开终端, 结果全局翻成关)：
;   VimEditorPlugin.vimEnabled 单 bool 全窗口共享，Toggle 按 CheckWin 时刻翻转，
;   与"当前窗口开关"的提示语义相悖。
; ✅ 改 enabledWins Map 按 winName 独立 (开=合并绑定+解排除, 关=整窗排除透传)；
;   合并目标用命中窗名不用裸类名 (注册名≠类名时影子窗见错误 31)。
;   读状态一律 Has(winName)，禁止再引全局 bool。
```

### 错误 33：`Hotkey(x, "Off")` 不去常驻 —— Off 的钩子照样吊住进程

### 错误 34：历史参数拼在 `" | "` 里 —— 类型白名单一漏，全链丢参

```ahk
; ❌ 实测翻车 (shutdowntimer 30 重启后 Tab/Alt+Up 只剩裸名, 历史回车重放空参执行, Rank 劈成两半)：
;   ecfb4b3 把池行统一成 command|id|label, 但历史用裸串拼参 (originCmd " | " g_Arg)，
;   读侧靠 file/function/cmd/url/run 五类型白名单拆参 —— command 全漏：
;   SI_HistoryInputOfPure 还原丢参、RunCommand 回放只给 function 恢复 g_Arg、
;   RankKeyOfElement 只给 function 剥参。smoke_si 全是 function 用例，CI 一路绿灯。
; ✅ 历史一律走规范记录 (Core/SmartInputPure.ahk HistPack/HistSplit, Chr(1) 分栏)：
;   写时 Execution.ahk:91 Pack，读时还原/回放/排名/显示按位拆回，与类型无关；
;   禁止手写 " | " 拼参，禁止读侧备类型白名单。新 kind (combo 等) 零改动接入。
;   锁死探针：tools/probe_shutdowntimer_hist.ahk (还原+落盘+重启e2e) +
;   tools/probe_hist_replay.ahk (真 RunCommand→ExecuteAction→RimCommand 回放)。
```


```ahk
; ❌ 实测翻车 (不变量探针 verify_nohook 本应自然退出, 却 hang 45s 超时)：
;   v2 里 Off 只是禁用, 钩子对象还在, 脚本照样 persistent；只有从未注册才自然退出。
;   TC_MenuUnbindKeys 之流只能算"休眠", 不能算"卸载", 真卸载只能重启进程。
; ✅ 关窗透传一律走 ExcludeWin (KeyHandler 判 Has 即 Send)，别指望 Off 摘钩；
;   写探针时分两种：断言零钩子用"无 ExitApp 自然退出"(hang 即错)，
;   断言钩子存在用 Off 不抛错 + 末尾必须 ExitApp。见 tools/probe_nohook.ahk
;   与 tools/probe_global_hook.ahk。
```

## 十一、数据文法契约 (ini/动作/引用, 2026-09-27 血泪结账)

字符串即代码, 编译器不检查, 以下三条由探针锁死, 改相关代码必先跑
`probe_dead_refs` + `probe_ini_roundtrip` (CI 常驻)。

### 契约 1：`function|X` 引用必须可解 (探针: probe_dead_refs)

```ahk
; ❌ 实测翻车 (Google 回退一点就 EXEC_FAILED, 手势 D_L_D 画了没反应)：
;   ecfb4b3 删 79 别名 (SearchOn*/T2S), ini/模板里的 function|SearchOnGoogle、
;   function|Gesture_IgnoreNext 全成悬空；%fn%() 对不存在的函数报 "Variable not found"，
;   且 %fn%() 不支持点式 ("A.B" 同样报 Variable not found, 实测锤实)。
; ✅ 新增 function| 引用三选一, 否则探针失败：
;   裸函数 (定义见 Core/Plugins/Lib/Gui/Rim.ahk) / 点式静态 (ActionCallDotted 经 Core/ActionProtocol.ahk，
;   执行器 Execution/GestureEngine 已优先试点式) / <SP_*> 插件前缀 (运行时注册, 探针不管)。
; ✅ 删函数三连：grep 全仓 function|名 + MakeLegacyCmd("名") + 历史模板, 有一处引用就别删，
;   非删不可则同步改 ini/模板 (见 Conf/rim.ini FallbackCommand、GestureApp:Desktop)。
```

### 契约 2：ini 裸行禁裸 `=` (探针: probe_ini_roundtrip + probe_fallback_eq)

```ahk
; ❌ 实测翻车 (回退描述列全变 {query}, 点执行还丢查询词)：
;   EasyIni 按首个 "=" 切 key/value, URL 查询串 (?q=/ ?wd=) 把
;   "url | https://..?wd={query} | desc" 裸行切成 key/value, Files.ahk 再用 " | "
;   拼回去, "=" 变 "|", 行烂。Rank 键 (整行命令) 同病, 重启即截断丢 rank。
; ✅ 分层守规：
;   - Lib/EasyIni.ahk: 键内 "=" 存为 "\=" (值不动, 首 "=" 切分天然安全)；
;     Load 读 "\=" 还原, 老无转义文件照旧读 (首 "=" 切, 行为不变)。
;   - Core/Files.ahk FallbackJoin(): 裸行重组一律经它 ("=" 拼回是裸行文法才认)，
;     禁止手写 key " | " value。
;   - 含 "=" 的新裸行不直接写 ini (走代码注册或转义), 写了必被 round-trip 门拦下。
```

### 契约 3：进池别名必须保留 (探针: probe_command_alias + probe_alias_wire)

```ahk
; ❌ 实测翻车 ("Goo" Tab 不出 "Google", 空格不断句输参)：
;   LauncherCompat 进池丢注册名, ghost/冻结/精确命中全对着整串 URL，
;   名字叫不回来。
; ✅ Core/Command.ahk g_CommandAlias[content]=name (首胜不覆盖), SI_CoreOfPure
;   对 url/run/cmd 三段行优先别名, Search 搜索串尾补别名。删注册名即删别名，
;   同契约 1 先 grep。
```

### 错误 35：`disp["ok"]` 为真不等于已执行 —— OK_DEFER 必须落到 Body

```ahk
; ❌ 实测翻车 (文件/网址回车静默死, 零日志)：ActionDispatch 对 run|file|key|dir|cmd|url
;   返回 ok=true + code=OK_DEFER ("无人可接, 交给 Body")；ExecuteAction 错判 ok 即 return，
;   Body 永不到达，Run() 从未被调用。命令 (OK) 正常、文件全灭，极易误判为数据问题。
; ✅ ExecuteAction 只认 code = "OK" / "HANDLER_FAIL" 才跳过 Body；
;   OK_DEFER / UNKNOWN_COMMAND 必须下坠。锁死探针: probe_action_protocol
;   defer-run-body/defer-file-body (不存在目标 → RUN_FAILED，证明 Body 跑了)。
; ✅ 教训: 统一入口的"已接管"与"已执行"是两个状态，合并判断前先读 code 表；
;   静默死 bug 一律先加临时追踪 (ENTER/RUN/DISPATCH/BODYFILE 四段)，定位后删除，
;   不要靠走读猜 (本次走读三次全错，追踪一次命中)。
```

### 错误 36：别名只进搜索串不进 Name —— "Google koa.js" 整句搜不出

```ahk
; ❌ 实测翻车 (搜 Google koa.js 直接掉回退列表, 输空格即散)：
;   C2 收编把 url 行 Name 写成整串 content，注册别名 (Google) 只补进搜索串尾；
;   ShouldFreezeInput 比的是核 (id)，别名永远对不上头 → 空格不冻结；
;   整句含参无头拆分 → 零命中 → 回退。Tab/回车/Alt+数字全错位。
; ✅ 收编时别名优先 (IngestRow: Name := alias ?? content，表就绪于插件注册之后)；
;   冻结比名 (SI_NameOf)；整句零命中退化搜命令头 (SearchCollectMatches + SI_HeadPure)，
;   参数照进 g_Arg。锁死探针：probe_search_e2e headmatch/freeze/alias 三组。
```

## 十二、Context Provider v1 协议 (2026-09-29)

```ahk
; 注册形态只认 Map{capture, canHandle?, capabilities?}，错形直接抛，无旧裸函数形。
; Explorer/TC 双注册点已合并为 RegisterContext 一处 (Keymaps 尾部复本已删)。
; canHandle 先行 (窗类不对跳过，不进 COM)；CapabilitiesOf(appId) 机读能力自述。
; 调用单点 RimContext.ApplyProvider (Capture 内调)，探针直测门控与回填。
```

## 十三、重构手记 (2026-09-30 传世工程)

### 错误 37：探针桩必须与生产同形 —— 实例桩调静态方法直接炸

```ahk
; ❌ 实测翻车 (probe_tcdialog 首版全 PASS 后复现失败)：
;   桩写成实例 global RimPluginManager := MgrStub()，生产里它是类；
;   本构建实例调静态方法抛 "has no method named"，且属性读经实例又通，
;   导致 8 个断言真过、1 个include 时注册行假过/炸，极难察觉
; ✅ 桩一律与生产同形 (类对类、实例对实例)；静态断言 (源码无旧串) + 行为断言双锁
```

### 错误 38：旧实例插件迁静态 —— `this` 即类，方法全标 static

```ahk
; ✅ TCDialog 迁移范式 (旧 Plugin 基类退役)：字段→static，方法全加 static
;   (v2 无对象调实例方法抛错)；`this.X` 在静态方法里即类字段，方法体内零改；
;   构造行换 Setup 直调 + Ready 守卫保"未就绪 no-op"旧语义；
;   ObjBindMethod(this, ...) 照旧可用；尾部僵尸全局量顺手删
; ✅ 删基类前全仓确认唯一活用户 (TCDialog)，Excel 先删是前提
```

### 错误 39：`Edit.Focus()` 会全选文本 —— 显示区导航先存光标再聚焦

```ahk
; ❌ 实测翻车 (Up 死键：按一次蓝闪一次，Up 永远不动)：
;   Next/PrevCommand 显示分支每按必调 g_DisplayEdit.Focus()，
;   实测 Focus() 把光标 100-100 也掀成 0-411 全选；
;   之后 Send/ControlSend 的 collapse 落点看全选边界，上键恒跳顶、形同阵亡
; ✅ DisplayFocusKeepCaret()：EM_GETSEL 先存，Focus，再 EM_SETSEL 恢复；
;   ControlSend 直投目标控件（免焦点竞态）；PgUp/PgDn 等原生键照常走显示区
; ✅ 追补：连按时选中态仍会闪一帧——焦点已在显示区直接返回，Focus 一次不调
; ✅ 附带教训：`cmd | head` 后取 $? 拿到的是 head 的码，假绿过一次；
;   判退出码一律重定向到文件再 echo
```

### 错误 40：`.gitattributes eol=crlf` 会洗掉源码扫描探针的 `` `n `` 断言 —— fresh clone 必挂

```ahk
; ❌ 实测翻车 (还原 RimTip 工作树后 probe_browser 首挂 tip-insert)：
;   `git checkout` 按 `*.ahk text eol=crlf` 把 Write 工具生成的 LF 文件洗成 CRLF，
;   探针 `InStr(src, 'Foo() {`n    Bar(')` 里 `{` 与 `` `n `` 之间多了个 `` `r ``，
;   永远匹配不上。本机 LF 工作树全绿，一换机器 / 重 clone 就红，极难察觉
; ✅ 凡读源码做 InStr/RegEx `^...$` 断言的探针，读完先归一：
;   src := StrReplace(src, "`r`n", "`n")
;   （Loop Parse 形态天然安全：`Loop Parse, content, "`n", "`r"` 已 strip `r，见错误 16）
; ✅ 附带：`git status` 报 M 但 `git diff` 为空，即纯换行漂移（内容一致），
;   转回 LF（`python -c` 批量 replace）即可，不要顺手"修"出实质改动
```

### 错误 41：同一键 `MapKey` 两次 —— 后胜无告警，探针才抓得住

```ahk
; ❌ 实测翻车 (Excel 插件 `u` 绑了两次翻页，撤销映射被静默覆盖)：
;   MapKey 只写 keymapList[key] := action，无重复警告；手写 50+ 映射时极易复制粘贴带出双绑
; ✅ 收尾必跑 wiring 探针（动作↔函数 + 映射抽查双锁，见 probe_desktop_apps）；
;   同键双绑一律视为 bug，先删后加，不要"覆盖式修改"
```

### 错误 42：探针扫描 `MapKey` 引用会撞内置 `<Pass>`/`<>` —— 白名单放行

```ahk
; ❌ 实测翻车 (probe_desktop_apps 误报 Xl_-unreg <Pass>)：
;   WireCheck 用 `engine\.MapKey\(.+?, "(<...>)"` 收集动作名，
;   Count 前缀用的 `<Pass>` 是引擎关键字，从未经 SetAction 注册
; ✅ 收集循环里先排除：`if (k[1] != "<Pass>" && k[1] != "<>")` 再查注册表；
;   新增引擎内置动作时同步更新此白名单
```

### 错误 43：裸 `WheelUp` 热键在按住 Ctrl/Shift/Alt 时根本不触发 —— 通配 `*` 才拿得到修饰键

```ahk
; ❌ 实测翻车 (2026-11 审查: INI 里 CTRL+WheelUp=<SP_VolUp> 永远取不到)：
;   Hotkey("WheelUp", cb, "On") 注册的是"无修饰键"热键。物理按住 Ctrl 再滚轮时
;   它 0/3 命中，回调压根不执行 —— 于是 HandleWheel 里的 ActiveMods() 永远拿不到
;   CTRL+，ResolveFor(which, ..., mods) 拼出的 "CTRL+WheelUp" 一次也没被查过。
;   换成 Hotkey("^WheelUp", ...) 则 3/3 命中。两种写法都合法，语义完全不同。
; ✅ 要"自己读修饰键再查表"的必须用通配：Hotkey("*WheelUp", ...)，
;   实测 Ctrl 按下时 3/3 命中且 ActiveMods()="CTRL+"；未命中的事件照旧 Send 回注，
;   且 AHK 不会让自己的 Send 再次触发自己的热键 (SendLevel 默认 0 = 同层，不重入)
; ✅ 附带教训: 用 AHK 脚本互相发 SendInput 测热键是**假阴性** ——
;   同层 SendLevel 会被对端 hook 吞掉，看起来像"热键没触发"。跨进程验证热键
;   必须用非 AHK 的注入源 (keybd_event/mouse_event)，或用 #InputLevel/SendLevel 抬层级
```

### 错误 44：`Hotkey()` 的字符串不认 `CTRL+`/`Ctrl+` 这类名字前缀 —— 鼠标键只能写符号

```ahk
; ❌ 实测: Hotkey("CTRL+WheelUp", cb, "On") 抛 "Invalid hotkey."，
;   "Ctrl+WheelUp" 同样抛；而 "^WheelUp" / "*WheelUp" / "WheelUp" 全部正常。
;   键盘键的 "Ctrl+a" 形态是给 #HotIf / 文档看的，鼠标滚轮键只走符号前缀
; ✅ 修饰键符号: ^ Ctrl / + Shift / ! Alt / # Win；再叠 * 通配 / ~ 不吞 / $ 强制钩子
; ✅ 注册失败要 try/catch 兜住并落日志，否则热键静默失效，功能"看起来配好了却不生效"
```

### 错误 45：`Menu.Add()` 第三参传 `"Checked"` 抛 `Invalid option.` —— 勾选态只能用 `Menu.Check()`

```ahk
; ❌ 实测翻车 (StatsBall 右键菜单"固定位置"打勾态)：
mm.Add("lock", cb, this.lockPos ? "Checked" : "")   ; → Error: Invalid option.
;   Menu.Add 的 Options 只认 P<n> / Radio / Check / 空串等"选项字"，
;   没有 Checked 这个词；而 try 一兜就静默丢失整条菜单项 (用户只看到菜单少一行)
; ✅ 两步走：先 Add，再按状态 Check
mm.Add("lock", cb)
if (this.lockPos)
    mm.Check("lock")
; ✅ 勾选态没有 getter，验证要靠 Win32 GetMenuState(hMenu, pos, MF_BYPOSITION=0x400)，
;   返回值 & MF_CHECKED(0x8) 才是真相 (探针实测 pos3=1 / 其他 0)
```

### 错误 46：拖小窗口不要等"越过拖动门槛"才 `SetCapture`，且移动必须用 `SetWindowPos` 而非 `WinMove`

```ahk
; ❌ 实测翻车 (三段式雷达 156x40 拖拽"卡住不动"、"跟不上光标")：
;   原逻辑在 WM_MOUSEMOVE 里判断位移 > 6px 才 SetCapture。小球太小，快速起手时
;   光标在越过门槛前就出了窗口，之后所有 WM_MOUSEMOVE 都投给别的窗口 ——
;   拖拽永久停在原地，只有慢速起手才"偶尔能用"
; ✅ WM_LBUTTONUP/WM_CAPTURECHANGED 里 ReleaseCapture；捕获丢了要有 15ms 轮询兜底
;   (GetKeyState("LButton","P") 已松 → 复位 dragging)，否则 dragging 会永久卡真
; ✅ 移动用 SetWindowPos(hwnd, 0, x, y, 0, 0, SWP_NOSIZE|SWP_NOZORDER|SWP_NOACTIVATE)，
;   别用 Gui.Show 每帧重设 (会多一次 ShowWindow + z-order 变更，视觉闪)，
;   更别用 WinMove —— 实测 200 次：SetWindowPos 15ms / Gui.Show 32ms / WinMove 21985ms (110ms/次)
; ✅ 拖拽期间主 Tick 要提前 return：采样、UpdateLayeredWindow 重绘、窗口枚举全让路，
;   否则和跟随定时器抢同一线程，掉帧到手感发涩
```

### 错误 47：任何绕过配置中心的写盘都会在 3 秒内把 Rim 整个重启 —— 写盘处必须打自写标记

```ahk
; ❌ 实测翻车 (2026-11 用户报"勾上固定位置 Rim 就重启了")：
;   Rim.ahk:452 有 SetTimer(WatchUserFileList, 3000)，它比对 g_ConfFile 的
;   FileGetTime：只要 mtime 变了、且不在 g_CfgSelfWriteTick 的 8s 窗口内，
;   就判定"用户从外部改了配置"→ RestartRim()。
;   而这个 8s 豁免原本只有配置中心保存 (VimCfg_Save.ahk:441) 会设 ——
;   任何单键写盘 (GestureIni_Upsert / GestureIni_Delete / 手势管理器增删改)
;   都会命中重启分支：用户只勾了一个开关，整个程序重启，配置窗 dirty 全丢。
; ✅ 豁免下沉到写盘原语：GestureIni_WriteText 成功后调 CfgMarkSelfWritePath(path)，
;   path 归一 (小写 + 反斜杠) 后等于 g_ConfFile 才置 g_CfgSelfWriteTick := A_TickCount。
;   这样 upsert / delete / verified / 整文件重写 全部覆盖，调用点不用各自记得手写。
; ✅ 事务写 (CfgTxn_SaveIniBody 的 FileMove(tmp, path)) 也要补一次兜底标记：
;   VimCfg_DoSave 的显式置位在写盘之后、且只覆盖它自己那条路径。
; ✅ 反向教训: 8s 窗口是"消费即清零"的，一次操作若有两次 mtime 变化
;   (如先事务写再整盘 Save)，第二次就没豁免了 —— 所以标记要贴着"每次写盘"打，不能只打一次
; ✅ 回归锁: tools/probe_conf_selfwrite.ahk (14 条) 覆盖 主配置命中/非主配置不误标/
;   大小写与斜杠归一/空路径安全/delete 与整文件重写/g_ConfFile 未定义时不误标/
;   端到端复刻 watcher 判定 (含反证: 无标记时确实会重启)
```

### 错误 48：配置中心"选了稍后重启"仍被自动重启 / 什么都没改也重启

```ahk
; ❌ 两处独立翻车 (2026-11 审计):
;   (1) VimCfg_DoSaveBody 里 needRestart 分支先 return, g_CfgSelfWriteTick 只在
;       "无重启项"那条分支末尾才设 → 用户点"否(稍后)" → 写盘已发生但无豁免
;       → 3 秒后 WatchUserFileList 自动重启, 配置窗 dirty 全丢。
;       修: 标记贴着写盘打 (VimCfg_WriteIni 的 FileMove 之后 + WriteIniDirect 的 FileClose 之后)。
;   (2) 杀软扫描 / 同步盘 / 编辑器"空保存"都会 touch mtime 而内容不变
;       → 被判成"外部改动"重启。修: 判定里加内容比对。
; ✅ 判定抽成纯函数 Core\ConfigSchema.ahk 的 Watch_NeedRestart(newMtime, lastMtime,
;   curContent, lastContent, selfTick, now)，三条豁免: 时间戳无效 / 自写 8s 窗口 / 内容未变。
;   抽出来的意义是能单测 —— 否则这段逻辑只能靠"手动点一下看它重不重启"。
; ✅ 回归锁: tools/probe_watch_restart.ahk (10 条), 含"读不到内容时仍按 mtime 重启"
;   (不能因为 FileRead 失败就放过真改动)
```

### 错误 49：`g_ConfFile` 的写入路径不止一条 —— 漏一条就多一处莫名重启

```ahk
; 审计结论 (写主配置的 5 条路径, 每条都必须打自写标记):
;   Core\GestureIni.ahk  GestureIni_WriteText        (upsert/delete/verified/整盘重写都走它)
;   Core\ConfigTxn.ahk   CfgTxn_SaveIniBody          (FileMove(tmp,path) 之后)
;   Gui\VimCfg_Save.ahk  VimCfg_WriteIni             (配置中心主路径)
;   Gui\VimCfg_Save.ahk  VimCfg_WriteIniDirect       (无 ConfigTxn 时的回落)
; 不是"写主配置"、无需标记的: GesturePkg_Export(导出包) / VimCfg_ProfileSave(存配置集)
;   / VimCfg_LogHistory / Rim.error.log / g_AutoConf.Save() (另一个文件)
; 主动重启且已弹框确认的 (属设计): VimCfg_ProfileApply(应用配置集) / VimCfg_BackupRestore(还原备份)
; ✅ 加新写盘路径时, 先问自己: 这个 path 会是 g_ConfFile 吗? 会就必须调 CfgMarkSelfWritePath
; ✅ tools/probe_schema_gap.ahk 可列出"代码在用但 schema 未声明"的键 (CfgScope 对它们
;   一律返回 restart): 目前 8 个, 多为配置中心专用页 (TC 路径/TCINI/OpenFileDialog*) 与
;   Gesture/TemplateThreshold —— 走 restart 属设计, 但新键漏声明会变成"改一下就要重启"
```

### 错误 50：定时器只停主定时器、忘了辅助定时器 —— 静默空转到进程退出

```ahk
; ❌ 实测 (StatsBall 15ms 跟随定时器 dragFn):
;   Destroy() 只 SetTimer(timerFn,0), RecreateWidget() 一个都没停。
;   FollowCursor 首行守卫 (if !dragging return) 让空转完全静默: 不报错、不占 CPU 可观,
;   但定时器永不释放, 直到进程退出。这类泄漏只能靠"每个 SetTimer 找配对的清零"审出来。
; ✅ 规则: 一个类里每新增一个 SetTimer 句柄, 就要在 Hide / Destroy / 重建 / 状态退出
;   四处都加清零; 用 this.xxxFn := fn.Bind(this) 存句柄, 别用匿名闭包 (没法停)
; ✅ 同一坑的另一面: 异常退出路径 (capture 被别家抢走 → WM_LBUTTONUP 收不到) 里
;   自愈分支必须把 OnLUp 的收尾做全 —— 只置 dragging=false 会漏掉 SnapAndSave,
;   用户拖到别处松手, 位置不存盘, 重启回到旧位置
```

### 错误 51：`WinMinimize`(ShowWindow SW_MINIMIZE) 绕过应用的 SC_MINIMIZE —— Delphi/VCL 窗口缩成左下角小条

```ahk
; ❌ 实测翻车 (2026-12 伽卡他卡电子教室教师端 17.8, 手势最小化后左下角一条 160x28):
;   该程序 MainFormOnTaskbar=0: 主窗体 TfrmMain 是 TApplication 窗口 (0x130148) 的
;   owned window, 没有任务栏按钮。WinMinimize 走 ShowWindow(SW_MINIMIZE),
;   主窗直接置 iconic 且保持可见, Windows 只能把它画成屏幕左下角小条;
;   应用自己的 SC_MINIMIZE 处理 (隐藏主窗 + 最小化 TApplication) 完全没跑到。
; ✅ 最小化统一走 Core/Window.ahk 的 RimWindow.Minimize(): 先 PostMessageW(0x112, 0xF020)
;   (标题栏按钮 / Win+下键是同一条消息路径), 应用不处理 (自绘框架/无响应) 或
;   提权 UIPI 拒绝时才回落 WinMinimize。wm_min() / Cmd_WindowMinimize 都已切过去。
; ✅ 投递成功 ≠ 已执行: 必须轮询状态 (IsIconic || !IsWindowVisible) 再决定兜底。
;   实测 VCL 处理 SC_MINIMIZE 要 50~110ms, 判早了 (<=120ms) 会误落 ShowWindow 兜底,
;   反而主动制造小条; 生产里留 300ms (20x15ms) 窗口。
; ✅ 顺带: 本构建 PostMessage() 成功时返回空串 (Type=String, val=""), 不是 1;
;   "if PostMessage(...)" 恒假 → 直接掉兜底。要成功标志就 DllCall("PostMessageW", ...)。
; ✅ 锁死探针: tools/probe_wm_min.ahk (走消息/老路径不发消息/字符串目标/幂等/
;   吞消息窗口必须兜底成功)
```
